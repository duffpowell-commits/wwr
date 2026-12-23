extends Node
## What the harder town looks like: one still for each thing a foe's ring can say, and the opening's first card.
## Same launch line as tools/distance_stills.gd. Saves /tmp/ring_*.png.
var s: Node

func _ready() -> void:
	Game.save_path = "user://guard_stills.json"
	Game.new_game()
	s = load("res://scenes/street.gd").new()
	s.main = self
	s.data = {"enc": "bus_stop"}
	add_child(s)
	await get_tree().create_timer(.4).timeout
	await snap("card")
	for b in s.find_children("*", "Button", true, false):
		if b.text == "PUT 'EM UP": b.pressed.emit()
	await get_tree().create_timer(.4).timeout
	for what in ["windup", "guard", "open", "fake", "ducked"]:
		s.told.clear()
		s.f.duff.pos = Vector2(-1, 0)
		s.f.duff.hp = 100.0
		for i in 3:
			s.f.foes[i].pos = [Vector2(.2, .1), Vector2(2.2, 1.2), Vector2(2.6, -1.2)][i]
			s.f.foes[i].cool = 9.0
			s.f.foes[i].state = "approach"
			s.f.foes[i]["missed"] = false
			s.f.foes[i].hp = s.f.foes[i].max
		var him: Dictionary = s.f.foes[0]
		match what:
			"windup":
				s.f._wind_up(0, .56)
				him["fakes"] = false
				him["again"] = false
			"guard":
				him.state = "guard"
				him.t = Tune.GUARD_TIME
				s.press("light")
			"open":
				him.state = "strike"
				him.t = Tune.OPEN_TIME
				him["again"] = false
				him["missed"] = true
				s.f.events.append("open:0")
			"fake":
				him.state = "fake"
				him.t = Tune.FAKE_PAUSE
				s.f.events.append("fake:0")
			"ducked":
				him.pos = Vector2(-.1, 0)
				s.f.duff.same = 1
				s.f.duff.same_t = 1.0
				s.f.ramp = 1.0
				s.press("heavy")
		await get_tree().create_timer(.42 if what == "ducked" else .2).timeout
		s.process_mode = Node.PROCESS_MODE_DISABLED
		await snap(what)
		s.process_mode = Node.PROCESS_MODE_INHERIT
		await get_tree().create_timer(.9).timeout
	get_tree().quit()

func snap(what: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/ring_%s.png" % what)

func goto(_a, _b := {}) -> void: pass
func advance() -> void: pass
func after_shift() -> void: pass
