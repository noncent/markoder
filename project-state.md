# Project State — Markoder

**Updated:** 2026-08-09

## Status

Launch restores last recent doc by default; A4 PDF uses 1" margins; AI cleanup prefs + Clean command shipped.

**App:** `/Applications/Markoder.app` and `dist/Markoder.app` — **1.0.2 (4)**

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
```
