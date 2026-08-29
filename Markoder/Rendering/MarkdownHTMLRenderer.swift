import Foundation
import Markdown

struct FrontMatterResult {
    let body: String
    let metadata: [String: String]
    let rawFrontMatter: String?
}

enum FrontMatterParser {
    static func parse(_ markdown: String) -> FrontMatterResult {
        guard markdown.hasPrefix("---") else {
            return FrontMatterResult(body: markdown, metadata: [:], rawFrontMatter: nil)
        }
        let lines = markdown.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.first == "---" else {
            return FrontMatterResult(body: markdown, metadata: [:], rawFrontMatter: nil)
        }
        var endIndex: Int?
        for i in 1..<lines.count where lines[i] == "---" {
            endIndex = i
            break
        }
        guard let end = endIndex else {
            return FrontMatterResult(body: markdown, metadata: [:], rawFrontMatter: nil)
        }
        var metadata: [String: String] = [:]
        for line in lines[1..<end] {
            let parts = line.split(separator: ":", maxSplits: 1).map(String.init)
            if parts.count == 2 {
                metadata[parts[0].trimmingCharacters(in: .whitespaces)] =
                    parts[1].trimmingCharacters(in: .whitespaces)
            }
        }
        let raw = lines[0...end].joined(separator: "\n")
        let body = lines[(end + 1)...].joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return FrontMatterResult(body: body, metadata: metadata, rawFrontMatter: raw)
    }
}

enum HTMLEscape {
    static func escape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}

struct MarkdownHTMLRenderer: MarkupVisitor {
    typealias Result = String

    private var inTableHead = false

    private mutating func renderChildren(_ markup: Markup) -> String {
        var html = ""
        for child in markup.children {
            html += visit(child)
        }
        return html
    }

    mutating func defaultVisit(_ markup: Markup) -> String {
        renderChildren(markup)
    }

    mutating func visitDocument(_ document: Document) -> String {
        renderChildren(document)
    }

    mutating func visitParagraph(_ paragraph: Paragraph) -> String {
        if paragraph.childCount == 1,
           let image = paragraph.child(at: 0) as? Image,
           let caption = image.title?.trimmingCharacters(in: .whitespacesAndNewlines),
           !caption.isEmpty {
            return renderFigure(image, caption: caption)
        }
        return "<p>\(renderChildren(paragraph))</p>\n"
    }

    mutating func visitHeading(_ heading: Heading) -> String {
        let level = max(1, min(6, heading.level))
        return "<h\(level)>\(renderChildren(heading))</h\(level)>\n"
    }

    mutating func visitText(_ text: Text) -> String {
        HTMLEscape.escape(text.string)
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) -> String {
        "<code>\(HTMLEscape.escape(inlineCode.code))</code>"
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) -> String {
        let language = codeBlock.language?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let code = HTMLEscape.escape(codeBlock.code)
        if language.lowercased() == "mermaid" {
            return "<div class=\"mermaid\">\(code)</div>\n"
        }
        guard !language.isEmpty else {
            return "<pre><code>\(code)</code></pre>\n"
        }
        let languageID = language.lowercased()
            .map { $0.isLetter || $0.isNumber || $0 == "+" || $0 == "-" ? $0 : "-" }
        let langClass = String(languageID)
        let label = HTMLEscape.escape(language)
        return "<pre data-language=\"\(label)\"><code class=\"language-\(langClass)\">\(code)</code></pre>\n"
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> String {
        let content = renderChildren(blockQuote)
        guard let alert = parseAlert(from: content) else {
            return "<blockquote>\(content)</blockquote>\n"
        }
        return """
        <aside class="callout callout-\(alert.kind)" role="note">
        <div class="callout-title">\(alert.title)</div>
        \(alert.body)
        </aside>

        """
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> String {
        "<hr />\n"
    }

    mutating func visitListItem(_ listItem: ListItem) -> String {
        var checkbox = ""
        if let c = listItem.checkbox {
            let checked = c == .checked ? " checked" : ""
            checkbox = "<input type=\"checkbox\" disabled\(checked) /> "
        }
        return "<li>\(checkbox)\(renderChildren(listItem))</li>\n"
    }

    mutating func visitUnorderedList(_ unorderedList: UnorderedList) -> String {
        "<ul>\n\(renderChildren(unorderedList))</ul>\n"
    }

    mutating func visitOrderedList(_ orderedList: OrderedList) -> String {
        let start = orderedList.startIndex
        let startAttr = start == 1 ? "" : " start=\"\(start)\""
        return "<ol\(startAttr)>\n\(renderChildren(orderedList))</ol>\n"
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) -> String {
        "<em>\(renderChildren(emphasis))</em>"
    }

    mutating func visitStrong(_ strong: Strong) -> String {
        "<strong>\(renderChildren(strong))</strong>"
    }

    mutating func visitStrikethrough(_ strikethrough: Strikethrough) -> String {
        "<del>\(renderChildren(strikethrough))</del>"
    }

    mutating func visitLink(_ link: Link) -> String {
        let href = HTMLEscape.escape(link.destination ?? "")
        let title = link.title.map { " title=\"\(HTMLEscape.escape($0))\"" } ?? ""
        return "<a href=\"\(href)\"\(title)>\(renderChildren(link))</a>"
    }

    mutating func visitImage(_ image: Image) -> String {
        let src = HTMLEscape.escape(image.source ?? "")
        let alt = HTMLEscape.escape(image.plainText)
        let title = image.title.map { " title=\"\(HTMLEscape.escape($0))\"" } ?? ""
        return "<img src=\"\(src)\" alt=\"\(alt)\"\(title) />"
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) -> String {
        "<br />\n"
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) -> String {
        "\n"
    }

    mutating func visitHTMLBlock(_ html: HTMLBlock) -> String {
        html.rawHTML + "\n"
    }

    mutating func visitInlineHTML(_ inlineHTML: InlineHTML) -> String {
        inlineHTML.rawHTML
    }

    mutating func visitTable(_ table: Table) -> String {
        var html = "<div class=\"table-scroll\" role=\"region\" aria-label=\"Scrollable table\" tabindex=\"0\">\n<table>\n"
        html += visit(table.head)
        html += visit(table.body)
        html += "</table>\n</div>\n"
        return html
    }

    mutating func visitTableHead(_ tableHead: Table.Head) -> String {
        inTableHead = true
        defer { inTableHead = false }
        return "<thead>\n\(renderChildren(tableHead))</thead>\n"
    }

    mutating func visitTableBody(_ tableBody: Table.Body) -> String {
        "<tbody>\n\(renderChildren(tableBody))</tbody>\n"
    }

    mutating func visitTableRow(_ tableRow: Table.Row) -> String {
        "<tr>\(renderChildren(tableRow))</tr>\n"
    }

    mutating func visitTableCell(_ tableCell: Table.Cell) -> String {
        let tag = inTableHead ? "th" : "td"
        return "<\(tag)>\(renderChildren(tableCell))</\(tag)>"
    }

    mutating func visitSymbolLink(_ symbolLink: SymbolLink) -> String {
        "<code>\(HTMLEscape.escape(symbolLink.destination ?? ""))</code>"
    }

    mutating func renderDocument(_ markdown: String) -> String {
        visit(Document(parsing: markdown))
    }

    private func renderFigure(_ image: Image, caption: String) -> String {
        let src = HTMLEscape.escape(image.source ?? "")
        let alt = HTMLEscape.escape(image.plainText)
        let safeCaption = HTMLEscape.escape(caption)
        return """
        <figure>
        <img src="\(src)" alt="\(alt)" title="\(safeCaption)" />
        <figcaption>\(safeCaption)</figcaption>
        </figure>

        """
    }

    private func parseAlert(from html: String) -> (kind: String, title: String, body: String)? {
        let pattern = #"^\s*<p>\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s*(?:\n|<br\s*/?>)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        guard let match = regex.firstMatch(in: html, range: range),
              match.range.location != NSNotFound,
              let kindRange = Range(match.range(at: 1), in: html) else {
            return nil
        }
        let title = String(html[kindRange]).uppercased()
        let body = regex.stringByReplacingMatches(in: html, range: range, withTemplate: "<p>")
            .replacingOccurrences(of: "<p></p>\n", with: "")
        return (title.lowercased(), title.capitalized, body)
    }
}

struct MarkdownRenderService {
    struct Output {
        let bodyHTML: String
        let fullHTML: String
        let frontMatterHTML: String?
        let metadata: [String: String]
    }

    static func render(
        markdown: String,
        theme: PreviewTheme,
        showFrontMatter: Bool,
        ignoreFrontMatter: Bool,
        resourceBaseURL: URL?,
        documentBaseURL: URL? = nil,
        embedRuntime: Bool = false
    ) -> Output {
        let parsedFM = FrontMatterParser.parse(markdown)
        let prepared = MarkdownTransformPipeline.apply(markdown)
        let parsed = FrontMatterParser.parse(prepared)
        let source = parsed.rawFrontMatter != nil ? parsed.body : prepared

        var renderer = MarkdownHTMLRenderer()
        let bodyHTML = renderer.renderDocument(source)

        var frontMatterHTML: String?
        if showFrontMatter && !ignoreFrontMatter, !parsedFM.metadata.isEmpty {
            let rows = parsedFM.metadata
                .sorted { $0.key < $1.key }
                .map { "<tr><th>\(HTMLEscape.escape($0.key))</th><td>\(HTMLEscape.escape($0.value))</td></tr>" }
                .joined()
            frontMatterHTML = """
            <aside class="front-matter">
              <h2>Front Matter</h2>
              <table>\(rows)</table>
            </aside>
            """
        }

        let full = PreviewHTMLBuilder.build(
            bodyHTML: (frontMatterHTML ?? "") + bodyHTML,
            theme: theme,
            resourceBaseURL: resourceBaseURL,
            documentBaseURL: documentBaseURL,
            exportMode: .screen,
            embedRuntime: embedRuntime
        )

        return Output(
            bodyHTML: bodyHTML,
            fullHTML: full,
            frontMatterHTML: frontMatterHTML,
            metadata: parsedFM.metadata
        )
    }
}
