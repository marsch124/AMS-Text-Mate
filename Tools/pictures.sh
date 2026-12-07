#!/bin/bash
# Takes the pictures for "How it works" (day and night, invented values) from a demo copy of the built app.
# The demo copy reads and writes none of the real settings and does not watch the mouse.
# Usage: Tools/pictures.sh [output folder]   (default App/Resources/Guide)
cd "$(dirname "$0")/.."
OUT="${1:-App/Resources/Guide}"; mkdir -p "$OUT" build
APP="build/Build/Products/Release/AMS Text Mate.app"
swiftc -O Tools/hook.swift -o build/hook 2>/dev/null || { echo "hook tool did not build"; exit 1; }
H=build/hook
shot_stage() {   # name, stage text
  $H demo.stage "$MODE|$2"; sleep "${3:-0.7}"
  [ -n "$4" ] && { $H demo.tap "$4"; sleep "${5:-1.2}"; }
  read -r _ _ X Y W HH < <($H --windows "$PID" | awk '$2==3')
  screencapture -x -R"$((X-60)),$Y,$((W+120)),$HH" "$OUT/$1-$MODE.png"
  $H demo.hide; sleep 0.2
}
shot_settings() {  # name, page
  $H demo.settings "$2"; sleep 0.9
  ID=$($H --windows "$PID" | awk '$2==0{print $1; exit}')
  screencapture -x -o -l"$ID" "$OUT/$1-$MODE.png"
}
for MODE in day night; do
  ARGS="-demo"; [ "$MODE" = night ] && ARGS="-demo -night"
  open -n -g "$APP" --args $ARGS; sleep 1.5
  PID=$(pgrep -n -f "AMS Text Mate.app/Contents/MacOS/AMS Text Mate -demo")
  shot_stage guide-list "meet Karin on Thursday at 14:00|1"
  shot_stage guide-answers "€79|0"
  shot_stage guide-times "December 7, 9 a.m.–5 p.m. Pacific|0"
  shot_stage guide-more $'Rent 8 500 kr\nPower 640 kr\nPhone 299 kr|0'
  shot_stage check-zone "6 p.m. Pacific|0"
  shot_stage check-offset "3 pm UTC+2|0"
  shot_stage check-date "14 March 2027|0"
  shot_stage check-percent "15% of 240|0"
  shot_stage check-vat "1 250 kr|0"
  shot_stage check-map "Drottninggatan 12, 602 24 Norrköping|0"
  shot_stage check-parcel "1Z999AA10123456784|0"
  shot_stage check-mail "Karin Berg <karin@example.se>|0"
  shot_stage check-prose $'This is a paragraph that was copied from a PDF and\nbroke into short lines  with double spaces.|1'
  shot_stage check-sum "3*45+12|0"
  shot_stage check-convert "12 kg|0"
  shot_stage check-link "see xkcd.com/1234 and www.example.se|1"
  shot_stage check-spelling "recieve|1" 0.7 spelling 0.6
  shot_stage check-translate "Vi ses på torsdag klockan två|0" 0.7 translate 4
  shot_stage check-copied "12 kg|0" 0.7 convert 0.3
  shot_settings guide-general general
  shot_settings guide-buttons buttons
  shot_settings guide-apps apps
  shot_settings check-guide guide
  shot_settings check-news news
  kill "$PID"; sleep 0.5
done
ls "$OUT"
