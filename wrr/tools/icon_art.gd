extends Node
## Renders the app icon from the game's own Duff: head, shoulders and a fist, on a mustard burst with The Ninth Round's red.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 res://tools/icon_art.tscn [-- --out=dir]
## icon.png (512, the game's own), launcher.png (192), and Android's two layers (432): his head and fist stay inside the
## middle circle that every phone's mask keeps.
const P := preload("res://scripts/prop_shapes.gd")
const PX := 1024

func _ready() -> void:
	var out := "res://models/icon"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	var back := await _shoot(func(s): _burst(s), 1.0)
	var near := await _shoot(func(s): _duff(s), .76)
	var far := await _shoot(func(s): _duff(s), 1.20)  # smaller in the frame: a phone's mask cuts the outer third off
	var whole := back.duplicate() as Image
	whole.blend_rect(near, Rect2i(0, 0, PX, PX), Vector2i.ZERO)
	_frame(whole)
	_save(whole, 512, out + "/icon.png")
	_save(whole, 192, out + "/launcher.png")
	_save(far, 432, out + "/adaptive_fore.png")
	back.convert(Image.FORMAT_RGB8)
	_save(back, 432, out + "/adaptive_back.png")
	get_tree().quit()

func _shoot(fill: Callable, zoom: float) -> Image:
	var v := SubViewport.new()
	v.size = Vector2i(PX, PX)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var s := Node3D.new()
	v.add_child(s)
	var env := Look.world(s, Color(0, 0, 0, 0), Color(.86, .74, .74), .62).environment
	env.background_mode = Environment.BG_CLEAR_COLOR
	Look.sun(s, -34, 32, Color(1, .92, .78), 1.05, false)
	fill.call(s)
	var cam := Camera3D.new()
	s.add_child(cam)
	cam.fov = 2 * rad_to_deg(atan(tan(deg_to_rad(12.5)) * zoom))
	cam.position = Vector3(0, 1.585, 2.6)
	cam.current = true
	for i in 4: await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	v.queue_free()
	return img

func _duff(s: Node3D) -> void:
	var d := Art.actor(s, "duff", 6.0)
	d.position = Vector3(.02, 0, 0)
	d.face(PI)
	d.hold("jab", 1.4)
	d.skeleton.force_update_all_bone_transforms()
	var head: Vector3 = (d.skeleton.global_transform * d.skeleton.get_bone_global_pose(d.skeleton.find_bone("Head"))).basis.z
	d.face(PI - atan2(head.x, head.z) - deg_to_rad(8))

func _burst(s: Node3D) -> void:
	var k := SetKit.new()
	k.box(Vector3(9, 9, .1), Vector3(0, 1.56, -3), "paint", Color(1.35, .26, .18), Vector3.ZERO, .002, "glow")
	for r in [[1.68, 1.06, Color(.50, .07, .08), 0.0, -2.8], [1.52, .92, Color(1.90, 1.20, .16), 0.0, -2.6], [.98, .70, Color(1.95, 1.62, .62), 11.0, -2.4]]:
		var star := PackedVector2Array()
		for i in 32:
			var a := TAU * i / 32
			star.append(Vector2(cos(a), sin(a)) * (r[0] * (1.0 + .10 * sin(i * 2.7)) if i % 2 == 0 else r[1]))
		k.cut(star, .02, Vector3(0, 1.60, r[4]), "paint", r[2], Vector3(0, 0, r[3]), "glow")
	k.done(s)

## The comic panel's edge: round corners and a thick line of ink.
func _frame(img: Image) -> void:
	var rad := PX * .20
	var line := PX * .034
	for y in PX:
		for x in PX:
			var q := Vector2(absf(x + .5 - PX / 2.0), absf(y + .5 - PX / 2.0)) - Vector2.ONE * (PX / 2.0 - rad)
			var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0) - rad  # distance to the edge, inside is minus
			if d < -line - 1: continue
			var c := img.get_pixel(x, y).lerp(Ui.INK, clampf(d + line + .5, 0, 1))
			c.a = clampf(.5 - d, 0, 1)
			img.set_pixel(x, y, c)

func _save(img: Image, px: int, path: String) -> void:
	var small := img.duplicate() as Image
	small.resize(px, px, Image.INTERPOLATE_LANCZOS)
	small.save_png(ProjectSettings.globalize_path(path))
	print("ICON ", path, " ", px)
