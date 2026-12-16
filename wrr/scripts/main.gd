extends Node
## Scene router. Every screen is a script under res://scenes/ built in code; `goto` swaps them.
## `--autoplay=<dir>` (after `--`) runs the whole day by itself and saves screenshots there.

var current: Node
var autoplay: Node

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoplay"):
			var dir := a.get_slice("=", 1) if a.contains("=") else "user://autoplay"
			autoplay = load("res://tools/autoplay.gd").new()
			autoplay.out_dir = dir
			autoplay.main = self
			add_child(autoplay)
	goto("title")

func goto(scene: String, data := {}) -> void:
	if current:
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
	match Game.slot:
		"shift":
			goto_shift()
		_:
			goto("home")

func goto_shift() -> void:
	var fare := Game.pay_bus()
	var fare_text := "Bus pass: free ride." if fare == 0 else "Bus fare: %s." % Economy.money(fare)
	goto("story", {"pages": [{"title": "THE BUS", "body": Game.line("bus_to_work") + "\n\n" + fare_text}],
		"next": "kitchen", "music": "mus_edm_neighborhood"})
