# Markoder v1.0.0

Native macOS Markdown editor and live preview for internal teams.

## Requirements

- macOS 14.0 or later

## Highlights

- Open / edit / save Markdown (`.md`, `.markdown`)
- Live preview with tables, task lists, code highlighting
- Offline Mermaid diagrams and KaTeX math
- Themes: Light, Dark, Sepia, GitHub, Enterprise Clean, High Contrast, Presentation
- Layouts: Editor, Split, Preview, HTML source
- Export PDF (A4) and HTML
- Sandboxed app with recent-files bookmarks

## Install (internal)

1. Download `Markoder-macOS.zip` from this Release
2. Unzip and move `Markoder.app` to `/Applications`
3. If Gatekeeper blocks launch (unsigned CI build):

```bash
xattr -cr /Applications/Markoder.app
```

Or right-click the app → **Open** → confirm.

## Build from source

See [README.md](../README.md).
