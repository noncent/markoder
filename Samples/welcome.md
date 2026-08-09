---
title: Markoder Sample Handbook
author: nono
---

# Markoder Sample

Live Markdown editing with a designed HTML document preview — themes, tables, code, diagrams, and math.

## Formatting

**Bold**, *italic*, ~~strike~~, and `inline code` chips.

> Studio tip: keep diagrams and math next to the decision they explain.

## Checklist

1. Open a `.md` file
2. Edit in the split editor
3. Switch Studio themes from the toolbar

- [x] Live preview
- [x] Theme switch
- [ ] Export PDF when ready

## Feature matrix

| Feature | Status | Notes |
|---------|--------|-------|
| Live preview | Ready | Paper-on-stage document UI |
| Mermaid | Bundled | Offline |
| Math | KaTeX | Offline |
| PDF export | A4 | 1″ margins + theme fills |
| HTML export | Themed | Self-contained |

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
