#!/bin/zsh
# Install the latest Release Markoder into /Applications and make it the only registered copy.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LS=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
APP="/Applications/Markoder.app"
DIST="$ROOT/dist/Markoder.app"
BUILT="$ROOT/build/DerivedData/Build/Products/Release/Markoder.app"
DEBUG="$ROOT/build/DerivedData/Build/Products/Debug/Markoder.app"
ENT="$ROOT/Markoder/Markoder.entitlements"

pkill -x Markoder 2>/dev/null || true
sleep 0.3

cd "$ROOT"
xcodegen generate
xcodebuild -scheme Markoder -configuration Release \
  -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=YES ONLY_ACTIVE_ARCH=YES \
  REGISTER_APP_WITH_LAUNCHSERVICES=NO \
  build

rm -rf "$APP" "$DIST"
cp -R "$BUILT" "$APP"
cp -R "$BUILT" "$DIST"
xattr -cr "$APP" "$DIST"
codesign --force --deep --sign - --identifier com.markoder.app --entitlements "$ENT" "$APP"
codesign --force --deep --sign - --identifier com.markoder.app --entitlements "$ENT" "$DIST"

# Drop competing registrations from build products
$LS -u "$DEBUG" 2>/dev/null || true
$LS -u "$BUILT" 2>/dev/null || true
$LS -u "$DIST" 2>/dev/null || true
$LS -f -R -trusted "$APP"

# Prefer Markoder as default handler for Markdown UTIs (macOS may still defer to user "Change All").
python3 - <<'PY' || true
import ctypes
import ctypes.util
from ctypes import c_void_p, c_uint32, c_bool, c_char_p

core = ctypes.cdll.LoadLibrary(ctypes.util.find_library("CoreFoundation"))
coreservices = ctypes.cdll.LoadLibrary("/System/Library/Frameworks/CoreServices.framework/CoreServices")

CFStringCreateWithCString = core.CFStringCreateWithCString
CFStringCreateWithCString.argtypes = [c_void_p, c_char_p, c_uint32]
CFStringCreateWithCString.restype = c_void_p

LSSetDefaultRoleHandlerForContentType = coreservices.LSSetDefaultRoleHandlerForContentType
LSSetDefaultRoleHandlerForContentType.argtypes = [c_void_p, c_uint32, c_void_p]
LSSetDefaultRoleHandlerForContentType.restype = c_uint32

kCFStringEncodingUTF8 = 0x08000100
kLSRolesAll = 0xFFFFFFFF
bundle = CFStringCreateWithCString(None, b"com.markoder.app", kCFStringEncodingUTF8)
for uti in (b"net.daringfireball.markdown", b"public.markdown"):
    ctype = CFStringCreateWithCString(None, uti, kCFStringEncodingUTF8)
    LSSetDefaultRoleHandlerForContentType(ctype, kLSRolesAll, bundle)
print("Set default markdown handler → com.markoder.app")
PY

echo "Installed: $APP"
defaults read "$APP/Contents/Info" CFBundleShortVersionString
defaults read "$APP/Contents/Info" CFBundleVersion
echo "Open a .md with: open -b com.markoder.app /path/to/file.md"
echo "If double-click still opens another app: Finder → Get Info → Open with → Markoder → Change All"
