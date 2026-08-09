# Contributing to Markoder

Thanks for helping improve Markoder. Keep changes small, offline-first, and reviewable.

## Requirements

- macOS 14.0+
- Xcode 16+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Setup

```bash
cd markoder
xcodegen generate
open Markoder.xcodeproj
```

Or build from the CLI:

```bash
./scripts/install-to-applications.sh
```

## Tests

```bash
xcodegen generate
xcodebuild \
  -project Markoder.xcodeproj \
  -scheme Markoder \
  -destination 'platform=macOS' \
  -derivedDataPath build/DerivedData \
  test
```

Unit tests live in `MarkoderTests/` and cover pure helpers (front matter, AI cleanup, document stats, export naming).

## Architecture norms

Preserve the module layout:

- `App/` — DocumentGroup shell, commands, `ContentView`
- `Document/` — `FileDocument`
- `Editor/` — `NSTextView`
- `Preview/` — WKWebView bridge
- `Rendering/` — Markdown → HTML + transforms
- `Themes/` — Studio document themes
- `Settings/` — Preferences UI
- `Export/` — PDF / HTML
- `BundledWeb/` — Mermaid, KaTeX, highlight.js

Do not add paid, cloud-only, or privacy-invasive dependencies. Prefer offline behaviour.

## Pull requests

- Do not change `LICENSE` or ownership/author credit text.
- Do not commit secrets, certificates, or machine-specific paths.
- Update README / docs for user-visible features.
- Run build + unit tests before opening a PR.

## Release packaging

```bash
./scripts/release.sh
```

Developer ID + notarization (when available):

```bash
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE=markoder \
./scripts/release.sh
```
