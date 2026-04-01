import SwiftUI

#if canImport(AppKit)
import AppKit
typealias PlatformColor = NSColor
#elseif canImport(UIKit)
import UIKit
typealias PlatformColor = UIColor
#endif

let openMarkdownFileNotification = Notification.Name("OpenMarkdownFile")
let openMarkdownFileURLUserInfoKey = "url"
let openMarkdownFileWindowNumberUserInfoKey = "windowNumber"

#if os(macOS)
let reviewMDWindowIdentifier = NSUserInterfaceItemIdentifier("ReviewMDWindow")
#endif

extension Color {
    init(platformColor: PlatformColor) {
        #if os(macOS)
        self.init(nsColor: platformColor)
        #else
        self.init(uiColor: platformColor)
        #endif
    }

    static func readerWindowBackground(theme: ReaderTheme) -> Color {
        theme.windowBackgroundColor
    }

    static func readerSidebarBackground(theme: ReaderTheme) -> Color {
        theme.sidebarBackgroundColor
    }

    static func readerCardBackground(theme: ReaderTheme) -> Color {
        theme.cardBackgroundColor
    }

    static func readerSourceBackground(theme: ReaderTheme) -> Color {
        theme.sourceBackgroundColor
    }
}

extension PlatformColor {
    convenience init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)

        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double

        switch sanitized.count {
        case 6:
            red = Double((value >> 16) & 0xFF) / 255
            green = Double((value >> 8) & 0xFF) / 255
            blue = Double(value & 0xFF) / 255
            alpha = 1
        case 8:
            red = Double((value >> 24) & 0xFF) / 255
            green = Double((value >> 16) & 0xFF) / 255
            blue = Double((value >> 8) & 0xFF) / 255
            alpha = Double(value & 0xFF) / 255
        default:
            red = 0
            green = 0
            blue = 0
            alpha = 1
        }

        #if os(macOS)
        self.init(srgbRed: red, green: green, blue: blue, alpha: alpha)
        #else
        self.init(red: red, green: green, blue: blue, alpha: alpha)
        #endif
    }

    static func dynamicColor(lightHex: String, darkHex: String) -> PlatformColor {
        #if os(macOS)
        PlatformColor(name: nil) { appearance in
            let bestMatch = appearance.bestMatch(from: [.darkAqua, .aqua])
            return PlatformColor(hex: bestMatch == .darkAqua ? darkHex : lightHex)
        }
        #else
        PlatformColor { traitCollection in
            PlatformColor(hex: traitCollection.userInterfaceStyle == .dark ? darkHex : lightHex)
        }
        #endif
    }
}

func openExternalURL(_ url: URL) {
    #if os(macOS)
    NSWorkspace.shared.open(url)
    #else
    DispatchQueue.main.async {
        UIApplication.shared.open(url)
    }
    #endif
}

extension URL {
    func removingFragment() -> URL {
        guard var components = URLComponents(url: self, resolvingAgainstBaseURL: false) else {
            return self
        }

        components.fragment = nil
        return components.url ?? self
    }
}
