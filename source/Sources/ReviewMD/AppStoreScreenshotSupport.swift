import Foundation

#if os(iOS)
struct AppStoreScreenshotConfiguration {
    let scenario: String
    let displayMode: ReaderDisplayMode
    let showsSidebar: Bool
    let fileName: String
    let markdown: String

    static func current() -> AppStoreScreenshotConfiguration? {
        let environment = ProcessInfo.processInfo.environment
        guard let scenario = environment["REVIEWMD_SCREENSHOT_SCENARIO"]?.lowercased(),
              let configuration = configuration(for: scenario)
        else {
            return nil
        }

        let sidebarValue = environment["REVIEWMD_SCREENSHOT_SIDEBAR"]?.lowercased()
        let showsSidebar = sidebarValue == nil ? configuration.showsSidebar : ["1", "true", "yes"].contains(sidebarValue!)

        return AppStoreScreenshotConfiguration(
            scenario: configuration.scenario,
            displayMode: configuration.displayMode,
            showsSidebar: showsSidebar,
            fileName: configuration.fileName,
            markdown: configuration.markdown
        )
    }

    private static func configuration(for scenario: String) -> AppStoreScreenshotConfiguration? {
        switch scenario {
        case "overview":
            return AppStoreScreenshotConfiguration(
                scenario: scenario,
                displayMode: .preview,
                showsSidebar: true,
                fileName: "产品总览.md",
                markdown: """
                ---
                title: Markdown File Reader
                summary: 更完整的 Markdown 阅读、预览与导出体验
                tags:
                  - GFM
                  - WikiLink
                  - Callout
                  - Export
                ---

                # 更完整的 Markdown 阅读体验

                > [!NOTE]
                > 支持任务列表、表格、删除线、Frontmatter、WikiLink、Callout 与导出。

                Markdown File Reader 为重度文档用户提供更稳定、更接近桌面写作工具的阅读体验。

                ## 亮点能力

                - [x] 实时渲染与源码同步
                - [x] 分屏浏览与编辑
                - [x] 文档目录快速跳转
                - [x] PDF / DOCX 一键导出

                ## 格式兼容

                | 能力 | 状态 | 说明 |
                | --- | --- | --- |
                | GFM 表格 | 完整支持 | 自动适配移动端宽度 |
                | 任务列表 | 完整支持 | 保留勾选状态 |
                | Callout | 完整支持 | 适合知识库文档 |
                | WikiLink | 完整支持 | 适配 Obsidian 风格 |

                ## 推荐场景

                1. 阅读产品说明、项目文档与技术笔记
                2. 快速检查 Markdown 在正式导出前的排版
                3. 在移动端完成轻量编辑与分享
                """
            )
        case "split":
            return AppStoreScreenshotConfiguration(
                scenario: scenario,
                displayMode: .split,
                showsSidebar: true,
                fileName: "分屏协作.md",
                markdown: """
                ---
                title: 分屏编辑
                owner: Editorial Team
                status: ready
                ---

                # 分屏编辑与实时预览

                在左侧修改源码，在右侧立即查看最终排版，无需来回切换。

                ## 为什么顺手

                - 输入 Markdown 时立即看到标题、引用和列表效果
                - 长文档可以边改边检查章节结构
                - 导出前快速确认表格与代码块样式

                ```markdown
                ## 发布前检查
                - [x] 标题层级
                - [x] 导出样式
                - [x] 图片路径
                ```

                > [!TIP]
                > 分屏模式特别适合整理会议纪要、课程笔记和说明文档。

                ## 示例片段

                ### 发布前检查
                - [x] 标题层级
                - [x] 导出样式
                - [x] 图片路径
                """
            )
        case "source":
            return AppStoreScreenshotConfiguration(
                scenario: scenario,
                displayMode: .source,
                showsSidebar: false,
                fileName: "源码编辑.md",
                markdown: """
                ---
                title: 源码模式
                focus: editing
                ---

                # 源码模式可直接编辑

                适合快速修改文本、整理 frontmatter 和检查 Markdown 原始内容。

                ## 常用语法

                - **粗体**
                - *斜体*
                - `行内代码`
                - ==高亮==

                > [!WARNING]
                > 编辑完成后，预览会实时同步更新。

                ## 示例表格

                | 模式 | 作用 |
                | --- | --- |
                | 预览 | 阅读排版结果 |
                | 分屏 | 同步编辑与检查 |
                | 源码 | 直接修改文本 |
                """
            )
        default:
            return nil
        }
    }
}
#endif
