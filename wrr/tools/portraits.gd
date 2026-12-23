extends Node
## Head-and-shoulders cut-outs of the talking cast, from the game's own models, in the game's own shader, all under one
## light: Sonny, Madison, Brittany, and Octavia at each of her four ages. tools/portrait_tiles.py turns them into the
## framed pictures in models/portraits/.
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/portraits.tscn -- --out=<dir> [--who=sonny,..] [--yaw=-20,0,20] [--clip=idle@.35]
const SIZE := 1024
const TOP := .06
## yaw = how far they turn from the camera, clip/at = the pose, look = up from the head bone (m), tall = metres of picture
const SHOTS := {
	"sonny": {"yaw": 14.0, "clip": "idle", "at": .35, "up": .045, "tall": .74},
	"madison": {"yaw": 10.0, "clip": "idle", "at": .35, "up": .045, "tall": .56},
	"brittany": {"yaw": 14.0, "clip": "idle", "at": .35, "up": .035, "tall": .53},
	"octavia_baby": {"stage": "baby", "yaw": 14.0, "from_top": .152, "tall": .37},
	"octavia_toddler": {"stage": "toddler", "yaw": 14.0, "from_top": .172, "tall": .42},
	"octavia_adolescent": {"stage": "big_kid", "yaw": 14.0, "from_top": .205, "tall": .49},
	"octavia_teen": {"stage": "teen", "yaw": 14.0, "from_top": .205, "tall": .49},
}

static var LIGHT := Vector2(-28, -24)
static var soft := 1.0

func _ready() -> void:
	var out := "/tmp/portraits"
	var who: Array = SHOTS.keys()
	var yaws := []
	var clip := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--who="): who = Array(x.get_slice("=", 1).split(","))
		if x.begins_with("--yaw="): yaws = Array(x.get_slice("=", 1).split(",")).map(func(v): return float(v))
		if x.begins_with("--light="): LIGHT = Vector2(float(x.get_slice("=", 1).get_slice(",", 0)), float(x.get_slice(",", 1)))
		if x == "--soft": soft = 1.0
		if x.begins_with("--clip="): clip = x.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	var saved := 0
	var shots := 0
	for id in who:
		var s: Dictionary = SHOTS[id]
		for y in (yaws if not yaws.is_empty() else [s.yaw]):
			shots += 1
			var img := await _shoot(s, id, y, clip)
			var path := out.path_join("%s%s.png" % [id, "" if yaws.is_empty() else "_%d" % y])
			if img and not img.is_empty() and img.get_used_rect().size.x > SIZE / 3 and img.save_png(path) == OK:
				saved += 1
				print("PORTRAIT ", path)
	print("PORTRAITS %s %d of %d" % ["PASS" if saved == shots else "FAIL", saved, shots])
	get_tree().quit()

func _shoot(s: Dictionary, id: String, yaw: float, clip: String) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	Look.world(root, Color(0, 0, 0, 0), Color(.86, .82, .84), .62)
	Look.sun(root, LIGHT.x, LIGHT.y, Color(1, .95, .88), 1.0, false)
	var at: Vector3
	if s.has("stage"):
		var o := Look.octavia_model(root, s.stage, Vector3.ZERO)
		o.rotation.y = PI + deg_to_rad(yaw)
		at = Vector3(0, Look.octavia_height(s.stage) - s.from_top, 0)
	else:
		var a := Art.actor(root, id, 3.0)
		a.face(PI + deg_to_rad(yaw))
		a.player.play("rig/" + (clip.get_slice("@", 0) if clip != "" else s.clip), 0)
		a.player.seek(float(clip.get_slice("@", 1)) if clip != "" else s.at, true)
		a.player.pause()
		at = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("Head")).origin + Vector3(0, s.up, 0)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			if mi.get_surface_override_material(i) is ShaderMaterial:
				mi.get_surface_override_material(i).set_shader_parameter("soft", soft)
				# up close the ink creeps into the seams of her clothes: keep it to the silhouette
				if s.has("stage"): mi.get_surface_override_material(i).next_pass = Look.ink(2.6, .25)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 20
	cam.near = .02
	cam.position = at + Vector3(0, .02, s.tall / 2 / tan(deg_to_rad(10)))
	cam.look_at(at)
	cam.make_current()
	# every head sits the same way in its frame: hair just under the top edge, head in the middle
	for n in 2:
		var r := _head(await _look(vp))
		at += Vector3(r.get_center().x - .5, TOP - r.position.y, 0) * s.tall
		cam.position = at + Vector3(0, .02, s.tall / 2 / tan(deg_to_rad(10)))
		cam.look_at(at)
	var img := await _look(vp)
	vp.queue_free()
	return img

func _look(vp: SubViewport) -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()

## Where the head is, in fractions of the picture: from the hair down a third of the frame.
func _head(img: Image) -> Rect2:
	var top := img.get_used_rect().position.y
	var r := img.get_region(Rect2i(0, top, SIZE, SIZE / 3)).get_used_rect()
	return Rect2(Vector2(r.position.x, top) / SIZE, Vector2(r.size) / SIZE)
