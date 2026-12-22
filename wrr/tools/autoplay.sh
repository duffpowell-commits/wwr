#!/usr/bin/env bash
# Plays the game through the real screens and saves phone-size screenshots + a play log.
# Usage: [SEGMENTS=day,family,quests,endgame,replay,title,ending,stations,names,bars,first_time,week] tools/autoplay.sh [out_dir]
# Last line is "AUTOPLAY PASS" only when every check passed and no script error was printed.
cd "$(dirname "$0")/.."
OUT="${1:-/tmp/wrr-autoplay}"
rm -rf "$OUT"; mkdir -p "$OUT"
timeout 2400 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy \
  --resolution 844x390 -- --autoplay="$OUT" ${SEGMENTS:+--segments=$SEGMENTS} > "$OUT/autoplay.log" 2>&1
grep -E "^PASS|^FAIL|SCRIPT ERROR" "$OUT/autoplay.log"
if grep -q "SCRIPT ERROR" "$OUT/autoplay.log"; then echo "AUTOPLAY FAIL (script error)"; exit 1; fi
if grep -q "^AUTOPLAY PASS" "$OUT/autoplay.log"; then echo "AUTOPLAY PASS"; else echo "AUTOPLAY FAIL"; exit 1; fi
