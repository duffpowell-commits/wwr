extends Node
## What the harder town looks like: one foe blocking, one swinging, one braced. Same launch line as tools/distance_stills.gd.
func _ready() -> void:
	Game.save_path = "user://guard_stills.json"
	Game.new_game()
	Game.debug_jump(60)
	var s = load("res://scenes/street.gd").new()
	s.main = self
	s.data = {"enc": "dine_dash"}
	add_child(s)
	await get_tree().create_timer(.4).timeout
	await snap("/tmp/guard_card.png")
	for b in s.find_children("*", "Button", true, false):
		if b.text == "PUT 'EM UP": b.pressed.emit()
	await get_tree().create_timer(.5).timeout
	s.f.duff.pos = Vector2(-1, 0)
	for i in 5:
		s.f.foes[i].pos = [Vector2(.1, .1), Vector2(-1.9, .9), Vector2(1.6, -1.2), Vector2(2.4, 1.0), Vector2(3.2, -.2)][i]
		s.f.foes[i].cool = 9.0
	s.f.foes[0].state = "guard"
	s.f.foes[0].t = 9.0
	s.f.foes[1].state = "windup"
	s.f.foes[1].t = .5
	s.f.foes[1]["wind"] = .56
	await get_tree().create_timer(.12).timeout
	s.press("light")
	await get_tree().create_timer(.22).timeout
	s.process_mode = Node.PROCESS_MODE_DISABLED
	await snap("/tmp/guard.png")
	get_tree().quit()

func snap(path: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func goto(_a, _b := {}) -> void: pass
func advance() -> void: pass
func after_shift() -> void: pass
