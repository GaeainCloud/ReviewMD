import Darwin
import Foundation
import SwiftUI
import UniformTypeIdentifiers

#if os(macOS)
import AppKit
#endif

enum ReaderDisplayMode: String, CaseIterable, Identifiable {
    case preview
    case split
    case source

    var id: String { rawValue }

    var title: String {
        switch self {
        case .preview:
            return "预览"
        case .split:
            return "分屏"
        case .source:
            return "源码"
        }
    }

    var systemImage: String {
        switch self {
        case .preview:
            return "doc.richtext"
        case .split:
            return "rectangle.split.2x1"
        case .source:
            return "chevron.left.forwardslash.chevron.right"
        }
    }
}

final class MarkdownReaderViewModel: ObservableObject {
    @Published var currentFileURL: URL?
    @Published var renderedDocument: RenderedMarkdownDocument = .empty
    @Published var editableMarkdown = ""
    @Published var activityMessage: String?
    @Published var errorMessage: String?
    @Published var displayMode: ReaderDisplayMode = .preview
    @Published var scrollTargetID: String?
    @Published var isSidebarVisible = true
    @Published var isShowingFileImporter = false
    @Published var showsLineNumbers: Bool
    @Published var customTheme: ReaderCustomTheme {
        didSet {
            customTheme.save()
            if selectedTheme == .custom {
                rerenderCurrentDocument()
            }
        }
    }
    @Published var selectedTheme: ReaderTheme {
        didSet {
            UserDefaults.standard.set(selectedTheme.rawValue, forKey: ReaderPreferenceKey.selectedTheme)
            rerenderCurrentDocument()
        }
    }

    #if os(iOS)
    @Published var sharedDocument: SharedDocument?
    #endif

    private let markdownRenderer = MarkdownRenderer()
    private let documentExporter = DocumentExporter()
    private let initialFileURL: URL?
    private var securityScopedURL: URL?
    private var pendingReloadWorkItem: DispatchWorkItem?
    private var pendingRenderWorkItem: DispatchWorkItem?
    private var pendingAnchorID: String?
    private var hasLoadedInitialFile = false
    #if os(iOS)
    private var hasAppliedScreenshotConfiguration = false
    #endif

    #if os(macOS)
    private var fileMonitorSource: DispatchSourceFileSystemObject?
    private var monitoredFileDescriptor: CInt = -1
    private weak var window: NSWindow?
    #endif

    init(initialFileURL: URL? = nil) {
        self.initialFileURL = initialFileURL?.standardizedFileURL.removingFragment()
        self.showsLineNumbers = UserDefaults.standard.object(forKey: ReaderPreferenceKey.showsLineNumbers) as? Bool ?? true
        self.customTheme = ReaderCustomTheme.load()
        self.selectedTheme = ReaderTheme(rawValue: UserDefaults.standard.string(forKey: ReaderPreferenceKey.selectedTheme) ?? "") ?? .classic
    }

    deinit {
        stopMonitoringCurrentFile()
        stopAccessingSecurityScopedFile()
    }

    var previewHTML: String {
        renderedDocument.htmlDocument
    }

    var exportHTML: String {
        renderedDocument.exportHTMLDocument
    }

    var markdownSource: String {
        editableMarkdown
    }

    var sections: [MarkdownSection] {
        renderedDocument.sections
    }

    var frontMatter: [FrontMatterField] {
        renderedDocument.frontMatter
    }

    var previewBaseURL: URL? {
        currentFileURL?.deletingLastPathComponent()
    }

    var currentDocumentDisplayName: String {
        currentFileURL?.lastPathComponent ?? "未打开文件"
    }

    var currentDocumentPathDisplay: String? {
        #if os(iOS)
        if hasAppliedScreenshotConfiguration {
            return nil
        }
        #endif
        return currentFileURL?.path
    }

    var supportedMarkdownTypes: [UTType] {
        var result: [UTType] = [.plainText, .text]

        Self.supportedMarkdownExtensions.forEach { fileExtension in
            if let type = UTType(filenameExtension: fileExtension) {
                result.append(type)
            }
        }

        return result
    }

    var canExportDOCX: Bool {
        #if os(macOS)
        return true
        #else
        return false
        #endif
    }

    func loadInitialFileIfNeeded() {
        guard !hasLoadedInitialFile else { return }
        hasLoadedInitialFile = true

        guard let initialFileURL else { return }
        loadFile(from: initialFileURL)
    }

    func openFirstSupportedFile(from urls: [URL]) -> Bool {
        guard let firstSupportedURL = urls.first(where: canOpenMarkdownFile(_:)) else {
            errorMessage = "只支持直接打开 Markdown 文件。"
            return false
        }

        loadFile(from: firstSupportedURL)
        return true
    }

    func loadFile(from url: URL) {
        let standardizedURL = url.standardizedFileURL.removingFragment()
        let didStartAccessingSecurityScope = standardizedURL.startAccessingSecurityScopedResource()

        activityMessage = "正在渲染预览…"
        errorMessage = nil

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let content = try String(contentsOf: standardizedURL)
                let rendered = self.markdownRenderer.render(content, sourceURL: standardizedURL, theme: self.selectedTheme)

                DispatchQueue.main.async {
                    self.stopAccessingSecurityScopedFile()
                    if didStartAccessingSecurityScope {
                        self.securityScopedURL = standardizedURL
                    }

                    self.currentFileURL = standardizedURL
                    self.editableMarkdown = content
                    self.renderedDocument = rendered
                    self.activityMessage = nil
                    self.startMonitoring(standardizedURL)
                    self.updateWindowTitle(for: standardizedURL)

                    if let pendingAnchorID = self.pendingAnchorID {
                        self.pendingAnchorID = nil
                        self.requestScroll(to: pendingAnchorID)
                    }
                }
            } catch {
                if didStartAccessingSecurityScope {
                    standardizedURL.stopAccessingSecurityScopedResource()
                }

                DispatchQueue.main.async {
                    self.errorMessage = "读取文件失败：\(error.localizedDescription)"
                    self.activityMessage = nil
                }
            }
        }
    }

    func reloadFile() {
        guard let url = currentFileURL else { return }
        loadFile(from: url)
    }

    func updateMarkdownSource(_ markdown: String) {
        guard editableMarkdown != markdown else { return }
        editableMarkdown = markdown
        scheduleRender(for: markdown)
    }

    func openFilePicker() {
        #if os(macOS)
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = supportedMarkdownTypes
        panel.allowsOtherFileTypes = true
        panel.title = "选择 Markdown 文件"

        if panel.runModal() == .OK, let url = panel.url {
            loadFile(from: url)
        }
        #else
        isShowingFileImporter = true
        #endif
    }

    #if os(iOS)
    func applyScreenshotConfigurationIfNeeded() {
        guard !hasAppliedScreenshotConfiguration,
              let configuration = AppStoreScreenshotConfiguration.current()
        else {
            return
        }

        hasAppliedScreenshotConfiguration = true
        displayMode = configuration.displayMode
        isSidebarVisible = configuration.showsSidebar

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("ReviewMDScreenshots", isDirectory: true)
        let fileURL = directory.appendingPathComponent(configuration.fileName)

        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try configuration.markdown.write(to: fileURL, atomically: true, encoding: .utf8)
            loadFile(from: fileURL)

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self.displayMode = configuration.displayMode
                self.isSidebarVisible = configuration.showsSidebar
            }
        } catch {
            errorMessage = "截图样例加载失败：\(error.localizedDescription)"
        }
    }
    #endif

    func revealInFinder() {
        #if os(macOS)
        guard let url = currentFileURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
        #endif
    }

    func toggleSidebar() {
        isSidebarVisible.toggle()
    }

    func toggleLineNumbers() {
        setShowsLineNumbers(!showsLineNumbers)
    }

    func setShowsLineNumbers(_ showsLineNumbers: Bool) {
        self.showsLineNumbers = showsLineNumbers
        UserDefaults.standard.set(showsLineNumbers, forKey: ReaderPreferenceKey.showsLineNumbers)
    }

    func applyCustomTheme(_ theme: ReaderCustomTheme) {
        customTheme = theme
        selectedTheme = .custom
    }

    func resetCustomTheme() {
        applyCustomTheme(.defaultValue)
    }

    func exportPDF() {
        exportDocument(as: .pdf)
    }

    func exportDOCX() {
        exportDocument(as: .docx)
    }

    func requestScroll(to sectionID: String) {
        if scrollTargetID == sectionID {
            scrollTargetID = nil
        }

        DispatchQueue.main.async {
            self.scrollTargetID = sectionID
        }
    }

    func openMarkdownLink(_ url: URL) {
        let standardizedURL = url.standardizedFileURL

        if standardizedURL.removingFragment() == currentFileURL?.standardizedFileURL.removingFragment(),
           let fragment = standardizedURL.fragment?.removingPercentEncoding,
           !fragment.isEmpty {
            requestScroll(to: fragment)
            return
        }

        pendingAnchorID = standardizedURL.fragment?.removingPercentEncoding
        loadFile(from: standardizedURL.removingFragment())
    }

    #if os(macOS)
    func attachWindow(_ window: NSWindow?) {
        self.window = window
        window?.identifier = reviewMDWindowIdentifier
        if let currentFileURL {
            window?.representedURL = currentFileURL
        }
        updateWindowTitle(for: currentFileURL ?? window?.representedURL)
    }
    #endif

    private func updateWindowTitle(for url: URL?) {
        #if os(macOS)
        guard let window else { return }

        window.identifier = reviewMDWindowIdentifier
        window.representedURL = url

        if let url {
            window.title = "ReviewMD - \(url.lastPathComponent)"
        } else {
            window.title = "ReviewMD"
        }
        #endif
    }

    private func exportDocument(as format: DocumentExportFormat) {
        guard currentFileURL != nil else {
            errorMessage = "请先打开一个 Markdown 文件。"
            return
        }

        #if os(macOS)
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.title = format.panelTitle
        panel.nameFieldStringValue = "\(sanitizedExportBaseName(renderedDocument.title)).\(format.fileExtension)"
        panel.allowedContentTypes = [exportType(for: format)].compactMap { $0 }

        guard panel.runModal() == .OK, let outputURL = panel.url else {
            return
        }
        #else
        guard format == .pdf else {
            errorMessage = "iPhone/iPad 版当前只支持导出 PDF。"
            return
        }

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(sanitizedExportBaseName(renderedDocument.title))-\(UUID().uuidString)")
            .appendingPathExtension(format.fileExtension)
        #endif

        activityMessage = "正在导出 \(format.fileExtension.uppercased())…"
        errorMessage = nil

        let completion: (Result<Void, Error>) -> Void = { result in
            self.activityMessage = nil

            switch result {
            case .success:
                #if os(macOS)
                NSWorkspace.shared.activateFileViewerSelecting([outputURL])
                #else
                self.sharedDocument = SharedDocument(url: outputURL)
                #endif
            case let .failure(error):
                self.errorMessage = error.localizedDescription
            }
        }

        switch format {
        case .pdf:
            documentExporter.exportPDF(
                html: exportHTML,
                baseURL: previewBaseURL,
                outputURL: outputURL,
                completion: completion
            )
        case .docx:
            documentExporter.exportDOCX(
                html: exportHTML,
                baseURL: previewBaseURL,
                outputURL: outputURL,
                completion: completion
            )
        }
    }

    private func startMonitoring(_ url: URL) {
        #if os(macOS)
        stopMonitoringCurrentFile()

        let fileDescriptor = open(url.path, O_EVTONLY)
        guard fileDescriptor >= 0 else { return }

        monitoredFileDescriptor = fileDescriptor

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: [.write, .rename, .delete],
            queue: DispatchQueue.global(qos: .utility)
        )

        source.setEventHandler { [weak self] in
            self?.scheduleReloadFromFileChange()
        }

        source.setCancelHandler { [fileDescriptor] in
            close(fileDescriptor)
        }

        fileMonitorSource = source
        source.resume()
        #endif
    }

    private func stopMonitoringCurrentFile() {
        pendingReloadWorkItem?.cancel()
        pendingReloadWorkItem = nil

        pendingRenderWorkItem?.cancel()
        pendingRenderWorkItem = nil

        #if os(macOS)
        fileMonitorSource?.cancel()
        fileMonitorSource = nil
        monitoredFileDescriptor = -1
        #endif
    }

    private func stopAccessingSecurityScopedFile() {
        guard let securityScopedURL else { return }
        securityScopedURL.stopAccessingSecurityScopedResource()
        self.securityScopedURL = nil
    }

    private func scheduleReloadFromFileChange() {
        pendingReloadWorkItem?.cancel()

        let workItem = DispatchWorkItem { [weak self] in
            DispatchQueue.main.async {
                self?.reloadFile()
            }
        }

        pendingReloadWorkItem = workItem
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.35, execute: workItem)
    }

    private func scheduleRender(for markdown: String) {
        pendingRenderWorkItem?.cancel()

        let sourceURL = currentFileURL
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }

            let rendered = self.markdownRenderer.render(markdown, sourceURL: sourceURL, theme: self.selectedTheme)

            DispatchQueue.main.async {
                guard self.editableMarkdown == markdown else { return }
                self.renderedDocument = rendered
            }
        }

        pendingRenderWorkItem = workItem
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.12, execute: workItem)
    }

    private func canOpenMarkdownFile(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }
        return Self.supportedMarkdownExtensions.contains(url.pathExtension.lowercased())
    }

    private func rerenderCurrentDocument() {
        guard !editableMarkdown.isEmpty || currentFileURL != nil else { return }
        scheduleRender(for: editableMarkdown)
    }

    private static let supportedMarkdownExtensions = ["md", "markdown", "mdown", "mkd"]

    private func exportType(for format: DocumentExportFormat) -> UTType? {
        switch format {
        case .pdf:
            return .pdf
        case .docx:
            return UTType(filenameExtension: "docx")
        }
    }

    private func sanitizedExportBaseName(_ value: String) -> String {
        let forbidden = CharacterSet(charactersIn: "/:\\?%*|\"<>")
        let cleanedScalars = value.unicodeScalars.map { forbidden.contains($0) ? "-" : Character(String($0)) }
        let cleaned = String(cleanedScalars).trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "ReviewMD Export" : cleaned
    }
}
