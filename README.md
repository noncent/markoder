# Markoder

Native macOS Markdown editor with a designed HTML document preview — split editing, Studio themes, Mermaid, math, and A4 PDF/HTML export.

**Stack:** Swift · SwiftUI · AppKit · WKWebView · Apple `swift-markdown`

## Preview

Split editor + live document preview (`Samples/welcome.md`):

![Markoder split preview](docs/screenshots/hero-studio-deck.png)

### Studio themes

| Studio Boardroom / Paper | Studio Ink (dark) |
|---|---|
| ![Boardroom](docs/screenshots/theme-enterprise-split.png) | ![Ink](docs/screenshots/theme-dark-split.png) |

| Studio Cool | Studio Warm |
|---|---|
| ![Cool](docs/screenshots/theme-github-split.png) | ![Warm](docs/screenshots/theme-sepia-split.png) |

| Studio Paper | Studio Deck |
|---|---|
| ![Paper](docs/screenshots/theme-light-split.png) | ![Deck](docs/screenshots/theme-presentation-split.png) |

Regenerate screenshots locally:

```bash
./scripts/capture-screenshots.sh
```

## Features

- Open / create / save / save as `.md` and `.markdown` files
- Unsaved change tracking via document system
- Drag and drop Markdown files
- Recent files with security-scoped bookmarks
- Split layouts: Editor · Split · Preview · HTML source
- Monospace editor with line wrap, line numbers, find/replace, undo/redo, light syntax coloring
- Configurable autosave
- Live preview: headings, emphasis, lists, task lists, tables, code, blockquotes, images, links
- Front matter display / ignore preferences
- Studio themes: Boardroom, Paper, Cool, Ink, Warm, Deck, High Contrast + Custom builder
- Customizable preview typography, colors, table borders, code theme, Mermaid theme
- Offline Mermaid diagrams, KaTeX math, highlight.js code highlighting
- Export PDF (A4, 1″ margins) and themed self-contained HTML; copy HTML
- AI Markdown cleanup (HR / dashes / emoji) for preview and edit

## Requirements

- macOS 14.0+
- Xcode 16+ (to build from source)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Build (local)

```bash
cd markoder
xcodegen generate
open Markoder.xcodeproj
```

In Xcode: select the **Markoder** scheme → **My Mac** → Run.

Or CLI:

```bash
./scripts/install-to-applications.sh
```

## Sample

Open [`Samples/welcome.md`](Samples/welcome.md) to verify Mermaid, math, tables, front matter, and themes.

## Preferences

**Markoder → Settings…**

| Tab | Options |
|-----|---------|
| General | Autosave, reopen last document, AI cleanup, front matter, recent files |
| Editor | Font size, wrap, line numbers, syntax highlight |
| Preview | Font family/size, line height, spacing, page width, table/code/Mermaid themes |
| Themes | Studio presets + custom component colors |
| Export | A4 PDF / themed HTML notes |
| About | Developer, website, Markoder Fair Use License |

## Architecture

```
Markoder/
  App/          DocumentGroup shell, commands, ContentView
  Document/     FileDocument
  Editor/       NSTextView + line numbers
  Preview/      WKWebView bridge
  Rendering/    swift-markdown → HTML + transforms
  Themes/       Studio document themes
  Settings/     Preferences UI
  Export/       PDF A4 + HTML
BundledWeb/     Vendored mermaid, katex, highlight.js
```

## About

- **Developer:** Nono (Noncent)
- **Website:** [https://noncent.github.io/](https://noncent.github.io/)

## License

**Markoder Fair Use License** — see [`LICENSE`](LICENSE).

- Free to **use** for personal and brand/company work (no usage fee).
- Author credit **Nono (Noncent)** must be kept.
- Source is for your own use/study — **not** a free commercial-product license.
- Redistributing, rebranding, or selling Markoder (or modified forks) as software requires a **commercial license** from the author: [https://noncent.github.io/](https://noncent.github.io/).
