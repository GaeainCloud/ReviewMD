import SwiftUI
import UniformTypeIdentifiers

#if os(macOS)
import AppKit
#endif

struct ContentView: View {
    @StateObject private var viewModel: MarkdownReaderViewModel
    @State private var isDropTargeted = false
    #if os(macOS)
    @State private var windowNumber: Int?
    #endif

    init(initialFileURL: URL? = nil) {
        _viewModel = StateObject(wrappedValue: MarkdownReaderViewModel(initialFileURL: initialFileURL))
    }

    var body: some View {
        rootView
            .tint(viewModel.selectedTheme.accentColor)
            .fileImporter(
                isPresented: $viewModel.isShowingFileImporter,
                allowedContentTypes: viewModel.supportedMarkdownTypes,
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case let .success(urls):
                    if let url = urls.first {
                        viewModel.loadFile(from: url)
                    }
                case let .failure(error):
                    viewModel.errorMessage = "打开文件失败：\(error.localizedDescription)"
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                if isDropTargeted {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(viewModel.selectedTheme.accentColor, style: StrokeStyle(lineWidth: 3, dash: [10, 8]))
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(viewModel.selectedTheme.accentColor.opacity(0.08))
                                .padding(16)
                        )
                        .allowsHitTesting(false)
                }
            }
            #if os(macOS)
            .background(
                WindowAccessor { window in
                    let newWindowNumber = window?.windowNumber
                    if windowNumber != newWindowNumber {
                        windowNumber = newWindowNumber
                    }
                    viewModel.attachWindow(window)
                }
            )
            .onReceive(NotificationCenter.default.publisher(for: openMarkdownFileNotification)) { notification in
                guard let url = notification.userInfo?[openMarkdownFileURLUserInfoKey] as? URL else {
                    return
                }

                if let targetWindowNumber = notification.userInfo?[openMarkdownFileWindowNumberUserInfoKey] as? Int {
                    guard targetWindowNumber == windowNumber else { return }
                } else {
                    let activeWindowNumber = NSApp.keyWindow?.windowNumber ?? NSApp.mainWindow?.windowNumber
                    guard activeWindowNumber == windowNumber else { return }
                }

                viewModel.loadFile(from: url)
            }
            #else
            .onOpenURL { url in
                viewModel.loadFile(from: url)
            }
            #endif
            .dropDestination(for: URL.self) { items, _ in
                viewModel.openFirstSupportedFile(from: items)
            } isTargeted: { isTargeted in
                self.isDropTargeted = isTargeted
            }
            .task {
                viewModel.loadInitialFileIfNeeded()
            }
            #if os(iOS)
            .sheet(item: $viewModel.sharedDocument) { sharedDocument in
                ShareSheet(activityItems: [sharedDocument.url])
            }
            #endif
    }

    @ViewBuilder
    private var rootView: some View {
        #if os(iOS)
        NavigationStack {
            content
                .navigationBarTitleDisplayMode(.inline)
        }
        #else
        content
        #endif
    }

    private var content: some View {
        ZStack {
            if viewModel.currentFileURL == nil {
                EmptyStateView(
                    openAction: viewModel.openFilePicker,
                    accentColor: viewModel.selectedTheme.accentColor
                )
            } else {
                MarkdownReaderView(viewModel: viewModel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        #if os(iOS)
        .task {
            viewModel.applyScreenshotConfigurationIfNeeded()
        }
        #endif
    }
}

#if os(macOS)
private struct WindowAccessor: NSViewRepresentable {
    let onResolve: (NSWindow?) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            onResolve(view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            onResolve(nsView.window)
        }
    }
}
#endif

struct EmptyStateView: View {
    let openAction: () -> Void
    let accentColor: Color

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 64, weight: .semibold))
                .foregroundStyle(accentColor)

            VStack(spacing: 10) {
                Text("ReviewMD")
                    .font(.largeTitle.weight(.bold))

                Text("把 Markdown 文件拖进来，或者用打开按钮选择。")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                Text("现在支持更完整的 GFM 预览、WikiLink、Frontmatter、Callout 和源码/分屏查看。")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 520)
            }

            Button("打开文件") {
                openAction()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
