extends "res://test_day_scene.gd"
## The 3D work at the stations (work_cam.gd), played with real touch events from the bed to the next morning.
##   godot --path <staged> [--headless] --resolution WxH --fixed-fps 30 --script test_work.gd -- <out|-> <clean|sloppy> [film]
## clean: every station through its forgiving one-tap button. sloppy: the same shift, but one patty is left to
## burn and two wrong bins are touched at the pass. The two runs must end on different grades and the same pay.
## film: saves every second frame under <out>/film for the footage.
var mode := "clean"
var film := false
var frame_no := 0
var clips := {} # station id -> {clip name: true}
var cam_faults: Array = []
var cam_seen := {} # station id -> picture was showing
var open_frames := 0
var stand_miss := {} # station id -> closest Duff's body got to the station's own standing spot (m)

func watch() -> void:
	if not s or not is_instance_valid(s) or not s.active: return
	var id: String = s.open_station_id()
	if id == "": return
	open_frames += 1
	var yaw: float = s.work_cam.SPEC[id].yaw
	var stand: Vector3 = s.DAY_SPOTS[id][1] + Vector3(-sin(yaw), 0, -cos(yaw)) * float(s.work_cam.SPEC[id].push)
	var off: Vector3 = s.actor.global_position - stand
	stand_miss[id] = minf(float(stand_miss.get(id, 99.0)), Vector2(off.x, off.z).length())
	var now: String = s.actor.current
	if now.begins_with("work:"):
		if not clips.has(id): clips[id] = {}
		clips[id][now.trim_prefix("work:")] = true
	if s.work_cam.showing():
		cam_seen[id] = true
		var pic: Rect2 = s.work_cam.get_global_rect(); var panel: Rect2 = s.open_station_node().get_global_rect()
		if not Rect2(Vector2.ZERO, s.hud.size).grow(.5).encloses(pic): cam_faults.append("%s picture leaves the screen %s" % [id, pic])
		if pic.intersects(panel): cam_faults.append("%s picture covers the panel %s %s" % [id, pic, panel])
		if pic.intersects(s.pause_button.get_global_rect()): cam_faults.append("%s picture covers Settings" % id)

func film_frame() -> void:
	frame_no += 1
	if not film or frame_no % 2 != 0: return
	root.get_texture().get_image().save_jpg(out.path_join("film/%06d.jpg" % (frame_no / 2)), .86)

## Settings need a real file here (the base suite's scene keeps none), so the reload check can see them survive.
const SETTINGS := "user://work_test_settings.cfg"
var mirror := {}
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"
	s.settings_path = SETTINGS; s.set("settings_mirror", mirror); s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await phys(1)
	await phys(2)

func touch(at: Vector2) -> void:
	var point := root.get_final_transform() * at
	for down in [true, false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)

## Sloppy grill: the first patty is put on and left alone until it burns; then the station is played as usual.
func play_grill(capture_name: String) -> bool:
	if mode == "sloppy":
		await tap(s.grill.tap_button)
		# Settings opened and closed mid-sear: the picture rests, then Duff is back at the grill, not standing idle.
		await phys(20); await tap(s.pause_button); await phys(10)
		check("paused mid-sear: the shift holds and the picture rests", s.paused_preview and not s.work_cam.visible)
		await tap(s.pause_resume); await phys(20)
		check("resumed: Duff is tending the grill again (%s)" % s.actor.current, not s.paused_preview and s.actor.current == "work:grill_tend" and s.work_cam.showing() == s.work_cam.picture.has_area())
		var n := 0
		while s.grill.burns == 0 and n < 3000: await phys(1); n += 1
		check("sloppy: a patty left on the grill burns (%d steps)" % n, s.grill.burns == 1)
		for i in 40: await phys(1)
		check("the burn shows in Duff's body: a reaction clip played", clips.get("grill", {}).has("react_bad"))
	return await super.play_grill(capture_name)

## Sloppy pass: two touches on bins that are not next on the ticket.
func play_pass(capture_name: String) -> bool:
	if mode == "sloppy":
		for i in 2:
			var wrong: int = (s.pass_ui.next_item() + 1 + i) % s.pass_ui.bins.size()
			if wrong == s.pass_ui.BELL: wrong = (wrong + 1) % s.pass_ui.bins.size()
			if wrong == s.pass_ui.next_item(): wrong = (wrong + 1) % s.pass_ui.bins.size()
			await touch(s.pass_ui.get_global_rect().position + (s.pass_ui.bins[wrong] as Rect2).get_center())
			for k in 20: await phys(1)
		check("sloppy: two wrong bins at the pass are two slips", s.pass_ui.misses == 2)
	return await super.play_pass(capture_name)

func rects() -> Array:
	var a: Array = []
	for st in [s.sink, s.grill, s.fryer, s.prep, s.salad, s.pass_ui]: a.append(Rect2(st.position, st.size))
	return a

func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() and args[0] != "-" else ""
	mode = args[1] if args.size() > 1 else "clean"
	film = args.size() > 2 and args[2] == "film" and out != ""
	if film: DirAccess.make_dir_recursive_absolute(out.path_join("film"))
	physics_frame.connect(watch); process_frame.connect(film_frame)
	if FileAccess.file_exists(SETTINGS): DirAccess.remove_absolute(SETTINGS)
	await new_scene(); s.reset_preview(); await phys(3); await frames(3)
	var hud: Vector2 = s.hud.size; var top := 200.0 if s.portrait else 94.0
	var full := Rect2(12, top, hud.x - 24, hud.y - top - 12)
	print("WORK window=", root.size, " hud=", hud, " portrait=", s.portrait, " mode=", mode)

	# 1. Off by default: every station panel keeps the reviewed rectangle, so its touch targets are the reviewed ones.
	check("Kitchen cam is off unless the build asks for it or the owner turns it on", not s.work_view and s.work_button.text == "Kitchen cam: off")
	var before := rects()
	var same := true
	for r in before: same = same and r.is_equal_approx(full)
	check("off: all six station panels fill the reviewed rectangle %s" % full, same)
	check("off: the picture claims nothing", not s.work_cam.picture.has_area() and not s.work_cam.visible)

	# 2. Turned on with real taps in Settings; it sticks.
	await tap(s.pause_button); check("Settings lists Kitchen cam", s.paused_preview and s.work_button.is_visible_in_tree())
	check("Settings still fits the screen with the extra row", Rect2(Vector2.ZERO, hud).encloses(s.pause_sheet.get_global_rect()))
	await tap(s.work_button); await frames(3)
	check("a tap turns Kitchen cam on, and only that", s.work_view and s.work_button.text == "Kitchen cam: on" and not s.large_text and not s.high_contrast)
	await tap(s.pause_resume)
	var slack := (hud.y - 960.0) if s.portrait else (hud.x - 960.0)
	var roomy: bool = slack >= s.work_cam.MIN_SLACK
	var after := rects(); var pic: Rect2 = s.work_cam.picture
	if roomy:
		var want := Vector2(516, 748) if s.portrait else Vector2(936, 434)
		var ok := pic.has_area()
		for r in after: ok = ok and (r.size - want).length() < 1.0 and not r.intersects(pic) and full.grow(.5).encloses(r)
		check("on, phone taller than 16:9: the picture takes the extra %d px and each panel is its 16:9 size %s" % [int(slack), want], ok)
		check("the picture is big enough to read (%s)" % pic.size, minf(pic.size.x, pic.size.y) >= s.work_cam.MIN_SLACK - 8.0)
	else:
		check("on, 16:9 screen: no room for a picture, panels unchanged", not pic.has_area() and after == before)

	# 3. The whole shift by touch.
	var route := ["ready","travel","prep","wash","grill","fryer","salad","pass","close","home","bill","eat","rest","bed"]
	var want_clips := {"prep": ["stock"], "wash": ["scrub","rinse","rack"], "grill": ["place_down","grill_tend","grill_flip","plate_up"],
		"fryer": ["fry_lower","fry_wait","fry_lift","plate_up"], "salad": ["toss"], "pass": ["place_down","bell"]}
	for id in route:
		await phys(2); setup_grid()
		if not await action(id, ("%02d-%s" % [route.find(id) + 1, id]) if out != "" and not film else ""):
			check("shift action " + id, false); s.reset_preview(); quit(1); return
		if want_clips.has(id):
			var got: Dictionary = clips.get(id, {}); var missing: Array = []
			for c in want_clips[id]:
				if not got.has(c): missing.append(c)
			check("%s: Duff did the job in 3D (%s)" % [id, ", ".join(got.keys())], missing.is_empty())
			check("%s: the picture showed while it was open" % id, cam_seen.has(id) == roomy)
			check("%s: Duff stood at the station's own spot, wherever it was opened from (%.3f m off)" % [id, float(stand_miss.get(id, 99.0))], float(stand_miss.get(id, 99.0)) < .01)
			await phys(30)
			check("%s closed: Duff is back on his spot in a walk/idle clip, picture gone" % id, s.actor.position == Vector3.ZERO and s.actor.current in ["idle","walking"] and not s.work_cam.visible)
		if id == "travel":
			await phys(4)
			check("the line is set with real food: raw patties on the tray, nothing plated yet", s.work_cam.tray_raw[0].visible and s.work_cam.tray_raw[1].visible and not s.work_cam.grill_plates[0][2].visible)
		if id == "grill":
			check("both burgers stay plated on the line after the grill", s.work_cam.grill_plates[0][2].visible and s.work_cam.grill_plates[1][2].visible and not s.work_cam.tray_raw[1].visible)
			# A reload in the middle of the shift keeps the work that is out on the line.
			await tap(s.save_button); var saved: Dictionary = s.loop.state.duplicate(true)
			s.queue_free(); await frames(2); await new_scene(); await phys(6)
			check("save and reload mid-shift: same day state, Kitchen cam still on, burgers still plated", s.loop.state == saved and s.work_view and s.work_cam.grill_plates[1][2].visible)
		if id == "fryer":
			var tints: Array = []
			for plate in s.work_cam.fry_plates: tints.append(((plate[1] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color)
			check("both plates of fries are out and fried, neither left the colour of raw potato (%s %s)" % [tints[0], tints[1]], s.work_cam.fry_plates[0][1].visible and s.work_cam.fry_plates[1][1].visible and tints[0].g < .86 and tints[1].g < .86)
		if id == "close":
			var g: Dictionary = s.loop.grade_summary()
			print("WORK_SHIFT mode=", mode, " grade=", s.loop.state.grade, " pay=", s.loop.state.shift_pay, " cash=", s.loop.state.cash, " results=", JSON.stringify(s.loop.station_results), " summary=", JSON.stringify(g))
			check("pay is the fixed $72 whatever the grade", s.loop.state.shift_pay == 72 and s.loop.state.cash == 80)
			check("all six stations were graded from what happened", s.loop.station_results.size() == 6)
			if mode == "clean": check("a clean shift grades S", s.loop.state.grade == "S")
			else:
				check("a sloppy shift does not grade S (%s)" % s.loop.state.grade, s.loop.state.grade != "S")
				check("the card names the burn and the slips", int(s.loop.station_results.grill.burns) == 1 and int(s.loop.station_results["pass"].misses) == 2)
	check("next morning: day 8, bills paid, rested", s.loop.state.finished and s.loop.state.cash == 2 and s.loop.state.energy == 97 and s.loop.state.day == 8)
	check("the picture never left the screen or covered a panel (%d station steps watched, shown at %d stations)" % [open_frames, cam_seen.size()], cam_faults.is_empty() and open_frames > 0 and cam_seen.size() == (6 if roomy else 0))
	for f in cam_faults.slice(0, 5): print("  CAM FAULT ", f)
	await tap(s.replay); await phys(6)
	check("replay: a new day starts at home with the plates cleared", s.loop.state.phase == "ready" and not s.work_cam.grill_plates[0][2].visible and not s.work_cam.fry_plates[0][1].visible)
	# A second shift in the same sitting: the kitchen outfit goes back on over a body that now carries the turner and sponge.
	for id in ["ready", "travel"]:
		await phys(2); setup_grid()
		if not await action(id, ""): check("second day action " + id, false); s.reset_preview(); quit(1); return
	await phys(4)
	check("second day: raw patties are back on the tray, nothing plated", s.work_cam.tray_raw[0].visible and s.work_cam.tray_raw[1].visible and not s.work_cam.grill_plates[0][2].visible)
	var own := true
	for held in [s.work_cam.spatula, s.work_cam.sponge]:
		for m in [held] + held.get_children():
			if m is MeshInstance3D: own = own and (m.material_override != null or m.get_surface_override_material(0) == null)
	check("second day: the turner and sponge keep their own materials under the kitchen outfit", own)
	s.reset_preview(); print("WORK ", "ALL PASS" if fails == 0 else "FAILED %d" % fails); quit(1 if fails else 0)
