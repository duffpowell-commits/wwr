extends Node3D
## Duff with each food in his hands, standing and walking, from the front, the side, behind and the kitchen's own camera.
## godot ... --resolution 1610x1500 res://tools/carry_lab.tscn -- --out=x.png
const FoodLook = preload("res://scripts/food_look.gd")
func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var out := "/tmp/carry.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	var kitchen = load("res://scenes/kitchen.gd").new()
	var rows := [["patty_raw", []], ["bun", []], ["lettuce_raw", []], ["lettuce", []], ["fries", []], ["plate", ["bun", "patty"]]]
	var views := [["idle", 0.0, 0, 5.0], ["idle", 0.0, 70, 5.0], ["idle", 0.0, 160, 25.0], ["idle", 0.0, 0, 47.0], ["idle", 0.0, 60, 47.0], ["walking", .3, -60, 47.0], ["walking", .8, 180, 47.0]]
	for r in rows.size():
		for c in views.size():
			var sv := SubViewport.new(); sv.size = Vector2i(230, 250); sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(sv)
			var e := WorldEnvironment.new(); e.environment = Environment.new(); sv.add_child(e)
			e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.55, .6, .65)
			e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE
			var n := Node3D.new(); sv.add_child(n)
			var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.9; n.add_child(cam)
			var p := deg_to_rad(views[c][3]); cam.position = Vector3(0, .95 + sin(p) * 6, cos(p) * 6); cam.look_at(Vector3(0, .95, 0)); cam.make_current()
			var a: Node3D = Art.actor(n, "duff", 1.8)
			a.arm("carry_" + FoodLook.carried(rows[r][0]), kitchen._item(rows[r][0], rows[r][1]))
			a.face(PI + deg_to_rad(views[c][2]))
			a.hold(views[c][0], views[c][1])
			var t := TextureRect.new(); t.texture = sv.get_texture(); t.position = Vector2(c * 230, r * 250); add_child(t)
	for i in 6: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	kitchen.free()
	get_tree().quit()
