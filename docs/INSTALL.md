# Install Markoder

Markoder is a native macOS Markdown editor (macOS 14+).

## Download

Get the latest release from GitHub:

https://github.com/noncent/markoder/releases

Prefer the `.dmg` or `.zip` asset named `Markoder-*-macos`.

## Install (DMG)

1. Open `Markoder-*-macos.dmg`.
2. Drag **Markoder** into **Applications**.
3. Eject the disk image.
4. Open **Markoder** from Applications.

## Install (ZIP)

1. Unzip `Markoder-*-macos.zip`.
2. Move `Markoder.app` into `/Applications`.
3. Open **Markoder** from Applications.

## If macOS blocks the app (“unidentified developer” / Gatekeeper)

The public v1.0.0 build may be **ad-hoc signed** (not Developer ID notarized) until an Apple Developer ID certificate is available. Gatekeeper can block the first launch of downloads.

**Fix (recommended):**

1. In Finder, open **Applications**.
2. **Right-click** (or Control-click) **Markoder**.
3. Choose **Open**, then confirm **Open**.

**Fix (Terminal):**

```bash
xattr -cr /Applications/Markoder.app
open -a Markoder
```

After the first successful open, normal double-clicks usually work.

## Verify version

**Markoder → About Markoder**, or:

```bash
defaults read /Applications/Markoder.app/Contents/Info CFBundleShortVersionString
```

## License

Markoder Fair Use License — see [LICENSE](../LICENSE).

- Free to use for personal and brand/company work.
- Keep author credit: **Nono (Noncent)**.
- Commercial redistribution requires a separate license: https://noncent.github.io/

## Build from source

```bash
./scripts/install-to-applications.sh
```

Or produce release zip/dmg:

```bash
./scripts/release.sh
```
