#!/bin/zsh
# Capture Markoder screenshots for README (Studio themes + split preview).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/docs/screenshots"
SAMPLE="$ROOT/Samples/welcome.md"
APP="/Applications/Markoder.app"
mkdir -p "$OUT"

pkill -x Markoder 2>/dev/null || true
sleep 0.4

capture_window() {
  local name="$1"
  sleep 2.0
  osascript >/tmp/markoder-bounds.txt <<'OSA'
tell application "System Events"
  tell process "Markoder"
    set frontmost to true
    delay 0.4
    set p to position of window 1
    set s to size of window 1
    return ((item 1 of p) as text) & "," & ((item 2 of p) as text) & "," & ((item 1 of s) as text) & "," & ((item 2 of s) as text)
  end tell
end tell
OSA
  local rect
  rect="$(tr -d '\r' </tmp/markoder-bounds.txt)"
  screencapture -x -R"$rect" "$OUT/$name.png"
  echo "wrote $OUT/$name.png ($rect)"
}

open_sample() {
  open -a "$APP" "$SAMPLE"
  for _ in {1..30}; do
    if osascript -e 'tell application "System Events" to tell process "Markoder" to (count of windows) > 0' 2>/dev/null | grep -q true; then
      sleep 0.8
      return 0
    fi
    sleep 0.35
  done
  echo "Markoder window did not appear" >&2
  return 1
}

for id in enterprise light github dark sepia presentation; do
  pkill -x Markoder 2>/dev/null || true
  sleep 0.5
  defaults delete com.markoder.app selectedThemeID 2>/dev/null || true
  defaults write com.markoder.app themeID -string "$id"
  defaults write com.markoder.app layoutMode -string "Split"
  defaults write com.markoder.app useCustomColors -bool false
  killall cfprefsd 2>/dev/null || true
  sleep 0.25
  open_sample
  capture_window "theme-${id}-split"
done

cp "$OUT/theme-dark-split.png" "$OUT/hero-studio-deck.png"
cp "$OUT/theme-enterprise-split.png" "$OUT/hero-split-welcome.png"

defaults write com.markoder.app themeID -string enterprise
defaults write com.markoder.app layoutMode -string "Split"
ls -la "$OUT"
echo "Screenshots ready in $OUT"
