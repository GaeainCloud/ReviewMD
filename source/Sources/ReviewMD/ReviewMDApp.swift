import SwiftUI

#if os(macOS)
import AppKit
#endif

@main
struct ReviewMDApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #endif
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                #if os(macOS)
                .frame(minWidth: 1080, minHeight: 720)
                #endif
        }
        #if os(macOS)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("打开文件...") {
                    appDelegate.openFile()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
        }
        .windowStyle(.automatic)
        .windowToolbarStyle(.unified)
        #endif
    }
}

#if os(macOS)
class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowControllers: [NSWindowController] = []
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        if let window = NSApplication.shared.windows.first {
            window.identifier = reviewMDWindowIdentifier
            window.title = "ReviewMD"
        }
    }
    
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            let standardizedURL = url.standardizedFileURL.removingFragment()
            openDocumentFromFinder(standardizedURL)
        }
    }
    
    func openFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.text, .plainText]
        panel.allowsOtherFileTypes = true
        panel.title = "选择 Markdown 文件"
        
        if panel.runModal() == .OK {
            if let url = panel.url {
                let standardizedURL = url.standardizedFileURL.removingFragment()

                if let targetWindow = activeDocumentWindow() ?? reusableWindowForIncomingDocument() {
                    openDocument(standardizedURL, in: targetWindow)
                } else {
                    openDocumentInNewWindow(standardizedURL)
                }
            }
        }
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func openDocument(_ url: URL, in window: NSWindow) {
        window.identifier = reviewMDWindowIdentifier
        window.representedURL = url
        window.title = "ReviewMD - \(url.lastPathComponent)"
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        NotificationCenter.default.post(
            name: openMarkdownFileNotification,
            object: nil,
            userInfo: [
                openMarkdownFileURLUserInfoKey: url,
                openMarkdownFileWindowNumberUserInfoKey: window.windowNumber
            ]
        )
    }

    private func openDocumentInNewWindow(_ url: URL) {
        let rootView = ContentView(initialFileURL: url)
            .frame(minWidth: 1080, minHeight: 720)

        let controller = MarkdownWindowController(rootView: rootView) { [weak self] closedController in
            self?.windowControllers.removeAll { $0 === closedController }
        }

        windowControllers.append(controller)
        controller.showWindow(nil)
        controller.window?.identifier = reviewMDWindowIdentifier
        controller.window?.representedURL = url
        controller.window?.title = "ReviewMD - \(url.lastPathComponent)"
        controller.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        if let window = controller.window {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self, weak window] in
                guard let self, let window, window.isVisible else { return }
                self.openDocument(url, in: window)
                self.scheduleRedundantEmptyWindowCleanup()
            }
        }
    }

    private func openDocumentFromFinder(_ url: URL) {
        if let reusableWindow = reusableWindowForIncomingDocument() {
            openDocument(url, in: reusableWindow)
            scheduleRedundantEmptyWindowCleanup()
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            guard let self else { return }

            if let reusableWindow = self.reusableWindowForIncomingDocument() {
                self.openDocument(url, in: reusableWindow)
            } else {
                self.openDocumentInNewWindow(url)
            }

            self.scheduleRedundantEmptyWindowCleanup()
        }
    }

    private func activeDocumentWindow() -> NSWindow? {
        let candidates = [NSApp.keyWindow, NSApp.mainWindow].compactMap { $0 }
        return candidates.first(where: isReviewMDWindow(_:))
    }

    private func reusableWindowForIncomingDocument() -> NSWindow? {
        let candidates = NSApp.windows.filter(isReviewMDWindow(_:))

        if let activeEmptyWindow = candidates.first(where: { $0 == NSApp.keyWindow && $0.representedURL == nil }) {
            return activeEmptyWindow
        }

        return candidates.first(where: { $0.representedURL == nil })
    }

    private func isReviewMDWindow(_ window: NSWindow) -> Bool {
        window.identifier == reviewMDWindowIdentifier && window.isVisible
    }

    private func scheduleRedundantEmptyWindowCleanup() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.closeRedundantEmptyWindows()
        }
    }

    private func closeRedundantEmptyWindows() {
        let reviewWindows = NSApp.windows.filter(isReviewMDWindow(_:))
        let documentWindows = reviewWindows.filter { $0.representedURL != nil }

        guard !documentWindows.isEmpty else { return }

        let emptyWindows = reviewWindows.filter { $0.representedURL == nil }
        emptyWindows.forEach { window in
            window.close()
        }
    }
}

private final class MarkdownWindowController: NSWindowController, NSWindowDelegate {
    private let onClose: (NSWindowController) -> Void

    init<Content: View>(rootView: Content, onClose: @escaping (NSWindowController) -> Void) {
        self.onClose = onClose

        let hostingController = NSHostingController(rootView: rootView)
        let window = NSWindow(contentViewController: hostingController)
        window.identifier = reviewMDWindowIdentifier
        window.title = "ReviewMD"
        window.minSize = NSSize(width: 1080, height: 720)
        window.setContentSize(NSSize(width: 1280, height: 820))
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func windowWillClose(_ notification: Notification) {
        onClose(self)
    }
}
#endif
