# Project State — Markoder

**Updated:** 2026-08-10

## Status

Phase 1 (no AI) on **1.1.0 (3)**: outline, scroll sync, command palette, slash insert, spell check, link validator, richer stats, session prefs.

**App:** `/Applications/Markoder.app` after `./scripts/install-to-applications.sh`

## Open any .md

- File → Open… (⌘O)
- `open -b com.markoder.app /path/to/file.md`

## Key shortcuts

- ⇧⌘P Command palette · ⇧⌘O Outline · ⇧⌘R Reload · `/` slash insert

## Rebuild

```bash
./scripts/install-to-applications.sh
xcodebuild -project Markoder.xcodeproj -scheme Markoder -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```
