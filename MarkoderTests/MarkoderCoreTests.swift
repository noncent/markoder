import XCTest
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
    }

    func testWordAndReadingTime() {
        let words = Array(repeating: "word", count: 250).joined(separator: " ")
        let stats = DocumentStats.compute(from: words)
        XCTAssertEqual(stats.words, 250)
        XCTAssertEqual(stats.readingMinutes, 2) // ceil(250/200)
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
