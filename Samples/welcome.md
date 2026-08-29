---
title: Markoder Sample Handbook
author: nono
---

# Markoder Sample

Designed Markdown preview — Studio themes, tables, code, diagrams, and math.

![Markoder split preview](../docs/screenshots/hero-studio-deck.png "An image title becomes a visible, export-ready figure caption.")

> [!IMPORTANT]
> Markoder renders structured alerts, figures, tables, and highlighted code entirely offline.

## Feature matrix

| Feature | Status | Runtime | Notes |
|---------|--------|---------|-------|
| Live preview | Ready | WKWebView | Responsive paper-on-stage document UI |
| Mermaid | Bundled | Offline JavaScript | Diagrams use the selected theme |
| Math | KaTeX | Offline JavaScript | Inline and display equations |
| PDF export | A4 / Letter | Native print | Configurable margins and theme fills |
| HTML export | Themed | Self-contained | Portable styles and embedded runtime |

## Formatting

**Bold**, *italic*, ~~strike~~, and `inline code` chips.

> Studio tip: keep diagrams and math next to the decision they explain.

- [x] Live preview
- [x] Theme switch
- [x] Structured content
  - Nested lists keep a readable rhythm
  - Task markers inherit the theme accent
- [ ] Export PDF when ready

> [!TIP]
> Add a language after the opening code fence to show a compact code label.

## Code

```swift
struct MarkoderApp: App {
    var body: some Scene {
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            ContentView(document: file.$document, fileURL: file.fileURL)
        }
    }
}
```

## Mermaid

```mermaid
flowchart LR
  A[Markdown] --> B[Render]
  B --> C[Preview]
  C --> D[PDF / HTML]
```

## Math

Inline: $E = mc^2$

$$
\int_a^b f(x)\,dx = F(b) - F(a)
$$
