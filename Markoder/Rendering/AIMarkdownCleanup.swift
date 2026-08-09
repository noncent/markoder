import Foundation

/// Shared AI-markdown cleanup used by the preview/export transform pipeline and the editor Clean command.
enum AIMarkdownCleanup {
    struct Options: Equatable {
        var removeHorizontalRules: Bool = false
        var normalizeDashes: Bool = false
        var stripEmoji: Bool = false

        var isActive: Bool {
            removeHorizontalRules || normalizeDashes || stripEmoji
        }
    }

    /// Apply selected cleanups. Fenced code blocks (``` / ~~~) are left unchanged.
    static func clean(_ markdown: String, options: Options) -> String {
        guard options.isActive else { return markdown }

        var result: [String] = []
        result.reserveCapacity(markdown.split(separator: "\n", omittingEmptySubsequences: false).count)

        var fenceMarker: Character? = nil
        let lines = markdown.split(separator: "\n", omittingEmptySubsequences: false)

        for lineSub in lines {
            let line = String(lineSub)

            if let marker = fenceMarker {
                result.append(line)
                if isFenceLine(line, marker: marker) {
                    fenceMarker = nil
                }
                continue
            }

            if let marker = openingFenceMarker(line) {
                fenceMarker = marker
                result.append(line)
                continue
            }

            var out = line
            if options.removeHorizontalRules, isHorizontalRule(out) {
                continue
            }
            if options.normalizeDashes {
                out = normalizeDashes(out)
            }
            if options.stripEmoji {
                out = stripEmojiAndIcons(out)
            }
            result.append(out)
        }

        return result.joined(separator: "\n")
    }

    // MARK: - Line helpers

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

    /// CommonMark-style thematic break: optional indent + 3+ of -, *, or _.
    private static func isHorizontalRule(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return false }
        let pattern = #"^ {0,3}(-{3,}|\*{3,}|_{3,})\s*$"#
        return trimmed.range(of: pattern, options: .regularExpression) != nil
    }

    private static func normalizeDashes(_ line: String) -> String {
        line
            .replacingOccurrences(of: "\u{2014}", with: "-") // em dash —
            .replacingOccurrences(of: "\u{2013}", with: "-") // en dash –
            .replacingOccurrences(of: "\u{2212}", with: "-") // minus −
    }

    private static func stripEmojiAndIcons(_ line: String) -> String {
        var scalars: [Unicode.Scalar] = []
        scalars.reserveCapacity(line.unicodeScalars.count)
        for scalar in line.unicodeScalars {
            if shouldStrip(scalar) { continue }
            scalars.append(scalar)
        }
        var cleaned = String(String.UnicodeScalarView(scalars))
        // Collapse leftover double spaces from removed icons (not leading indent).
        while cleaned.contains("  ") {
            cleaned = cleaned.replacingOccurrences(of: "  ", with: " ")
        }
        return cleaned
    }

    private static func shouldStrip(_ scalar: Unicode.Scalar) -> Bool {
        let v = scalar.value
        // Variation selectors / ZWJ used in emoji sequences
        if v == 0x200D || (0xFE00...0xFE0F).contains(v) { return true }
        // Skin tones
        if (0x1F3FB...0x1F3FF).contains(v) { return true }
        // Dingbats + misc symbols often used as "icons"
        if (0x2600...0x27BF).contains(v) { return true }
        // Supplemental symbols / emoji blocks
        if (0x1F300...0x1FAFF).contains(v) { return true }
        if (0x1F000...0x1F02F).contains(v) { return true }
        // Regional indicators (flags)
        if (0x1F1E6...0x1F1FF).contains(v) { return true }
        // Prefer presentation emoji
        if scalar.properties.isEmojiPresentation { return true }
        if scalar.properties.isEmoji && v >= 0x1F300 { return true }
        return false
    }
}

/// Live prefs-backed transform for preview / PDF / HTML export.
struct AIMarkdownCleanupTransform: MarkdownTransform {
    func transform(_ markdown: String) -> String {
        let options = AIMarkdownCleanup.Options(
            removeHorizontalRules: UserDefaults.standard.object(forKey: "cleanupRemoveHorizontalRules") as? Bool ?? false,
            normalizeDashes: UserDefaults.standard.object(forKey: "cleanupNormalizeDashes") as? Bool ?? false,
            stripEmoji: UserDefaults.standard.object(forKey: "cleanupStripEmoji") as? Bool ?? false
        )
        return AIMarkdownCleanup.clean(markdown, options: options)
    }
}
