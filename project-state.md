# Project State — Markoder

**Updated:** 2026-08-10

## Status

Quality pass (1.0.1): document stats, preview reload/errors, export naming/feedback, unit tests, contributor docs.

**App:** `/Applications/Markoder.app` — target **1.0.1 (2)** after `./scripts/install-to-applications.sh`

**Release:** GitHub `v1.0.0` still the public download until a notarized/ad-hoc `v1.0.1` is published.

## Open any .md

- File → Open… (⌘O)
- `open -b com.markoder.app /path/to/file.md`
- Finder: Open With → Markoder (Change All if needed)

## Key prefs

- `reopenLastDocument` (default true); UI inverse: Start with blank document
- `cleanupRemoveHorizontalRules` / `cleanupNormalizeDashes` / `cleanupStripEmoji`

## Rebuild

```bash
./scripts/install-to-applications.sh
xcodebuild -project Markoder.xcodeproj -scheme Markoder -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```

## Smoke

See [`docs/SMOKE_TEST.md`](docs/SMOKE_TEST.md) with `Samples/welcome.md`.
