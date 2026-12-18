# Markoder 2

An offline Markdown editor by **Nono (Noncent)**. This directory contains the independent Electron, React, TypeScript and CodeMirror 6 desktop app. The original Swift app and its build remain separate. See [Markoder Fair Use License](assets/LICENSE.txt).

[Download Markoder 2.0.0](https://github.com/noncent/markoder/releases/tag/v2.0.0) · [Original native Mac release](https://github.com/noncent/markoder/releases/tag/v1.3.1)

## Get started

Use the universal Mac app, the Windows x64 setup EXE or MSI, or a Linux x64 AppImage, DEB or RPM. Install one variant per platform. The Mac build uses a local ad hoc signature. Windows installers are unsigned. These builds are not Apple-notarized.

- Open one or several UTF-8 Markdown or text files with Command/Ctrl+O. Use Command/Ctrl+Shift+O to browse a folder. Hidden files, symbolic links, build directories, node_modules and target directories are skipped. The browser lists up to 3,000 documents and reads individual files up to 20 MB.
- Use Command/Ctrl+Shift+P for commands and headings. Type / on a blank line for snippets. Command/Ctrl+B, I and K format selections. Search with Command/Ctrl+F. Switch tabs with Ctrl+Tab. Escape leaves focus mode.
- In Split mode, drag the center divider. Sync follows source positions and interpolates between blocks. Toggle the paper icon for a continuous view scaled to the pane. Drag a table header divider to change column widths and double-click to clear them. Widths are local layout settings keyed by table order. They do not change Markdown syntax.
- Command/Ctrl+Shift+E opens the PDF. Try Wide table, then adjust paper, orientation, side and vertical margins, text, spacing, headers and page numbers. The PDF shown here is the one written to disk. Page furniture reserves at least 12 mm above and below. The export dropdown also supports standalone HTML and copying HTML source.
- Mermaid, KaTeX, syntax highlighting and raster images work offline. Save the document first for relative images. Use PNG, JPEG, WebP, AVIF or GIF under 12 MB inside the document folder or workspace. Remote images are omitted, raw HTML is escaped and links open externally.

## Local data and updates

Command/Ctrl+S saves the source. Unsaved changes and preferences are backed up after 450 ms of inactivity and at normal quit. History captures edited text every 30 seconds and before save. Up to 25 snapshots per tab and 30 recently accessed file records are retained. Closed untitled documents are discarded after confirmation. Changed files on disk require Save As. Drafts and history are plain local text in session.json in the Electron app data directory com.markoder.studio under Application Support on macOS, Roaming on Windows, or XDG config on Linux. Closing a tab does not erase saved file history.

Automatic update checks are opt-in. They use the studio channel on noncent/markoder via electron-updater. Use manual downloads until in-place updates have been tested for your platform. macOS in-place updates require Developer ID signing. Use the standard Windows NSIS installer for automatic updates. Keep MSI installations managed separately.

## Development

Use Node 26, npm and the system tools for the target platform. From v2 run:

```sh
npm ci
npm run build
npm test
npm run smoke
node tests/check-pdf.mjs
npm run dev
```

Smoke tests create isolated profiles, screenshots and PDFs under .cache. For headless Linux run the smoke command through xvfb-run. Use the appropriate native build command:

```sh
npm run package -- --mac --universal
npm run package -- --win --x64
npm run package -- --linux --x64
```

The workflow in ../.github/workflows/markoder-2.yml builds artifacts without publishing. For cross-packaging on macOS use rpm and msitools from Homebrew. Build Windows with --win nsis --x64, then run python3 scripts/msi.py to build a machine-wide MSI from release/win-unpacked. Native Windows CI uses WiX instead. Test on clean target systems before distribution.
