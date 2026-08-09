import Foundation

/// Lightweight document metrics for the status bar and unit tests.
struct DocumentStats: Equatable {
    let characters: Int
    let words: Int
    let readingMinutes: Int

    /// Average adult silent reading pace used for estimates.
    static let wordsPerMinute = 200

    static func compute(from text: String) -> DocumentStats {
        let characters = text.count
        let words = wordCount(in: text)
        let minutes = max(1, Int(ceil(Double(words) / Double(wordsPerMinute))))
        // Empty docs report 0 minutes.
        let readingMinutes = words == 0 ? 0 : minutes
        return DocumentStats(characters: characters, words: words, readingMinutes: readingMinutes)
    }

    var statusLine: String {
        let number = NumberFormatter()
        number.numberStyle = .decimal
        let w = number.string(from: NSNumber(value: words)) ?? "\(words)"
        let c = number.string(from: NSNumber(value: characters)) ?? "\(characters)"
        if words == 0 {
            return "0 words · 0 chars"
        }
        let read = readingMinutes <= 1 ? "~1 min" : "~\(readingMinutes) min"
        return "\(w) words · \(c) chars · \(read)"
    }

    private static func wordCount(in text: String) -> Int {
        var count = 0
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: [.byWords, .substringNotRequired]) { _, _, _, _ in
            count += 1
        }
        return count
    }
}

enum ExportNaming {
    /// Prefer front-matter title; fall back to file basename or "document".
    static func suggestedBaseName(markdown: String, fileURL: URL?) -> String {
        let parsed = FrontMatterParser.parse(markdown)
        if let title = parsed.metadata["title"], !title.isEmpty {
            let sanitized = sanitize(title)
            if !sanitized.isEmpty { return sanitized }
        }
        if let fileURL {
            return fileURL.deletingPathExtension().lastPathComponent
        }
        return "document"
    }

    static func sanitize(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
            .union(.newlines)
            .union(.controlCharacters)
        s = s.components(separatedBy: invalid).joined(separator: "-")
        while s.contains("--") {
            s = s.replacingOccurrences(of: "--", with: "-")
        }
        s = s.trimmingCharacters(in: CharacterSet(charactersIn: "-. "))
        if s.count > 80 {
            s = String(s.prefix(80)).trimmingCharacters(in: CharacterSet(charactersIn: "-. "))
        }
        return s
    }
}
