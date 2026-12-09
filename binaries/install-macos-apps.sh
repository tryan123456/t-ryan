#!/bin/bash
# Copy the macOS apps in binaries/ into ~/Applications with no network access.
#
# Every zip and dmg is the unmodified upstream release, signed and notarized by
# its developer. This script checks each one against macos-tools.sha256, copies
# the .app into ~/Applications (no admin rights needed), and turns off the
# Sparkle automatic update check so the apps do not try to reach the internet.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
APPS="$HOME/Applications"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "these apps are for macOS; this machine is $(uname -s)" >&2
  exit 1
fi

echo "== verifying sha256"
(cd "$HERE" && shasum -a 256 -c macos-tools.sha256)

mkdir -p "$APPS"
MNT="$(mktemp -d)"
trap 'hdiutil detach "$MNT" -quiet 2>/dev/null || true; rmdir "$MNT" 2>/dev/null || true' EXIT

# from_zip <zip> <app name>
from_zip() {
  rm -rf "$APPS/$2"
  ditto -x -k "$HERE/$1" "$APPS"
  echo "  $2"
}

# from_dmg <dmg> <app name>
from_dmg() {
  hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$MNT" "$HERE/$1" >/dev/null
  rm -rf "$APPS/$2"
  cp -R "$MNT/$2" "$APPS/"
  hdiutil detach "$MNT" -quiet
  echo "  $2"
}

echo "== copying apps to $APPS"
from_zip iterm2/3.7.9/iTerm2-3_7_9.zip        iTerm.app
from_dmg rectangle/2.0.5/Rectangle2.0.5.dmg   Rectangle.app
from_zip alt-tab/11.10.2/AltTab-11.10.2.zip   AltTab.app
from_dmg stats/3.1.1/Stats.dmg                Stats.app
from_dmg linearmouse/0.13.0/LinearMouse.dmg   LinearMouse.app
from_zip maccy/2.8.0/Maccy.app.zip            Maccy.app

echo "== turning off automatic update checks"
for id in com.googlecode.iterm2 com.knollsoft.Rectangle com.lwouis.alt-tab-macos com.lujjjh.LinearMouse org.p0deje.Maccy; do
  defaults write "$id" SUEnableAutomaticChecks -bool false
  defaults write "$id" SUAutomaticallyUpdate -bool false
  echo "  $id"
done

echo
echo "done. nothing was downloaded."
echo "Stats and AltTab have their own update and crash-report settings;"
echo "turn those off by hand on first launch (see binaries/README.md)."
