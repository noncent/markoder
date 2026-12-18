# Markoder

**Markoder 2** is an offline Markdown editor for macOS, Windows and Linux by Nono (Noncent). Open a folder, work across tabs and scroll your Markdown alongside a live preview.

[Download Markoder 2.0.0](https://github.com/noncent/markoder/releases/tag/v2.0.0) · [User guide](v2/README.md) · [Original Mac app](https://github.com/noncent/markoder/releases/tag/v1.3.1)

![Markoder 2 with a Markdown document and its live preview side by side](docs/markoder-2/Editor.png)

For wide tables, drag a column divider in the preview or choose **Export PDF → Wide table**. Adjust the margins and check each page before saving. [See page setup](docs/markoder-2/Page-setup.png) or [inspect the four-page PDF example](docs/markoder-2/Wide-table-example.pdf).

On macOS, **Markoder 2.app** and **Markoder.app** can run side by side. They keep separate settings and recovery data.

## Original Mac app

Native macOS Markdown editor with a designed HTML document preview — split editing, Studio themes, Mermaid, math, and A4 PDF/HTML export.

**Stack:** Swift · SwiftUI · AppKit · WKWebView · Apple `swift-markdown`

## Download & install

[Download the original Mac edition, version 1.3.1](https://github.com/noncent/markoder/releases/tag/v1.3.1)

1. Download `Markoder-*-macos.dmg` or `.zip`.
2. Drag **Markoder.app** into **Applications**.
3. Open Markoder.

If macOS warns that the app is from an unidentified developer (ad-hoc / not notarized builds), **right-click → Open** once, or run `xattr -cr /Applications/Markoder.app`. Full steps: [`docs/INSTALL.md`](docs/INSTALL.md).

Developer: **Nono (Noncent)** · https://noncent.github.io/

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
- 13 Studio themes: Boardroom, Paper, Cool, Ink, Warm, Deck, Minimal Report, Journal, Carbon, Bloom, Magazine, Portfolio, High Contrast + Custom builder
- Customizable preview typography, colors, table borders, code theme, Mermaid theme
- Offline Mermaid diagrams, KaTeX math, highlight.js code highlighting
- GitHub-style NOTE / TIP / IMPORTANT / WARNING / CAUTION callouts and titled-image captions
- Export PDF (A4, 1″ margins) and themed self-contained HTML; copy HTML
- AI Markdown cleanup (HR / dashes / emoji) for preview and edit
- Status bar: word / character counts, reading-time estimate, preview reload
- Document outline (heading sidebar) with jump-to-line
- Optional editor ↔ preview scroll sync
- Command palette (⇧⌘P) and slash `/` quick-insert snippets
- Spell checking, link validation (empty / missing relative files)
- Format menu: bold / italic / code / link / lists; heading fold (⌥⌘[)
- Smart paste: URL → Markdown link
- Fuzzy go-to-heading via command palette
- Export PDF paper size (A4 / Letter), margins, optional table of contents
- Safer http(s) link opening in the default browser
- Export filenames prefer front-matter `title`; success / missing-asset feedback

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

Unit tests:

```bash
xcodebuild -project Markoder.xcodeproj -scheme Markoder \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```

Produce a GitHub-ready zip/dmg (universal when possible):

```bash
./scripts/release.sh
```

With a Developer ID certificate and notarization profile:

```bash
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE=markoder \
./scripts/release.sh
```

### Troubleshooting

| Issue | Fix |
|-------|-----|
| `xcodegen: command not found` | `brew install xcodegen` |
| Preview blank / Mermaid missing | Rebuild so `BundledWeb/` is copied; click **Reload** in the status bar |
| Gatekeeper blocks downloaded app | Right-click → Open, or `xattr -cr /Applications/Markoder.app` — see [`docs/INSTALL.md`](docs/INSTALL.md) |
| Wrong app opens `.md` files | Finder → Get Info → Open with → Markoder → Change All |
| Tests not found | Run `xcodegen generate` so `MarkoderTests` is in the scheme |

Contributor guide: [`CONTRIBUTING.md`](CONTRIBUTING.md) · Smoke checklist: [`docs/SMOKE_TEST.md`](docs/SMOKE_TEST.md)

## Sample

Open [`Samples/welcome.md`](Samples/welcome.md) to verify Mermaid, math, tables, front matter, and themes. Follow [`docs/SMOKE_TEST.md`](docs/SMOKE_TEST.md) for a full pass.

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
