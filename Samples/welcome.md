---
title: Markoder Sample Handbook
author: nono
---

# Markoder Sample

Designed Markdown preview — Studio themes, tables, code, diagrams, and math.

## Feature matrix

| Feature | Status | Notes |
|---------|--------|-------|
| Live preview | Ready | Paper-on-stage document UI |
| Mermaid | Bundled | Offline |
| Math | KaTeX | Offline |
| PDF export | A4 | 1″ margins + theme fills |
| HTML export | Themed | Self-contained |

## Formatting

**Bold**, *italic*, ~~strike~~, and `inline code` chips.

> Studio tip: keep diagrams and math next to the decision they explain.

- [x] Live preview
- [x] Theme switch
- [ ] Export PDF when ready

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
