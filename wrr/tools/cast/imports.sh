#!/usr/bin/env bash
# Import models/cast, then store the painted skins lossy (WebP) so the app stays small. Run after build.py.
cd "$(dirname "$0")/../.."
godot --headless --path . --import > /dev/null 2>&1
for f in models/cast/*_skin.jpg.import models/props/wrr/*.jpg.import models/surfaces/*.import models/title/*.import; do [ -f "$f" ] && sed -i 's/^compress\/mode=.*/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.85/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$f"; done
godot --headless --path . --import > /dev/null 2>&1
echo "CAST IMPORT $(ls models/cast/*.glb | wc -l) bodies, $(du -ch .godot/imported/*_skin.jpg-*.ctex 2>/dev/null | tail -1 | cut -f1) of skins"
