import Foundation
import Markdown

struct MarkdownSection: Identifiable, Hashable {
    let id: String
    let level: Int
    let title: String
}

struct FrontMatterField: Identifiable, Hashable {
    let key: String
    let value: String

    var id: String { key }
}

struct RenderedMarkdownDocument {
    let title: String
    let sourceMarkdown: String
    let htmlDocument: String
    let exportHTMLDocument: String
    let sections: [MarkdownSection]
    let frontMatter: [FrontMatterField]
    let lineCount: Int
    let characterCount: Int
    let wordCount: Int

    var readingTimeMinutes: Int {
        guard wordCount > 0 || characterCount > 0 else { return 0 }
        return max(1, Int(ceil(Double(max(wordCount, characterCount / 3)) / 220.0)))
    }

    static let empty = RenderedMarkdownDocument(
        title: "ReviewMD Export",
        sourceMarkdown: "",
        htmlDocument: MarkdownRenderer.emptyDocumentHTML,
        exportHTMLDocument: MarkdownRenderer.emptyDocumentHTML,
        sections: [],
        frontMatter: [],
        lineCount: 0,
        characterCount: 0,
        wordCount: 0
    )
}

final class MarkdownRenderer {
    static let emptyDocumentHTML = """
    <!DOCTYPE html>
    <html lang="zh-CN">
    <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
    </head>
    <body></body>
    </html>
    """

    private let preprocessor = MarkdownCompatibilityPreprocessor()

    func render(_ markdown: String, sourceURL: URL?, theme: ReaderTheme) -> RenderedMarkdownDocument {
        let processed = preprocessor.preprocess(markdown)
        let document = Document(parsing: processed.body, source: sourceURL)
        let title = resolvedTitle(frontMatter: processed.frontMatter, sourceURL: sourceURL)

        var outlineBuilder = HeadingCollector()
        outlineBuilder.visit(document)

        var formatter = RichHTMLFormatter(headingIDs: outlineBuilder.sections.map(\.id))
        formatter.visit(document)
        let exportBody = ExportHTMLTransformer.transform(formatter.result)

        return RenderedMarkdownDocument(
            title: title,
            sourceMarkdown: markdown,
            htmlDocument: wrapHTML(body: formatter.result, theme: theme),
            exportHTMLDocument: wrapExportHTML(title: title, body: exportBody, theme: theme),
            sections: outlineBuilder.sections,
            frontMatter: processed.frontMatter,
            lineCount: markdown.isEmpty ? 0 : markdown.components(separatedBy: .newlines).count,
            characterCount: markdown.count,
            wordCount: countWords(in: processed.body)
        )
    }

    private func wrapHTML(body: String, theme: ReaderTheme) -> String {
        """
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>ReviewMD Preview</title>
            \(PreviewTheme.styleSheet(for: theme))
        </head>
        <body>
            <div class="page-shell">
                <article class="markdown-body">
                    \(body)
                </article>
            </div>
            \(PreviewTheme.script)
        </body>
        </html>
        """
    }

    private func wrapExportHTML(title: String, body: String, theme: ReaderTheme) -> String {
        """
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>\(escapeHTML(title))</title>
            \(ExportTheme.styleSheet(for: theme))
        </head>
        <body>
            <article class="doc-body">
                \(body)
            </article>
        </body>
        </html>
        """
    }

    private func resolvedTitle(frontMatter: [FrontMatterField], sourceURL: URL?) -> String {
        if let titleField = frontMatter.first(where: { $0.key.lowercased() == "title" }),
           !titleField.value.isEmpty {
            return titleField.value
        }

        if let sourceURL {
            return sourceURL.deletingPathExtension().lastPathComponent
        }

        return "ReviewMD Export"
    }

    private func countWords(in text: String) -> Int {
        let latinWords = text.split { !$0.isLetter && !$0.isNumber }.count
        let cjkCharacters = text.unicodeScalars.filter { scalar in
            switch scalar.value {
            case 0x4E00 ... 0x9FFF, 0x3400 ... 0x4DBF, 0x20000 ... 0x2A6DF, 0x2A700 ... 0x2B73F:
                return true
            default:
                return false
            }
        }.count

        return max(latinWords, 0) + cjkCharacters
    }

    private func escapeHTML(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}

private struct ProcessedMarkdown {
    let body: String
    let frontMatter: [FrontMatterField]
}

private struct MarkdownCompatibilityPreprocessor {
    private let wikiLinkRegex = try! NSRegularExpression(
        pattern: #"(!)?\[\[([^\]|#]+)(?:#([^\]|]+))?(?:\|([^\]]+))?\]\]"#
    )
    private let markRegex = try! NSRegularExpression(pattern: #"==(.+?)=="#)

    func preprocess(_ markdown: String) -> ProcessedMarkdown {
        let extracted = extractFrontMatter(from: markdown)
        let normalized = normalizeObsidianSyntax(in: extracted.body)
        return ProcessedMarkdown(body: normalized, frontMatter: extracted.frontMatter)
    }

    private func extractFrontMatter(from markdown: String) -> ProcessedMarkdown {
        let normalized = markdown.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")

        guard lines.first == "---" else {
            return ProcessedMarkdown(body: normalized, frontMatter: [])
        }

        guard let closingIndex = lines.dropFirst().firstIndex(where: { $0 == "---" || $0 == "..." }) else {
            return ProcessedMarkdown(body: normalized, frontMatter: [])
        }

        let frontMatterLines = Array(lines[1..<closingIndex])
        let bodyLines = closingIndex + 1 < lines.count ? Array(lines[(closingIndex + 1)...]) : []

        let fields = frontMatterLines.compactMap(parseFrontMatterField(from:))
        return ProcessedMarkdown(body: bodyLines.joined(separator: "\n"), frontMatter: fields)
    }

    private func parseFrontMatterField(from line: String) -> FrontMatterField? {
        guard let separator = line.firstIndex(of: ":") else { return nil }

        let key = line[..<separator].trimmingCharacters(in: .whitespaces)
        let value = line[line.index(after: separator)...].trimmingCharacters(in: .whitespaces)

        guard !key.isEmpty, !value.isEmpty else { return nil }
        return FrontMatterField(key: key, value: value)
    }

    private func normalizeObsidianSyntax(in markdown: String) -> String {
        var normalizedLines: [String] = []
        var insideFence = false
        var activeFenceMarker = ""

        for line in markdown.components(separatedBy: "\n") {
            if let fenceMarker = codeFenceMarker(in: line) {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if !insideFence {
                    insideFence = true
                    activeFenceMarker = fenceMarker
                } else if trimmed.hasPrefix(activeFenceMarker) {
                    insideFence = false
                    activeFenceMarker = ""
                }

                normalizedLines.append(line)
                continue
            }

            guard !insideFence else {
                normalizedLines.append(line)
                continue
            }

            var processedLine = line
            processedLine = convertWikiLinks(in: processedLine)
            processedLine = convertHighlights(in: processedLine)
            normalizedLines.append(processedLine)
        }

        return normalizedLines.joined(separator: "\n")
    }

    private func codeFenceMarker(in line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("```") {
            return "```"
        }

        if trimmed.hasPrefix("~~~") {
            return "~~~"
        }

        return nil
    }

    private func convertWikiLinks(in line: String) -> String {
        let nsLine = line as NSString
        let range = NSRange(location: 0, length: nsLine.length)
        let matches = wikiLinkRegex.matches(in: line, range: range)

        guard !matches.isEmpty else { return line }

        var result = line

        for match in matches.reversed() {
            let isEmbed = match.range(at: 1).location != NSNotFound
            let target = nsLine.substring(with: match.range(at: 2)).trimmingCharacters(in: .whitespaces)
            let fragment = match.range(at: 3).location == NSNotFound
                ? nil
                : nsLine.substring(with: match.range(at: 3)).trimmingCharacters(in: .whitespaces)
            let alias = match.range(at: 4).location == NSNotFound
                ? nil
                : nsLine.substring(with: match.range(at: 4)).trimmingCharacters(in: .whitespaces)

            let replacement = makeWikiLinkReplacement(
                target: target,
                fragment: fragment,
                alias: alias,
                isEmbed: isEmbed
            )

            if let swiftRange = Range(match.range, in: result) {
                result.replaceSubrange(swiftRange, with: replacement)
            }
        }

        return result
    }

    private func makeWikiLinkReplacement(target: String, fragment: String?, alias: String?, isEmbed: Bool) -> String {
        let destination = linkDestination(for: target, fragment: fragment)
        let label = alias?.isEmpty == false ? alias! : defaultLabel(for: target)

        if isEmbed {
            if isImageReference(target) {
                return "![\(label)](\(destination))"
            }

            return "> 嵌入内容：[\(label)](\(destination))"
        }

        return "[\(label)](\(destination))"
    }

    private func linkDestination(for target: String, fragment: String?) -> String {
        var destination = target

        if !target.contains("://"),
           !target.hasPrefix("/"),
           !target.hasPrefix("#"),
           URL(fileURLWithPath: target).pathExtension.isEmpty {
            destination += ".md"
        }

        if let fragment, !fragment.isEmpty {
            destination += "#\(fragment)"
        }

        return destination
    }

    private func defaultLabel(for target: String) -> String {
        let fileName = URL(fileURLWithPath: target).deletingPathExtension().lastPathComponent
        return fileName.isEmpty ? target : fileName
    }

    private func isImageReference(_ target: String) -> Bool {
        let lowercased = target.lowercased()
        return [".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg", ".heic"].contains { lowercased.hasSuffix($0) }
    }

    private func convertHighlights(in line: String) -> String {
        let nsLine = line as NSString
        let range = NSRange(location: 0, length: nsLine.length)

        return markRegex.stringByReplacingMatches(in: line, range: range, withTemplate: "<mark>$1</mark>")
    }
}

private struct HeadingCollector: MarkupWalker {
    private var slugger = SlugGenerator()
    private(set) var sections: [MarkdownSection] = []

    mutating func visitHeading(_ heading: Heading) {
        let title = heading.plainText.trimmingCharacters(in: .whitespacesAndNewlines)
        let sectionTitle = title.isEmpty ? "未命名章节" : title
        sections.append(
            MarkdownSection(
                id: slugger.slug(for: sectionTitle),
                level: heading.level,
                title: sectionTitle
            )
        )
    }
}

private struct SlugGenerator {
    private var counts: [String: Int] = [:]

    mutating func slug(for title: String) -> String {
        let base = normalizedBaseSlug(for: title)
        let count = counts[base, default: 0]
        counts[base] = count + 1
        return count == 0 ? base : "\(base)-\(count + 1)"
    }

    private func normalizedBaseSlug(for title: String) -> String {
        let lowered = title.lowercased()
        let components = lowered.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) || scalar.value >= 0x4E00 {
                return Character(String(scalar))
            }
            return "-"
        }

        let collapsed = String(components)
            .replacingOccurrences(of: "-+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))

        return collapsed.isEmpty ? "section" : collapsed
    }
}

private struct CalloutInfo {
    let kind: String
    let title: String
}

private struct RichHTMLFormatter: MarkupWalker {
    private let headingIDs: [String]
    private var headingIndex = 0

    private(set) var result = ""
    private var inTableHead = false
    private var tableColumnAlignments: [Table.ColumnAlignment?]?
    private var currentTableColumn = 0

    init(headingIDs: [String]) {
        self.headingIDs = headingIDs
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) {
        if let callout = detectCallout(in: blockQuote) {
            result += "<aside class=\"callout\" data-kind=\"\(escapeAttribute(callout.kind))\">\n"
            result += "<div class=\"callout-title\">\(escapeHTML(callout.title))</div>\n"
            result += "<div class=\"callout-body\">\n"

            let children = Array(blockQuote.children)
            if children.count > 1 {
                for child in children.dropFirst() {
                    visit(child)
                }
            }

            result += "</div>\n"
            result += "</aside>\n"
            return
        }

        result += "<blockquote>\n"
        descendInto(blockQuote)
        result += "</blockquote>\n"
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) {
        let languageClass: String
        let languageLabel: String

        if let language = codeBlock.language, !language.isEmpty {
            languageClass = " class=\"language-\(escapeAttribute(language))\""
            languageLabel = " data-language=\"\(escapeAttribute(language.uppercased()))\""
        } else {
            languageClass = ""
            languageLabel = ""
        }

        result += "<pre\(languageLabel)><code\(languageClass)>\(escapeHTML(codeBlock.code))</code></pre>\n"
    }

    mutating func visitHeading(_ heading: Heading) {
        let headingID = nextHeadingID()
        result += "<h\(heading.level) id=\"\(escapeAttribute(headingID))\">"
        descendInto(heading)
        result += "<a class=\"anchor-link\" href=\"#\(escapeAttribute(headingID))\" aria-hidden=\"true\">#</a>"
        result += "</h\(heading.level)>\n"
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) {
        result += "<hr />\n"
    }

    mutating func visitHTMLBlock(_ html: HTMLBlock) {
        result += html.rawHTML
    }

    mutating func visitListItem(_ listItem: ListItem) {
        result += "<li>"
        if let checkbox = listItem.checkbox {
            result += "<input type=\"checkbox\" disabled=\"\""
            if checkbox == .checked {
                result += " checked=\"\""
            }
            result += " /> "
        }
        descendInto(listItem)
        result += "</li>\n"
    }

    mutating func visitOrderedList(_ orderedList: OrderedList) {
        let start = orderedList.startIndex == 1 ? "" : " start=\"\(orderedList.startIndex)\""
        result += "<ol\(start)>\n"
        descendInto(orderedList)
        result += "</ol>\n"
    }

    mutating func visitUnorderedList(_ unorderedList: UnorderedList) {
        result += "<ul>\n"
        descendInto(unorderedList)
        result += "</ul>\n"
    }

    mutating func visitParagraph(_ paragraph: Paragraph) {
        result += "<p>"
        descendInto(paragraph)
        result += "</p>\n"
    }

    mutating func visitTable(_ table: Table) {
        result += "<table>\n"
        tableColumnAlignments = table.columnAlignments
        descendInto(table)
        tableColumnAlignments = nil
        result += "</table>\n"
    }

    mutating func visitTableHead(_ tableHead: Table.Head) {
        result += "<thead>\n<tr>\n"
        inTableHead = true
        currentTableColumn = 0
        descendInto(tableHead)
        inTableHead = false
        result += "</tr>\n</thead>\n"
    }

    mutating func visitTableBody(_ tableBody: Table.Body) {
        guard !tableBody.isEmpty else { return }
        result += "<tbody>\n"
        descendInto(tableBody)
        result += "</tbody>\n"
    }

    mutating func visitTableRow(_ tableRow: Table.Row) {
        result += "<tr>\n"
        currentTableColumn = 0
        descendInto(tableRow)
        result += "</tr>\n"
    }

    mutating func visitTableCell(_ tableCell: Table.Cell) {
        guard let alignments = tableColumnAlignments, currentTableColumn < alignments.count else { return }
        guard tableCell.colspan > 0 && tableCell.rowspan > 0 else { return }

        let element = inTableHead ? "th" : "td"
        result += "<\(element)"

        if let alignment = alignments[currentTableColumn] {
            result += " align=\"\(alignment)\""
        }
        currentTableColumn += 1

        if tableCell.rowspan > 1 {
            result += " rowspan=\"\(tableCell.rowspan)\""
        }

        if tableCell.colspan > 1 {
            result += " colspan=\"\(tableCell.colspan)\""
        }

        result += ">"
        descendInto(tableCell)
        result += "</\(element)>\n"
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) {
        result += "<code>\(escapeHTML(inlineCode.code))</code>"
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) {
        printInline(tag: "em", content: emphasis)
    }

    mutating func visitStrong(_ strong: Strong) {
        printInline(tag: "strong", content: strong)
    }

    mutating func visitImage(_ image: Image) {
        result += "<img"

        if let source = image.source, !source.isEmpty {
            result += " src=\"\(escapeAttribute(source))\""
        }

        let alt = image.plainText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !alt.isEmpty {
            result += " alt=\"\(escapeAttribute(alt))\""
        }

        if let title = image.title, !title.isEmpty {
            result += " title=\"\(escapeAttribute(title))\""
        }

        result += " loading=\"lazy\" />"
    }

    mutating func visitInlineHTML(_ inlineHTML: InlineHTML) {
        result += inlineHTML.rawHTML
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) {
        result += "<br />\n"
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) {
        result += "\n"
    }

    mutating func visitLink(_ link: Link) {
        result += "<a"
        if let destination = link.destination {
            result += " href=\"\(escapeAttribute(destination))\""
        }
        result += ">"
        descendInto(link)
        result += "</a>"
    }

    mutating func visitText(_ text: Text) {
        result += escapeHTML(text.string)
    }

    mutating func visitStrikethrough(_ strikethrough: Strikethrough) {
        printInline(tag: "del", content: strikethrough)
    }

    private mutating func printInline(tag: String, content: Markup) {
        result += "<\(tag)>"
        descendInto(content)
        result += "</\(tag)>"
    }

    private mutating func nextHeadingID() -> String {
        defer { headingIndex += 1 }
        return headingIDs.indices.contains(headingIndex) ? headingIDs[headingIndex] : "section-\(headingIndex + 1)"
    }

    private func detectCallout(in blockQuote: BlockQuote) -> CalloutInfo? {
        guard let firstParagraph = blockQuote.child(at: 0) as? Paragraph else { return nil }

        let firstLine = firstParagraph.plainText
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let regex = try! NSRegularExpression(pattern: #"^\[!([A-Za-z-]+)\][+-]?\s*(.*)$"#)
        let nsLine = firstLine as NSString
        let range = NSRange(location: 0, length: nsLine.length)

        guard let match = regex.firstMatch(in: firstLine, range: range) else { return nil }

        let kind = nsLine.substring(with: match.range(at: 1)).lowercased()
        let title = match.range(at: 2).location == NSNotFound
            ? ""
            : nsLine.substring(with: match.range(at: 2)).trimmingCharacters(in: .whitespacesAndNewlines)

        return CalloutInfo(
            kind: kind,
            title: title.isEmpty ? kind.capitalized : title
        )
    }

    private func escapeHTML(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private func escapeAttribute(_ text: String) -> String {
        escapeHTML(text).replacingOccurrences(of: "'", with: "&#39;")
    }
}

private enum PreviewTheme {
    static func styleSheet(for theme: ReaderTheme) -> String {
        """
    <style>
        :root {
            color-scheme: light dark;
            --page-bg: \(theme.lightPalette.pageBackground);
            --page-glow: \(theme.lightPalette.pageGlow);
            --page-top-wash: \(theme.lightPalette.pageTopWash);
            --page-ink: \(theme.lightPalette.pageInk);
            --page-muted: \(theme.lightPalette.pageMuted);
            --panel-bg: \(theme.lightPalette.panelBackground);
            --panel-border: \(theme.lightPalette.panelBorder);
            --panel-shadow: \(theme.lightPalette.panelShadow);
            --accent: \(theme.lightPalette.accent);
            --accent-soft: \(theme.lightPalette.accentSoft);
            --inline-code-ink: \(theme.lightPalette.inlineCodeInk);
            --code-bg: \(theme.lightPalette.codeBackground);
            --code-ink: \(theme.lightPalette.codeInk);
            --code-stroke: \(theme.lightPalette.codeStroke);
            --code-badge-ink: \(theme.lightPalette.codeBadgeInk);
            --code-badge-bg: \(theme.lightPalette.codeBadgeBackground);
            --blockquote-border: \(theme.lightPalette.blockquoteBorder);
            --blockquote-bg: \(theme.lightPalette.blockquoteBackground);
            --table-stripe: \(theme.lightPalette.tableStripe);
            --table-head-bg: \(theme.lightPalette.tableHeaderBackground);
            --mark-bg: \(theme.lightPalette.markBackground);
            --hr: \(theme.lightPalette.horizontalRule);
            --list-marker: \(theme.lightPalette.listMarker);
            --ordered-list-marker: \(theme.lightPalette.orderedListMarker);
            --image-shadow: \(theme.lightPalette.imageShadow);
            --callout-bg: \(theme.lightPalette.calloutDefault.background);
            --callout-border: \(theme.lightPalette.calloutDefault.border);
            --callout-title: \(theme.lightPalette.calloutDefault.title);
            --callout-info-bg: \(theme.lightPalette.calloutInfo.background);
            --callout-info-border: \(theme.lightPalette.calloutInfo.border);
            --callout-info-title: \(theme.lightPalette.calloutInfo.title);
            --callout-success-bg: \(theme.lightPalette.calloutSuccess.background);
            --callout-success-border: \(theme.lightPalette.calloutSuccess.border);
            --callout-success-title: \(theme.lightPalette.calloutSuccess.title);
            --callout-warning-bg: \(theme.lightPalette.calloutWarning.background);
            --callout-warning-border: \(theme.lightPalette.calloutWarning.border);
            --callout-warning-title: \(theme.lightPalette.calloutWarning.title);
            --callout-danger-bg: \(theme.lightPalette.calloutDanger.background);
            --callout-danger-border: \(theme.lightPalette.calloutDanger.border);
            --callout-danger-title: \(theme.lightPalette.calloutDanger.title);
        }

        @media (prefers-color-scheme: dark) {
            :root {
                --page-bg: \(theme.darkPalette.pageBackground);
                --page-glow: \(theme.darkPalette.pageGlow);
                --page-top-wash: \(theme.darkPalette.pageTopWash);
                --page-ink: \(theme.darkPalette.pageInk);
                --page-muted: \(theme.darkPalette.pageMuted);
                --panel-bg: \(theme.darkPalette.panelBackground);
                --panel-border: \(theme.darkPalette.panelBorder);
                --panel-shadow: \(theme.darkPalette.panelShadow);
                --accent: \(theme.darkPalette.accent);
                --accent-soft: \(theme.darkPalette.accentSoft);
                --inline-code-ink: \(theme.darkPalette.inlineCodeInk);
                --code-bg: \(theme.darkPalette.codeBackground);
                --code-ink: \(theme.darkPalette.codeInk);
                --code-stroke: \(theme.darkPalette.codeStroke);
                --code-badge-ink: \(theme.darkPalette.codeBadgeInk);
                --code-badge-bg: \(theme.darkPalette.codeBadgeBackground);
                --blockquote-border: \(theme.darkPalette.blockquoteBorder);
                --blockquote-bg: \(theme.darkPalette.blockquoteBackground);
                --table-stripe: \(theme.darkPalette.tableStripe);
                --table-head-bg: \(theme.darkPalette.tableHeaderBackground);
                --mark-bg: \(theme.darkPalette.markBackground);
                --hr: \(theme.darkPalette.horizontalRule);
                --list-marker: \(theme.darkPalette.listMarker);
                --ordered-list-marker: \(theme.darkPalette.orderedListMarker);
                --image-shadow: \(theme.darkPalette.imageShadow);
                --callout-bg: \(theme.darkPalette.calloutDefault.background);
                --callout-border: \(theme.darkPalette.calloutDefault.border);
                --callout-title: \(theme.darkPalette.calloutDefault.title);
                --callout-info-bg: \(theme.darkPalette.calloutInfo.background);
                --callout-info-border: \(theme.darkPalette.calloutInfo.border);
                --callout-info-title: \(theme.darkPalette.calloutInfo.title);
                --callout-success-bg: \(theme.darkPalette.calloutSuccess.background);
                --callout-success-border: \(theme.darkPalette.calloutSuccess.border);
                --callout-success-title: \(theme.darkPalette.calloutSuccess.title);
                --callout-warning-bg: \(theme.darkPalette.calloutWarning.background);
                --callout-warning-border: \(theme.darkPalette.calloutWarning.border);
                --callout-warning-title: \(theme.darkPalette.calloutWarning.title);
                --callout-danger-bg: \(theme.darkPalette.calloutDanger.background);
                --callout-danger-border: \(theme.darkPalette.calloutDanger.border);
                --callout-danger-title: \(theme.darkPalette.calloutDanger.title);
            }
        }

        * {
            box-sizing: border-box;
        }

        html, body {
            margin: 0;
            min-height: 100%;
            background:
                radial-gradient(circle at top left, var(--page-glow), transparent 28%),
                linear-gradient(180deg, var(--page-top-wash), transparent 24%),
                var(--page-bg);
            color: var(--page-ink);
        }

        body {
            font-family: "Charter", "Iowan Old Style", "Palatino Linotype", serif;
            line-height: 1.75;
            padding: 32px 20px 64px;
        }

        .page-shell {
            max-width: 1080px;
            margin: 0 auto;
        }

        .markdown-body {
            background: var(--panel-bg);
            backdrop-filter: blur(16px);
            border: 1px solid var(--panel-border);
            border-radius: 28px;
            box-shadow: var(--panel-shadow);
            padding: 56px min(6vw, 72px) 72px;
        }

        .markdown-body > :first-child {
            margin-top: 0;
        }

        .markdown-body > :last-child {
            margin-bottom: 0;
        }

        p, ul, ol, blockquote, table, pre, aside.callout {
            margin: 0 0 1.2rem;
        }

        h1, h2, h3, h4, h5, h6 {
            font-family: "Avenir Next", "SF Pro Display", sans-serif;
            font-weight: 750;
            line-height: 1.18;
            letter-spacing: -0.02em;
            margin: 1.8em 0 0.7em;
            color: var(--page-ink);
            position: relative;
            scroll-margin-top: 28px;
        }

        h1 {
            font-size: clamp(2.2rem, 4vw, 3.4rem);
            margin-top: 0;
        }

        h2 {
            font-size: clamp(1.65rem, 2.8vw, 2.2rem);
            padding-bottom: 0.25rem;
            border-bottom: 1px solid var(--hr);
        }

        h3 {
            font-size: 1.45rem;
        }

        h4, h5, h6 {
            font-size: 1.1rem;
        }

        .anchor-link {
            opacity: 0;
            margin-left: 0.55rem;
            color: var(--accent);
            text-decoration: none;
            font-size: 0.9em;
            transition: opacity 150ms ease;
        }

        h1:hover .anchor-link,
        h2:hover .anchor-link,
        h3:hover .anchor-link,
        h4:hover .anchor-link,
        h5:hover .anchor-link,
        h6:hover .anchor-link {
            opacity: 1;
        }

        a {
            color: var(--accent);
            text-decoration-thickness: 0.08em;
            text-underline-offset: 0.2em;
        }

        strong {
            font-weight: 720;
        }

        code {
            font-family: "SF Mono", "JetBrains Mono", "Cascadia Mono", monospace;
            font-size: 0.92em;
            background: var(--accent-soft);
            color: var(--inline-code-ink);
            border-radius: 0.45rem;
            padding: 0.18rem 0.42rem;
        }

        pre {
            position: relative;
            overflow: auto;
            padding: 1.15rem 1.2rem 1.1rem;
            border-radius: 18px;
            background: var(--code-bg);
            color: var(--code-ink);
            box-shadow: inset 0 0 0 1px var(--code-stroke);
        }

        pre[data-language]::before {
            content: attr(data-language);
            display: inline-flex;
            align-items: center;
            justify-content: center;
            min-width: 3.6rem;
            padding: 0.15rem 0.5rem;
            border-radius: 999px;
            font: 600 0.72rem/1 "Avenir Next", "SF Pro Text", sans-serif;
            letter-spacing: 0.04em;
            color: var(--code-badge-ink);
            background: var(--code-badge-bg);
            margin-bottom: 0.8rem;
        }

        pre code {
            display: block;
            padding: 0;
            background: transparent;
            color: inherit;
            white-space: pre;
        }

        blockquote {
            padding: 0.15rem 0 0.15rem 1.1rem;
            border-left: 4px solid var(--blockquote-border);
            background: var(--blockquote-bg);
            color: var(--page-muted);
            border-radius: 0 14px 14px 0;
        }

        aside.callout {
            border-radius: 22px;
            padding: 1rem 1.1rem 1rem 1.05rem;
            border: 1px solid var(--callout-border);
            background: var(--callout-bg);
            color: var(--page-ink);
        }

        aside.callout[data-kind="note"],
        aside.callout[data-kind="info"] {
            --callout-bg: var(--callout-info-bg);
            --callout-border: var(--callout-info-border);
            --callout-title: var(--callout-info-title);
        }

        aside.callout[data-kind="tip"],
        aside.callout[data-kind="success"] {
            --callout-bg: var(--callout-success-bg);
            --callout-border: var(--callout-success-border);
            --callout-title: var(--callout-success-title);
        }

        aside.callout[data-kind="warning"],
        aside.callout[data-kind="caution"] {
            --callout-bg: var(--callout-warning-bg);
            --callout-border: var(--callout-warning-border);
            --callout-title: var(--callout-warning-title);
        }

        aside.callout[data-kind="danger"],
        aside.callout[data-kind="error"] {
            --callout-bg: var(--callout-danger-bg);
            --callout-border: var(--callout-danger-border);
            --callout-title: var(--callout-danger-title);
        }

        .callout-title {
            font: 700 0.95rem/1.2 "Avenir Next", "SF Pro Display", sans-serif;
            letter-spacing: 0.01em;
            margin-bottom: 0.45rem;
            color: var(--callout-title);
        }

        .callout-body > :last-child {
            margin-bottom: 0;
        }

        ul, ol {
            padding-left: 1.4rem;
        }

        li {
            margin-bottom: 0.3rem;
        }

        ul > li::marker {
            color: var(--list-marker);
        }

        ol > li::marker {
            color: var(--ordered-list-marker);
            font-weight: 700;
        }

        li > input[type="checkbox"] {
            margin-right: 0.4rem;
            transform: translateY(0.05rem);
            accent-color: var(--accent);
        }

        table {
            width: 100%;
            border-collapse: collapse;
            overflow: hidden;
            border-radius: 18px;
            border-style: hidden;
            box-shadow: 0 0 0 1px var(--panel-border);
        }

        th, td {
            padding: 0.8rem 0.95rem;
            border: 1px solid var(--panel-border);
            text-align: left;
        }

        thead {
            background: var(--table-head-bg);
        }

        tbody tr:nth-child(even) {
            background: var(--table-stripe);
        }

        img {
            display: block;
            max-width: 100%;
            height: auto;
            border-radius: 18px;
            margin: 1.4rem auto;
            box-shadow: 0 18px 32px var(--image-shadow);
        }

        hr {
            border: none;
            height: 1px;
            background: var(--hr);
            margin: 2rem 0;
        }

        mark {
            background: var(--mark-bg);
            padding: 0.05rem 0.25rem;
            border-radius: 0.3rem;
        }

        @media (max-width: 720px) {
            body {
                padding: 18px 12px 32px;
            }

            .markdown-body {
                padding: 28px 18px 36px;
                border-radius: 20px;
            }
        }
    </style>
    """
    }

    static let script = """
    <script>
        window.reviewMDScrollToAnchor = function(anchor) {
            const target = document.getElementById(anchor);
            if (!target) return false;
            target.scrollIntoView({ behavior: "smooth", block: "start" });
            return true;
        };

        document.querySelectorAll("pre > code[class*='language-']").forEach((codeBlock) => {
            const match = Array.from(codeBlock.classList).find((className) => className.startsWith("language-"));
            if (!match) return;
            codeBlock.parentElement.dataset.language = match.replace("language-", "").toUpperCase();
        });
    </script>
    """
}

private enum ExportHTMLTransformer {
    static func transform(_ bodyHTML: String) -> String {
        var html = bodyHTML

        html = html.replacingOccurrences(
            of: #"<a class="anchor-link"[^>]*>.*?</a>"#,
            with: "",
            options: .regularExpression
        )

        html = html.replacingOccurrences(
            of: #"<input type="checkbox" disabled="" checked="" ?/?>"#,
            with: #"<span class="task-checkbox checked">☑</span>"#,
            options: .regularExpression
        )

        html = html.replacingOccurrences(
            of: #"<input type="checkbox" disabled="" ?/?>"#,
            with: #"<span class="task-checkbox">☐</span>"#,
            options: .regularExpression
        )

        html = html.replacingOccurrences(of: "<aside class=\"callout\"", with: "<div class=\"callout\"")
        html = html.replacingOccurrences(of: "</aside>", with: "</div>")

        return html
    }
}

private enum ExportTheme {
    static func styleSheet(for theme: ReaderTheme) -> String {
        """
    <style>
        @page {
            size: A4;
            margin: 22mm 18mm 22mm 18mm;
        }

        html, body {
            margin: 0;
            padding: 0;
            color: \(theme.lightPalette.pageInk);
            background: #ffffff;
        }

        body {
            font: 12pt/1.65 "Times New Roman", "Songti SC", serif;
        }

        .doc-body {
            max-width: 100%;
        }

        .doc-body > :first-child {
            margin-top: 0;
        }

        h1, h2, h3, h4, h5, h6 {
            font-family: "Helvetica Neue", "PingFang SC", sans-serif;
            font-weight: 700;
            color: \(theme.lightPalette.pageInk);
            page-break-after: avoid;
            break-after: avoid;
        }

        h1 { font-size: 24pt; margin: 0 0 12pt; }
        h2 { font-size: 18pt; margin: 22pt 0 10pt; border-bottom: 1px solid \(theme.lightPalette.horizontalRule); padding-bottom: 4pt; }
        h3 { font-size: 15pt; margin: 18pt 0 8pt; }
        h4, h5, h6 { font-size: 12.5pt; margin: 14pt 0 6pt; }

        p, ul, ol, blockquote, table, pre, .callout {
            margin: 0 0 10pt;
        }

        ul, ol {
            padding-left: 20pt;
        }

        li {
            margin-bottom: 4pt;
        }

        .task-checkbox {
            font-family: "Helvetica Neue", "Arial Unicode MS", sans-serif;
            margin-right: 5pt;
        }

        .task-checkbox.checked {
            font-weight: 700;
        }

        blockquote, .callout {
            border-left: 3pt solid \(theme.lightPalette.blockquoteBorder);
            padding: 8pt 10pt;
            background: #f8fafc;
        }

        .callout-title {
            font-weight: 700;
            margin-bottom: 5pt;
            font-family: "Helvetica Neue", "PingFang SC", sans-serif;
        }

        code {
            font-family: "SF Mono", "Menlo", "Courier New", monospace;
            font-size: 10pt;
            background: \(theme.lightPalette.accentSoft);
            padding: 1pt 3pt;
            border-radius: 3pt;
        }

        pre {
            background: #f3f4f6;
            border: 1px solid \(theme.lightPalette.panelBorder);
            padding: 10pt;
            white-space: pre-wrap;
            word-break: break-word;
            font: 10pt/1.5 "SF Mono", "Menlo", "Courier New", monospace;
        }

        pre code {
            background: transparent;
            padding: 0;
        }

        table {
            width: 100%;
            border-collapse: collapse;
            table-layout: auto;
        }

        th, td {
            border: 1px solid #cbd5e1;
            padding: 6pt 8pt;
            vertical-align: top;
        }

        th {
            background: \(theme.lightPalette.accentSoft);
            font-weight: 700;
            font-family: "Helvetica Neue", "PingFang SC", sans-serif;
        }

        a {
            color: \(theme.lightPalette.accent);
            text-decoration: underline;
        }

        img {
            max-width: 100%;
            height: auto;
        }

        hr {
            border: none;
            border-top: 1px solid \(theme.lightPalette.horizontalRule);
            margin: 14pt 0;
        }

        mark {
            background: \(theme.lightPalette.markBackground);
        }
    </style>
    """
    }
}
