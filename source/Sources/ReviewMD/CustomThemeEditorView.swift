import SwiftUI

#if os(macOS)
import AppKit
#endif

struct CustomThemeEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ReaderCustomTheme

    private let columns = [
        GridItem(.flexible(minimum: 240), spacing: 14),
        GridItem(.flexible(minimum: 240), spacing: 14)
    ]

    let onSave: (ReaderCustomTheme) -> Void

    init(initialTheme: ReaderCustomTheme, onSave: @escaping (ReaderCustomTheme) -> Void) {
        _draft = State(initialValue: initialTheme)
        self.onSave = onSave
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ThemePreviewSummary(theme: draft)

                    CustomThemeSection(title: "基础", description: "只保留常用主色，其他中间色会自动推导。") {
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                            ThemeColorPickerCard(title: "页面背景", subtitle: "预览页面底色", color: $draft.pageBackground)
                            ThemeColorPickerCard(title: "正文文字", subtitle: "主文本颜色", color: $draft.pageInk)
                            ThemeColorPickerCard(title: "预览面板", subtitle: "阅读卡片背景", color: $draft.panelBackground)
                            ThemeColorPickerCard(title: "强调色", subtitle: "链接、按钮和标记", color: $draft.accent)
                        }
                    }

                    CustomThemeSection(title: "代码与高亮", description: "代码块不再固定深底，可直接调成你顺眼的浅色。") {
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                            ThemeColorPickerCard(title: "代码块背景", subtitle: "代码区域底色", color: $draft.codeBackground)
                            ThemeColorPickerCard(title: "代码块文字", subtitle: "代码文本颜色", color: $draft.codeInk)
                            ThemeColorPickerCard(title: "文本高亮", subtitle: "mark / 标注背景", color: $draft.highlight)
                        }
                    }

                    CustomThemeSection(title: "语义块", description: "引用和各类 callout 的主色。") {
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                            ThemeColorPickerCard(title: "引用 / 默认提示", subtitle: "blockquote 和 note", color: $draft.blockquote)
                            ThemeColorPickerCard(title: "成功 / Tip", subtitle: "success / tip", color: $draft.success)
                            ThemeColorPickerCard(title: "警告 / Warning", subtitle: "warning / caution", color: $draft.warning)
                            ThemeColorPickerCard(title: "危险 / Error", subtitle: "danger / error", color: $draft.danger)
                        }
                    }
                }
                .padding(24)
            }
            Divider()
            footer
        }
        .frame(minWidth: 720, minHeight: 640)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("自定义配色")
                .font(.title2.weight(.semibold))
            Text("点击色块会打开 macOS 原生取色盘，里面可以直接切到 RGB 数值调色。")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(.thinMaterial)
    }

    private var footer: some View {
        HStack {
            Button("恢复默认") {
                draft = .defaultValue
            }
            .buttonStyle(.bordered)

            Spacer()

            Button("取消") {
                dismiss()
            }
            .buttonStyle(.bordered)

            Button("保存并启用") {
                onSave(draft)
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(.ultraThinMaterial)
    }
}

private struct CustomThemeSection<Content: View>: View {
    let title: String
    let description: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            content
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.secondary.opacity(0.08))
        )
    }
}

private struct ThemePreviewSummary: View {
    let theme: ReaderCustomTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("预览摘要")
                .font(.headline)

            HStack(spacing: 12) {
                SummarySwatch(title: "页面", color: theme.pageBackground.color, detail: theme.pageBackground.hexString)
                SummarySwatch(title: "强调", color: theme.accent.color, detail: theme.accent.hexString)
                SummarySwatch(title: "代码块", color: theme.codeBackground.color, detail: theme.codeBackground.hexString)
                SummarySwatch(title: "警告", color: theme.warning.color, detail: theme.warning.hexString)
            }

            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(theme.panelBackground.color)
                .overlay(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("示例预览卡片")
                            .font(.headline)
                            .foregroundStyle(theme.pageInk.color)
                        Text("列表标记、callout、代码块都会跟随这套配色变化。")
                            .font(.callout)
                            .foregroundStyle(theme.pageInk.color.opacity(0.65))
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(theme.codeBackground.color)
                            .frame(height: 72)
                            .overlay(alignment: .topLeading) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("SWIFT")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(theme.codeInk.color.opacity(0.7))
                                    Text("let theme = \"Custom RGB\"")
                                        .font(.system(.callout, design: .monospaced))
                                        .foregroundStyle(theme.codeInk.color)
                                }
                                .padding(12)
                            }
                    }
                    .padding(16)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(theme.panelBackground.color.opacity(0.18), lineWidth: 1)
                )
                .frame(height: 170)
        }
    }
}

private struct SummarySwatch: View {
    let title: String
    let color: Color
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(color)
                .frame(height: 48)

            Text(title)
                .font(.subheadline.weight(.medium))
            Text(detail)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ThemeColorPickerCard: View {
    let title: String
    let subtitle: String
    @Binding var color: ReaderSolidColor

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(color.color)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
                .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(color.hexString)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }

            Spacer()

            NativeColorPicker(color: $color)
                .frame(width: 52, height: 32)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.primary.opacity(0.035))
        )
    }
}

#if os(macOS)
private struct NativeColorPicker: NSViewRepresentable {
    @Binding var color: ReaderSolidColor

    func makeNSView(context: Context) -> NSColorWell {
        let well = NSColorWell(frame: .zero)
        well.color = color.platformColor
        well.action = #selector(Coordinator.didPickColor(_:))
        well.target = context.coordinator
        return well
    }

    func updateNSView(_ nsView: NSColorWell, context: Context) {
        let current = nsView.color.usingColorSpace(.deviceRGB) ?? nsView.color
        let expected = color.platformColor.usingColorSpace(.deviceRGB) ?? color.platformColor

        if current != expected {
            nsView.color = color.platformColor
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(color: $color)
    }

    final class Coordinator: NSObject {
        @Binding var color: ReaderSolidColor

        init(color: Binding<ReaderSolidColor>) {
            _color = color
        }

        @objc func didPickColor(_ sender: NSColorWell) {
            color = ReaderSolidColor(platformColor: sender.color)
        }
    }
}
#else
private struct NativeColorPicker: View {
    @Binding var color: ReaderSolidColor

    var body: some View {
        ColorPicker("", selection: Binding(
            get: { color.color },
            set: { _ in }
        ), supportsOpacity: false)
        .labelsHidden()
    }
}
#endif
