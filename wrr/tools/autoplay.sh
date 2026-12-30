#!/usr/bin/env bash
# Plays the game through the real screens and saves phone-size screenshots + a play log.
# Usage: [SEGMENTS=day,family,quests,endgame,replay,title,ending,stations,names,bars,picks,first_time,week,try,text,phone,faces,screens,resume,big_jar,pause,corner,red_hand,batch1,variety,counter,reactions,held] tools/autoplay.sh [out_dir]
# FPS=60 steps the game at a true 60 a second however slowly it draws. HEADLESS=1 plays with no pictures (fast).
# FIGHTS=2 plays another set of fights in the bars segment (with FPS=, the same number is the same fights every time).
# Last line is "AUTOPLAY PASS" only when every check passed and no script error was printed.
cd "$(dirname "$0")/.."
OUT="${1:-/tmp/wrr-autoplay}"
rm -rf "$OUT"; mkdir -p "$OUT"
RUN=(xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3)
[ -n "$HEADLESS" ] && RUN=(godot --headless)
timeout 2400 "${RUN[@]}" --path . --audio-driver Dummy ${FPS:+--fixed-fps $FPS} \
  --resolution 844x390 -- --autoplay="$OUT" ${SEGMENTS:+--segments=$SEGMENTS} ${FPS:+--fps=$FPS} ${FIGHTS:+--fights=$FIGHTS} > "$OUT/autoplay.log" 2>&1
grep -E "^PASS|^FAIL|SCRIPT ERROR" "$OUT/autoplay.log"
if grep -q "SCRIPT ERROR" "$OUT/autoplay.log"; then echo "AUTOPLAY FAIL (script error)"; exit 1; fi
if grep -q "^AUTOPLAY PASS" "$OUT/autoplay.log"; then echo "AUTOPLAY PASS"; else echo "AUTOPLAY FAIL"; exit 1; fi
