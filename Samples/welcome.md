---
title: Team Handbookkss
author: Internal Docs
---

# Welcome sample for Markoderss

# Markoder Sample

This file exercises core Markdown features used by internal teams.

## Formatting

**Bold**, *italic*, ~~strike~~, and `inline code`.

> Enterprise tip: keep diagrams and math close to the decision they explain.

## Lists

1. Open a `.md` file
2. Edit in the left pane
3. Watch live preview update

- Task ready
- [x] Theme switch verified
- [ ] Export PDF when ready

## Table

| Feature | Status | Notes |
|---------|--------|-------|
| Live preview | Ready | Theme-aware |
| Mermaid | Bundled | Offline |
| Math | KaTeX | Offline |
| PDF export | A4 | Print-ready |

## Code

```swift
struct MarkoderApp: App {
    var body: some Scene {
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            ContentView(document: file.$document)
        }
    }
}
```

## Mermaid

```mermaid
flowchart LR
  A[Markdown] --> B[Render]
  B --> C[Preview]
  C --> D[PDF]
```

## Math

Inline: $E = mc^2$

$$
\int_a^b f(x)\,dx = F(b) - F(a)
$$
te or glo
