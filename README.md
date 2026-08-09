# Markoder

Native macOS Markdown editor and live preview app for internal enterprise teams.

**Stack:** Swift · SwiftUI · AppKit (`NSTextView`) · WKWebView · Apple `swift-markdown`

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
- Themes: Light, Dark, Sepia, GitHub, Enterprise Clean, High Contrast, Presentation
- Customizable preview typography, colors, table borders, code theme, Mermaid theme
- Offline Mermaid diagrams, KaTeX math, highlight.js code highlighting
- Export PDF (A4) and HTML; copy HTML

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
xcodegen generate
xcodebuild -project Markoder.xcodeproj -scheme Markoder -configuration Release -destination 'platform=macOS' build
```

## Share with internal teams (GitHub)

1. Push this repo to your internal GitHub org.
2. Tag a release: `git tag v1.0.0 && git push origin v1.0.0`
3. GitHub Actions builds and attaches `Markoder-macOS.zip` to the Release.
4. Teammates download the zip, extract `Markoder.app`, and move it to `/Applications`.

Release notes starter: [`.github/RELEASE_NOTES_TEMPLATE.md`](.github/RELEASE_NOTES_TEMPLATE.md)

### Gatekeeper (unsigned / ad-hoc builds)

CI builds with `CODE_SIGNING_ALLOWED=NO`. First launch:

```bash
xattr -cr /Applications/Markoder.app
```

Or right-click the app → **Open** → confirm.

For Developer ID + notarization, set signing secrets in Xcode / CI and re-enable code signing in the workflow.

## Preferences

**Markoder → Settings…**

| Tab | Options |
|-----|---------|
| General | Autosave, front matter, recent files |
| Editor | Font size, wrap, line numbers, syntax highlight |
| Preview | Font family/size, line height, spacing, page width, table/code/Mermaid themes |
| Themes | Built-in themes + optional color overrides |
| Export | A4 PDF / HTML notes |

## Architecture

```
Markoder/
  App/          DocumentGroup shell, commands, ContentView
  Document/     FileDocument
  Editor/       NSTextView + line numbers
  Preview/      WKWebView bridge
  Rendering/    swift-markdown → HTML + transforms
  Themes/       Built-in theme definitions
  Settings/     Preferences UI
  Export/       PDF A4 + HTML
BundledWeb/     Vendored mermaid, katex, highlight.js (folder reference)
Web/            Source mirror of web assets (optional)
```

> Note: XcodeGen 2.46 ignores top-level `resources:` with some project formats. This project attaches `BundledWeb` and `Assets.xcassets` via `sources` entries with `buildPhase: resources`.

Extensibility hooks:

- `MarkdownTransform` / `MarkdownTransformPipeline.register(_:)`
- `ThemeProviding`

## Sample

Open [`Samples/welcome.md`](Samples/welcome.md) to verify Mermaid, math, tables, and front matter.

## License

Internal team use. Adjust as needed for your organization.
