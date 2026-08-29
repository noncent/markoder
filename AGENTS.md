# Repository Guidelines

## Project Structure & Module Organization

Markoder is a native macOS Markdown editor built with SwiftUI, AppKit, and WKWebView. Application code lives in `Markoder/` and is grouped by responsibility: `App/` contains the app shell and commands, `Document/` file handling, `Editor/` the `NSTextView` editor, `Preview/` the web preview bridge, `Rendering/` Markdown transforms and HTML generation, and `Export/`, `Themes/`, `Settings/`, and `Supporting/` their corresponding features. Unit tests are in `MarkoderTests/`. Vendored offline web dependencies belong in `BundledWeb/`; editable web source copies live in `Web/`. Use `Samples/welcome.md` and `docs/SMOKE_TEST.md` for manual verification. Project settings are defined in `project.yml`; regenerate `Markoder.xcodeproj` after changing them.

## Build, Test, and Development Commands

- `xcodegen generate` regenerates the Xcode project and shared scheme from `project.yml`.
- `open Markoder.xcodeproj` opens the app in Xcode; select the **Markoder** scheme and **My Mac**.
- `xcodebuild -project Markoder.xcodeproj -scheme Markoder -destination 'platform=macOS' -derivedDataPath build/DerivedData test` builds and runs XCTest.
- `./scripts/install-to-applications.sh` creates a release build and installs it locally.
- `./scripts/release.sh` produces distributable ZIP and DMG artifacts under `dist/release/`.
- `./scripts/capture-screenshots.sh` refreshes documentation screenshots.

Development requires macOS 14+, Xcode 16+, and XcodeGen.

## Coding Style & Naming Conventions

Follow existing Swift conventions: four-space indentation, one primary type per file where practical, `UpperCamelCase` for types, and `lowerCamelCase` for methods, properties, and enum cases. Name files after their main type or feature, such as `MarkdownHTMLRenderer.swift`. Keep UI state mutations on the main actor and isolate pure Markdown logic so it remains testable. No formatter or linter is configured; use Xcode formatting and match surrounding code. Preserve offline behavior and avoid paid, cloud-only, or privacy-invasive dependencies.

## Testing Guidelines

Use XCTest and add focused cases to `MarkoderTests/MarkoderCoreTests.swift`. Test methods follow `testExpectedBehavior`, for example `testParsesTitleAndAuthor`. Cover pure helpers, regressions, and edge cases. There is no enforced coverage threshold, but every behavioral change should include a relevant test. For UI, preview, theme, or export changes, also complete the applicable items in `docs/SMOKE_TEST.md` using `Samples/welcome.md`.

## Commit & Pull Request Guidelines

Recent commits use short, imperative, sentence-style subjects, for example `Add Phase 1 navigation...`. Keep commits focused. Pull requests should explain the change and verification performed, link relevant issues, and include screenshots for visible UI or theme changes. Update user-facing documentation when behavior changes. Do not commit secrets, signing certificates, machine-specific paths, or changes to license and ownership credit text.
