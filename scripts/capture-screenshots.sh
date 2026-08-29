#!/bin/zsh
# Capture Markoder README screenshots (window-only, correct themes, table visible).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/docs/screenshots"
SAMPLE="$ROOT/Samples/welcome.md"
APP="/Applications/Markoder.app"
UTIL=/tmp/mk-shot-utils
mkdir -p "$OUT"
rm -f "$OUT"/*.png

if [[ ! -x "$UTIL" ]]; then
  cat > /tmp/mk-shot-utils.swift <<'SWIFT'
import AppKit
import CoreGraphics
let args = CommandLine.arguments
if args.count > 1 && args[1] == "windows" {
  let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
  guard let info = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { exit(1) }
  for w in info {
    guard let owner = w[kCGWindowOwnerName as String] as? String, owner == "Markoder" else { continue }
    let id = w[kCGWindowNumber as String] as? Int ?? 0
    let name = w[kCGWindowName as String] as? String ?? ""
    let bounds = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    let width = Int((bounds["Width"] as? NSNumber)?.doubleValue ?? 0)
    let height = Int((bounds["Height"] as? NSNumber)?.doubleValue ?? 0)
    print("\(id)\t\(name)\t\(width)x\(height)")
  }
  exit(0)
}
fputs("usage\n", stderr); exit(2)
SWIFT
  xcrun swiftc -O /tmp/mk-shot-utils.swift -o "$UTIL"
fi

pkill -x Markoder 2>/dev/null || true
sleep 0.6

defaults delete com.markoder.app selectedThemeID 2>/dev/null || true
defaults delete com.markoder.app customThemeJSON 2>/dev/null || true
defaults write com.markoder.app useCustomColors -bool false
defaults write com.markoder.app useGlobalPreviewOverrides -bool false
defaults write com.markoder.app layoutMode -string "Split"
defaults write com.markoder.app showFrontMatter -bool true
defaults write com.markoder.app reopenLastDocument -bool false
defaults write com.markoder.app themeID -string enterprise
killall cfprefsd 2>/dev/null || true
sleep 0.4

wait_window() {
  for _ in {1..50}; do
    if osascript -e 'tell application "System Events" to tell process "Markoder" to (count of windows) > 0' 2>/dev/null | grep -q true; then
      return 0
    fi
    sleep 0.2
  done
  echo "No Markoder window" >&2
  return 1
}

size_window() {
  osascript <<'OSA'
tell application "System Events"
  tell process "Markoder"
    set frontmost to true
    delay 0.15
    set position of window 1 to {60, 60}
    set size of window 1 to {1480, 960}
  end tell
end tell
OSA
}

theme_value() {
  osascript <<'OSA'
tell application "System Events"
  tell process "Markoder"
    return value of pop up button 1 of group 2 of toolbar 1 of window 1 as text
  end tell
end tell
OSA
}

select_theme() {
  local label="$1"
  local got=""
  local i=0
  while (( i < 3 )); do
    osascript <<OSA
tell application "System Events"
  tell process "Markoder"
    set frontmost to true
    delay 0.15
    set pop to pop up button 1 of group 2 of toolbar 1 of window 1
    click pop
    delay 0.3
    click menu item "$label" of menu 1 of pop
  end tell
end tell
OSA
    sleep 1.0
    got="$(theme_value | tr -d '\r')"
    echo "theme='$got' want='$label'"
    [[ "$got" == "$label" ]] && return 0
    i=$((i + 1))
  done
  echo "FAILED theme $label" >&2
  return 1
}

select_layout() {
  local idx="$1"
  osascript <<OSA
tell application "System Events"
  tell process "Markoder"
    set frontmost to true
    delay 0.1
    set rg to UI element 1 of group 1 of toolbar 1 of window 1
    click radio button $idx of rg
  end tell
end tell
OSA
}

window_id() {
  "$UTIL" windows | awk -F'\t' '$2 ~ /welcome/ {print $1; exit}'
}

capture_named() {
  local name="$1"
  sleep 1.7
  local wid
  wid="$(window_id)"
  if [[ -z "$wid" ]]; then
    echo "no window id" >&2
    return 1
  fi
  # -l captures that window only (no menubar / desktop)
  screencapture -x -l"$wid" "$OUT/$name.png"
  echo "OK $name wid=$wid size=$(stat -f%z "$OUT/$name.png")"
}

open -a "$APP" "$SAMPLE"
wait_window
size_window
sleep 2.8

# Theme gallery in Preview layout so paper + colored table thead dominate
select_layout 3
sleep 0.6

typeset -a pairs
pairs=(
  "Studio Boardroom|theme-boardroom|theme-enterprise-split"
  "Studio Paper|theme-paper|theme-light-split"
  "Studio Cool|theme-cool|theme-github-split"
  "Studio Ink|theme-ink|theme-dark-split"
  "Studio Warm|theme-warm|theme-sepia-split"
  "Studio Deck|theme-deck|theme-presentation-split"
  "Minimal Report|theme-minimal-report|theme-minimal-report"
  "Journal|theme-journal|theme-journal"
  "Carbon|theme-carbon|theme-carbon"
  "Bloom|theme-bloom|theme-bloom"
  "Magazine|theme-magazine|theme-magazine"
  "Portfolio|theme-portfolio|theme-portfolio"
  "High Contrast|theme-high-contrast|theme-high-contrast"
)

for pair in "${pairs[@]}"; do
  label="${pair%%|*}"
  rest="${pair#*|}"
  file="${rest%%|*}"
  legacy="${rest##*|}"
  echo "=== PREVIEW $label ==="
  select_theme "$label"
  capture_named "$file"
  if [[ "$file" != "$legacy" ]]; then
    cp "$OUT/$file.png" "$OUT/$legacy.png"
  fi
done

# Hero: Deck in split (matches README name hero-studio-deck)
select_theme "Studio Deck"
select_layout 2
sleep 1.5
capture_named "hero-studio-deck"
cp "$OUT/hero-studio-deck.png" "$OUT/hero-split.png"

# Boardroom split + layouts
select_theme "Studio Boardroom"
select_layout 2
sleep 1.2
capture_named "hero-split-welcome"
select_layout 3
sleep 1.2
capture_named "layout-preview"
select_layout 1
sleep 1.0
capture_named "layout-editor"

echo "---"
ls -la "$OUT"
md5 -r "$OUT"/theme-boardroom.png "$OUT"/theme-paper.png "$OUT"/theme-cool.png "$OUT"/theme-ink.png "$OUT"/theme-warm.png "$OUT"/theme-deck.png "$OUT"/hero-studio-deck.png
echo DONE
