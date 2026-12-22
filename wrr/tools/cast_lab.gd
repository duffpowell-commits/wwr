extends Node
## Look at a hand-built body straight from its GLB file, no import needed, beside Duff in the game's shader.
## godot ... res://tools/cast_lab.tscn -- --glb=/tmp/a.glb[,b.glb] --out=dir [--views=full,back,head,side,walk,jab,ko] [--no-duff]
const RigActor = preload("res://rig_actor.gd")
var out := "/tmp/lab"
var cam: Camera3D
func _ready() -> void:
	var glbs := PackedStringArray(); var views := "full,back,head,side"; var beside := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--glb="): glbs = x.get_slice("=", 1).split(",")
		if x.begins_with("--views="): views = x.get_slice("=", 1)
		if x == "--no-duff": beside = false
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	var s := Node3D.new(); add_child(s)
	Look.world(s, Color(.62, .66, .74), Color(.8, .78, .8), .6)
	Look.sun(s, -48, -28, Color(1, .96, .9), 1.05)
	Look.box(s, Vector3(12, .2, 9), Vector3(0, -.1, 0), Color(.44, .43, .48), false)
	cam = Camera3D.new(); s.add_child(cam); cam.make_current(); cam.fov = 22
	var duff := Art.actor(s, "duff", 2.6)
	for g in glbs:
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		doc.append_from_file(g, st)
		var body := doc.generate_scene(st) as Node3D
		var a = RigActor.new(); s.add_child(a)
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		a.dress(body, g.get_file().get_basename(), (sk.get_bone_global_rest(sk.find_bone("Head")).origin.y * .01 + .14) * 1.125, "cast")
		Look.skin(a, 2.6)
		var id := g.get_file().get_basename()
		for w in views.split(","):
			var clip := "idle"; var at := .35; var yaw := 25.0; var head := false
			match w:
				"front": yaw = 0
				"back": yaw = 205
				"left": yaw = 90
				"head": yaw = 20; head = true
				"headf": yaw = 0; head = true
				"side": yaw = 85; head = true
				"walk": clip = "walking"; at = .28; yaw = 50
				"run": clip = "running"; at = .2; yaw = 60
				"jab": clip = "hook"; at = .9; yaw = 40
				"ko": clip = "ko"; at = 2.2; yaw = 40
				"taunt": clip = "taunt"; at = 1.6
				"throw": clip = "throw"; at = 1.2; yaw = 40
			duff.visible = beside and not head
			duff.position.x = -.60; a.position.x = .55 if duff.visible else 0.0
			for n in [duff, a]:
				n.face(PI + deg_to_rad(yaw)); n.player.play("rig/" + (clip if n.has_clip(clip) else "idle"), 0); n.player.seek(at, true); n.player.pause()
			if head:
				var h: Vector3 = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("Head")).origin
				cam.position = h + Vector3(0, .12, 1.75); cam.look_at(h + Vector3(0, .08, 0))
			else:
				cam.position = Vector3(0, 1.3, 6.0); cam.look_at(Vector3(0, .95, 0))
			for i in 2: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [id, w]))
		a.free()
	get_tree().quit()
