import Foundation

/// Lightweight document metrics for the status bar and unit tests.
struct DocumentStats: Equatable {
    let characters: Int
    let words: Int
    let paragraphs: Int
    let sentences: Int
    let readingMinutes: Int
    let pageEstimate: Int

    static let wordsPerMinute = 200
    static let wordsPerPage = 250

    static func compute(from text: String) -> DocumentStats {
        let characters = text.count
        let words = wordCount(in: text)
        let paragraphs = paragraphCount(in: text)
        let sentences = sentenceCount(in: text)
        let readingMinutes = words == 0 ? 0 : max(1, Int(ceil(Double(words) / Double(wordsPerMinute))))
        let pageEstimate = words == 0 ? 0 : max(1, Int(ceil(Double(words) / Double(wordsPerPage))))
        return DocumentStats(
            characters: characters,
            words: words,
            paragraphs: paragraphs,
            sentences: sentences,
            readingMinutes: readingMinutes,
            pageEstimate: pageEstimate
        )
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
        let pages = pageEstimate <= 1 ? "~1 pg" : "~\(pageEstimate) pg"
        return "\(w) words · \(c) chars · \(read) · \(pages)"
    }

    private static func wordCount(in text: String) -> Int {
        var count = 0
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: [.byWords, .substringNotRequired]) { _, _, _, _ in
            count += 1
        }
        return count
    }

    private static func paragraphCount(in text: String) -> Int {
        let parts = text.components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return parts.count
    }

    private static func sentenceCount(in text: String) -> Int {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        var count = 0
        trimmed.enumerateSubstrings(in: trimmed.startIndex..<trimmed.endIndex, options: [.bySentences, .localized]) { substring, _, _, _ in
            guard let substring else { return }
            if substring.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return }
            count += 1
        }
        if count > 0 { return count }
        // Fallback when Foundation returns no sentence breaks.
        let terminators = CharacterSet(charactersIn: ".!?。！？")
        let parts = trimmed.components(separatedBy: terminators)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return max(1, parts.count)
    }
}

enum ExportNaming {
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
