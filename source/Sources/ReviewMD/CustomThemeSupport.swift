import Foundation
import SwiftUI

#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

struct ReaderSolidColor: Codable, Equatable {
    var red: Double
    var green: Double
    var blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = Self.clamp(red)
        self.green = Self.clamp(green)
        self.blue = Self.clamp(blue)
    }

    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)

        switch sanitized.count {
        case 6:
            self.init(
                red: Double((value >> 16) & 0xFF) / 255,
                green: Double((value >> 8) & 0xFF) / 255,
                blue: Double(value & 0xFF) / 255
            )
        case 8:
            self.init(
                red: Double((value >> 24) & 0xFF) / 255,
                green: Double((value >> 16) & 0xFF) / 255,
                blue: Double((value >> 8) & 0xFF) / 255
            )
        default:
            self.init(red: 0, green: 0, blue: 0)
        }
    }

    static let white = ReaderSolidColor(red: 1, green: 1, blue: 1)
    static let black = ReaderSolidColor(red: 0, green: 0, blue: 0)

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    var platformColor: PlatformColor {
        #if os(macOS)
        PlatformColor(
            srgbRed: red,
            green: green,
            blue: blue,
            alpha: 1
        )
        #else
        PlatformColor(
            red: red,
            green: green,
            blue: blue,
            alpha: 1
        )
        #endif
    }

    var hexString: String {
        String(
            format: "#%02X%02X%02X",
            Int(round(red * 255)),
            Int(round(green * 255)),
            Int(round(blue * 255))
        )
    }

    var brightness: Double {
        (red * 0.299) + (green * 0.587) + (blue * 0.114)
    }

    var rgbDescription: String {
        "R \(Int(round(red * 255)))  G \(Int(round(green * 255)))  B \(Int(round(blue * 255)))"
    }

    func cssString(alpha: Double = 1) -> String {
        String(
            format: "rgba(%d, %d, %d, %.3f)",
            Int(round(red * 255)),
            Int(round(green * 255)),
            Int(round(blue * 255)),
            Self.clamp(alpha)
        )
    }

    func mixed(with other: ReaderSolidColor, amount: Double) -> ReaderSolidColor {
        let ratio = Self.clamp(amount)
        return ReaderSolidColor(
            red: red + ((other.red - red) * ratio),
            green: green + ((other.green - green) * ratio),
            blue: blue + ((other.blue - blue) * ratio)
        )
    }

    func lightened(by amount: Double) -> ReaderSolidColor {
        mixed(with: .white, amount: amount)
    }

    func darkened(by amount: Double) -> ReaderSolidColor {
        mixed(with: .black, amount: amount)
    }

    var contrastText: ReaderSolidColor {
        brightness > 0.62 ? ReaderSolidColor(hex: "#1F2937") : ReaderSolidColor(hex: "#F8FAFC")
    }

    init(platformColor: PlatformColor) {
        #if os(macOS)
        let color = platformColor.usingColorSpace(.deviceRGB) ?? platformColor
        self.init(
            red: color.redComponent,
            green: color.greenComponent,
            blue: color.blueComponent
        )
        #else
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        platformColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        self.init(red: red, green: green, blue: blue)
        #endif
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}

struct ReaderCustomTheme: Codable, Equatable {
    var pageBackground: ReaderSolidColor
    var pageInk: ReaderSolidColor
    var pageMuted: ReaderSolidColor
    var panelBackground: ReaderSolidColor
    var panelBorder: ReaderSolidColor
    var accent: ReaderSolidColor
    var codeBackground: ReaderSolidColor
    var codeInk: ReaderSolidColor
    var blockquote: ReaderSolidColor
    var success: ReaderSolidColor
    var warning: ReaderSolidColor
    var danger: ReaderSolidColor
    var highlight: ReaderSolidColor

    static let defaultValue = ReaderCustomTheme(
        pageBackground: ReaderSolidColor(hex: "#EDF1F6"),
        pageInk: ReaderSolidColor(hex: "#1E2430"),
        pageMuted: ReaderSolidColor(hex: "#5B6474"),
        panelBackground: ReaderSolidColor(hex: "#FFFFFF"),
        panelBorder: ReaderSolidColor(hex: "#C6D3E6"),
        accent: ReaderSolidColor(hex: "#2D6CDF"),
        codeBackground: ReaderSolidColor(hex: "#F6F8FC"),
        codeInk: ReaderSolidColor(hex: "#213047"),
        blockquote: ReaderSolidColor(hex: "#7A93BE"),
        success: ReaderSolidColor(hex: "#2F8A63"),
        warning: ReaderSolidColor(hex: "#C98C20"),
        danger: ReaderSolidColor(hex: "#C95F5F"),
        highlight: ReaderSolidColor(hex: "#FFE08A")
    )

    static func load() -> ReaderCustomTheme {
        guard let data = UserDefaults.standard.data(forKey: ReaderPreferenceKey.customTheme),
              let theme = try? JSONDecoder().decode(ReaderCustomTheme.self, from: data) else {
            return .defaultValue
        }

        return theme
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: ReaderPreferenceKey.customTheme)
    }

    var lightPalette: ReaderThemePalette {
        buildPalette()
    }

    var darkPalette: ReaderThemePalette {
        buildPalette()
    }

    private func buildPalette() -> ReaderThemePalette {
        let isBrightBackground = pageBackground.brightness > 0.62
        let surfaceBase = panelBackground
        let derivedMuted = pageInk.mixed(with: pageBackground, amount: isBrightBackground ? 0.42 : 0.34)
        let derivedPanelBorder = panelBackground
            .mixed(with: accent, amount: 0.18)
            .mixed(with: pageInk, amount: 0.08)
        let shellBackground = pageBackground.lightened(by: isBrightBackground ? 0.18 : 0.04)
        let sidebarBackground = pageBackground.mixed(with: surfaceBase, amount: 0.42)
        let sourceBackground = surfaceBase.lightened(by: isBrightBackground ? 0.03 : 0)
        let gutterBackground = pageBackground.mixed(with: surfaceBase, amount: 0.28)
        let imageShadowBase = pageInk.brightness > 0.5 ? pageInk.darkened(by: 0.55) : pageInk
        let codeBadgeTone = codeBackground.brightness > 0.6 ? pageInk : codeInk
        let orderedListMarker = accent.mixed(with: pageInk, amount: 0.28)
        let defaultCallout = makeCalloutTone(from: blockquote)
        let infoCallout = makeCalloutTone(from: accent)
        let successCallout = makeCalloutTone(from: success)
        let warningCallout = makeCalloutTone(from: warning)
        let dangerCallout = makeCalloutTone(from: danger)

        return ReaderThemePalette(
            pageBackground: pageBackground.hexString,
            pageGlow: accent.cssString(alpha: 0.16),
            pageTopWash: (isBrightBackground ? ReaderSolidColor.white : pageInk).cssString(alpha: isBrightBackground ? 0.52 : 0.12),
            pageInk: pageInk.hexString,
            pageMuted: derivedMuted.hexString,
            panelBackground: surfaceBase.cssString(alpha: 0.88),
            panelBorder: derivedPanelBorder.cssString(alpha: 0.72),
            panelShadow: "0 24px 60px \(pageInk.cssString(alpha: 0.14))",
            accent: accent.hexString,
            accentSoft: accent.cssString(alpha: 0.14),
            inlineCodeInk: pageInk.mixed(with: accent, amount: 0.35).hexString,
            codeBackground: codeBackground.hexString,
            codeInk: codeInk.hexString,
            codeStroke: panelBorder.cssString(alpha: 0.42),
            codeBadgeInk: codeBadgeTone.cssString(alpha: 0.78),
            codeBadgeBackground: codeBadgeTone.cssString(alpha: 0.08),
            blockquoteBorder: blockquote.hexString,
            blockquoteBackground: blockquote.cssString(alpha: 0.12),
            tableStripe: pageInk.cssString(alpha: 0.035),
            tableHeaderBackground: accent.cssString(alpha: 0.10),
            markBackground: highlight.cssString(alpha: 0.82),
            horizontalRule: pageMuted.cssString(alpha: 0.26),
            listMarker: accent.hexString,
            orderedListMarker: orderedListMarker.hexString,
            imageShadow: imageShadowBase.cssString(alpha: 0.18),
            shellBackground: shellBackground.hexString,
            sidebarBackground: sidebarBackground.hexString,
            cardBackground: surfaceBase.hexString,
            sourceBackground: sourceBackground.hexString,
            sourceText: pageInk.hexString,
            gutterBackground: gutterBackground.hexString,
            gutterText: derivedMuted.hexString,
            gutterBorder: derivedPanelBorder.hexString,
            calloutDefault: defaultCallout,
            calloutInfo: infoCallout,
            calloutSuccess: successCallout,
            calloutWarning: warningCallout,
            calloutDanger: dangerCallout
        )
    }

    private func makeCalloutTone(from base: ReaderSolidColor) -> ReaderCalloutTone {
        ReaderCalloutTone(
            background: base.cssString(alpha: 0.14),
            border: base.cssString(alpha: 0.24),
            title: base.darkened(by: base.brightness > 0.62 ? 0.28 : 0).hexString
        )
    }
}
