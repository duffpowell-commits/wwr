extends Node
## Scene router. Every screen is a script under res://scenes/ built in code; `goto` swaps them.
## `--autoplay=<dir>` (after `--`) runs the whole day by itself and saves screenshots there.

var current: Node
var autoplay: Node
var turn_phone: CanvasLayer
var pause_menu: CanvasLayer

func _ready() -> void:
	turn_phone = load("res://scripts/turn_phone.gd").new()
	turn_phone.on = OS.has_feature("web")
	add_child(turn_phone)
	pause_menu = load("res://scripts/pause_menu.gd").new()
	pause_menu.main = self
	add_child(pause_menu)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoplay"):
			var dir := a.get_slice("=", 1) if a.contains("=") else "user://autoplay"
			autoplay = load("res://tools/autoplay.gd").new()
			autoplay.out_dir = dir
			autoplay.main = self
			add_child(autoplay)
	goto("title")

# Perf guard (M6): if a 3D screen runs under Tune.LITE_FPS in its first seconds, LITE mode turns on.
var _perf_t := 0.0
var _perf_frames := 0

func _process(dt: float) -> void:
	if Look.lite or not (current is Node3D) or Engine.time_scale != 1.0:
		return
	_perf_t += dt
	_perf_frames += 1
	if _perf_t >= 4.0:
		var fps := _perf_frames / _perf_t
		if fps < Tune.LITE_FPS and _perf_frames > 20:
			Look.lite = true
			Game.meta.lite = true
			Game.save_meta()
			Game.note("LITE mode on (%.0f FPS)." % fps)
		_perf_t = -INF

func goto(scene: String, data := {}) -> void:
	_perf_t = -1.0
	_perf_frames = 0
	if current:
		remove_child(current)  # out of the tree now, so the next screen can reuse its name
		current.queue_free()
	var s = load("res://scenes/%s.gd" % scene).new()
	s.name = scene.capitalize().replace(" ", "")
	s.set("main", self)
	s.set("data", data)
	add_child(s)
	current = s
	Game.note("Screen: " + scene)

## Where a loaded save picks up.
func resume() -> void:
	match Game.resume_target():
		"kitchen":
			run(way_to_work())  # the fare was paid when you left; a reload doesn't charge it again
		"after_shift":
			after_shift()  # already paid today: straight to the walk home
		_:
			goto("home")

# ---------------------------------------------------------------- flows: a run of screens
var flow: Array = []

func run(steps: Array) -> void:
	flow = steps
	advance()

## Next screen in the current flow (home for the evening when the flow runs out).
func advance() -> void:
	if flow.is_empty():
		if Game.slot == "shift":
			Game.set_slot("evening")
		goto("home")
		return
	var s: Dictionary = flow.pop_front()
	if s.has("slot"):
		Game.set_slot(s.slot)
	goto(s.scene, s.get("data", {}))

func fight_steps(id: String, walked_to_work := false, kind := "") -> Array:
	var on_foot := id == "bus_seat" and walked_to_work
	var e := Encounters.get_fight(id, on_foot, Game.day)
	var night: bool = e.set in ["street_night", "alley", "doorstep"]
	var intro := "walk_intro" if on_foot else "intro"
	if id == "dine_dash" and e.foes.size() == 3:
		intro = "intro_first"
	e = Encounters.vary(e, id, kind)
	var body := Game.line("fights/%s/%s" % [id, intro]) if kind == "" else Game.draft("fights/%s_%s" % [id, kind])
	if body == "":
		body = "%s and %s are waiting outside." % [e.foes[0].name.capitalize(), e.foes[1].name.capitalize()]
	return [
		{"scene": "story", "data": {"pages": [{"title": e.title, "body": body, "button": "FIGHT" if kind == "" else "GO", "color": Ui.RED}],
			"backdrop": "walk_to_work" if on_foot else Backdrops.for_fight(id), "advance": true, "music": "mus_edm_night" if night else "mus_edm_neighborhood",
			"bg": Color(.06, .06, .14) if night else Color(.12, .2, .3)}},
		{"scene": "street", "data": {"enc": id, "on_foot": on_foot, "kind": kind}},
	]

## Morning: out the door (optionally via Sonny's gym), any commute fight, then the shift.
func leave_for_work(train := false) -> void:
	var fare := Game.start_shift(train)
	var fare_text := "Bus pass: free ride." if fare == 0 else ("You're short on fare, so you walk. You pass the bus at every light." if fare < 0 else "Bus fare: %s." % Economy.money(fare))
	var walks := fare < 0  # then nothing on the card may say he's on the bus
	var line: String = Game.line("activity/morning:training") if train else ("" if walks else Game.line("bus_to_work"))
	var steps := [{"scene": "story", "data": {"pages": [{"title": "ON FOOT" if walks else "THE BUS",
		"body": (line + "\n\n" + fare_text).strip_edges()}],
		"backdrop": Backdrops.for_commute(fare), "advance": true, "music": "mus_edm_neighborhood"}}]
	run(steps + way_to_work())

## What's still on the way to the kitchen: the commute's fight, Sonny's pads, then the shift.
func way_to_work() -> Array:
	var steps := []
	var plan := Game.day_plan()
	if plan.has("morning") and not Game.done_today.has("fight:" + plan.morning):
		# Older saves have no transport marker and use the original bus presentation.
		steps += fight_steps(plan.morning, Game.done_today.has("walked_to_work"))
	if Game.owes_training():
		steps.append({"scene": "training"})
	steps.append({"scene": "kitchen"})
	return steps

## Kept for M1 callers: the plain commute.
func goto_shift() -> void:
	leave_for_work(false)

## After clocking out: the walk-home fight, any doorstep fight, then home for the evening.
func after_shift() -> void:
	var plan := Game.day_plan()
	var steps := []
	if plan.has("after_shift") and not Game.done_today.has("fight:" + plan.after_shift):
		var kind := "" if Game.trying else Encounters.variant(plan.after_shift, Game.day, Game.run_seed)
		var fight := fight_steps(plan.after_shift, false, kind)
		if kind == "" and Game.can_leave_bus_stop():
			fight[1].data["crosswalk_exit"] = true
		steps += fight
	if plan.has("evening") and not Game.done_today.has("fight:" + plan.evening):
		var porch := fight_steps(plan.evening)
		porch[0]["slot"] = "evening"
		steps += porch
	steps.append({"scene": "home", "slot": "evening"})
	run(steps)
