#!/usr/bin/env bash
# Renders the pictures behind the cards again (places change, so do these) and imports them.
# Usage: tools/backdrop_art.sh [id,id,...] [out_dir]
cd "$(dirname "$0")/.."
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 640x296 \
  res://tools/backdrop_art.tscn -- ${1:+--only=$1} ${2:+--out=$2} | grep -E "SHOT|ERROR"
[ -n "$2" ] && exit
godot --headless --path . --import > /dev/null 2>&1
if grep -l "^compress/mode=0" models/backdrops/*.import | xargs -r sed -i "s/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.5/"; then  # a new picture: carried as WebP, not as raw pixels
  godot --headless --path . --import > /dev/null 2>&1
fi
