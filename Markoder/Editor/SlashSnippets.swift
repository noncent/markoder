import Foundation

struct SlashSnippet: Identifiable, Equatable {
    let id: String
    let title: String
    let detail: String
    let insertion: String
    /// Characters to move caret backward from end of insertion (place inside fences, etc.).
    let cursorBack: Int

    static let all: [SlashSnippet] = [
        SlashSnippet(id: "h1", title: "Heading 1", detail: "# Title", insertion: "# ", cursorBack: 0),
        SlashSnippet(id: "h2", title: "Heading 2", detail: "## Title", insertion: "## ", cursorBack: 0),
        SlashSnippet(id: "h3", title: "Heading 3", detail: "### Title", insertion: "### ", cursorBack: 0),
        SlashSnippet(
            id: "table",
            title: "Table",
            detail: "3-column table",
            insertion: """
            | Column | Column | Column |
            |--------|--------|--------|
            |        |        |        |

            """,
            cursorBack: 0
        ),
        SlashSnippet(
            id: "task",
            title: "Task list",
            detail: "- [ ] item",
            insertion: """
            - [ ] Task one
            - [ ] Task two

            """,
            cursorBack: 0
        ),
        SlashSnippet(
            id: "code",
            title: "Code fence",
            detail: "```swift",
            insertion: "```swift\n\n```\n",
            cursorBack: 5
        ),
        SlashSnippet(
            id: "mermaid",
            title: "Mermaid",
            detail: "flowchart stub",
            insertion: """
            ```mermaid
            flowchart LR
              A[Start] --> B[End]
            ```

            """,
            cursorBack: 0
        ),
        SlashSnippet(
            id: "math",
            title: "Math block",
            detail: "$$ … $$",
            insertion: "$$\n\n$$\n",
            cursorBack: 4
        ),
        SlashSnippet(
            id: "quote",
            title: "Callout / quote",
            detail: "> note",
            insertion: "> ",
            cursorBack: 0
        ),
        SlashSnippet(
            id: "hr",
            title: "Horizontal rule",
            detail: "---",
            insertion: "\n---\n\n",
            cursorBack: 0
        )
    ]

    static func filtered(query: String) -> [SlashSnippet] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return all }
        return all.filter {
            $0.title.lowercased().contains(q)
                || $0.id.contains(q)
                || $0.detail.lowercased().contains(q)
        }
    }
}
