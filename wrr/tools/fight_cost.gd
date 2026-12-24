extends Node
## What a fight costs to draw, foe by foe, and what each part of the picture adds. Software-rendered numbers only
## compare with each other; draw calls and triangles are the same on a phone. --enc=dine_dash
func measure(label: String) -> void:
	for i in 4: await RenderingServer.frame_post_draw
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var t0 := Time.get_ticks_usec()
	for i in 14: await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - t0) / 14000.0
	print("COST %-34s %6.1f ms  draws %4d  tris %7d  texMB %.0f" % [label, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
func _ready() -> void:
	var enc := "dine_dash"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--enc="): enc = x.get_slice("=", 1)
	Game.save_path = "user://fight_cost.json"; Game.new_game(); Look.lite = false
	var s = load("res://scenes/street.gd").new(); s.set("main", self); s.set("data", {"enc": enc}); add_child(s)
	for c in s.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
	await get_tree().create_timer(.5).timeout
	await measure("%s, %d foes" % [enc, s.foe_actors.size()])
	for i in range(s.foe_actors.size() - 1, -1, -1):
		s.foe_actors[i].visible = false
		await measure("  %d foes showing" % i)
	for a in s.foe_actors: a.visible = true
	var place: Node3D = s.get_node("Place")
	place.visible = false; await measure("all foes, no set"); place.visible = true
	var inks := []
	for a in s.foe_actors + [s.duff]:
		for mi in a.find_children("*", "MeshInstance3D", true, false):
			for q in mi.get_surface_override_material_count():
				var m: Material = mi.get_surface_override_material(q)
				inks.append([m, m.next_pass]); m.next_pass = null
	await measure("all foes, no ink outline on people")
	for q in inks: q[0].next_pass = q[1]
	var lights: Array = s.find_children("*", "Light3D", true, false)
	print("LIGHTS ", lights.map(func(l): return "%s shadow=%s" % [l.get_class(), l.shadow_enabled]))
	var had := lights.filter(func(l): return l.shadow_enabled)
	for l in had: l.shadow_enabled = false
	await measure("all foes, no shadows")
	for l in had: l.shadow_enabled = true
	for l in lights.filter(func(l): return l is OmniLight3D): l.visible = false
	await measure("all foes, no lamps")
	get_tree().quit()
func advance() -> void: pass
func goto(_s: String, _d := {}) -> void: pass
