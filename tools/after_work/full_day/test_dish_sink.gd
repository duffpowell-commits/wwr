extends SceneTree
## Dish-pit minigame: real injected touches (InputEventScreenTouch/Drag) through the GUI, never
## direct calls, for completion, cancellation, pause, background, save/resume and layout.
## Optional user arg: capture directory (rendered runs only).
var fails := 0
var s: Node3D
var out := ""
var drag_frames := 0
func _initialize() -> void: call_deferred("run")
func check(msg: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ")+msg)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func rendered() -> bool: return DisplayServer.get_name() != "headless"
func snap(name: String) -> void:
	if out == "" or not rendered(): return
	await frames(3); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func to_screen(sink_local: Vector2) -> Vector2: return root.get_final_transform() * (s.sink.get_global_transform() * sink_local)
func touch(at: Vector2, down: bool, index := 2) -> void:
	var e := InputEventScreenTouch.new(); e.index = index; e.pressed = down; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func drag_to(at: Vector2, index := 2) -> void:
	var e := InputEventScreenDrag.new(); e.index = index; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
	drag_frames += 1; await process_frame
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
## Human-paced zigzag strokes (about 22 px per 60 Hz frame) across the plate until it can be rinsed.
func scrub_by_drag() -> int:
	var k = s.sink; var r: float = k.radius; var strokes := 0
	var start: Vector2 = k.plate_pos + Vector2(-r*.6,-r*.55)
	touch(start,true); await process_frame
	var p := start
	while k.step == k.Step.SCRUB and strokes < 40:
		var row := -r*.6 + (strokes % 7) * r*.2
		var target: Vector2 = k.plate_pos + Vector2(r*.65 if strokes % 2 == 0 else -r*.65,row)
		var n := maxi(1,int(p.distance_to(target)/22.0))
		for i in n: await drag_to(p.lerp(target,float(i+1)/n))
		p = target; strokes += 1
	touch(p,false); await process_frame
	return strokes
func carry(to: Vector2, hold_frames := 0) -> void:
	var k = s.sink; var p: Vector2 = k.plate_pos
	touch(p,true); await process_frame
	var n := maxi(1,int(p.distance_to(to)/22.0))
	for i in n: await drag_to(p.lerp(to,float(i+1)/n))
	for i in hold_frames: await drag_to(to)
	touch(to,false); await frames(2)
func rinse_and_rack_by_drag() -> void:
	var k = s.sink
	await carry(Vector2(k.stream_x,k.plate_pos.y))
	var until := Time.get_ticks_msec() + 6000
	while k.step == k.Step.RINSE and Time.get_ticks_msec() < until: await process_frame; drag_frames += 1
	check("rinse completes under the running tap",k.step == k.Step.RACK)
	await carry(k.rack.get_center())
func open_at_sink() -> void:
	s.player.position = s.DAY_SPOTS.wash[1]; await physics_frame; await physics_frame
	s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	check("sink prompt visible",s.prompt.visible and s.prompt.text == "Use Dish sink")
	await tap(s.prompt); check("one tap on Use opens the dish pit",s.sink_open and s.pending.is_empty() and not s.card.visible); await frames(3)
	while s.station_shield > 0.0: await physics_frame
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await physics_frame
	await frames(3)
func layout_checks(tag: String) -> void:
	if not rendered(): return
	var area := Rect2(Vector2.ZERO,s.hud.size); var k = s.sink
	check(tag+" sink inside viewport",area.encloses(k.get_rect()))
	check(tag+" sink clear of top bar and pause",not k.get_rect().intersects(s.hud.get_node("Bar").get_rect()) and not k.get_rect().intersects(s.pause_button.get_rect()))
	for b in [k.tap_button,k.cancel_button]:
		var physical := root.get_final_transform().basis_xform(b.size)
		check(tag+" touch size "+b.text,physical.x >= 44 and physical.y >= 44 and Rect2(Vector2.ZERO,k.size).encloses(b.get_rect()))
	check(tag+" buttons separate",not k.tap_button.get_rect().intersects(k.cancel_button.get_rect()))
	var play := Rect2(Vector2.ZERO,k.size)
	check(tag+" basin, rack and plate in view",play.encloses(k.basin) and play.encloses(k.rack) and k.radius >= 30 and not k.basin.intersects(k.rack))
	check(tag+" plate clear of buttons",k.plate_pos.y + k.radius < k.tap_button.position.y)
	check(tag+" header text fits",k.title.get_minimum_size().x <= k.size.x - 20 or k.title.autowrap_mode != TextServer.AUTOWRAP_OFF)
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	await new_scene(); s.reset_preview(); await frames(2)
	for id in ["ready","travel","prep"]: s.loop.choose(id)
	s.sync_zone(); s.checkpoint(); s.refresh(); await frames(3)
	var before: Dictionary = s.loop.state.duplicate(true); var history_before: Array = s.loop.history.duplicate()
	check("other stations stay instant",s.loop.state.phase == "wash" and s.loop.state.stations.size() == 1)
	await open_at_sink()
	check("confirm opens the dish pit, not the reward",s.sink_open and s.sink.visible and s.loop.state == before and s.loop.history == history_before)
	check("movement and joystick hidden while washing",not s.joy.visible and not s.prompt.visible and not s.card.visible and s.pause_button.visible)
	await layout_checks("open"); await snap("sink-01-open")
	# Joystick corner touches must not move Duff while the sink is open.
	var held: Vector3 = s.player.position
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*Vector2(80,s.hud.size.y-80); Input.parse_input_event(e); Input.flush_buffered_events()
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = e.position + Vector2(60,0); Input.parse_input_event(d); Input.flush_buffered_events()
	for i in 10: await physics_frame
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
	check("joystick ignored during sink",s.player.position.distance_to(held) < .01 and s.stick_id == -1)
	check("thumb resting in the joystick corner does not cancel",s.sink_open and s.sink.visible)
	# Tap alternative: fixed share per tap.
	var cf: float = s.sink.clean_fraction()
	await tap(s.sink.tap_button)
	check("one accessible tap scrubs a quarter",absf(s.sink.clean_fraction()-cf-.25) < .02 and s.sink.step == s.sink.Step.SCRUB)
	var at_cancel: float = s.sink.clean_fraction()
	# Cancel: no reward, no skipped task, nothing changes in the day.
	await tap(s.sink.cancel_button)
	check("cancel closes the sink",not s.sink_open and not s.sink.visible and s.joy.visible)
	check("cancel keeps the task and the day unchanged",s.loop.state == before and s.loop.history == history_before and s.loop.wash_racked == 0)
	check("cancel cannot complete afterwards",not s.sink.completed)
	s.sink.finished.emit(); await frames(1)
	check("stray finish after cancel is ignored",s.loop.state.phase == "wash" and s.loop.state == before)
	# Reopen and wash plate 1 entirely with drag gestures.
	await open_at_sink(); check("reopen keeps plate 1 in hand",s.sink_open and s.sink.racked == 0 and is_equal_approx(s.sink.clean_fraction(),at_cancel))
	drag_frames = 0
	var p0: Vector2 = s.sink.plate_pos
	touch(p0,true); await process_frame; await drag_to(p0 + Vector2(30,0)); var once: float = s.sink.clean_fraction()
	if s.sink.get("sponge_at") != null:
		check("sponge follows the finger while scrubbing",s.sink.sponge_t > 0.0 and s.sink.sponge_at.distance_to(p0 + Vector2(30,0)) < 1.0)
	for i in 20: await drag_to(p0 + Vector2(30,0))
	touch(p0 + Vector2(30,0),false); await process_frame
	check("repeated touch at one point adds no scrubbing",once > 0.0 and is_equal_approx(s.sink.clean_fraction(),once))
	if s.sink.get("sponge_at") != null:
		check("station palette textures build",s.sink.P.brushed_steel() is Texture2D and s.sink.P.sponge() is Texture2D)
	var strokes := await scrub_by_drag()
	print("SINK_STROKES plate1=",strokes)
	check("drag scrubbing reaches rinse",s.sink.step == s.sink.Step.RINSE and s.sink.clean_fraction() == 1.0)
	await snap("sink-02-rinse")
	var k = s.sink
	await carry(Vector2(k.stream_x,k.plate_pos.y))
	for i in 20: await process_frame
	await snap("sink-03-rinsing")
	var until := Time.get_ticks_msec() + 6000
	while k.step == k.Step.RINSE and Time.get_ticks_msec() < until: await process_frame
	check("rinse completes under the running tap",k.step == k.Step.RACK)
	await carry(k.basin.get_center() + Vector2(-k.radius,0))
	check("dropping outside the rack does not rack",k.step == k.Step.RACK and k.racked == 0)
	await carry(k.rack.get_center())
	if k.get("rack_anim") != null: check("racking starts the rack drop animation",k.rack_anim > 0.0 and k.racked == 1)
	check("drag to rack racks plate 1",k.racked == 1 and k.step == k.Step.SCRUB and s.loop.wash_racked == 1 and s.loop.state.phase == "wash")
	check("plate progress saved, no reward yet",s.loop.state == before and D_saved_racked() == 1)
	await snap("sink-04-racked")
	# Pause mid plate 2: frozen and hidden; input ignored; resume keeps progress.
	await tap(k.tap_button); var mid: float = k.clean_fraction()
	await tap(s.pause_button)
	check("pause hides and freezes the sink",s.paused_preview and not k.visible and k.frozen and s.pause_sheet.visible)
	# Deliver the gesture straight to the frozen sink (a screen touch here could land on Resume).
	for ev in [InputEventScreenTouch.new(),InputEventScreenDrag.new()]:
		ev.index = 2; ev.position = k.plate_pos + Vector2(40,0)
		if ev is InputEventScreenTouch: ev.pressed = true
		k._gui_input(ev)
	k.tap(); await frames(2)
	check("paused sink ignores gestures and taps",is_equal_approx(k.clean_fraction(),mid) and k.pointer == -99)
	await tap(s.large_button); await tap(s.contrast_button); await frames(3)
	check("accessibility reaches the sink",k.large and k.contrast)
	await tap(s.pause_resume); await frames(3)
	check("resume restores the same plate",not s.paused_preview and k.visible and not k.frozen and k.racked == 1 and is_equal_approx(k.clean_fraction(),mid))
	await layout_checks("large-contrast"); await snap("sink-05-large-contrast")
	await tap(s.pause_button); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume); await frames(2)
	# Background mid plate 2, then a cold restart: racked plate kept, partial plate redone, no reward.
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await frames(3)
	check("background pauses and checkpoints the sink",s.paused_preview and not k.visible and D_saved_racked() == 1)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED); await frames(3)
	check("foreground stays paused",s.paused_preview and s.loop.state == before)
	var pos: Vector3 = s.player.position
	s.queue_free(); await frames(2); await new_scene()
	check("cold resume reopens the dish pit where it left off: wash still pending, one plate racked",s.loop.state == before and s.loop.wash_racked == 1 and s.sink_open and s.player.position.distance_to(pos) < .12)
	while s.station_shield > 0.0: await physics_frame # the reopened station shields its opening tap too
	check("resume card offers to keep washing",s.sink_open and s.sink.racked == 1 and s.sink.clean_fraction() < .001 and s.sink.step == s.sink.Step.SCRUB)
	k = s.sink
	# Plate 2: tap alternative only.
	var taps := 0
	while k.racked == 1 and taps < 20: await tap(k.tap_button); taps += 1
	print("SINK_TAPS plate2=",taps)
	check("plate 2 completes by taps alone",k.racked == 2 and taps <= 9 and s.loop.wash_racked == 2)
	# Rotate mid plate 3 (rendered only): layout re-seats, progress survives.
	if rendered():
		var old := root.size
		root.size = Vector2i(old.y,old.x); DisplayServer.window_set_size(root.size); await frames(8)
		check("rotation keeps the sink open on plate 3",s.sink_open and k.racked == 2)
		await layout_checks("rotated"); await snap("sink-06-rotated")
		root.size = old; DisplayServer.window_set_size(old); await frames(8)
	var clock_before: int = s.loop.state.day_clock
	# Slips already made this shift (plate 1 was dropped short of the rack) survive the cold resume.
	var base: int = k.misses
	check("slips made before the cold resume are kept",base == 1)
	await scrub_by_drag()
	# Hold the plate under the running tap until it's rinsed, then lift: a correct rinse is never a slip.
	var held_at: Vector2 = k.plate_pos; var under := Vector2(k.stream_x,k.plate_pos.y)
	touch(held_at,true); await process_frame
	for i in 8: await drag_to(held_at.lerp(under,float(i+1)/8))
	var rinse_until := Time.get_ticks_msec() + 6000
	while k.step == k.Step.RINSE and Time.get_ticks_msec() < rinse_until: await drag_to(under)
	touch(under,false); await frames(2)
	check("plate 3 rinsed and ready to rack",k.step == k.Step.RACK and k.racked == 2)
	check("lifting after a held rinse is not a slip",k.misses == base)
	var tp: Vector2 = k.plate_pos; touch(tp,true); await frames(2); touch(tp,false); await frames(2)
	check("a plain tap on the plate is not a slip",k.misses == base)
	await carry(k.plate_pos + Vector2(0,-k.radius*.6))
	check("a real carry that misses the rack is one slip",k.misses == base + 1 and k.step == k.Step.RACK and k.racked == 2)
	check("a counted slip says so on screen",k.hint.text == k.SLIP_LINE)
	await frames(2); check("the slip line fits without clipping",k.hint.get_visible_line_count() >= k.hint.get_line_count())
	if out != "": await snap("sink-07-slip-line")
	k.set_accessibility(true,false); k.hint.text = k.SLIP_LINE; await frames(3) # the toggle redraws the step hint; measure the slip line itself
	check("the slip line fits in large text",k.hint.get_visible_line_count() >= k.hint.get_line_count())
	if out != "": await snap("sink-08-slip-line-large")
	k.set_accessibility(false,false); await frames(2)
	# A system-cancelled touch (gesture nav, incoming call) over the rack is not a drop.
	var cp: Vector2 = k.plate_pos
	touch(cp,true); await process_frame
	for i in 6: await drag_to(cp.lerp(k.rack.get_center(),float(i+1)/6))
	check("plate picked up before the cancel",k.holding and k.pointer == 2)
	var ce := InputEventScreenTouch.new(); ce.index = 2; ce.pressed = false; ce.canceled = true; ce.position = to_screen(k.rack.get_center()); Input.parse_input_event(ce); Input.flush_buffered_events(); await frames(2)
	check("cancelled touch over the rack doesn't rack the plate",k.racked == 2 and k.step == k.Step.RACK and k.pointer == -99 and not k.holding and s.sink_open and s.loop.history.count("wash") == 0)
	await carry(k.rack.get_center()); await frames(2)
	check("reward lands at once and RACK FULL stays up a beat",s.loop.history.count("wash") == 1 and s.loop.state.phase == "grill" and s.sink_open and k.visible and k.title.text == "RACK FULL")
	var hold_until := Time.get_ticks_msec() + 5000
	while s.sink_open and Time.get_ticks_msec() < hold_until: await process_frame
	check("finishing completes wash exactly once",not s.sink_open and s.loop.state.phase == "grill" and s.loop.history.count("wash") == 1)
	check("wash reward unchanged",s.loop.state.day_clock == clock_before + 45 and s.loop.state.stations.size() == 2 and s.loop.state.cash == before.cash and s.loop.state.energy == before.energy and s.loop.state.relationship == before.relationship)
	var after: Dictionary = s.loop.state.duplicate(true)
	s.sink_finished(); k.finished.emit(); k.tap(); s.open_sink(); await frames(2)
	check("repeat completion is a no-op",s.loop.state == after and not s.sink_open and not s.loop.choose("wash"))
	check("grill is next and instant",s.active_spots().has("grill") and s.loop.reason("grill") == "")
	s.queue_free(); await frames(2); await new_scene()
	check("resume after completion keeps it done",s.loop.state == after and s.loop.wash_racked == 0)
	# Paced play time for the full drag run (60 Hz), reported for the 20-40 s target.
	print("SINK_DRAG_FRAMES ",drag_frames)
	s.reset_preview(); quit(1 if fails else 0)
func D_saved_racked() -> int:
	var f := FileAccess.open("user://full_day_preview_test.json",FileAccess.READ)
	if f == null: return -1
	var data = JSON.parse_string(f.get_as_text())
	return int(data.get("wash_racked",0)) if data is Dictionary else -1
