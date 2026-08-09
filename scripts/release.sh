#!/bin/zsh
# Build a distributable Markoder release (universal when possible), sign, zip + dmg.
# Usage:
#   ./scripts/release.sh
#   SIGN_IDENTITY="Developer ID Application: Name (TEAMID)" NOTARY_PROFILE=markoder ./scripts/release.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ENT="$ROOT/Markoder/Markoder.entitlements"
DIST_DIR="$ROOT/dist/release"
DERIVED="$ROOT/build/ReleaseDerivedData"
BUILT="$DERIVED/Build/Products/Release/Markoder.app"

VERSION="$(python3 - <<'PY'
import re
from pathlib import Path
text = Path("project.yml").read_text()
m = re.search(r'MARKETING_VERSION:\s*"([^"]+)"', text)
print(m.group(1) if m else "0.0.0")
PY
)"
BUILD="$(python3 - <<'PY'
import re
from pathlib import Path
text = Path("project.yml").read_text()
m = re.search(r'CURRENT_PROJECT_VERSION:\s*"([^"]+)"', text)
print(m.group(1) if m else "0")
PY
)"

ZIP_NAME="Markoder-${VERSION}-macos.zip"
DMG_NAME="Markoder-${VERSION}-macos.dmg"
APP_STAGE="$DIST_DIR/Markoder.app"
ZIP_PATH="$DIST_DIR/$ZIP_NAME"
DMG_PATH="$DIST_DIR/$DMG_NAME"
STATUS_PATH="$DIST_DIR/GATEKEEPER.txt"

# Prefer explicit SIGN_IDENTITY; else first Developer ID Application; else ad-hoc "-"
detect_identity() {
  if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    print -r -- "$SIGN_IDENTITY"
    return
  fi
  local found
  found="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -n 1 || true)"
  if [[ -n "$found" ]]; then
    print -r -- "$found"
  else
    print -r -- "-"
  fi
}

IDENTITY="$(detect_identity)"
IS_ADHOC=0
if [[ "$IDENTITY" == "-" ]]; then
  IS_ADHOC=1
fi

echo "==> Markoder release ${VERSION} (${BUILD})"
echo "==> Signing identity: ${IDENTITY}"

command -v xcodegen >/dev/null || { echo "xcodegen required (brew install xcodegen)" >&2; exit 1; }

pkill -x Markoder 2>/dev/null || true
sleep 0.2

rm -rf "$DIST_DIR" "$DERIVED"
mkdir -p "$DIST_DIR"

xcodegen generate

echo "==> Building Release (universal macOS)"
xcodebuild \
  -project Markoder.xcodeproj \
  -scheme Markoder \
  -configuration Release \
  -derivedDataPath "$DERIVED" \
  -destination 'generic/platform=macOS' \
  ONLY_ACTIVE_ARCH=NO \
  ARCHS='arm64 x86_64' \
  EXCLUDED_ARCHS= \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_ALLOWED=YES \
  CODE_SIGNING_REQUIRED=NO \
  REGISTER_APP_WITH_LAUNCHSERVICES=NO \
  build

[[ -d "$BUILT" ]] || { echo "Build product missing: $BUILT" >&2; exit 1; }

rm -rf "$APP_STAGE"
ditto "$BUILT" "$APP_STAGE"
xattr -cr "$APP_STAGE"

echo "==> Codesigning"
if (( IS_ADHOC )); then
  codesign --force --deep --sign - \
    --identifier com.markoder.app \
    --entitlements "$ENT" \
    "$APP_STAGE"
else
  # Hardened runtime required for notarization
  codesign --force --deep --options runtime --timestamp \
    --sign "$IDENTITY" \
    --identifier com.markoder.app \
    --entitlements "$ENT" \
    "$APP_STAGE"
fi

codesign --verify --deep --strict --verbose=2 "$APP_STAGE"
codesign -dv --verbose=4 "$APP_STAGE" 2>"$DIST_DIR/codesign-detail.txt" || true
lipo -info "$APP_STAGE/Contents/MacOS/Markoder" | tee "$DIST_DIR/lipo.txt"

SPCTL_OUT="$(spctl --assess --type execute -vv "$APP_STAGE" 2>&1 || true)"
print -r -- "$SPCTL_OUT" | tee "$DIST_DIR/spctl.txt"

{
  echo "Markoder ${VERSION} (${BUILD}) Gatekeeper status"
  echo "Generated: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Signing identity: ${IDENTITY}"
  echo
  if (( IS_ADHOC )); then
    echo "STATUS: AD-HOC / NOT NOTARIZED"
    echo
    echo "This build is signed ad-hoc (no Developer ID Application certificate on this Mac)."
    echo "Gatekeeper will block or warn on download. Users should:"
    echo "  1. Move Markoder.app to /Applications"
    echo "  2. Right-click Markoder → Open → Open"
    echo "  or: xattr -cr /Applications/Markoder.app"
    echo
    echo "For Gatekeeper-clean distribution, install a Developer ID Application certificate,"
    echo "set SIGN_IDENTITY, configure notarytool (NOTARY_PROFILE), and re-run this script."
  else
    echo "STATUS: DEVELOPER ID SIGNED"
    echo "spctl:"
    echo "$SPCTL_OUT"
  fi
  echo
  echo "codesign:"
  cat "$DIST_DIR/codesign-detail.txt" 2>/dev/null || true
  echo
  echo "architectures:"
  cat "$DIST_DIR/lipo.txt" 2>/dev/null || true
} >"$STATUS_PATH"

# Optional notarization when Developer ID + profile available
if (( ! IS_ADHOC )) && [[ -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> Notarizing with profile ${NOTARY_PROFILE}"
  NOTARY_ZIP="$DIST_DIR/Markoder-notarize.zip"
  ditto -c -k --keepParent "$APP_STAGE" "$NOTARY_ZIP"
  xcrun notarytool submit "$NOTARY_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP_STAGE"
  spctl --assess --type execute -vv "$APP_STAGE" 2>&1 | tee "$DIST_DIR/spctl-notarized.txt" || true
  echo "STATUS: DEVELOPER ID + NOTARIZED + STAPLED" >>"$STATUS_PATH"
fi

echo "==> Creating ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP_STAGE" "$ZIP_PATH"

echo "==> Creating DMG"
TMP_DMG_DIR="$(mktemp -d)"
ditto "$APP_STAGE" "$TMP_DMG_DIR/Markoder.app"
ln -s /Applications "$TMP_DMG_DIR/Applications"
hdiutil create -volname "Markoder ${VERSION}" -srcfolder "$TMP_DMG_DIR" -ov -format UDZO "$DMG_PATH"
rm -rf "$TMP_DMG_DIR"

# Re-sign DMG is not required for ad-hoc; Developer ID DMG signing is optional follow-up
ls -lh "$APP_STAGE" "$ZIP_PATH" "$DMG_PATH" "$STATUS_PATH"
echo
echo "Release artifacts in $DIST_DIR"
if (( IS_ADHOC )); then
  echo "WARNING: Ad-hoc signature — Gatekeeper will not accept this as a trusted download."
  echo "See $STATUS_PATH"
fi
echo "DONE ${VERSION}"
