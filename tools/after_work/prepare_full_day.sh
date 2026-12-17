#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
bash tools/after_work/prepare_3d.sh "$1"
cp tools/after_work/day.gd "$1/tools/after_work/"
cp tools/after_work/full_day/*.gd tools/after_work/full_day/*.tscn "$1/"
# T-063: the town scripts (full_day/town_*.gd) parse in every full-day stage, so their neighbourhood sources ride along.
# Unused unless the town scene is the main scene (prepare_town.sh); the full-day entry point is unchanged.
cp spike_full3d/neighborhood/geography.gd "$1/nb_geography.gd"
cp spike_full3d/neighborhood/kit.gd "$1/nb_kit.gd"
cp spike_full3d/porch_daylight.gd "$1/porch_daylight.gd"
# Art lane overlay: station food sprites (draw-only; tools/after_work/full_day/art/make_food.py).
mkdir -p "$1/wrr_food" && cp tools/after_work/full_day/art/food/*.png "$1/wrr_food/"
# Pre-baked kitchen_dress textures (imported with mipmaps; kitchen_dress.gd builds them itself if absent).
# 3D work at the stations (work_cam.gd): authored work clips for the shared rig and the modelled food/hand props.
cp tools/after_work/full_day/art/work_clips/work_clips.res "$1/models/work_clips.res"
cp tools/after_work/full_day/art/food3d/food3d.glb "$1/models/wrr_food3d.glb"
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
# The pinned grill carried two 38 cm brown cylinders as patties. The work view puts real-size modelled patties
# on the line instead (work_cam.gd), so the stand-ins come off the staged copy.
old='''	var food := material(Color("#70462e"), 0, .77)
	weather(food, 57, false)
	for x in [-.36, .24]:
		var patty := cylinder(s, Vector3(x, 1.16, -.1), .19, .09, food)
		var patty_mesh := patty.mesh as CylinderMesh
		patty_mesh.top_radius = .175
		patty_mesh.bottom_radius = .18
		for i in 3:
			box(s, Vector3(x - .1 + i * .1, 1.21, -.1), Vector3(.019, .008, .28), dark)
'''
assert s.count(old)==1; s=s.replace(old,'\t# Patties: modelled food placed by work_cam.gd.\n')
# Same for the fryer's stand-in baskets (five steel fins, two rails and a handle per well): the work view lowers
# and lifts a modelled wire basket of fries in the right well and plates on a cover board over the left one.
old='''		for i in 5:
			box(s, Vector3(x - .22 + i * .11, 1.18, -.08), Vector3(.018, .18, .55), steel)
		for z in [-.36, .2]:
			box(s, Vector3(x, 1.26, z), Vector3(.55, .04, .025), steel)
		box(s, Vector3(x, 1.27, .42), Vector3(.055, .055, .50), dark)
'''
assert s.count(old)==1; s=s.replace(old,'')
old='''	for x in [-.39,.39]:
		for i in 7:
			box(fryer_node,Vector3(x,1.23,-.34+i*.09),Vector3(.54,.018,.018),chrome)
		for dx in [-.28,.28]:
			for y in [1.12,1.19]:
				box(fryer_node,Vector3(x+dx,y,-.08),Vector3(.018,.016,.55),chrome)
		for i in 6:
			box(fryer_node,Vector3(x-.19+i*.07,1.13,-.05),Vector3(.038,.032,.24),amber).rotation.y = .15 * (i%3)
'''
assert s.count(old)==1; s=s.replace(old,'')
# The grill's loose turner and three floating bun halves: the turner is in Duff's hand now and the buns are on the plates.
old='''	box(grill_node,Vector3(.64,1.15,.20),Vector3(.19,.025,.24),steel)
	box(grill_node,Vector3(.64,1.17,.42),Vector3(.06,.04,.23),dark)
	for i in 3:
		cylinder(grill_node,Vector3(-.54+i*.16,1.18,.28),.08,.035,wood)
'''
assert s.count(old)==1; s=s.replace(old,'')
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
