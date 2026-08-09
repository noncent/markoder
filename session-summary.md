# Session Summary — Markoder

**Date:** 2026-08-09

## Done — Professional HTML Document Preview (Studio editorial)

### Document design system
- Unified `documentStylesheet()`: paper on stage, soft screen shadow, serif H1/H2 + sans body
- Accent mark under H1 (`h1::after`), callout-style blockquotes, polished tables/code
- PDF: flat paper, print-color-adjust + NSPrintBackgrounds keep thead/code/zebra fills

### Studio palettes (stable IDs)
- Studio Boardroom (default), Paper, Cool, Ink, Warm, Deck, High Contrast, Custom
- Teal / amber accents — no purple
- Tokens: stage, paper, accent, thead, displayFont, bodyFont

### WYSIWYG
- Live preview: WKWebView + full `renderedHTML`
- HTML export: self-contained themed + inlined runtime
- PDF: `pdfPrintStylesheet` + same scripts

### Install
- `/Applications/Markoder.app` **v1.0.2 (4)**
- `dist/Markoder.app`
