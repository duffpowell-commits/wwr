#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
bash tools/after_work/prepare_3d.sh "$1"
cp tools/after_work/day.gd "$1/tools/after_work/"
cp tools/after_work/full_day/*.gd tools/after_work/full_day/*.tscn "$1/"
icons=2f0df832b92bf51ff59286dc851ee9f8051240b9
mkdir -p "$1/assets/launcher"
for icon in app_icon_192.png app_icon_fg_432.png app_icon_bg_432.png app_icon_mono_432.png; do
    git show "$icons:assets/launcher/$icon" > "$1/assets/launcher/$icon"
done
git show 24499b58f2af8e1834f660cd9e18e63fcd69b069:spike_full3d/kitchen_preview.gd > "$1/kitchen_preview.gd"
python3 - "$1" <<'PY_STAGE'
from pathlib import Path
import sys
p=Path(sys.argv[1]); k=p/'kitchen_preview.gd'; s=k.read_text()
for old in ('\tcast()\n','\tatmosphere()\n'):
    assert s.count(old)==1; s=s.replace(old,'\t# Solo playable fixture, no duplicate actor/idle particles.\n')
k.write_text(s)
f=p/'project.godot';s=f.read_text().replace('WRR After Work 3D Preview','WRR Full Day Preview').replace('res://apartment_preview.tscn','res://day_scene.tscn');f.write_text(s)
f=p/'export_presets.cfg';s=f.read_text().replace('com.duffpowell.duffquest.afterwork3dpreview','com.duffpowell.duffquest.fulldaypreview').replace('WRR After Work 3D Preview','WRR Full Day Preview').replace('version/code=3','version/code=1').replace('version/name="0.3.0-debug"','version/name="0.1.0-debug"').replace('test_3d.gd, visual_bench.gd','test_3d.gd, test_day_scene.gd, test_motion.gd, test_dish_sink.gd, test_grill.gd, capture_motion.gd, capture_sink.gd, capture_grill.gd, bench_sink.gd, bench_grill.gd, dump_grill_geometry.gd, dump_sink_geometry.gd, audit_day.gd, visual_bench.gd');s=s.replace('screen/immersive_mode=true','screen/immersive_mode=true\nlauncher_icons/main_192x192="res://assets/launcher/app_icon_192.png"\nlauncher_icons/adaptive_foreground_432x432="res://assets/launcher/app_icon_fg_432.png"\nlauncher_icons/adaptive_background_432x432="res://assets/launcher/app_icon_bg_432.png"\nlauncher_icons/adaptive_monochrome_432x432="res://assets/launcher/app_icon_mono_432.png"')
f.write_text(s)
PY_STAGE
