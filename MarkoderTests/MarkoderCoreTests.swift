import XCTest
import AppKit
@testable import Markoder

final class FrontMatterParserTests: XCTestCase {
    func testParsesTitleAndAuthor() {
        let md = """
        ---
        title: Sample Handbook
        author: nono
        ---

        # Hello
        """
        let result = FrontMatterParser.parse(md)
        XCTAssertEqual(result.metadata["title"], "Sample Handbook")
        XCTAssertEqual(result.metadata["author"], "nono")
        XCTAssertTrue(result.body.hasPrefix("# Hello"))
        XCTAssertNotNil(result.rawFrontMatter)
    }

    func testNoFrontMatterReturnsBody() {
        let md = "# Just a heading\n\nParagraph."
        let result = FrontMatterParser.parse(md)
        XCTAssertTrue(result.metadata.isEmpty)
        XCTAssertNil(result.rawFrontMatter)
        XCTAssertEqual(result.body, md)
    }

    func testUnclosedFenceLeavesDocumentUntouched() {
        let md = """
        ---
        title: Broken
        # Not closed
        """
        let result = FrontMatterParser.parse(md)
        XCTAssertTrue(result.metadata.isEmpty)
        XCTAssertEqual(result.body, md)
    }
}

final class AIMarkdownCleanupTests: XCTestCase {
    func testRemovesHorizontalRulesOutsideFences() {
        let input = """
        Intro

        ---

        ```swift
        // keep ---
        let x = 1
        ---
        ```

        ---
        """
        let options = AIMarkdownCleanup.Options(removeHorizontalRules: true, normalizeDashes: false, stripEmoji: false)
        let out = AIMarkdownCleanup.clean(input, options: options)
        XCTAssertFalse(out.hasPrefix("Intro\n\n---"))
        XCTAssertTrue(out.contains("// keep ---"))
        XCTAssertTrue(out.contains("```swift"))
        // Standalone HR after fence removed; fence-internal --- kept.
        XCTAssertTrue(out.contains("let x = 1\n---\n```"))
        XCTAssertFalse(out.hasSuffix("---"))
    }

    func testNormalizesDashesButSkipsCodeFence() {
        let input = """
        Smart—dash and –en

        ```
        keep—this
        ```
        """
        let options = AIMarkdownCleanup.Options(removeHorizontalRules: false, normalizeDashes: true, stripEmoji: false)
        let out = AIMarkdownCleanup.clean(input, options: options)
        XCTAssertTrue(out.contains("Smart-dash and -en"))
        XCTAssertTrue(out.contains("keep—this"))
    }

    func testInactiveOptionsAreNoOp() {
        let input = "Hello — world 😀"
        let options = AIMarkdownCleanup.Options()
        XCTAssertEqual(AIMarkdownCleanup.clean(input, options: options), input)
    }
}

final class DocumentStatsTests: XCTestCase {
    func testEmptyDocument() {
        let stats = DocumentStats.compute(from: "")
        XCTAssertEqual(stats.words, 0)
        XCTAssertEqual(stats.characters, 0)
        XCTAssertEqual(stats.readingMinutes, 0)
        XCTAssertEqual(stats.paragraphs, 0)
        XCTAssertEqual(stats.pageEstimate, 0)
    }

    func testWordAndReadingTime() {
        let words = Array(repeating: "word", count: 250).joined(separator: " ")
        let stats = DocumentStats.compute(from: words)
        XCTAssertEqual(stats.words, 250)
        XCTAssertEqual(stats.readingMinutes, 2) // ceil(250/200)
        XCTAssertEqual(stats.pageEstimate, 1)
    }

    func testParagraphsAndSentences() {
        let text = "Hello world. Second sentence.\n\nNew paragraph!"
        let stats = DocumentStats.compute(from: text)
        XCTAssertEqual(stats.paragraphs, 2)
        XCTAssertGreaterThanOrEqual(stats.sentences, 2)
    }

    func testExportNamingPrefersTitle() {
        let md = """
        ---
        title: My Cool Doc!
        ---

        Body
        """
        let name = ExportNaming.suggestedBaseName(markdown: md, fileURL: URL(fileURLWithPath: "/tmp/welcome.md"))
        XCTAssertEqual(name, "My Cool Doc!")
    }

    func testExportNamingFallsBackToFile() {
        let name = ExportNaming.suggestedBaseName(
            markdown: "# No front matter",
            fileURL: URL(fileURLWithPath: "/tmp/welcome.md")
        )
        XCTAssertEqual(name, "welcome")
    }

    func testSanitizeRemovesPathCharacters() {
        XCTAssertEqual(ExportNaming.sanitize("a/b:c"), "a-b-c")
    }
}

final class DocumentOutlineTests: XCTestCase {
    func testParsesATXHeadingsAndSkipsFences() {
        let md = """
        # Title

        ```
        # not a heading
        ```

        ## Section
        ### Deep
        """
        let headings = DocumentOutline.headings(in: md)
        XCTAssertEqual(headings.map(\.title), ["Title", "Section", "Deep"])
        XCTAssertEqual(headings.map(\.level), [1, 2, 3])
        XCTAssertEqual(headings[0].lineIndex, 0)
    }
}

final class LinkValidatorTests: XCTestCase {
    func testFindsEmptyAndRelativeLinks() {
        let md = """
        [ok](https://example.com)
        [broken](missing-file.md)
        [empty]()
        ![img](also-missing.png)
        """
        let dir = URL(fileURLWithPath: "/tmp")
        let problems = LinkValidator.problems(in: md, documentDirectory: dir)
        XCTAssertTrue(problems.contains { $0.kind == .empty })
        XCTAssertTrue(problems.contains { $0.isBrokenRelative && $0.url.contains("missing-file") })
        XCTAssertTrue(problems.contains { $0.isImage && $0.isBrokenRelative })
    }

    func testHTTPNotMarkedBrokenWithoutNetwork() {
        let md = "[site](https://example.com/nope)"
        let problems = LinkValidator.problems(in: md, documentDirectory: URL(fileURLWithPath: "/tmp"))
        XCTAssertTrue(problems.isEmpty)
    }
}

final class MarkdownFormattingTests: XCTestCase {
    func testSmartPasteURLWithSelection() {
        let pb = NSPasteboard.withUniqueName()
        defer { pb.releaseGlobally() }
        pb.clearContents()
        pb.setString("https://example.com/x", forType: .string)
        let result = MarkdownFormatting.smartPasteString(from: pb, selectedText: "docs")
        XCTAssertEqual(result, "[docs](https://example.com/x)")
    }

    func testSmartPasteBareURL() {
        let pb = NSPasteboard.withUniqueName()
        defer { pb.releaseGlobally() }
        pb.clearContents()
        pb.setString("https://example.com", forType: .string)
        let result = MarkdownFormatting.smartPasteString(from: pb, selectedText: "")
        XCTAssertEqual(result, "<https://example.com>")
    }

    func testFoldableBodyRange() {
        let md = """
        # Title

        Intro

        ## Section

        Body

        ## Next

        More
        """
        let headings = DocumentOutline.headings(in: md)
        let section = headings.first { $0.title == "Section" }!
        let range = MarkdownFormatting.foldableBodyRange(in: md, containingUTF16Offset: section.utf16Offset)
        XCTAssertNotNil(range)
        let folded = (md as NSString).substring(with: range!)
        XCTAssertTrue(folded.contains("Body"))
        XCTAssertFalse(folded.contains("## Next"))
    }

    func testExportTOCContainsHeadings() {
        let md = "# One\n\n## Two\n"
        let html = ExportTOC.html(from: md)
        XCTAssertTrue(html.contains("Contents"))
        XCTAssertTrue(html.contains("One"))
        XCTAssertTrue(html.contains("Two"))
    }
}

final class MarkdownPresentationTests: XCTestCase {
    func testRendersAllSupportedAlertsCaseInsensitively() {
        for kind in ["note", "TIP", "Important", "WARNING", "caution"] {
            var renderer = MarkdownHTMLRenderer()
            let html = renderer.renderDocument("> [!\(kind)]\n> Read this carefully.")
            XCTAssertTrue(html.contains("class=\"callout callout-\(kind.lowercased())\""), kind)
            XCTAssertTrue(html.contains("Read this carefully."), kind)
            XCTAssertFalse(html.contains("[!"), kind)
        }
    }

    func testUnknownAlertRemainsBlockquote() {
        var renderer = MarkdownHTMLRenderer()
        let html = renderer.renderDocument("> [!CUSTOM]\n> Keep the marker.")
        XCTAssertTrue(html.contains("<blockquote>"))
        XCTAssertTrue(html.contains("[!CUSTOM]"))
        XCTAssertFalse(html.contains("class=\"callout"))
    }

    func testStandaloneTitledImageBecomesEscapedFigure() {
        var renderer = MarkdownHTMLRenderer()
        let html = renderer.renderDocument("![Preview](preview.png \"Design & details\")")
        XCTAssertTrue(html.contains("<figure>"))
        XCTAssertTrue(html.contains("<figcaption>Design &amp; details</figcaption>"))
        XCTAssertTrue(html.contains("alt=\"Preview\""))
    }

    func testUntitledImageRemainsOrdinaryImage() {
        var renderer = MarkdownHTMLRenderer()
        let html = renderer.renderDocument("![Preview](preview.png)")
        XCTAssertTrue(html.contains("<p><img"))
        XCTAssertFalse(html.contains("<figure>"))
    }

    func testTableHasScrollableSemanticWrapper() {
        var renderer = MarkdownHTMLRenderer()
        let html = renderer.renderDocument("| A | B |\n|---|---|\n| 1 | 2 |")
        XCTAssertTrue(html.contains("class=\"table-scroll\""))
        XCTAssertTrue(html.contains("aria-label=\"Scrollable table\""))
        XCTAssertTrue(html.contains("<table>"))
    }

    func testLanguageCodeBlockHasLabelMetadata() {
        var renderer = MarkdownHTMLRenderer()
        let html = renderer.renderDocument("```Swift\nlet value = 1\n```")
        XCTAssertTrue(html.contains("<pre data-language=\"Swift\">"))
        XCTAssertTrue(html.contains("class=\"language-swift\""))
    }

    func testRelativeFigureImageResolvesAgainstDocumentDirectory() {
        let html = PreviewHTMLBuilder.build(
            bodyHTML: "<figure><img src=\"../Design/icon.png\" /></figure>",
            theme: .enterpriseClean,
            resourceBaseURL: nil,
            documentBaseURL: URL(fileURLWithPath: "/workspace/Samples", isDirectory: true)
        )
        XCTAssertTrue(html.contains("src=\"file:///workspace/Design/icon.png\""))
    }

    func testExistingRelativeImageIsEmbeddedForPreviewAndExport() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try Data([0x89, 0x50, 0x4E, 0x47]).write(to: directory.appendingPathComponent("sample.png"))

        let html = PreviewHTMLBuilder.build(
            bodyHTML: "<img src=\"sample.png\" />",
            theme: .enterpriseClean,
            resourceBaseURL: nil,
            documentBaseURL: directory
        )
        XCTAssertTrue(html.contains("src=\"data:image/png;base64,iVBORw==\""))
    }
}

@MainActor
final class ThemePresentationTests: XCTestCase {
    func testBuiltInThemeIDsAreUniqueAndComplete() {
        let ids = PreviewTheme.builtIn.map(\.id)
        XCTAssertEqual(ids.count, 13)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertTrue(ids.contains("enterprise"))
        XCTAssertTrue(ids.contains("minimal-report"))
        XCTAssertTrue(ids.contains("portfolio"))
    }

    func testThemeStoreFallbackRemainsBoardroom() {
        XCTAssertEqual(ThemeStore.theme(id: "missing-theme").id, PreviewTheme.enterpriseClean.id)
    }

    func testGlobalOverrideMigrationDefaults() {
        XCTAssertTrue(AppPreferences.globalOverridesDefault(storedValue: nil, hasLegacyPreviewSettings: true))
        XCTAssertFalse(AppPreferences.globalOverridesDefault(storedValue: nil, hasLegacyPreviewSettings: false))
        XCTAssertFalse(AppPreferences.globalOverridesDefault(storedValue: false, hasLegacyPreviewSettings: true))
    }

    func testPresetAndGlobalOverridePrecedence() {
        let preferences = AppPreferences.shared
        let oldTheme = preferences.selectedThemeID
        let oldOverride = preferences.useGlobalPreviewOverrides
        let oldSize = preferences.previewFontSize
        defer {
            preferences.selectedThemeID = oldTheme
            preferences.useGlobalPreviewOverrides = oldOverride
            preferences.previewFontSize = oldSize
        }

        preferences.selectedThemeID = "journal"
        preferences.previewFontSize = 22
        preferences.useGlobalPreviewOverrides = false
        XCTAssertEqual(preferences.resolvedTheme().fontSize, PreviewTheme.journal.fontSize)

        preferences.useGlobalPreviewOverrides = true
        XCTAssertEqual(preferences.resolvedTheme().fontSize, 22)
    }
}
