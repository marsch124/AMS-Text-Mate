#!/bin/sh
# Installs the Release build into ~/Applications and opens it. Always signed with the same certificate,
# so the Mac keeps its "may see marked text" permission across installs.
set -e
HERE="$(cd "$(dirname "$0")/.." && pwd)"
NEW="$HERE/build/Build/Products/Release/AMS Text Mate.app"
APP="$HOME/Applications/AMS Text Mate.app"
[ -d "$NEW" ] || { echo "no Release build at $NEW"; exit 1; }
pkill -TERM -x "AMS Text Mate" 2>/dev/null || true
for _ in 1 2 3 4 5 6; do pgrep -xq "AMS Text Mate" || break; sleep 0.5; done
pkill -KILL -x "AMS Text Mate" 2>/dev/null || true
rm -rf "$APP"
ditto "$NEW" "$APP"
open -g "$APP" --args "$@"
sleep 1.5
pgrep -xq "AMS Text Mate" && echo "installed and running" || { echo "NOT running"; exit 1; }
