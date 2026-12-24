extends Node
## Scene router. Every screen is a script under res://scenes/ built in code; `goto` swaps them.
## `--autoplay=<dir>` (after `--`) plays the night by itself and saves screenshots there.

var current: Node
var autoplay: Node
var turn_phone: CanvasLayer
var pause_menu: PauseMenu

func _ready() -> void:
	turn_phone = load("res://scripts/turn_phone.gd").new()
	turn_phone.on = OS.has_feature("web")
	add_child(turn_phone)
	pause_menu = load("res://scripts/pause_menu.gd").new()
	pause_menu.main = self
	add_child(pause_menu)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoplay"):
			autoplay = load("res://tools/autoplay.gd").new()
			autoplay.out_dir = a.get_slice("=", 1) if a.contains("=") else "user://autoplay"
			autoplay.main = self
			add_child(autoplay)
	goto("title")

# If a 3D screen runs under Tune.LITE_FPS in its first seconds, LITE mode turns on.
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

# ---------------------------------------------------------------- the night, in order: rush, pads, out back. Three times
## Whatever's next, from the record alone. NEW NIGHT and CONTINUE both come through here.
func night_goes_on() -> void:
	Game.turn = {}
	if Game.night.stage == "over":
		goto("grade")
	elif Night.is_boss(Game.night):
		goto("street")
	else:
		goto("kitchen")

func after_rush() -> void:
	goto("training")

func after_pads() -> void:
	goto("street")

func after_fight() -> void:
	if Game.night.stage == "over":
		goto("grade")
	else:
		goto("shape")  # he's a step further along: have a look at him
