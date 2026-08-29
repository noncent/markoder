# Markoder smoke-test checklist

Use [`Samples/welcome.md`](../Samples/welcome.md) after installing or running from Xcode.

## Launch

- [ ] Open Markoder
- [ ] File → Open… `Samples/welcome.md` (or `open -b com.markoder.app Samples/welcome.md`)
- [ ] Split layout shows editor (left) and preview (right)

## Preview

- [ ] Title **Markoder Sample** renders with Studio styling
- [ ] Front matter box shows `author` / `title`
- [ ] Feature matrix table has themed header row
- [ ] Wide feature table scrolls horizontally at narrow preview widths without clipping the page
- [ ] Swift code block is highlighted
- [ ] Swift code block shows a compact `SWIFT` language label
- [ ] IMPORTANT and TIP alerts render as distinct callout panels
- [ ] Titled preview image renders with a centered figure caption
- [ ] Nested list spacing and markers remain readable
- [ ] Mermaid flowchart renders
- [ ] Inline `$E = mc^2$` and block math render
- [ ] Status bar shows words · chars · reading time · pages · **Ready**
- [ ] **Reload** refreshes the preview without crashing
- [ ] Outline lists headings; click jumps the editor
- [ ] Scroll sync moves preview when editor scrolls (Split + Sync on)
- [ ] ⇧⌘P opens command palette (includes heading jump)
- [ ] Typing `/` at line start shows insert snippets
- [ ] ⌘B / ⌘I wrap selection; paste URL over selection makes a link
- [ ] Format → Fold Section hides body under heading; Unfold All restores
- [ ] Settings → Export: paper size / margins / TOC toggle
- [ ] Validate Links… reports empty/missing relative links when present

## Themes

- [ ] Switch toolbar theme to Studio Ink (dark preview)
- [ ] Switch to Studio Warm (parchment / amber accents)
- [ ] Check Minimal Report, Journal, Carbon, Bloom, Magazine, and Portfolio
- [ ] Check High Contrast for visible borders, focus, links, and table cells
- [ ] Settings → Preview: disable global overrides and confirm each preset changes typography/layout
- [ ] Re-enable global overrides and confirm font size, spacing, width, table, code, and Mermaid settings win
- [ ] Switch back to Studio Boardroom

## Editing

- [ ] Type in the editor; preview updates after a short debounce
- [ ] Edit → Find… finds text
- [ ] Edit → Clean AI Markdown… opens sheet and can apply

## Export

- [ ] Export → Export HTML… suggests a name from front-matter title when present
- [ ] Saved HTML opens in a browser with theme + Mermaid/math when possible
- [ ] Export → Copy HTML places HTML on the clipboard (confirmation alert)
- [ ] Export → Export PDF… saves a multipage PDF (paper size from Settings)

## Settings

- [ ] Markoder → Settings… tabs load (General, Editor, Preview, Themes, Export, About)
- [ ] Toggle Autosave or a Preview slider; reopen Settings and confirm persistence
- [ ] About shows Nono (Noncent) and https://noncent.github.io/

## Help

- [ ] Markoder → About Markoder opens the About panel
- [ ] Help → Markoder Help / Keyboard Shortcuts open

## Gatekeeper (downloaded builds)

- [ ] If macOS blocks the app: right-click → Open, or `xattr -cr /Applications/Markoder.app`
