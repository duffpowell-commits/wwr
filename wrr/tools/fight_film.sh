#!/usr/bin/env bash
# Films two whole fights at a true 60 frames a second, however slowly this machine draws: every frame is drawn, then the
# next. A day 30 Duff with his own health, played by the bot that reacts late and fumbles (seg_film in autoplay.gd).
# Usage: tools/fight_film.sh [out.mp4]      Needs ffmpeg and xvfb.
cd "$(dirname "$0")/.."
OUT="$(realpath -m "${1:-/tmp/wrr-fight-film/fights.mp4}")"
DIR="$(mktemp -d)"
mkdir -p "$(dirname "$OUT")"
timeout 3000 xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . --audio-driver Dummy \
  --write-movie "$DIR/film.avi" --fixed-fps 60 --resolution 960x540 -- --autoplay="$DIR/shots" --segments=film --fps=60 > "$DIR/film.log" 2>&1
RAN=$?
grep -E "^FILM|^PASS|^FAIL|SCRIPT ERROR" "$DIR/film.log"
# No film of a run that broke: the game must finish by itself, pass every check, and win both fights.
if [ $RAN -ne 0 ] || grep -q "^FAIL\|SCRIPT ERROR" "$DIR/film.log" || ! grep -q "^AUTOPLAY PASS" "$DIR/film.log" || [ "$(grep -c "^FILM.*: win in" "$DIR/film.log")" -lt 2 ]; then
  echo "FILM FAIL (exit $RAN), log kept: $DIR/film.log"; exit 1
fi
set -e
ffmpeg -loglevel error -y -ss 1.5 -i "$DIR/film.avi" -an -c:v libx264 -crf 31 -preset slow -pix_fmt yuv420p -movflags +faststart "$OUT"
rm -rf "$DIR"
ls -la "$OUT"
