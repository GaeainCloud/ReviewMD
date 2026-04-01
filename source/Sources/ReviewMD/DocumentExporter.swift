import Foundation

#if os(macOS)
import AppKit
#endif

#if canImport(WebKit)
import WebKit
#endif

enum DocumentExportFormat: Equatable {
    case pdf
    case docx

    var fileExtension: String {
        switch self {
        case .pdf:
            return "pdf"
        case .docx:
            return "docx"
        }
    }

    var panelTitle: String {
        switch self {
        case .pdf:
            return "导出 PDF"
        case .docx:
            return "导出 DOCX"
        }
    }
}

enum DocumentExportError: LocalizedError {
    case webViewFailed(String)
    case createPDFFailed
    case textutilFailed(String)
    case invalidOutput
    case unsupportedFeature(String)
    case richTextImportFailed(String)
    case pdfWriteFailed(String)

    var errorDescription: String? {
        switch self {
        case let .webViewFailed(message):
            return "导出 PDF 失败：\(message)"
        case .createPDFFailed:
            return "导出 PDF 失败：无法生成 PDF 数据。"
        case let .textutilFailed(message):
            return "导出 DOCX 失败：\(message)"
        case .invalidOutput:
            return "导出失败：输出文件无效。"
        case let .unsupportedFeature(message):
            return message
        case let .richTextImportFailed(message):
            return "导出文档失败：\(message)"
        case let .pdfWriteFailed(message):
            return "导出 PDF 失败：\(message)"
        }
    }
}

final class DocumentExporter {
    #if !os(macOS)
    private var activePDFTasks: [PDFExportTask] = []
    #endif

    func exportPDF(
        html: String,
        baseURL: URL?,
        outputURL: URL,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        #if os(macOS)
        exportRichTextDocument(html: html, baseURL: baseURL, completion: completion) { attributedString in
            try self.writePDF(from: attributedString, outputURL: outputURL)
        }
        #else
        DispatchQueue.main.async {
            var task: PDFExportTask?
            task = PDFExportTask(
                html: html,
                baseURL: baseURL,
                outputURL: outputURL
            ) { [weak self] result in
                self?.activePDFTasks.removeAll { $0 === task }
                completion(result)
            }

            if let task {
                self.activePDFTasks.append(task)
                task.start()
            }
        }
        #endif
    }

    func exportDOCX(
        html: String,
        baseURL: URL?,
        outputURL: URL,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        #if os(macOS)
        exportRichTextDocument(html: html, baseURL: baseURL, completion: completion) { attributedString in
            try self.writeDOCX(from: attributedString, outputURL: outputURL)
        }
        #else
        completion(.failure(DocumentExportError.unsupportedFeature("iPhone/iPad 版当前不支持导出 DOCX。")))
        #endif
    }
}

#if os(macOS)
private extension DocumentExporter {
    func exportRichTextDocument(
        html: String,
        baseURL: URL?,
        completion: @escaping (Result<Void, Error>) -> Void,
        writer: @escaping (NSAttributedString) throws -> Void
    ) {
        DispatchQueue.main.async {
            do {
                let attributedString = try self.makeAttributedString(from: html, baseURL: baseURL)
                try writer(attributedString)
                completion(.success(()))
            } catch {
                completion(.failure(error))
            }
        }
    }

    func makeAttributedString(from html: String, baseURL: URL?) throws -> NSAttributedString {
        guard let data = html.data(using: .utf8) else {
            throw DocumentExportError.richTextImportFailed("HTML 编码失败。")
        }

        var options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
            .documentType: NSAttributedString.DocumentType.html,
            .characterEncoding: String.Encoding.utf8.rawValue,
            .timeout: 15
        ]

        if let baseURL {
            options[.baseURL] = baseURL
        }

        do {
            return try NSAttributedString(data: data, options: options, documentAttributes: nil)
        } catch {
            throw DocumentExportError.richTextImportFailed(error.localizedDescription)
        }
    }

    func writeDOCX(from attributedString: NSAttributedString, outputURL: URL) throws {
        let data = try attributedString.data(
            from: NSRange(location: 0, length: attributedString.length),
            documentAttributes: [
                .documentType: NSAttributedString.DocumentType.officeOpenXML
            ]
        )

        try data.write(to: outputURL, options: .atomic)

        guard FileManager.default.fileExists(atPath: outputURL.path) else {
            throw DocumentExportError.invalidOutput
        }
    }

    func writePDF(from attributedString: NSAttributedString, outputURL: URL) throws {
        let layout = PrintLayout.a4
        let textView = makePrintableTextView(
            attributedString: attributedString,
            contentWidth: layout.contentWidth
        )

        let operation = NSPrintOperation.pdfOperation(
            with: textView,
            inside: textView.bounds,
            toPath: outputURL.path,
            printInfo: layout.printInfo
        )

        operation.showsPrintPanel = false
        operation.showsProgressPanel = false

        guard operation.run() else {
            throw DocumentExportError.pdfWriteFailed("系统打印链路未能完成导出。")
        }

        guard FileManager.default.fileExists(atPath: outputURL.path) else {
            throw DocumentExportError.invalidOutput
        }
    }

    func makePrintableTextView(
        attributedString: NSAttributedString,
        contentWidth: CGFloat
    ) -> NSTextView {
        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: contentWidth, height: 100))
        textView.isEditable = false
        textView.isSelectable = true
        textView.drawsBackground = false
        textView.importsGraphics = true
        textView.allowsUndo = false
        textView.textContainerInset = .zero
        textView.minSize = NSSize(width: contentWidth, height: 0)
        textView.maxSize = NSSize(width: contentWidth, height: .greatestFiniteMagnitude)
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = true
        textView.textContainer?.containerSize = NSSize(width: contentWidth, height: .greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.heightTracksTextView = false
        textView.textContainer?.lineFragmentPadding = 0
        textView.textStorage?.setAttributedString(attributedString)
        textView.layoutManager?.ensureLayout(for: textView.textContainer!)

        let contentHeight = ceil(textView.layoutManager?.usedRect(for: textView.textContainer!).height ?? 0)
        textView.frame = NSRect(
            x: 0,
            y: 0,
            width: contentWidth,
            height: max(contentHeight, PrintLayout.a4.contentHeight)
        )

        return textView
    }
}

private struct PrintLayout {
    let printInfo: NSPrintInfo
    let contentWidth: CGFloat
    let contentHeight: CGFloat

    static var a4: PrintLayout {
        let paperSize = NSSize(width: 595.2, height: 841.8)
        let margins = NSEdgeInsets(top: 62.4, left: 51.0, bottom: 62.4, right: 51.0)

        let printInfo = NSPrintInfo()
        printInfo.paperSize = paperSize
        printInfo.topMargin = margins.top
        printInfo.leftMargin = margins.left
        printInfo.bottomMargin = margins.bottom
        printInfo.rightMargin = margins.right
        printInfo.horizontalPagination = .fit
        printInfo.verticalPagination = .automatic
        printInfo.isHorizontallyCentered = false
        printInfo.isVerticallyCentered = false

        return PrintLayout(
            printInfo: printInfo,
            contentWidth: paperSize.width - margins.left - margins.right,
            contentHeight: paperSize.height - margins.top - margins.bottom
        )
    }
}
#endif

#if !os(macOS)
private final class PDFExportTask: NSObject, WKNavigationDelegate {
    private let html: String
    private let baseURL: URL?
    private let outputURL: URL
    private let completion: (Result<Void, Error>) -> Void
    private let webView: WKWebView

    init(
        html: String,
        baseURL: URL?,
        outputURL: URL,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        self.html = html
        self.baseURL = baseURL
        self.outputURL = outputURL
        self.completion = completion
        self.webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 1200, height: 1600))
        super.init()
        self.webView.navigationDelegate = self
    }

    func start() {
        let resolvedBaseURL = baseURL ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        webView.load(
            html.data(using: .utf8) ?? Data(),
            mimeType: "text/html",
            characterEncodingName: "utf-8",
            baseURL: resolvedBaseURL
        )
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let configuration = WKPDFConfiguration()
        webView.createPDF(configuration: configuration) { result in
            switch result {
            case let .success(data):
                do {
                    try data.write(to: self.outputURL, options: .atomic)
                    self.completion(.success(()))
                } catch {
                    self.completion(.failure(error))
                }
            case let .failure(error):
                self.completion(.failure(error))
            @unknown default:
                self.completion(.failure(DocumentExportError.createPDFFailed))
            }
        }
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        completion(.failure(DocumentExportError.webViewFailed(error.localizedDescription)))
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        completion(.failure(DocumentExportError.webViewFailed(error.localizedDescription)))
    }
}
#endif
