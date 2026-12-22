extends Node
## Do sharper skins (Look.SKIN_SHARP) shimmer when people move? Walks people past the kitchen and street cameras at 60
## steps a second and films each step at phone pixels: once per sharpness, and once at 4x the pixels as the truth.
##   blur    = how far a still frame is from the truth (lower = more detail kept)
##   shimmer = how much that error changes from one step to the next (what the eye sees as crawling)
##   change  = how much the picture changes from step to step, against the truth's own change (over 100% = busier than real)
## Twice: skins alone, then with the ink outline on as the game draws it. Numbers are out of 255, over the people's own pixels.
## Dec 22: sharp 0 shimmers 2.7 (kitchen) and 5.2 (street), 1.5 shimmers 2.4 and 3.9 and changes as much as the truth does.
## 1.0 measures a touch lower still, but it leaves orange scratches on Duff's shirt and jeans, so 1.5 stays.
## With ink on: 3.5 then 3.2 in the kitchen, 6.1 then 4.9 in the street.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 640x360 res://tools/shimmer.tscn -- --out=<dir>
const SHARP := [0.0, .5, 1.0, 1.5, 2.0, 2.5]
const STEPS := 36
const PX := Vector2i(520, 200)  ## the strip people walk through, cut from a 1080-high screen

var inked := false

func _ready() -> void:
	var out := "/tmp/shimmer"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	inked = OS.get_cmdline_user_args().has("--ink")
	await film("kitchen", ["duff", "sonny", "brittany"], Vector3(0, 8.6, 8.0), Vector3(0, 0, -.2), 44.0, out)
	await film("street", ["duff", "tab_dodger", "birthday_guy", "mr_comped", "the_critic"], Vector3(0, 4.6, 8.2), Vector3(0, .9, 0), 50.0, out)
	get_tree().quit()

func film(tag: String, who: Array, from: Vector3, at: Vector3, fov: float, out: String) -> void:
	var world := Node3D.new()
	add_child(world)
	Look.world(world, Color(.1, .09, .12), Color(.8, .76, .78), .6)
	Look.sun(world, -62, -18, Color(1, .96, .9), 1.05)
	Look.box(world, Vector3(20, .1, 20), Vector3(0, -.06, 0), Color(.35, .3, .33), false)
	var people := []
	var skins := []
	for i in who.size():
		var a := Art.actor(world, who[i])
		a.set_process(false)
		a.position = Vector3((i - (who.size() - 1) / 2.0) * .85, 0, (i % 2) * .5)
		a.face(PI / 2 + i * .9)
		a.move_at(1.6)
		a.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		a.player.seek(i * .23, true)
		people.append(a)
		for mi in a.find_children("*", "MeshInstance3D", true, false):
			for s in mi.get_surface_override_material_count():
				var m: Material = mi.get_surface_override_material(s)
				if m is ShaderMaterial and m.shader == Look.TOON:
					m.next_pass = m.next_pass.duplicate() if inked else null
					if inked: m.set_meta("ink", m.next_pass.get_shader_parameter("width_px"))
					skins.append(m)
	var views := []
	for scale in [1, 4]:
		var v := SubViewport.new()
		v.size = PX * scale
		v.msaa_3d = Viewport.MSAA_2X
		v.own_world_3d = false
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(v)
		var c := Camera3D.new()
		c.fov = rad_to_deg(2 * atan(tan(deg_to_rad(fov / 2)) * PX.y / 1080.0))
		v.add_child(c)
		c.position = from
		c.look_at(Vector3(0, .95, .2))  # same distance and size as in the game, aimed at the people
		c.current = true
		views.append(v)
	var before := {}
	var sums := {}
	var film_was := {}
	for x in SHARP + ["truth"]: sums[x] = [0.0, 0.0, 0.0]
	var n := 0
	for step in STEPS:
		for a in people:
			a.position.x += 1.6 / 60.0
			a.player.advance(1.0 / 60.0)
		var truth: Image = await shoot(views[1], skins, 0.0)
		truth.resize(PX.x, PX.y, Image.INTERPOLATE_LANCZOS)
		var t := truth.get_data()
		sums.truth[2] += _change(t, film_was.get("truth", PackedByteArray()))
		film_was.truth = t
		for x in SHARP:
			var img: Image = await shoot(views[0], skins, x)
			if step == STEPS - 1:
				img.save_png("%s/%s_sharp_%.1f.png" % [out, tag, x])
			var d := img.get_data()
			sums[x][2] += _change(d, film_was.get(x, PackedByteArray()))
			film_was[x] = d
			var err := PackedInt32Array()
			err.resize(d.size())
			var e := 0.0
			var f := 0.0
			var was: PackedInt32Array = before.get(x, PackedInt32Array())
			for i in d.size():
				var q := d[i] - t[i]
				err[i] = q
				e += absi(q)
				if not was.is_empty():
					f += absi(q - was[i])
			before[x] = err
			sums[x][0] += e / d.size()
			sums[x][1] += f / d.size()
		n += 1
		if step == STEPS - 1:
			truth.save_png("%s/%s_truth.png" % [out, tag])
	for x in SHARP:
		print("SHIMMER %s%s sharp %.1f: blur %.3f, shimmer %.3f, change %.1f%%" % [tag, " inked" if inked else "", x, sums[x][0] / n, sums[x][1] / (n - 1), sums[x][2] / sums.truth[2] * 100])
	for v in views: v.free()
	world.free()

func _change(a: PackedByteArray, b: PackedByteArray) -> float:
	var s := 0.0
	for i in b.size():
		s += absi(a[i] - b[i])
	return s / a.size()

func shoot(v: SubViewport, skins: Array, x: float) -> Image:
	for m in skins:
		m.set_shader_parameter("sharp", x)
		if inked:  # this strip is not 1080 high, so ask for the width that comes out the same
			m.next_pass.set_shader_parameter("width_px", m.get_meta("ink") * (v.size.y / float(PX.y)) / clampf(v.size.y / 1080.0, .4, 2.0))
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img
