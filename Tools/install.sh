#!/bin/bash
# Builds AMS Text Mate from nothing, puts it in ~/Applications and starts it.
# Always signed with the same certificate, so the Mac keeps its "may see marked text" permission.
# Usage: Tools/install.sh [--quiet]     --quiet = do not open the Settings window after the start
set -e
cd "$(dirname "$0")/.."
xcodegen generate >/dev/null
rm -rf build
xcodebuild -project AMSTextMate.xcodeproj -scheme "AMS Text Mate" -configuration Release -derivedDataPath build build 2>&1 | grep -E "error:|BUILD"
SERVICE="gui/$(id -u)/com.schabbauer.AMSTextMate.keeper"
# A polite stop: the app ends cleanly, so the keeper does not reopen it.
pkill -TERM -x "AMS Text Mate" 2>/dev/null || true
for _ in 1 2 3 4 5 6; do pgrep -xq "AMS Text Mate" || break; sleep 0.5; done
launchctl bootout "$SERVICE" 2>/dev/null || true
pkill -KILL -x "AMS Text Mate" 2>/dev/null || true
mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/AMS Text Mate.app"
ditto "build/Build/Products/Release/AMS Text Mate.app" "$HOME/Applications/AMS Text Mate.app"
open -g "$HOME/Applications/AMS Text Mate.app" --args "$@"
for _ in $(seq 1 30); do
    launchctl print "$SERVICE" 2>/dev/null | grep -q "state = running" && break
    sleep 0.2
done
if launchctl print "$SERVICE" 2>/dev/null | grep -q "state = running"; then echo "Running under the keeper"; else echo "warning: NOT running under the keeper"; pgrep -lx "AMS Text Mate" || echo "and not running at all"; fi
