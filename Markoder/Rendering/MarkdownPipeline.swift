import Foundation
import Markdown

enum MarkdownPipeline {
    static func htmlBody(from markdown: String) -> String {
        var renderer = MarkdownHTMLRenderer()
        return renderer.renderDocument(markdown)
    }
}
