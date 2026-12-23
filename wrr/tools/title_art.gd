extends Node
## Renders the two title pictures from the game's own models: Duff on the block at night, the town behind him.
## wide = phone sideways: the logo's side of the street has no shop signs, The Ninth Round hangs clear of it, Duff right.
## tall = phone upright and tablets: Duff in the middle, the logo above his head, no signs behind it.
## Also writes where Duff and the signs landed (fractions of the picture) to data/title_marks.json, for the layout test.
## xvfb-run -a -s "-screen 0 2400x1400x24" godot --path . --rendering-driver opengl3 --resolution 1688x780 res://tools/title_art.tscn -- --shot=wide
## and the same with --resolution 2000x1250 and --shot=tall
const SHOTS := {
	"wide": {"town": 4.45, "leave_out": ["PAWN & ORDER", "SPIN CYCLE", "TEETH · CASH ONLY"], "duff": Vector3(2.42, 0, 2.0), "yaw": -14.0,
		"cam": Vector3(0, 1.15, 6.6), "look": Vector3(0, 1.50, 0),
		"crowd": [["the_champ", -5.4, -2.0, 38], ["coupon_queen", -3.9, -2.7, 24], ["coupon_clipper", -2.9, -1.05, 26], ["porch_pirate", -6.4, -.7, 48],
			["boffo", .0, -2.3, -4], ["the_landlord", 1.2, -2.9, -14], ["inspector_grimes", 5.75, -1.9, -38]]},
	"tall": {"town": 2.8, "leave_out": ["PAWN & ORDER", "SPIN CYCLE", "THE NINTH ROUND", "FIGHT NIGHT EVERY NIGHT", "TEETH · CASH ONLY", "HANK'S CUTS"],
		"duff": Vector3(0, 0, 2.1), "yaw": -8.0, "cam": Vector3(0, 1.61, 7.55), "look": Vector3(0, 1.61, 0),
		"crowd": [["the_champ", -1.75, -.6, 30], ["coupon_queen", -3.1, -1.6, 34], ["coupon_clipper", -.95, -2.4, 14], ["porch_pirate", -4.3, -.6, 48],
			["the_landlord", 1.15, -2.0, -14], ["boffo", 2.1, -.5, -26], ["window_warrior", 3.3, -1.5, -30], ["inspector_grimes", 4.6, -.9, -40]]},
}
const BIG := ["the_champ", "coupon_queen", "inspector_grimes", "the_landlord"]
var cam: Camera3D

func _ready() -> void:
	var id := "wide"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--shot="): id = x.get_slice("=", 1)
	var shot: Dictionary = SHOTS[id]
	Look.lite = false
	var s := Node3D.new(); add_child(s)
	Look.world(s, Color(.05, .05, .12), Color(.36, .38, .66), .62)
	Look.sun(s, -38, 24, Color(.55, .62, 1.0), .42)
	var town := Node3D.new(); s.add_child(town); town.position.x = shot.town
	Places.leave_out = shot.leave_out
	Places.dress(town, "street_night")
	Places.leave_out = []
	for x in [-6.4, 0.0, 6.4]: Look.lamp(s, Vector3(x, 3.6, -2.6), Color(1, .80, .48), 1.5, 7.0)
	var at: Vector3 = shot.duff
	Look.lamp(s, at + Vector3(1.65, 2.6, 1.5), Color(1, .84, .60), 1.5, 4.2)
	for c in shot.crowd:
		var a := Art.actor(s, c[0], 3.0)
		a.position = Vector3(c[1], 0, c[2]); a.face(PI + deg_to_rad(c[3]))
		a.player.play("rig/idle", 0); a.player.seek(fmod(absf(c[1]) * 1.7, 4.0), true); a.player.pause()
		if c[0] in BIG: a.scale = Vector3.ONE * 1.18
	var d := Art.actor(s, "duff", 3.4)
	d.position = at; d.face(PI + deg_to_rad(shot.yaw))
	d.player.play("rig/idle", 0); d.player.seek(.35, true); d.player.pause()
	cam = Camera3D.new(); s.add_child(cam); cam.fov = 38; cam.position = shot.cam; cam.look_at(shot.look); cam.make_current()
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://models/title/title_%s.jpg" % id, .88)
	var body := []
	for i in d.skeleton.get_bone_count():
		var p: Vector3 = d.skeleton.global_transform * d.skeleton.get_bone_global_pose(i).origin
		for o in [Vector3(-.12, 0, 0), Vector3(.12, 0, 0), Vector3(0, -.08, 0)]: body.append(p + o)
		if d.skeleton.get_bone_name(i) == "Head": body.append(p + Vector3(0, .34, 0))
	var out := {"duff": _frame(body), "signs": {}}
	for l in town.find_children("*", "Label3D", true, false):
		if l.visible and l.text in ["THE NINTH ROUND", "FIGHT NIGHT EVERY NIGHT"]:
			var b: AABB = l.get_aabb().grow(.12)
			out.signs[l.text] = _frame(range(8).map(func(i): return l.global_transform * b.get_endpoint(i)))
	var path := "res://data/title_marks.json"
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	all[id] = out
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(all, "  ", true) + "\n")
	print("TITLE ", id, " ", out)
	get_tree().quit()

## Points in the world -> [left, top, right, bottom] as fractions of the picture.
func _frame(points: Array) -> Array:
	var full := get_viewport().get_visible_rect().size
	var r := Rect2(cam.unproject_position(points[0]), Vector2.ZERO)
	for p in points: r = r.expand(cam.unproject_position(p))
	return [r.position.x / full.x, r.position.y / full.y, r.end.x / full.x, r.end.y / full.y].map(func(v): return snappedf(v, .001))
