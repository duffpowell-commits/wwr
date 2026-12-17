#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
bash tools/after_work/prepare_3d.sh "$1"
cp tools/after_work/day.gd "$1/tools/after_work/"
cp tools/after_work/full_day/*.gd tools/after_work/full_day/*.tscn "$1/"
# Art lane overlay: station food sprites (draw-only; tools/after_work/full_day/art/make_food.py).
mkdir -p "$1/wrr_food" && cp tools/after_work/full_day/art/food/*.png "$1/wrr_food/"
# Pre-baked kitchen_dress textures (imported with mipmaps; kitchen_dress.gd builds them itself if absent).
mkdir -p "$1/wrr_tex" && cp tools/after_work/full_day/art/kitchen_tex/*.png tools/after_work/full_day/art/kitchen_tex/*.png.import "$1/wrr_tex/"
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
# Art lane: dress surfaces/light in place right after the pinned builder lights the room (kitchen_dress.gd).
assert s.count('\tlighting()\n')==1; s=s.replace('\tlighting()\n','\tlighting()\n\tpreload("res://kitchen_dress.gd").apply(self)\n')
k.write_text(s)
# Art lane: couch and preview bed visual meshes on the staged apartment copy, once its room is built (apartment_dress.gd).
a=p/'apartment_preview.gd'; s=a.read_text(); assert s.count('\tadd_contact_shadows()\n')==1
a.write_text(s.replace('\tadd_contact_shadows()\n','\tadd_contact_shadows()\n\tpreload("res://apartment_dress.gd").apply(room)\n'))
f=p/'project.godot';s=f.read_text().replace('WRR After Work 3D Preview','WRR Full Day Preview').replace('res://apartment_preview.tscn','res://day_scene.tscn');f.write_text(s)
# Staged copy only: single-threaded import. Godot 4.7.x can crash (signal 11, "/root: The caller thread can't call
# propagate_notification()") inside a multithreaded texture-import batch (CI run 46809443764). Known editor-side race;
# turning off Editor > Import > Use Multiple Threads avoids it (forum.godotengine.org/t/141845). Editor-only: no game change.
s=f.read_text(); assert 'use_multiple_threads' not in s
s=s.replace('[editor]\n','[editor]\n\nimport/use_multiple_threads=false\n',1) if '[editor]\n' in s else s+'\n[editor]\n\nimport/use_multiple_threads=false\n'
f.write_text(s)
f=p/'export_presets.cfg';s=f.read_text().replace('com.duffpowell.duffquest.afterwork3dpreview','com.duffpowell.duffquest.fulldaypreview').replace('WRR After Work 3D Preview','WRR Full Day Preview').replace('version/code=3','version/code=1').replace('version/name="0.3.0-debug"','version/name="0.1.0-debug"').replace('test_3d.gd, visual_bench.gd','test_3d.gd, test_day_scene.gd, test_motion.gd, test_dish_sink.gd, test_grill.gd, test_fryer.gd, test_prep.gd, test_salad.gd, test_pass.gd, capture_motion.gd, capture_sink.gd, capture_grill.gd, capture_fryer.gd, capture_prep.gd, capture_salad.gd, capture_pass.gd, art_shots.gd, food_shots.gd, bake_textures.gd, bench_sink.gd, bench_grill.gd, bench_fryer.gd, bench_prep.gd, bench_salad.gd, bench_pass.gd, dump_grill_geometry.gd, dump_fryer_geometry.gd, dump_sink_geometry.gd, record_route.gd, audit_day.gd, visual_bench.gd');s=s.replace('screen/immersive_mode=true','screen/immersive_mode=true\nlauncher_icons/main_192x192="res://assets/launcher/app_icon_192.png"\nlauncher_icons/adaptive_foreground_432x432="res://assets/launcher/app_icon_fg_432.png"\nlauncher_icons/adaptive_background_432x432="res://assets/launcher/app_icon_bg_432.png"\nlauncher_icons/adaptive_monochrome_432x432="res://assets/launcher/app_icon_mono_432.png"')
f.write_text(s)
PY_STAGE
