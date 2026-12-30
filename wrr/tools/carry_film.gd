extends Node
## A shift worked by the bot, close up, then Duff standing about with nothing in his hands. Runs on any version, so the same shift films before and after.
## godot --write-movie x.avi --fixed-fps 30 --resolution 640x720 ... res://tools/carry_film.tscn -- [--wide] [--idle]
const Bots = preload("res://tools/bots.gd")
var s: Node
var idle := false
var wide := false
var t := 0.0
func _ready() -> void:
	get_window().content_scale_size = Vector2i(640, 720) if not "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	idle = "--idle" in OS.get_cmdline_user_args()
	wide = "--wide" in OS.get_cmdline_user_args()
	Game.save_path = "user://carry_film.json"
	seed(7)
	Game.new_game()
	Game.debug_jump(12)
	Game.run_seed = 7
	Game.set_slot("shift")
	s = load("res://scenes/kitchen.gd").new()
	s.main = self
	add_child(s)
	s.k.recover_equipment_reset()
	for c in s.ui.get_children():
		if c.get_script() == null and c is Control and c.find_children("*", "Button", true, false).size() > 0: c.hide()
	s._start()
	s.bot_driven = true
	if not idle: s.bot = Bots.kitchen
	if not wide: s.ui.hide()

func _process(dt: float) -> void:
	t += dt
	if idle:
		s.k.chef = Vector2(0, .2)
		s.k.facing = Vector2(sin(t * .55 + .2), cos(t * .55 + .2)) if t < 5.4 else Vector2(sin(3.2), cos(3.2))
		s.bot_move = Vector2.ZERO
	if not wide:
		s.cam.fov = 21 if idle else 23
		s.cam.look_at(s.duff.position + Vector3(0, .85, 0))
	if t > (6.0 if idle else 20.0):
		get_tree().quit()

func after_shift() -> void: pass
func advance() -> void: pass
func goto(_a, _b = null) -> void: pass
