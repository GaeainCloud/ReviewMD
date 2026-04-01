import SwiftUI
import WebKit

#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

struct MarkdownReaderView: View {
    @ObservedObject var viewModel: MarkdownReaderViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var isShowingCustomThemeEditor = false

    var body: some View {
        readerLayout
            .background(Color.readerWindowBackground(theme: viewModel.selectedTheme))
            .background {
                ToolbarAppearanceConfigurator()
                    .frame(width: 0, height: 0)
            }
            .overlay(alignment: .top) {
                if let errorMessage = viewModel.errorMessage {
                    ErrorBanner(message: errorMessage)
                        .padding(.top, 12)
                }
            }
            .overlay {
                if let activityMessage = viewModel.activityMessage {
                    ProgressOverlay(message: activityMessage)
                }
            }
            .toolbar {
                #if os(macOS)
                ToolbarItem(placement: .navigation) {
                    sidebarToggleButton
                }

                ToolbarItemGroup(placement: .primaryAction) {
                    primaryToolbarButtons
                }
                #else
                ToolbarItem(placement: .topBarLeading) {
                    sidebarToggleButton
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    primaryToolbarButtons
                }
                #endif
            }
            .sheet(isPresented: $isShowingCustomThemeEditor) {
                CustomThemeEditorView(initialTheme: viewModel.customTheme) { theme in
                    viewModel.applyCustomTheme(theme)
                }
            }
    }

    @ViewBuilder
    private var readerLayout: some View {
        #if os(macOS)
        HSplitView {
            if viewModel.isSidebarVisible {
                sidebar
            }

            contentArea
        }
        #else
        GeometryReader { geometry in
            if horizontalSizeClass == .regular {
                HStack(spacing: 0) {
                    if viewModel.isSidebarVisible {
                        sidebar
                            .frame(width: min(max(280, geometry.size.width * 0.3), 320))
                        Divider()
                    }

                    contentArea
                }
            } else {
                ZStack(alignment: .leading) {
                    contentArea

                    if viewModel.isSidebarVisible {
                        Color.black.opacity(0.16)
                            .ignoresSafeArea()
                            .onTapGesture {
                                toggleSidebar()
                            }

                        sidebar
                            .frame(width: min(320, geometry.size.width * 0.82))
                            .shadow(color: .black.opacity(0.18), radius: 20, x: 8, y: 0)
                            .transition(.move(edge: .leading).combined(with: .opacity))
                    }
                }
            }
        }
        #endif
    }

    private var sidebarToggleButton: some View {
        Button(action: toggleSidebar) {
            Label("切换侧边栏", systemImage: "sidebar.left")
        }
        .labelStyle(.iconOnly)
        .help("切换侧边栏")
    }

    @ViewBuilder
    private var primaryToolbarButtons: some View {
        Button(action: viewModel.openFilePicker) {
            Label("打开文件", systemImage: "doc.badge.plus")
        }
        .labelStyle(.iconOnly)
        .help("打开文件")
        .keyboardShortcut("o", modifiers: .command)

        if viewModel.currentFileURL != nil {
            Menu {
                Toggle(isOn: Binding(
                    get: { viewModel.showsLineNumbers },
                    set: { viewModel.setShowsLineNumbers($0) }
                )) {
                    Label("显示行号", systemImage: viewModel.showsLineNumbers ? "list.number" : "list.bullet")
                }

                Divider()

                Picker("配色", selection: $viewModel.selectedTheme) {
                    ForEach(ReaderTheme.allCases) { theme in
                        Text(theme.title).tag(theme)
                    }
                }

                #if os(macOS)
                Divider()

                Button {
                    isShowingCustomThemeEditor = true
                } label: {
                    Label("编辑自定义配色…", systemImage: "slider.horizontal.3")
                }
                #endif
            } label: {
                Label("阅读设置", systemImage: "paintpalette")
            }
            .labelStyle(.iconOnly)
            .help("阅读设置")

            Menu {
                Button(action: viewModel.exportPDF) {
                    Label("导出 PDF", systemImage: "doc.richtext")
                }

                if viewModel.canExportDOCX {
                    Button(action: viewModel.exportDOCX) {
                        Label("导出 DOCX", systemImage: "doc.badge.arrow.up")
                    }
                }
            } label: {
                Label("导出", systemImage: "square.and.arrow.up")
            }
            .labelStyle(.iconOnly)
            .help("导出")

            Button(action: viewModel.reloadFile) {
                Label("重新加载", systemImage: "arrow.clockwise")
            }
            .labelStyle(.iconOnly)
            .help("重新加载")
            .keyboardShortcut("r", modifiers: .command)
        }
    }

    private func toggleSidebar() {
        withAnimation(.easeInOut(duration: 0.22)) {
            viewModel.toggleSidebar()
        }
    }

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                documentCard
                statsCard

                if !viewModel.frontMatter.isEmpty {
                    metadataCard
                }

                outlineCard
            }
            .padding(18)
        }
        .frame(minWidth: 265, idealWidth: 290, maxWidth: 320)
        .background(Color.readerSidebarBackground(theme: viewModel.selectedTheme))
        .transition(.move(edge: .leading).combined(with: .opacity))
    }

    private var documentCard: some View {
        ReaderCard(title: "当前文档", systemImage: "doc.text", theme: viewModel.selectedTheme) {
            VStack(alignment: .leading, spacing: 10) {
                Text(viewModel.currentDocumentDisplayName)
                    .font(.headline)
                    .lineLimit(2)

                if let path = viewModel.currentDocumentPathDisplay {
                    Text(path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .lineLimit(3)
                }
            }
        }
    }

    private var statsCard: some View {
        ReaderCard(title: "阅读信息", systemImage: "chart.bar.doc.horizontal", theme: viewModel.selectedTheme) {
            VStack(alignment: .leading, spacing: 12) {
                StatRow(label: "视图模式", value: viewModel.displayMode.title)
                StatRow(label: "行数", value: "\(viewModel.renderedDocument.lineCount)")
                StatRow(label: "字数", value: "\(viewModel.renderedDocument.wordCount)")
                StatRow(label: "字符", value: "\(viewModel.renderedDocument.characterCount)")
                StatRow(label: "预计阅读", value: "\(viewModel.renderedDocument.readingTimeMinutes) 分钟")
            }
        }
    }

    private var metadataCard: some View {
        ReaderCard(title: "Frontmatter", systemImage: "slider.horizontal.3", theme: viewModel.selectedTheme) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(viewModel.frontMatter) { field in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(field.key)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.secondary)

                        Text(field.value)
                            .font(.callout)
                            .textSelection(.enabled)
                    }
                }
            }
        }
    }

    private var outlineCard: some View {
        ReaderCard(title: "目录", systemImage: "list.bullet.indent", theme: viewModel.selectedTheme) {
            if viewModel.sections.isEmpty {
                Text("这份文档暂时没有可导航的标题。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(viewModel.sections) { section in
                        Button {
                            viewModel.requestScroll(to: section.id)
                            #if os(iOS)
                            if horizontalSizeClass == .compact && viewModel.isSidebarVisible {
                                toggleSidebar()
                            }
                            #endif
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Capsule()
                                    .fill(section.level <= 2 ? viewModel.selectedTheme.accentColor : Color.secondary.opacity(0.35))
                                    .frame(width: 5, height: 5)
                                    .padding(.top, 7)

                                Text(section.title)
                                    .font(section.level == 1 ? .body.weight(.semibold) : .callout)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(.leading, CGFloat(max(section.level - 1, 0)) * 12)
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var contentArea: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()

            Group {
                switch viewModel.displayMode {
                case .preview:
                    previewPane
                case .split:
                    splitPane
                case .source:
                    sourcePane
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.currentFileURL?.deletingPathExtension().lastPathComponent ?? "Markdown Preview")
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)

                Text("支持 GFM 任务列表、表格、删除线、Frontmatter、WikiLink 和 Callout 预览")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 12)

            Picker("视图模式", selection: $viewModel.displayMode) {
                ForEach(ReaderDisplayMode.allCases) { mode in
                    Label(mode.title, systemImage: mode.systemImage)
                        .tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: horizontalSizeClass == .compact ? 240 : 320)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(.thinMaterial)
    }

    @ViewBuilder
    private var splitPane: some View {
        #if os(macOS)
        HSplitView {
            sourcePane
            previewPane
        }
        #else
        if horizontalSizeClass == .compact {
            VStack(spacing: 0) {
                sourcePane
                Divider()
                previewPane
            }
        } else {
            HStack(spacing: 0) {
                sourcePane
                Divider()
                previewPane
            }
        }
        #endif
    }

    private var previewPane: some View {
        MarkdownPreviewWebView(
            html: viewModel.previewHTML,
            baseURL: viewModel.previewBaseURL,
            currentFileURL: viewModel.currentFileURL,
            scrollTargetID: viewModel.scrollTargetID,
            onOpenMarkdownLink: viewModel.openMarkdownLink
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var sourcePane: some View {
        SourceTextView(
            text: Binding(
                get: { viewModel.markdownSource },
                set: { viewModel.updateMarkdownSource($0) }
            ),
            showsLineNumbers: viewModel.showsLineNumbers,
            theme: viewModel.selectedTheme
        )
        .background(Color.readerSourceBackground(theme: viewModel.selectedTheme))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ReaderCard<Content: View>: View {
    let title: String
    let systemImage: String
    let theme: ReaderTheme
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.readerCardBackground(theme: theme))
        )
    }
}

private struct StatRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .font(.callout)
    }
}

private struct ErrorBanner: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.callout.weight(.medium))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(Color.red.opacity(0.92))
            )
            .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
    }
}

#if os(macOS)
private struct ToolbarAppearanceConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            context.coordinator.applyIfNeeded(to: view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            context.coordinator.applyIfNeeded(to: nsView.window)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        private weak var window: NSWindow?

        func applyIfNeeded(to window: NSWindow?) {
            guard let window else { return }

            self.window = window
            window.toolbarStyle = .unified
            window.toolbar?.displayMode = .iconOnly
            window.toolbar?.items.forEach { item in
                item.isBordered = false
            }
        }
    }
}
#else
private struct ToolbarAppearanceConfigurator: View {
    var body: some View {
        Color.clear
    }
}
#endif

private struct ProgressOverlay: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.08)
                .ignoresSafeArea()

            VStack(spacing: 10) {
                ProgressView()
                    .controlSize(.large)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 20)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

struct MarkdownPreviewWebView {
    let html: String
    let baseURL: URL?
    let currentFileURL: URL?
    let scrollTargetID: String?
    let onOpenMarkdownLink: (URL) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onOpenMarkdownLink: onOpenMarkdownLink)
    }

    fileprivate func makeWebView(coordinator: Coordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = coordinator
        #if os(macOS)
        webView.setValue(false, forKey: "drawsBackground")
        webView.allowsMagnification = true
        webView.underPageBackgroundColor = .clear
        #else
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        #endif
        return webView
    }

    fileprivate func update(webView: WKWebView, coordinator: Coordinator) {
        coordinator.currentFileURL = currentFileURL

        if html != coordinator.lastHTML {
            coordinator.lastHTML = html
            coordinator.pendingScrollTarget = scrollTargetID
            coordinator.lastScrollTarget = nil
            let resolvedBaseURL = baseURL ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            webView.load(
                html.data(using: .utf8) ?? Data(),
                mimeType: "text/html",
                characterEncodingName: "utf-8",
                baseURL: resolvedBaseURL
            )
        } else if scrollTargetID != coordinator.lastScrollTarget {
            coordinator.requestScroll(to: scrollTargetID, in: webView)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var lastHTML = ""
        var lastScrollTarget: String?
        var pendingScrollTarget: String?
        var currentFileURL: URL?

        private let onOpenMarkdownLink: (URL) -> Void

        init(onOpenMarkdownLink: @escaping (URL) -> Void) {
            self.onOpenMarkdownLink = onOpenMarkdownLink
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            requestScroll(to: pendingScrollTarget, in: webView)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard navigationAction.navigationType == .linkActivated,
                  let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            if let fragment = url.fragment?.removingPercentEncoding,
               shouldTreatAsSameDocumentAnchor(url) {
                pendingScrollTarget = fragment
                requestScroll(to: fragment, in: webView)
                decisionHandler(.cancel)
                return
            }

            if isMarkdownFile(url) {
                onOpenMarkdownLink(url)
                decisionHandler(.cancel)
                return
            }

            openExternalURL(url)
            decisionHandler(.cancel)
        }

        func requestScroll(to scrollTarget: String?, in webView: WKWebView) {
            guard let scrollTarget, !scrollTarget.isEmpty else { return }
            pendingScrollTarget = scrollTarget

            guard !webView.isLoading else { return }

            lastScrollTarget = scrollTarget
            pendingScrollTarget = nil

            let script = "window.reviewMDScrollToAnchor(\(jsonStringLiteral(for: scrollTarget)));"
            webView.evaluateJavaScript(script, completionHandler: nil)
        }

        private func shouldTreatAsSameDocumentAnchor(_ url: URL) -> Bool {
            guard let currentFileURL else {
                return url.scheme == "about" || url.path.isEmpty
            }

            if url.scheme == "about" {
                return true
            }

            return url.standardizedFileURL.removingFragment() == currentFileURL.standardizedFileURL.removingFragment()
        }

        private func isMarkdownFile(_ url: URL) -> Bool {
            guard url.isFileURL else { return false }
            let pathExtension = url.pathExtension.lowercased()
            return ["md", "markdown", "mdown", "mkd"].contains(pathExtension)
        }

        private func jsonStringLiteral(for value: String) -> String {
            let data = try? JSONSerialization.data(withJSONObject: [value], options: [])
            let jsonArray = data.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
            return String(jsonArray.dropFirst().dropLast())
        }
    }
}

#if os(macOS)
extension MarkdownPreviewWebView: NSViewRepresentable {
    func makeNSView(context: Context) -> WKWebView {
        makeWebView(coordinator: context.coordinator)
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        update(webView: webView, coordinator: context.coordinator)
    }
}
#else
extension MarkdownPreviewWebView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        makeWebView(coordinator: context.coordinator)
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        update(webView: webView, coordinator: context.coordinator)
    }
}
#endif

struct SourceTextView {
    @Binding var text: String
    let showsLineNumbers: Bool
    let theme: ReaderTheme

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject {
        @Binding var text: String
        var isApplyingExternalUpdate = false
        #if os(macOS)
        weak var macContainer: MacEditorContainerView?
        #else
        weak var iosContainer: IOSEditorContainerView?
        #endif

        init(text: Binding<String>) {
            _text = text
        }
    }
}

#if os(macOS)
extension SourceTextView: NSViewRepresentable {
    func makeNSView(context: Context) -> MacEditorContainerView {
        let container = MacEditorContainerView(theme: theme, showsLineNumbers: showsLineNumbers)
        let textView = NSTextView()
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.textColor = theme.sourceTextPlatformColor
        textView.textContainerInset = NSSize(width: 24, height: 24)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = true
        textView.autoresizingMask = [.width]
        textView.textContainer?.containerSize = NSSize(
            width: CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.lineFragmentPadding = 0
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.delegate = context.coordinator
        textView.string = text
        context.coordinator.macContainer = container
        container.installEditor(textView: textView)
        return container
    }

    func updateNSView(_ container: MacEditorContainerView, context: Context) {
        container.apply(theme: theme, showsLineNumbers: showsLineNumbers)

        if let textView = container.textView, textView.string != text {
            context.coordinator.isApplyingExternalUpdate = true
            textView.string = text
            context.coordinator.isApplyingExternalUpdate = false
            container.refreshLineNumbers()
        }
    }
}

extension SourceTextView.Coordinator: NSTextViewDelegate {
    func textDidChange(_ notification: Notification) {
        guard !isApplyingExternalUpdate,
              let textView = notification.object as? NSTextView else {
            return
        }

        text = textView.string
        macContainer?.refreshLineNumbers()
    }
}
#else
extension SourceTextView: UIViewRepresentable {
    func makeUIView(context: Context) -> IOSEditorContainerView {
        let container = IOSEditorContainerView(theme: theme, showsLineNumbers: showsLineNumbers)
        let textView = UITextView()
        textView.isEditable = true
        textView.isSelectable = true
        textView.isScrollEnabled = true
        textView.alwaysBounceVertical = true
        textView.backgroundColor = .clear
        textView.font = .monospacedSystemFont(ofSize: 14, weight: .regular)
        textView.textColor = theme.sourceTextPlatformColor
        textView.textContainerInset = UIEdgeInsets(top: 24, left: 20, bottom: 24, right: 20)
        textView.autocorrectionType = .no
        textView.autocapitalizationType = .none
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.smartInsertDeleteType = .no
        textView.delegate = context.coordinator
        textView.text = text
        context.coordinator.iosContainer = container
        container.installEditor(textView: textView)
        return container
    }

    func updateUIView(_ container: IOSEditorContainerView, context: Context) {
        container.apply(theme: theme, showsLineNumbers: showsLineNumbers)

        guard let textView = container.textView, textView.text != text else { return }
        context.coordinator.isApplyingExternalUpdate = true
        textView.text = text
        context.coordinator.isApplyingExternalUpdate = false
        container.refreshLineNumbers()
    }
}

extension SourceTextView.Coordinator: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        guard !isApplyingExternalUpdate else { return }
        text = textView.text
        iosContainer?.refreshLineNumbers()
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        iosContainer?.syncLineNumberScroll()
    }
}
#endif

#if os(macOS)
final class MacEditorContainerView: NSView {
    private let gutterScrollView = NSScrollView()
    private let gutterTextView = NSTextView()
    private let editorScrollView = NSScrollView()
    private let stackView = NSStackView()
    private var scrollObserver: Any?
    private var gutterWidthConstraint: NSLayoutConstraint?

    var textView: NSTextView? {
        editorScrollView.documentView as? NSTextView
    }

    init(theme: ReaderTheme, showsLineNumbers: Bool) {
        super.init(frame: .zero)
        setup(theme: theme, showsLineNumbers: showsLineNumbers)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let scrollObserver {
            NotificationCenter.default.removeObserver(scrollObserver)
        }
    }

    func installEditor(textView: NSTextView) {
        editorScrollView.documentView = textView
        refreshLineNumbers()
    }

    func apply(theme: ReaderTheme, showsLineNumbers: Bool) {
        layer?.backgroundColor = theme.sourceBackgroundPlatformColor.cgColor
        gutterScrollView.isHidden = !showsLineNumbers
        gutterTextView.backgroundColor = theme.gutterBackgroundPlatformColor
        gutterTextView.textColor = theme.gutterTextPlatformColor
        textView?.textColor = theme.sourceTextPlatformColor
        refreshLineNumbers()
    }

    func refreshLineNumbers() {
        let lineCount = max(1, textView?.string.components(separatedBy: .newlines).count ?? 1)
        gutterTextView.string = (1...lineCount).map(String.init).joined(separator: "\n")
        let digits = String(lineCount).count
        gutterWidthConstraint?.constant = gutterScrollView.isHidden ? 0 : CGFloat(max(42, 18 + digits * 9))
        syncScrollPosition()
    }

    private func setup(theme: ReaderTheme, showsLineNumbers: Bool) {
        wantsLayer = true
        layer?.backgroundColor = theme.sourceBackgroundPlatformColor.cgColor

        stackView.orientation = .horizontal
        stackView.spacing = 0
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        gutterScrollView.drawsBackground = true
        gutterScrollView.backgroundColor = theme.gutterBackgroundPlatformColor
        gutterScrollView.hasVerticalScroller = false
        gutterScrollView.hasHorizontalScroller = false
        gutterScrollView.borderType = .noBorder
        gutterScrollView.translatesAutoresizingMaskIntoConstraints = false
        gutterScrollView.isHidden = !showsLineNumbers
        gutterWidthConstraint = gutterScrollView.widthAnchor.constraint(equalToConstant: showsLineNumbers ? 44 : 0)
        gutterWidthConstraint?.isActive = true

        gutterTextView.isEditable = false
        gutterTextView.isSelectable = false
        gutterTextView.drawsBackground = true
        gutterTextView.backgroundColor = theme.gutterBackgroundPlatformColor
        gutterTextView.textColor = theme.gutterTextPlatformColor
        gutterTextView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        gutterTextView.alignment = .right
        gutterTextView.textContainerInset = NSSize(width: 8, height: 24)
        gutterTextView.textContainer?.lineFragmentPadding = 0
        gutterScrollView.documentView = gutterTextView

        editorScrollView.hasVerticalScroller = true
        editorScrollView.hasHorizontalScroller = true
        editorScrollView.autohidesScrollers = true
        editorScrollView.drawsBackground = false
        editorScrollView.contentView.postsBoundsChangedNotifications = true

        stackView.addArrangedSubview(gutterScrollView)
        stackView.addArrangedSubview(editorScrollView)

        scrollObserver = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification,
            object: editorScrollView.contentView,
            queue: .main
        ) { [weak self] _ in
            self?.syncScrollPosition()
        }
    }

    private func syncScrollPosition() {
        let origin = CGPoint(x: 0, y: editorScrollView.contentView.bounds.origin.y)
        gutterScrollView.contentView.scroll(to: origin)
        gutterScrollView.reflectScrolledClipView(gutterScrollView.contentView)
    }
}
#else
final class IOSEditorContainerView: UIView {
    private let gutterTextView = UITextView()
    private var gutterWidthConstraint: NSLayoutConstraint?
    private(set) var textView: UITextView?

    init(theme: ReaderTheme, showsLineNumbers: Bool) {
        super.init(frame: .zero)
        setup(theme: theme, showsLineNumbers: showsLineNumbers)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func installEditor(textView: UITextView) {
        self.textView = textView
        textView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(textView)

        NSLayoutConstraint.activate([
            textView.leadingAnchor.constraint(equalTo: gutterTextView.trailingAnchor),
            textView.trailingAnchor.constraint(equalTo: trailingAnchor),
            textView.topAnchor.constraint(equalTo: topAnchor),
            textView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        refreshLineNumbers()
    }

    func apply(theme: ReaderTheme, showsLineNumbers: Bool) {
        backgroundColor = theme.sourceBackgroundPlatformColor
        textView?.textColor = theme.sourceTextPlatformColor
        gutterTextView.backgroundColor = theme.gutterBackgroundPlatformColor
        gutterTextView.textColor = theme.gutterTextPlatformColor
        gutterWidthConstraint?.constant = showsLineNumbers ? gutterWidth(for: textView?.text ?? "") : 0
        gutterTextView.isHidden = !showsLineNumbers
    }

    func refreshLineNumbers() {
        let currentText = textView?.text ?? ""
        let lineCount = max(1, currentText.components(separatedBy: .newlines).count)
        gutterTextView.text = (1...lineCount).map(String.init).joined(separator: "\n")
        gutterWidthConstraint?.constant = gutterWidth(for: currentText)
        syncLineNumberScroll()
    }

    func syncLineNumberScroll() {
        guard let textView else { return }
        gutterTextView.contentOffset = CGPoint(x: 0, y: textView.contentOffset.y)
    }

    private func setup(theme: ReaderTheme, showsLineNumbers: Bool) {
        backgroundColor = theme.sourceBackgroundPlatformColor

        gutterTextView.translatesAutoresizingMaskIntoConstraints = false
        gutterTextView.isEditable = false
        gutterTextView.isSelectable = false
        gutterTextView.isScrollEnabled = true
        gutterTextView.backgroundColor = theme.gutterBackgroundPlatformColor
        gutterTextView.textColor = theme.gutterTextPlatformColor
        gutterTextView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        gutterTextView.textAlignment = .right
        gutterTextView.textContainerInset = UIEdgeInsets(top: 24, left: 0, bottom: 24, right: 8)
        gutterTextView.textContainer.lineFragmentPadding = 0
        gutterTextView.isHidden = !showsLineNumbers
        addSubview(gutterTextView)

        gutterWidthConstraint = gutterTextView.widthAnchor.constraint(equalToConstant: showsLineNumbers ? 44 : 0)
        gutterWidthConstraint?.isActive = true

        NSLayoutConstraint.activate([
            gutterTextView.leadingAnchor.constraint(equalTo: leadingAnchor),
            gutterTextView.topAnchor.constraint(equalTo: topAnchor),
            gutterTextView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    private func gutterWidth(for text: String) -> CGFloat {
        let lineCount = max(1, text.components(separatedBy: .newlines).count)
        let digits = String(lineCount).count
        return gutterTextView.isHidden ? 0 : CGFloat(max(42, 18 + digits * 9))
    }
}
#endif
