# Project State — Markoder

**Updated:** 2026-08-10

## Status

Phase 2 editor power on **1.2.0 (4)**: formatting shortcuts, smart paste, fuzzy heading jump, heading fold, export paper/margins/TOC.

**App:** `/Applications/Markoder.app` after `./scripts/install-to-applications.sh`

## Open any .md

- File → Open… (⌘O)
- `open -b com.markoder.app /path/to/file.md`

## Key shortcuts

- ⇧⌘P Command palette · ⇧⌘O Outline · ⇧⌘R Reload · `/` slash insert
- ⌘B / ⌘I bold/italic · ⇧⌘L link · ⌥⌘[ fold · ⌥⌘] unfold

## Rebuild

```bash
./scripts/install-to-applications.sh
xcodebuild -project Markoder.xcodeproj -scheme Markoder -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```
