import Foundation
import SwiftUI

enum ReaderPreferenceKey {
    static let showsLineNumbers = "reviewmd.showsLineNumbers"
    static let selectedTheme = "reviewmd.selectedTheme"
    static let customTheme = "reviewmd.customTheme"
}

struct ReaderCalloutTone {
    let background: String
    let border: String
    let title: String
}

struct ReaderThemePalette {
    let pageBackground: String
    let pageGlow: String
    let pageTopWash: String
    let pageInk: String
    let pageMuted: String
    let panelBackground: String
    let panelBorder: String
    let panelShadow: String
    let accent: String
    let accentSoft: String
    let inlineCodeInk: String
    let codeBackground: String
    let codeInk: String
    let codeStroke: String
    let codeBadgeInk: String
    let codeBadgeBackground: String
    let blockquoteBorder: String
    let blockquoteBackground: String
    let tableStripe: String
    let tableHeaderBackground: String
    let markBackground: String
    let horizontalRule: String
    let listMarker: String
    let orderedListMarker: String
    let imageShadow: String
    let shellBackground: String
    let sidebarBackground: String
    let cardBackground: String
    let sourceBackground: String
    let sourceText: String
    let gutterBackground: String
    let gutterText: String
    let gutterBorder: String
    let calloutDefault: ReaderCalloutTone
    let calloutInfo: ReaderCalloutTone
    let calloutSuccess: ReaderCalloutTone
    let calloutWarning: ReaderCalloutTone
    let calloutDanger: ReaderCalloutTone
}

enum ReaderTheme: String, CaseIterable, Identifiable {
    case classic
    case forest
    case amber
    case graphite
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic:
            return "经典蓝"
        case .forest:
            return "松林绿"
        case .amber:
            return "琥珀暖"
        case .graphite:
            return "石墨灰"
        case .custom:
            return "自定义"
        }
    }

    var lightPalette: ReaderThemePalette {
        switch self {
        case .classic:
            return ReaderThemePalette(
                pageBackground: "#edf1f6",
                pageGlow: "rgba(120, 156, 214, 0.16)",
                pageTopWash: "rgba(255, 255, 255, 0.6)",
                pageInk: "#1e2430",
                pageMuted: "#5b6474",
                panelBackground: "rgba(255, 255, 255, 0.82)",
                panelBorder: "rgba(123, 138, 164, 0.18)",
                panelShadow: "0 24px 60px rgba(45, 59, 82, 0.12)",
                accent: "#2d6cdf",
                accentSoft: "rgba(45, 108, 223, 0.12)",
                inlineCodeInk: "#214d90",
                codeBackground: "#f6f8fc",
                codeInk: "#213047",
                codeStroke: "rgba(78, 104, 150, 0.18)",
                codeBadgeInk: "#536277",
                codeBadgeBackground: "rgba(45, 108, 223, 0.10)",
                blockquoteBorder: "#9bb7ea",
                blockquoteBackground: "rgba(76, 110, 177, 0.06)",
                tableStripe: "rgba(53, 71, 105, 0.03)",
                tableHeaderBackground: "rgba(82, 105, 145, 0.08)",
                markBackground: "#ffec99",
                horizontalRule: "rgba(115, 132, 160, 0.24)",
                listMarker: "#2d6cdf",
                orderedListMarker: "#4e7edc",
                imageShadow: "rgba(20, 28, 41, 0.12)",
                shellBackground: "#f4f7fb",
                sidebarBackground: "#e9eef5",
                cardBackground: "#ffffff",
                sourceBackground: "#ffffff",
                sourceText: "#1c2430",
                gutterBackground: "#eef3f9",
                gutterText: "#748199",
                gutterBorder: "#d9e1ec",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(82, 105, 145, 0.08)",
                    border: "rgba(82, 105, 145, 0.18)",
                    title: "#40567d"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(65, 120, 214, 0.12)",
                    border: "rgba(65, 120, 214, 0.18)",
                    title: "#2759a8"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(58, 164, 109, 0.12)",
                    border: "rgba(58, 164, 109, 0.18)",
                    title: "#20784d"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(243, 183, 64, 0.14)",
                    border: "rgba(243, 183, 64, 0.22)",
                    title: "#a76b12"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(217, 88, 88, 0.12)",
                    border: "rgba(217, 88, 88, 0.2)",
                    title: "#a74242"
                )
            )
        case .forest:
            return ReaderThemePalette(
                pageBackground: "#edf4ef",
                pageGlow: "rgba(96, 164, 126, 0.16)",
                pageTopWash: "rgba(255, 255, 255, 0.58)",
                pageInk: "#1d2a24",
                pageMuted: "#5a6c62",
                panelBackground: "rgba(255, 255, 255, 0.84)",
                panelBorder: "rgba(111, 144, 124, 0.20)",
                panelShadow: "0 24px 60px rgba(31, 61, 47, 0.12)",
                accent: "#2f7d5c",
                accentSoft: "rgba(47, 125, 92, 0.12)",
                inlineCodeInk: "#246446",
                codeBackground: "#f2f8f3",
                codeInk: "#203229",
                codeStroke: "rgba(66, 124, 92, 0.18)",
                codeBadgeInk: "#55695e",
                codeBadgeBackground: "rgba(47, 125, 92, 0.10)",
                blockquoteBorder: "#7fb596",
                blockquoteBackground: "rgba(66, 124, 92, 0.07)",
                tableStripe: "rgba(40, 85, 59, 0.04)",
                tableHeaderBackground: "rgba(58, 101, 75, 0.1)",
                markBackground: "#dff2a6",
                horizontalRule: "rgba(98, 126, 110, 0.24)",
                listMarker: "#2f7d5c",
                orderedListMarker: "#4c9c78",
                imageShadow: "rgba(17, 35, 25, 0.14)",
                shellBackground: "#f2f7f3",
                sidebarBackground: "#e6efe7",
                cardBackground: "#ffffff",
                sourceBackground: "#fbfdfb",
                sourceText: "#1d2a24",
                gutterBackground: "#ecf4ee",
                gutterText: "#6a7d71",
                gutterBorder: "#d5e3d8",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(74, 109, 89, 0.1)",
                    border: "rgba(74, 109, 89, 0.18)",
                    title: "#365d48"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(53, 127, 133, 0.12)",
                    border: "rgba(53, 127, 133, 0.2)",
                    title: "#1f6a73"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(47, 125, 92, 0.14)",
                    border: "rgba(47, 125, 92, 0.22)",
                    title: "#1f6648"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(210, 156, 54, 0.14)",
                    border: "rgba(210, 156, 54, 0.22)",
                    title: "#8c5e10"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(181, 82, 82, 0.12)",
                    border: "rgba(181, 82, 82, 0.2)",
                    title: "#8f3939"
                )
            )
        case .amber:
            return ReaderThemePalette(
                pageBackground: "#f7efe6",
                pageGlow: "rgba(214, 146, 78, 0.16)",
                pageTopWash: "rgba(255, 248, 240, 0.56)",
                pageInk: "#32241c",
                pageMuted: "#766156",
                panelBackground: "rgba(255, 252, 248, 0.88)",
                panelBorder: "rgba(177, 132, 97, 0.20)",
                panelShadow: "0 24px 60px rgba(88, 52, 28, 0.12)",
                accent: "#c56a2d",
                accentSoft: "rgba(197, 106, 45, 0.13)",
                inlineCodeInk: "#8b451d",
                codeBackground: "#fff6ee",
                codeInk: "#3b281d",
                codeStroke: "rgba(180, 110, 58, 0.18)",
                codeBadgeInk: "#7b6658",
                codeBadgeBackground: "rgba(197, 106, 45, 0.10)",
                blockquoteBorder: "#d39a68",
                blockquoteBackground: "rgba(180, 110, 58, 0.07)",
                tableStripe: "rgba(116, 74, 42, 0.04)",
                tableHeaderBackground: "rgba(181, 122, 82, 0.1)",
                markBackground: "#ffd59a",
                horizontalRule: "rgba(150, 110, 81, 0.24)",
                listMarker: "#c56a2d",
                orderedListMarker: "#d58a43",
                imageShadow: "rgba(65, 39, 20, 0.14)",
                shellBackground: "#fbf4ec",
                sidebarBackground: "#f2e8dc",
                cardBackground: "#fffaf5",
                sourceBackground: "#fffdf9",
                sourceText: "#32241c",
                gutterBackground: "#f7ede2",
                gutterText: "#8b735f",
                gutterBorder: "#eadac7",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(150, 110, 81, 0.1)",
                    border: "rgba(150, 110, 81, 0.18)",
                    title: "#805236"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(86, 126, 176, 0.12)",
                    border: "rgba(86, 126, 176, 0.18)",
                    title: "#406c9f"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(98, 143, 85, 0.14)",
                    border: "rgba(98, 143, 85, 0.2)",
                    title: "#4e7a3f"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(215, 152, 51, 0.16)",
                    border: "rgba(215, 152, 51, 0.22)",
                    title: "#9a6311"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(187, 82, 70, 0.14)",
                    border: "rgba(187, 82, 70, 0.22)",
                    title: "#93372d"
                )
            )
        case .graphite:
            return ReaderThemePalette(
                pageBackground: "#eceff3",
                pageGlow: "rgba(113, 131, 155, 0.16)",
                pageTopWash: "rgba(255, 255, 255, 0.55)",
                pageInk: "#1f252d",
                pageMuted: "#616c78",
                panelBackground: "rgba(255, 255, 255, 0.78)",
                panelBorder: "rgba(115, 128, 145, 0.20)",
                panelShadow: "0 24px 60px rgba(41, 48, 58, 0.12)",
                accent: "#5a6d85",
                accentSoft: "rgba(90, 109, 133, 0.12)",
                inlineCodeInk: "#44566d",
                codeBackground: "#f4f7fb",
                codeInk: "#26303b",
                codeStroke: "rgba(101, 116, 138, 0.18)",
                codeBadgeInk: "#596575",
                codeBadgeBackground: "rgba(90, 109, 133, 0.10)",
                blockquoteBorder: "#98a8bb",
                blockquoteBackground: "rgba(111, 127, 149, 0.08)",
                tableStripe: "rgba(64, 77, 95, 0.04)",
                tableHeaderBackground: "rgba(101, 116, 138, 0.1)",
                markBackground: "#dfe6a8",
                horizontalRule: "rgba(109, 122, 138, 0.24)",
                listMarker: "#5a6d85",
                orderedListMarker: "#7b8ea4",
                imageShadow: "rgba(26, 32, 40, 0.14)",
                shellBackground: "#f3f5f8",
                sidebarBackground: "#e7ebf0",
                cardBackground: "#ffffff",
                sourceBackground: "#fcfdff",
                sourceText: "#1f252d",
                gutterBackground: "#edf1f5",
                gutterText: "#738091",
                gutterBorder: "#d9dfe7",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(105, 119, 138, 0.1)",
                    border: "rgba(105, 119, 138, 0.18)",
                    title: "#4f5f73"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(96, 126, 172, 0.12)",
                    border: "rgba(96, 126, 172, 0.18)",
                    title: "#4c688f"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(82, 134, 113, 0.12)",
                    border: "rgba(82, 134, 113, 0.2)",
                    title: "#446d5a"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(200, 160, 77, 0.14)",
                    border: "rgba(200, 160, 77, 0.22)",
                    title: "#8f6b23"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(170, 87, 87, 0.14)",
                    border: "rgba(170, 87, 87, 0.2)",
                    title: "#8a4444"
                )
            )
        case .custom:
            return ReaderCustomTheme.load().lightPalette
        }
    }

    var darkPalette: ReaderThemePalette {
        switch self {
        case .classic:
            return ReaderThemePalette(
                pageBackground: "#11161e",
                pageGlow: "rgba(94, 131, 198, 0.18)",
                pageTopWash: "rgba(18, 24, 34, 0.14)",
                pageInk: "#e7edf8",
                pageMuted: "#9ca9bd",
                panelBackground: "rgba(18, 24, 34, 0.86)",
                panelBorder: "rgba(151, 174, 216, 0.16)",
                panelShadow: "0 24px 80px rgba(0, 0, 0, 0.36)",
                accent: "#8ab4ff",
                accentSoft: "rgba(138, 180, 255, 0.14)",
                inlineCodeInk: "#c9ddff",
                codeBackground: "#090e18",
                codeInk: "#f4f7ff",
                codeStroke: "rgba(255, 255, 255, 0.06)",
                codeBadgeInk: "rgba(255, 255, 255, 0.72)",
                codeBadgeBackground: "rgba(255, 255, 255, 0.08)",
                blockquoteBorder: "#5d7fb7",
                blockquoteBackground: "rgba(63, 92, 140, 0.18)",
                tableStripe: "rgba(255, 255, 255, 0.03)",
                tableHeaderBackground: "rgba(63, 92, 140, 0.18)",
                markBackground: "rgba(255, 217, 102, 0.35)",
                horizontalRule: "rgba(173, 192, 222, 0.22)",
                listMarker: "#8ab4ff",
                orderedListMarker: "#a9c9ff",
                imageShadow: "rgba(0, 0, 0, 0.32)",
                shellBackground: "#0f141c",
                sidebarBackground: "#151c26",
                cardBackground: "#1a2230",
                sourceBackground: "#121922",
                sourceText: "#edf3ff",
                gutterBackground: "#18212c",
                gutterText: "#7f90a8",
                gutterBorder: "#273345",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(72, 92, 126, 0.22)",
                    border: "rgba(132, 151, 192, 0.24)",
                    title: "#bdd0f6"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(70, 120, 214, 0.22)",
                    border: "rgba(110, 156, 238, 0.28)",
                    title: "#d1e1ff"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(42, 132, 92, 0.22)",
                    border: "rgba(91, 189, 145, 0.26)",
                    title: "#c9f0dc"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(179, 132, 35, 0.24)",
                    border: "rgba(231, 190, 93, 0.28)",
                    title: "#ffe6a8"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(160, 73, 73, 0.24)",
                    border: "rgba(224, 116, 116, 0.26)",
                    title: "#ffc4c4"
                )
            )
        case .forest:
            return ReaderThemePalette(
                pageBackground: "#101813",
                pageGlow: "rgba(70, 150, 113, 0.18)",
                pageTopWash: "rgba(17, 27, 21, 0.14)",
                pageInk: "#e5f1e8",
                pageMuted: "#9eb7a4",
                panelBackground: "rgba(18, 28, 22, 0.88)",
                panelBorder: "rgba(124, 170, 141, 0.16)",
                panelShadow: "0 24px 80px rgba(0, 0, 0, 0.40)",
                accent: "#7fd1a7",
                accentSoft: "rgba(127, 209, 167, 0.14)",
                inlineCodeInk: "#caf1dc",
                codeBackground: "#08110d",
                codeInk: "#effaf2",
                codeStroke: "rgba(255, 255, 255, 0.06)",
                codeBadgeInk: "rgba(255, 255, 255, 0.72)",
                codeBadgeBackground: "rgba(255, 255, 255, 0.08)",
                blockquoteBorder: "#4f8f6e",
                blockquoteBackground: "rgba(42, 87, 66, 0.2)",
                tableStripe: "rgba(255, 255, 255, 0.03)",
                tableHeaderBackground: "rgba(42, 87, 66, 0.2)",
                markBackground: "rgba(183, 225, 122, 0.30)",
                horizontalRule: "rgba(151, 192, 164, 0.22)",
                listMarker: "#7fd1a7",
                orderedListMarker: "#a6ebc6",
                imageShadow: "rgba(0, 0, 0, 0.34)",
                shellBackground: "#0d1510",
                sidebarBackground: "#141f19",
                cardBackground: "#18251e",
                sourceBackground: "#111a15",
                sourceText: "#ecf7ef",
                gutterBackground: "#16231c",
                gutterText: "#7f9786",
                gutterBorder: "#25382d",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(56, 91, 70, 0.22)",
                    border: "rgba(104, 146, 120, 0.24)",
                    title: "#c2dfcb"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(46, 119, 130, 0.22)",
                    border: "rgba(83, 174, 186, 0.28)",
                    title: "#c7f1f5"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(51, 132, 93, 0.24)",
                    border: "rgba(95, 198, 147, 0.28)",
                    title: "#cff3df"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(162, 123, 44, 0.24)",
                    border: "rgba(219, 186, 100, 0.28)",
                    title: "#ffe8b2"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(142, 72, 72, 0.24)",
                    border: "rgba(214, 115, 115, 0.28)",
                    title: "#ffcac6"
                )
            )
        case .amber:
            return ReaderThemePalette(
                pageBackground: "#18120f",
                pageGlow: "rgba(201, 126, 72, 0.18)",
                pageTopWash: "rgba(32, 22, 17, 0.14)",
                pageInk: "#f5e7dd",
                pageMuted: "#bba397",
                panelBackground: "rgba(31, 22, 18, 0.88)",
                panelBorder: "rgba(197, 145, 107, 0.16)",
                panelShadow: "0 24px 80px rgba(0, 0, 0, 0.40)",
                accent: "#ffb37a",
                accentSoft: "rgba(255, 179, 122, 0.14)",
                inlineCodeInk: "#ffd7b8",
                codeBackground: "#0f0907",
                codeInk: "#fff2e9",
                codeStroke: "rgba(255, 255, 255, 0.05)",
                codeBadgeInk: "rgba(255, 250, 245, 0.72)",
                codeBadgeBackground: "rgba(255, 255, 255, 0.08)",
                blockquoteBorder: "#a97149",
                blockquoteBackground: "rgba(118, 76, 48, 0.22)",
                tableStripe: "rgba(255, 255, 255, 0.03)",
                tableHeaderBackground: "rgba(118, 76, 48, 0.22)",
                markBackground: "rgba(255, 214, 120, 0.28)",
                horizontalRule: "rgba(214, 179, 146, 0.22)",
                listMarker: "#ffb37a",
                orderedListMarker: "#ffd0aa",
                imageShadow: "rgba(0, 0, 0, 0.34)",
                shellBackground: "#140f0d",
                sidebarBackground: "#1d1612",
                cardBackground: "#251c17",
                sourceBackground: "#17110e",
                sourceText: "#fff0e6",
                gutterBackground: "#211914",
                gutterText: "#b59b8b",
                gutterBorder: "#3a2d25",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(113, 78, 56, 0.22)",
                    border: "rgba(176, 127, 96, 0.24)",
                    title: "#ffd8bc"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(78, 118, 170, 0.22)",
                    border: "rgba(120, 163, 219, 0.28)",
                    title: "#d5e6ff"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(90, 132, 77, 0.22)",
                    border: "rgba(138, 191, 123, 0.28)",
                    title: "#e0f5c8"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(184, 130, 44, 0.25)",
                    border: "rgba(239, 193, 101, 0.3)",
                    title: "#ffe5a2"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(159, 79, 64, 0.24)",
                    border: "rgba(221, 122, 104, 0.3)",
                    title: "#ffd0c2"
                )
            )
        case .graphite:
            return ReaderThemePalette(
                pageBackground: "#0f1318",
                pageGlow: "rgba(102, 124, 155, 0.18)",
                pageTopWash: "rgba(18, 23, 29, 0.14)",
                pageInk: "#e7ebf1",
                pageMuted: "#9aa5b2",
                panelBackground: "rgba(19, 24, 31, 0.88)",
                panelBorder: "rgba(132, 148, 170, 0.16)",
                panelShadow: "0 24px 80px rgba(0, 0, 0, 0.40)",
                accent: "#a9b8cc",
                accentSoft: "rgba(169, 184, 204, 0.14)",
                inlineCodeInk: "#d7e1ed",
                codeBackground: "#090d12",
                codeInk: "#f3f6fb",
                codeStroke: "rgba(255, 255, 255, 0.06)",
                codeBadgeInk: "rgba(255, 255, 255, 0.72)",
                codeBadgeBackground: "rgba(255, 255, 255, 0.08)",
                blockquoteBorder: "#72839a",
                blockquoteBackground: "rgba(61, 75, 93, 0.22)",
                tableStripe: "rgba(255, 255, 255, 0.03)",
                tableHeaderBackground: "rgba(61, 75, 93, 0.22)",
                markBackground: "rgba(211, 219, 128, 0.28)",
                horizontalRule: "rgba(167, 181, 199, 0.22)",
                listMarker: "#a9b8cc",
                orderedListMarker: "#cad6e6",
                imageShadow: "rgba(0, 0, 0, 0.34)",
                shellBackground: "#0d1116",
                sidebarBackground: "#151a21",
                cardBackground: "#1a2029",
                sourceBackground: "#10151c",
                sourceText: "#eef2f7",
                gutterBackground: "#151c25",
                gutterText: "#818e9e",
                gutterBorder: "#283241",
                calloutDefault: ReaderCalloutTone(
                    background: "rgba(70, 81, 95, 0.22)",
                    border: "rgba(117, 134, 155, 0.24)",
                    title: "#d2dbe8"
                ),
                calloutInfo: ReaderCalloutTone(
                    background: "rgba(72, 102, 148, 0.22)",
                    border: "rgba(117, 151, 206, 0.28)",
                    title: "#d7e6ff"
                ),
                calloutSuccess: ReaderCalloutTone(
                    background: "rgba(72, 114, 96, 0.22)",
                    border: "rgba(109, 163, 140, 0.28)",
                    title: "#d7eee4"
                ),
                calloutWarning: ReaderCalloutTone(
                    background: "rgba(160, 128, 63, 0.24)",
                    border: "rgba(217, 187, 106, 0.28)",
                    title: "#ffebba"
                ),
                calloutDanger: ReaderCalloutTone(
                    background: "rgba(143, 80, 80, 0.24)",
                    border: "rgba(211, 123, 123, 0.28)",
                    title: "#ffd2d2"
                )
            )
        case .custom:
            return ReaderCustomTheme.load().darkPalette
        }
    }

    var accentColor: Color {
        Color(platformColor: platformAccentColor)
    }

    var windowBackgroundColor: Color {
        Color(platformColor: dynamicPlatformColor(light: lightPalette.shellBackground, dark: darkPalette.shellBackground))
    }

    var sidebarBackgroundColor: Color {
        Color(platformColor: dynamicPlatformColor(light: lightPalette.sidebarBackground, dark: darkPalette.sidebarBackground))
    }

    var cardBackgroundColor: Color {
        Color(platformColor: dynamicPlatformColor(light: lightPalette.cardBackground, dark: darkPalette.cardBackground))
    }

    var sourceBackgroundColor: Color {
        Color(platformColor: dynamicPlatformColor(light: lightPalette.sourceBackground, dark: darkPalette.sourceBackground))
    }

    var sourceTextPlatformColor: PlatformColor {
        dynamicPlatformColor(light: lightPalette.sourceText, dark: darkPalette.sourceText)
    }

    var sourceBackgroundPlatformColor: PlatformColor {
        dynamicPlatformColor(light: lightPalette.sourceBackground, dark: darkPalette.sourceBackground)
    }

    var gutterBackgroundPlatformColor: PlatformColor {
        dynamicPlatformColor(light: lightPalette.gutterBackground, dark: darkPalette.gutterBackground)
    }

    var gutterTextPlatformColor: PlatformColor {
        dynamicPlatformColor(light: lightPalette.gutterText, dark: darkPalette.gutterText)
    }

    var gutterBorderPlatformColor: PlatformColor {
        dynamicPlatformColor(light: lightPalette.gutterBorder, dark: darkPalette.gutterBorder)
    }

    var platformAccentColor: PlatformColor {
        dynamicPlatformColor(light: lightPalette.accent, dark: darkPalette.accent)
    }

    private func dynamicPlatformColor(light: String, dark: String) -> PlatformColor {
        PlatformColor.dynamicColor(lightHex: light, darkHex: dark)
    }
}
