import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static var markdown: UTType {
        UTType(filenameExtension: "md")
            ?? UTType(importedAs: "net.daringfireball.markdown")
    }
}

struct MarkdownDocument: FileDocument, Equatable {
    static var readableContentTypes: [UTType] {
        [.markdown, .plainText, .text, .data]
    }
    static var writableContentTypes: [UTType] { [.markdown, .plainText] }

    var text: String

    init(text: String = Self.defaultTemplate) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        if let string = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .utf16)
            ?? String(data: data, encoding: .isoLatin1) {
            text = string
        } else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = Data(text.utf8)
        return .init(regularFileWithContents: data)
    }

    static let defaultTemplate = """
    ---
    title: Untitled
    author: Markoder
    ---

    # Welcome to Markoder

    Enterprise Markdown editor with live preview, themes, Mermaid, and math.

    ## Features

    - **Bold**, *italic*, ~~strikethrough~~
    - `inline code` and fenced blocks
    - Tables, task lists, and blockquotes
    - Mermaid diagrams and KaTeX math

    ### Task list

    - [x] Open a Markdown file
    - [ ] Export to PDF (A4)

    ### Table

    | Feature | Status |
    |---------|--------|
    | Preview | Ready  |
    | Themes  | Ready  |
    | Export  | Ready  |

    ### Code

    ```swift
    struct Markoder {
        let ready = true
    }
    ```

    ### Mermaid

    ```mermaid
    graph TD
        A[Start] --> B[Edit Markdown]
        B --> C[Live Preview]
        C --> D[Export PDF]
    ```

    ### Math

    Inline: $E = mc^2$

    Block:

    $$
    \\int_0^1 x^2 \\, dx = \\frac{1}{3}
    $$
    """
}
