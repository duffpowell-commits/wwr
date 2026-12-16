#!/usr/bin/env bash
# Plays one whole day through the real screens and saves phone-size screenshots + a play log.
# Usage: tools/autoplay.sh [out_dir]   -> last check line "AUTOPLAY PASS"
cd "$(dirname "$0")/.."
OUT="${1:-/tmp/wrr-autoplay}"
rm -rf "$OUT"; mkdir -p "$OUT"
timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy \
  --resolution 844x390 -- --autoplay="$OUT" ${SEGMENTS:+--segments=$SEGMENTS} > "$OUT/autoplay.log" 2>&1
grep -E "^PASS|^FAIL|SCRIPT ERROR|^AUTOPLAY" "$OUT/autoplay.log"
grep -q "^AUTOPLAY PASS" "$OUT/autoplay.log" && ! grep -q "SCRIPT ERROR" "$OUT/autoplay.log"
