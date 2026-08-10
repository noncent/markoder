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


