#!/usr/bin/env bash
# Plays the whole game, day 1 to the credits, with no jumps and no pictures. Last line: WHOLE RUN PASS or WHOLE RUN FAIL.
# Usage: tools/whole_run.sh [log_file] [machine|average|sloppy] [couch|madison|octavia|bag|mix] [seed]
cd "$(dirname "$0")/.."
LOG="${1:-/tmp/wrr-whole-run.log}"
timeout 5400 godot --headless --path . --fixed-fps 60 --audio-driver Dummy -- --autoplay="$LOG.d" --segments=life --player="${2:-machine}" --home="${3:-couch}" --seed="${4:-0}" > "$LOG" 2>&1
grep -E "^PASS|^FAIL|SCRIPT ERROR|^LIFE END|^LIFE quests" "$LOG"
if grep -q "^AUTOPLAY PASS" "$LOG" && ! grep -q "SCRIPT ERROR" "$LOG"; then echo "WHOLE RUN PASS"; else echo "WHOLE RUN FAIL"; exit 1; fi
