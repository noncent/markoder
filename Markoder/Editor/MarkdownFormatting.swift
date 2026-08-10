import Foundation
import AppKit

enum MarkdownFormatAction: String, Equatable {
    case bold
    case italic
    case code
    case link
    case bulletList
    case numberedList
    case foldSection
    case unfoldAll
}

enum MarkdownFormatting {
    /// Wrap selection (or insert placeholder) with Markdown markers.
    static func apply(_ action: MarkdownFormatAction, to textView: NSTextView) {
        switch action {
        case .bold:
            wrap(textView, left: "**", right: "**", emptyPlaceholder: "bold")
        case .italic:
            wrap(textView, left: "*", right: "*", emptyPlaceholder: "italic")
        case .code:
            wrap(textView, left: "`", right: "`", emptyPlaceholder: "code")
        case .link:
            insertLink(textView)
        case .bulletList:
            prefixLines(textView, prefix: "- ")
        case .numberedList:
            prefixLines(textView, prefix: "1. ")
        case .foldSection, .unfoldAll:
            break
        }
    }

    static func wrap(_ textView: NSTextView, left: String, right: String, emptyPlaceholder: String) {
        let selected = textView.selectedRange()
        let ns = textView.string as NSString
        let selectedText = ns.substring(with: selected)
        let replacement: String
        let cursor: NSRange
        if selected.length == 0 {
            replacement = left + emptyPlaceholder + right
            cursor = NSRange(location: selected.location + (left as NSString).length, length: (emptyPlaceholder as NSString).length)
        } else if selectedText.hasPrefix(left), selectedText.hasSuffix(right), selectedText.count > left.count + right.count {
            let inner = String(selectedText.dropFirst(left.count).dropLast(right.count))
            replacement = inner
            cursor = NSRange(location: selected.location, length: (inner as NSString).length)
        } else {
            replacement = left + selectedText + right
            cursor = NSRange(location: selected.location + (left as NSString).length, length: selected.length)
        }
        replace(textView, range: selected, with: replacement, select: cursor)
    }

    static func insertLink(_ textView: NSTextView) {
        let selected = textView.selectedRange()
        let ns = textView.string as NSString
        let selectedText = ns.substring(with: selected)
        let label = selectedText.isEmpty ? "title" : selectedText
        let replacement = "[\(label)](url)"
        let urlStart = selected.location + (label as NSString).length + 3 // `[` + label + `](`
        replace(
            textView,
            range: selected,
            with: replacement,
            select: NSRange(location: urlStart, length: 3)
        )
    }

    static func prefixLines(_ textView: NSTextView, prefix: String) {
        let selected = textView.selectedRange()
        let ns = textView.string as NSString
        let lineRange = ns.lineRange(for: selected)
        let block = ns.substring(with: lineRange)
        let lines = block.split(separator: "\n", omittingEmptySubsequences: false)
        let rewritten = lines.map { line -> String in
            let s = String(line)
            let trimmed = s.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { return s }
            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.range(of: #"^\d+\.\s"#, options: .regularExpression) != nil {
                return s
            }
            let leading = s.prefix { $0 == " " || $0 == "\t" }
            return String(leading) + prefix + s.dropFirst(leading.count)
        }.joined(separator: "\n")
        let endsWithNewline = block.hasSuffix("\n")
        let final = endsWithNewline && !rewritten.hasSuffix("\n") ? rewritten + "\n" : rewritten
        replace(textView, range: lineRange, with: final, select: NSRange(location: lineRange.location, length: (final as NSString).length))
    }

    static func replace(_ textView: NSTextView, range: NSRange, with string: String, select: NSRange) {
        guard textView.shouldChangeText(in: range, replacementString: string) else { return }
        textView.replaceCharacters(in: range, with: string)
        textView.didChangeText()
        textView.setSelectedRange(select)
    }

    /// Smart paste: bare URL + selection → `[selection](url)`; bare URL alone → `<url>` or `[url](url)`.
    static func smartPasteString(from pasteboard: NSPasteboard, selectedText: String) -> String? {
        if let url = pasteboard.string(forType: .URL)
            ?? pasteboard.string(forType: .string).flatMap({ bareURL(from: $0) }) {
            let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
            guard isLikelyURL(trimmed) else { return nil }
            if selectedText.isEmpty {
                return "<\(trimmed)>"
            }
            return "[\(selectedText)](\(trimmed))"
        }
        if let html = pasteboard.string(forType: .html), let md = htmlToSimpleMarkdown(html) {
            return md
        }
        return nil
    }

    static func bareURL(from string: String) -> String? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.contains(where: { $0.isWhitespace || $0.isNewline }) else { return nil }
        return isLikelyURL(trimmed) ? trimmed : nil
    }

    static func isLikelyURL(_ string: String) -> Bool {
        let lower = string.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") || lower.hasPrefix("mailto:") {
            return true
        }
        if lower.hasPrefix("www."), lower.contains(".") {
            return true
        }
        return false
    }

    /// Minimal HTML → Markdown for common paste cases (links + plain text).
    static func htmlToSimpleMarkdown(_ html: String) -> String? {
        guard html.contains("<a "),
              let regex = try? NSRegularExpression(
                pattern: #"<a[^>]+href=["']([^"']+)["'][^>]*>(.*?)</a>"#,
                options: [.caseInsensitive, .dotMatchesLineSeparators]
              )
        else { return nil }
        let ns = html as NSString
        let matches = regex.matches(in: html, options: [], range: NSRange(location: 0, length: ns.length))
        guard matches.count == 1, let match = matches.first, match.numberOfRanges >= 3 else { return nil }
        let href = ns.substring(with: match.range(at: 1))
        let label = stripTags(ns.substring(with: match.range(at: 2))).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !href.isEmpty else { return nil }
        let text = label.isEmpty ? href : label
        return "[\(text)](\(href))"
    }

    private static func stripTags(_ value: String) -> String {
        value.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
    }

    /// Character range of body under the ATX heading that contains `utf16Offset` (exclusive of heading line).
    static func foldableBodyRange(in markdown: String, containingUTF16Offset offset: Int) -> NSRange? {
        let headings = DocumentOutline.headings(in: markdown)
        guard !headings.isEmpty else { return nil }
        let ns = markdown as NSString
        guard let heading = headings.last(where: { $0.utf16Offset <= offset }) else { return nil }
        let headingIndex = headings.firstIndex(of: heading)!
        let startLine = heading.lineIndex + 1
        var endLineExclusive = markdown.split(separator: "\n", omittingEmptySubsequences: false).count
        if let peer = headings[(headingIndex + 1)...].first(where: { $0.level <= heading.level }) {
            endLineExclusive = peer.lineIndex
        }
        guard startLine < endLineExclusive else { return nil }

        var start = 0
        var line = 0
        let lines = markdown.split(separator: "\n", omittingEmptySubsequences: false)
        while line < startLine, line < lines.count {
            start += (String(lines[line]) as NSString).length + (line < lines.count - 1 ? 1 : 0)
            line += 1
        }
        var end = start
        while line < endLineExclusive, line < lines.count {
            end += (String(lines[line]) as NSString).length + (line < lines.count - 1 ? 1 : 0)
            line += 1
        }
        let length = max(0, end - start)
        guard length > 0, NSMaxRange(NSRange(location: start, length: length)) <= ns.length else { return nil }
        return NSRange(location: start, length: length)
    }
}

enum ExportTOC {
    /// HTML table of contents from ATX headings (for export).
    static func html(from markdown: String) -> String {
        let headings = DocumentOutline.headings(in: markdown)
        guard !headings.isEmpty else { return "" }
        var items: [String] = []
        for heading in headings {
            let indent = max(0, heading.level - 1) * 12
            let slug = DocumentOutline.slugify(heading.title, fallbackIndex: items.count)
            items.append(
                """
                <li style="margin-left:\(indent)px"><a href="#\(HTMLEscape.escape(slug))">\(HTMLEscape.escape(heading.title))</a></li>
                """
            )
        }
        return """
        <nav class="markoder-toc" aria-label="Table of contents">
          <h2>Contents</h2>
          <ul>
        \(items.joined(separator: "\n"))
          </ul>
        </nav>
        """
    }
}

enum PDFPaperSize: String, CaseIterable, Identifiable {
    case a4
    case letter

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .a4: return "A4"
        case .letter: return "US Letter"
        }
    }

    /// Size in points (72 dpi).
    var pointSize: NSSize {
        switch self {
        case .a4: return NSSize(width: 595.28, height: 841.89)
        case .letter: return NSSize(width: 612, height: 792)
        }
    }
}
