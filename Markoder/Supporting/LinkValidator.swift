import Foundation

enum MarkdownLinkKind: String, Equatable {
    case http
    case relative
    case empty
    case other
}

struct MarkdownLinkHit: Identifiable, Equatable {
    let id: String
    let text: String
    let url: String
    let isImage: Bool
    let kind: MarkdownLinkKind
    let lineIndex: Int
    var isBrokenRelative: Bool
}

enum LinkValidator {
    /// Scan `[text](url)` and `![alt](url)`. No network requests.
    static func scan(_ markdown: String, documentDirectory: URL?) -> [MarkdownLinkHit] {
        let pattern = #"(!)?\[([^\]]*)\]\(([^)]*)\)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = markdown as NSString
        let full = NSRange(location: 0, length: ns.length)
        var hits: [MarkdownLinkHit] = []

        regex.enumerateMatches(in: markdown, options: [], range: full) { match, _, _ in
            guard let match, match.numberOfRanges >= 4 else { return }
            let isImage = match.range(at: 1).location != NSNotFound
            let text = ns.substring(with: match.range(at: 2))
            let url = ns.substring(with: match.range(at: 3)).trimmingCharacters(in: .whitespacesAndNewlines)
            let lineIndex = lineNumber(for: match.range.location, in: ns)
            let kind = classify(url)
            let broken = isBrokenRelative(url: url, kind: kind, documentDirectory: documentDirectory)
            hits.append(
                MarkdownLinkHit(
                    id: "\(match.range.location)-\(url)",
                    text: text,
                    url: url,
                    isImage: isImage,
                    kind: kind,
                    lineIndex: lineIndex,
                    isBrokenRelative: broken
                )
            )
        }
        return hits
    }

    static func problems(in markdown: String, documentDirectory: URL?) -> [MarkdownLinkHit] {
        scan(markdown, documentDirectory: documentDirectory).filter { hit in
            hit.kind == .empty || hit.isBrokenRelative
        }
    }

    private static func classify(_ url: String) -> MarkdownLinkKind {
        if url.isEmpty { return .empty }
        let lower = url.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") { return .http }
        if lower.hasPrefix("mailto:") || lower.hasPrefix("#") || lower.hasPrefix("data:") { return .other }
        return .relative
    }

    private static func isBrokenRelative(url: String, kind: MarkdownLinkKind, documentDirectory: URL?) -> Bool {
        guard kind == .relative else { return false }
        guard let documentDirectory else { return false }
        let cleaned = url.split(separator: "#", maxSplits: 1).first.map(String.init) ?? url
        guard !cleaned.isEmpty else { return false }
        if cleaned.hasPrefix("/") {
            return !FileManager.default.fileExists(atPath: cleaned)
        }
        let resolved = documentDirectory.appendingPathComponent(cleaned).standardizedFileURL
        return !FileManager.default.fileExists(atPath: resolved.path)
    }

    private static func lineNumber(for utf16Offset: Int, in ns: NSString) -> Int {
        var line = 0
        var idx = 0
        while idx < utf16Offset && idx < ns.length {
            let ch = ns.character(at: idx)
            if ch == 10 { line += 1 } // \n
            idx += 1
        }
        return line
    }
}
