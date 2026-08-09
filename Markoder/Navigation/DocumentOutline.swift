import Foundation

struct OutlineHeading: Identifiable, Equatable {
    let id: String
    let level: Int
    let title: String
    /// 0-based line index in the source Markdown.
    let lineIndex: Int
    /// UTF-16 offset of the heading line start (for NSTextView selection).
    let utf16Offset: Int
}

enum DocumentOutline {
    /// Parse ATX headings (`#`…`######`), skipping fenced code blocks.
    static func headings(in markdown: String) -> [OutlineHeading] {
        var results: [OutlineHeading] = []
        var fenceMarker: Character?
        var utf16Offset = 0
        let lines = markdown.split(separator: "\n", omittingEmptySubsequences: false)

        for (lineIndex, lineSub) in lines.enumerated() {
            let line = String(lineSub)
            defer { utf16Offset += (line as NSString).length + (lineIndex < lines.count - 1 ? 1 : 0) }

            if let marker = fenceMarker {
                if isFenceLine(line, marker: marker) {
                    fenceMarker = nil
                }
                continue
            }
            if let marker = openingFenceMarker(line) {
                fenceMarker = marker
                continue
            }

            guard let match = atxHeading(line) else { continue }
            let slug = slugify(match.title, fallbackIndex: results.count)
            results.append(
                OutlineHeading(
                    id: "\(lineIndex)-\(slug)",
                    level: match.level,
                    title: match.title,
                    lineIndex: lineIndex,
                    utf16Offset: utf16Offset
                )
            )
        }
        return results
    }

    private static func atxHeading(_ line: String) -> (level: Int, title: String)? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("#") else { return nil }
        var level = 0
        for ch in trimmed {
            if ch == "#" { level += 1 } else { break }
        }
        guard (1...6).contains(level) else { return nil }
        let rest = trimmed.dropFirst(level)
        guard rest.first == " " || rest.first == "\t" || rest.isEmpty else { return nil }
        var title = String(rest).trimmingCharacters(in: .whitespaces)
        while title.hasSuffix("#") {
            title = String(title.dropLast()).trimmingCharacters(in: .whitespaces)
        }
        guard !title.isEmpty else { return nil }
        return (level, title)
    }

    private static func openingFenceMarker(_ line: String) -> Character? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("```") { return "`" }
        if trimmed.hasPrefix("~~~") { return "~" }
        return nil
    }

    private static func isFenceLine(_ line: String, marker: Character) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let fence = String(repeating: String(marker), count: 3)
        return trimmed.hasPrefix(fence)
    }

    static func slugify(_ title: String, fallbackIndex: Int) -> String {
        let lowered = title.lowercased()
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "- "))
        let filtered = lowered.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }
        var slug = String(filtered)
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "--", with: "-")
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        if slug.isEmpty { slug = "heading-\(fallbackIndex)" }
        return slug
    }
}
