extends Node
## Renders every picture that sits behind a card (scripts/backdrops.gd) from the game's own places and people:
##   tools/backdrop_art.sh            all of them, into models/backdrops
##   tools/backdrop_art.sh pit_champ,door_silk    just those
## A card covers the middle, so the people and the telling thing stand in the outer thirds: `x` is how far across the
## picture somebody's middle is (0 left, 1 right), `d` how many metres from the camera. A 16:9 phone sees .09 to .91.

const P := preload("res://scripts/prop_shapes.gd")
const Town := preload("res://tools/town_model.gd")
const MAP := Vector2i(1408, 896)  ## the city map's picture: the five districts on its left, the country under the list of quests
const SIZE := Vector2i(1152, 532)
const FOV := 40.0
const L := .165
const R := .835
## set: a place from scripts/places.gd, "home" (Rooms.apartment, with `slot`). cam: where the camera stands (z 5.5, 1.5 m
## up unless it says so); tilt: degrees up. who: [character, x, d, yaw (+ looks to the right), clip, seconds in, scale].
## out: everybody that much nearer the edge, where the card has a portrait on it and so is wider.
const SHOTS := {
	"garage_truck": {"out": .05, "set": "garage", "cam": Vector3(.55, 1.5, 3.6), "who": [["brittany", L, 3.0, 24, "idle", .4]]},
	"garage_friends": {"out": .05, "set": "garage", "cam": Vector3(-6.4, 1.5, 3.4), "who": [["brittany", R, 3.1, -22, "idle", 1.6], ["duff", L, 3.2, 28, "idle", .5]]},
	"garage_mob": {"out": .05, "set": "garage", "cam": Vector3(1.6, 1.5, 4.6), "who": [["duff", L, 3.2, 40, "idle", .5], ["angry_investor", R, 3.2, -30, "idle", .7], ["regional_manager", .94, 4.4, -34, "idle", 1.4], ["lawyer_f", .73, 5.2, -20, "idle", .4]]},
	"pit_tryout": {"out": .05, "set": "pit", "who": [["brittany", L, 3.2, 26, "idle", .4], ["undercard", R, 3.2, -28, "idle", .4], ["porch_pirate", .94, 4.3, -34, "idle", 1.4]]},
	"pit_twins": {"out": .05, "set": "pit", "who": [["the_twin", R, 3.2, -26, "idle", .4], ["the_twin", .95, 4.2, -34, "idle", .4], ["getaway_guy", L, 3.3, 28, "idle", 1.4]]},
	"pit_gauntlet": {"out": .05, "set": "pit", "who": [["the_bouncer", R, 3.2, -26, "idle", .4], ["the_ref", L, 3.2, 26, "taunt", .5], ["the_bookie", .945, 4.3, -34, "idle", 1.4], ["the_cutman", .055, 4.3, 34, "idle", 2.2]]},
	"pit_champ": {"out": .05, "set": "pit", "who": [["the_champ", R, 3.0, -24, "idle", .4, 1.15], ["duff", L, 3.2, 40, "idle", .5], ["hype_man", .95, 4.4, -34, "idle", .7]]},
	"store_aisle": {"set": "grocery", "who": [["binder_barb", R, 3.2, -26, "idle", .4], ["clipper_carl", L, 3.2, 28, "idle", 1.2], ["rain_ron", .945, 4.3, -34, "idle", 2.0]]},
	"store_lot": {"set": "store_lot", "who": [["cart_knight", R, 3.2, -26, "idle", .4], ["sample_lady", L, 3.2, 28, "idle", 1.2], ["binder_barb", .945, 4.3, -34, "idle", 2.0], ["clipper_carl", .055, 4.3, 34, "idle", .7]]},
	"store_queen": {"set": "grocery", "who": [["coupon_queen", R, 3.1, -24, "idle", .4, 1.15], ["duff", L, 3.2, 40, "idle", .5], ["the_bagger", .95, 4.4, -34, "idle", 1.2]]},
	"daycare_tour": {"set": "daycare", "who": [["duff", L, 3.2, 28, "idle", .5], ["ms_prim", R, 3.3, -26, "idle", .4]]},
	"daycare_lot": {"set": "daycare_lot", "who": [["soccer_mom", R, 3.2, -26, "idle", .4], ["crossfit_dad", L, 3.2, 28, "taunt", .5], ["lawyer_m", .945, 4.3, -34, "idle", 1.4]]},
	"daycare_prim": {"set": "daycare", "cam": Vector3(-1.5, 1.4, 5.5), "who": [["ms_prim", R, 2.7, -22, "idle", .7, 1.1], ["duff", L, 3.4, 44, "idle", .5]]},
	"nursery_shadows": {"set": "nightmare", "who": [["the_shadow", R, 3.2, -26, "idle", .4], ["closet_shadow", .945, 4.3, -34, "idle", .7], ["duff", L, 3.2, 36, "idle", .5]]},
	"nursery_sheep": {"set": "nightmare", "who": [["mobile_sheep", R, 3.2, -26, "idle", .4], ["ceiling_fan", L, 3.3, 28, "idle", 1.2], ["sleep_debt", .945, 4.3, -34, "idle", 2.0]]},
	"nursery_sandman": {"set": "nightmare", "who": [["the_sandman", R, 2.9, -24, "idle", .4, 1.15], ["duff", L, 3.2, 40, "idle", .5]]},
	"vargas_crew": {"set": "vic_street", "who": [["dishwasher", R, 3.2, -26, "idle", .4], ["server_f", L, 3.2, 28, "idle", 1.2], ["server_m", .945, 4.3, -34, "idle", 2.0]]},
	"vargas_cookoff": {"set": "cookoff", "who": [["vic_vargas", R, 3.0, -24, "idle", .4, 1.1], ["duff", L, 3.2, 40, "idle", .5], ["sous_chef", .95, 4.3, -34, "idle", 1.2]]},
	"vargas_after": {"set": "vic_street", "cam": Vector3(1.0, 1.5, 4.6), "who": [["vic_vargas", R, 3.0, -30, "idle", 1.4], ["duff", L, 3.2, 40, "idle", .5]]},
	"attic_dales": {"set": "attic", "tilt": -3.0, "who": [["cousin_dale", R, 3.2, -26, "idle", .4], ["dales_wife", L, 3.2, 28, "idle", 1.2], ["other_dale", .945, 4.3, -34, "idle", 2.0]]},
	"kitchen_grimes": {"set": "kitchen_rush", "who": [["inspector_grimes", R, 3.0, -24, "idle", .4, 1.1], ["sonny", L, 3.3, 28, "idle", 1.2], ["the_notary", .95, 4.3, -34, "idle", 2.0]]},
	"alley_goons": {"set": "alley", "who": [["goon_hairnet", R, 3.1, -26, "idle", .4], ["goon_clipboard", L, 3.2, 28, "idle", 1.2], ["goon_sanitizer", .945, 4.3, -34, "idle", 2.0], ["the_notary", .055, 4.3, 34, "idle", .7]]},
	"alley_dash": {"set": "alley", "who": [["tab_dodger", R, 3.2, -26, "idle", .4], ["mr_comped", L, 3.2, 28, "idle", 1.2], ["birthday_guy", .945, 4.3, -34, "idle", .7], ["the_critic", .055, 4.3, 34, "idle", .7]]},
	"door_tracksuit": {"set": "doorstep", "who": [["velvet_tracksuit", R, 3.1, -26, "idle", .4], ["duff", L, 3.2, 36, "idle", .5], ["the_driver", .945, 4.3, -34, "idle", 1.2]]},
	"door_boffo": {"set": "doorstep", "who": [["boffo", R, 3.1, -26, "idle", .4], ["balloon_guy", L, 3.2, 28, "idle", 1.2], ["binder_barb", .945, 4.3, -34, "idle", 1.2]]},
	"door_silk": {"set": "doorstep", "who": [["mr_silk", R, 3.0, -24, "idle", .4, 1.1], ["duff", L, 3.2, 40, "idle", .5], ["the_bookie", .95, 4.3, -34, "idle", 1.2]]},
	"doorstep_pirate": {"out": .05, "set": "doorstep", "who": [["porch_pirate", R, 3.1, -26, "idle", .4], ["lookout_larry", L, 3.2, 28, "idle", 1.2], ["getaway_guy", .945, 4.3, -34, "idle", 1.2]]},
	"office_hr": {"set": "office", "who": [["hr_karen", R, 3.1, -26, "idle", .4], ["hr_kevin", L, 3.2, 28, "idle", 1.2], ["the_intern", .945, 4.3, -34, "idle", 1.2]]},
	"office_managers": {"set": "office", "cam": Vector3(3.0, 1.5, 5.5), "who": [["regional_manager", R, 3.1, -26, "idle", .7], ["synergy", L, 3.2, 28, "idle", 1.2], ["hr_kevin", .945, 4.3, -34, "idle", 1.2], ["hr_karen", .055, 4.3, 34, "idle", .7]]},
	"freezer_blaze": {"set": "walkin", "who": [["blaze_bellamy", R, 3.0, -24, "idle", .4, 1.1], ["duff", L, 3.2, 40, "idle", .5], ["lawyer_f", .95, 4.3, -34, "idle", 1.2]]},
	"block_offer": {"set": "street_day", "cam": Vector3(-2.8, 1.5, 4.6), "who": [["lawyer_f", R, 3.1, -26, "idle", .4], ["sonny", L, 3.2, 26, "idle", 1.2], ["duff", .055, 4.0, 34, "idle", .5]]},
	"stage_prelims": {"set": "stage", "who": [["dales_wife", R, 3.1, -26, "idle", .7], ["split_steve", L, 3.2, 28, "idle", 1.2], ["choreographer", .945, 4.3, -34, "idle", 1.2]]},
	"stage_finals": {"set": "stage", "who": [["stage_grandpa", R, 3.1, -26, "idle", .4], ["the_mc", L, 3.2, 28, "idle", .7], ["spray_tan", .945, 4.3, -34, "idle", 1.2], ["soccer_mom", .055, 4.3, 34, "idle", .7]]},
	"tower_lobby": {"set": "lobby", "who": [["the_doorman", R, 3.1, -26, "idle", .4], ["server_m", L, 3.2, 28, "idle", 1.2]]},
	"tower_lawyers": {"set": "lawoffice", "who": [["lawyer_m", R, 3.1, -26, "idle", .4], ["lawyer_f", L, 3.2, 28, "idle", 1.2], ["angry_investor", .945, 4.3, -34, "idle", 1.2], ["the_notary", .055, 4.3, 34, "idle", .7]]},
	"tower_roof": {"set": "roof", "tilt": 1.0, "who": [["the_landlord", R, 3.0, -24, "idle", .4, 1.15], ["duff", L, 3.2, 40, "idle", .5], ["the_super", .95, 4.3, -34, "idle", 1.2]]},
	"tower_deed": {"set": "roof", "tilt": 1.0, "cam": Vector3(2.4, 1.5, 4.6), "who": [["duff", L, 3.0, 20, "idle", 1.4]]},
	"sale_clothes": {"set": "garage_sale", "who": [["other_dale", R, 3.1, -26, "idle", .4], ["window_warrior", L, 3.2, 28, "idle", 1.2], ["the_bagger", .945, 4.3, -34, "idle", 1.2]]},
	"sale_crib": {"set": "garage_sale_crib", "who": [["sir_sendsback", R, 3.1, -26, "idle", .4], ["lot_pete", L, 3.2, 28, "idle", 1.2], ["tab_dodger", .945, 4.3, -34, "idle", 1.2], ["the_super", .055, 4.3, 34, "idle", .7]]},
	"strip_groom": {"set": "strip", "who": [["the_groom", R, 3.1, -26, "idle", .7], ["best_man", L, 3.2, 28, "idle", 1.2], ["birthday_guy", .945, 4.3, -34, "idle", 1.2]]},
	"strip_surge": {"set": "strip", "cam": Vector3(3.0, 1.5, 5.5), "who": [["the_critic", R, 3.1, -26, "idle", .7], ["coupon_clipper", L, 3.2, 28, "idle", 1.2], ["lookout_larry", .945, 4.3, -34, "idle", 1.2], ["synergy", .055, 4.3, 34, "idle", .7]]},
	"strip_tipper": {"set": "strip", "who": [["gold_suit", R, 3.1, -26, "idle", .4], ["the_bouncer", L, 3.1, 28, "idle", 1.2, 1.1], ["the_driver", .945, 4.3, -34, "idle", 1.2]]},
	"pet_aisle": {"set": "pet_store", "who": [["the_bagger", R, 3.1, -26, "idle", .4], ["the_intern", L, 3.2, 28, "idle", 1.2], ["clipper_carl", .945, 4.3, -34, "idle", 2.0]]},
	"walk_to_work": {"set": "street_day", "cam": Vector3(4.6, 1.5, 5.2), "who": [["duff", L, 3.2, 62, "walking", .35]]},
	"bus_ride": {"set": "bus", "who": [["duff", L, 3.2, 24, "idle", 1.4]]},
	"bus_seat": {"set": "bus", "who": [["window_warrior", R, 3.1, -26, "idle", .4], ["manspreader", L, 3.2, 28, "idle", 1.2]]},
	"bus_reader": {"set": "bus", "cam": Vector3(2.4, 1.5, 5.5), "who": [["the_driver", R, 3.1, -26, "idle", .4], ["coupon_clipper", L, 3.2, 28, "idle", 1.2], ["window_warrior", .945, 4.3, -34, "idle", 1.4]]},
	"bus_stop": {"set": "street_night", "cam": Vector3(4.0, 1.5, 5.5), "who": [["sir_sendsback", R, 3.1, -26, "idle", .4], ["coupon_clipper", L, 3.2, 28, "idle", 1.2], ["lot_pete", .945, 4.3, -34, "idle", 1.2]]},
	"home_evening": {"set": "home", "slot": "evening", "cam": Vector3(.4, 1.5, 2.6), "tilt": -5.0, "who": [["duff", L, 3.0, 26, "idle", .5], ["madison", R, 3.4, -26, "idle", 1.2]]},
	"home_bills": {"set": "home", "slot": "night", "cam": Vector3(.4, 1.6, 2.6), "tilt": -6.0, "props": "bills", "who": [["duff", R, 3.0, -30, "idle", 1.4]]},
	"home_morning": {"out": .05, "set": "home", "slot": "morning", "cam": Vector3(-1.2, 1.6, 2.6), "tilt": -6.0, "who": [["duff", L, 3.0, 26, "idle", .5], ["madison", R, 3.3, -26, "idle", .5]]},
}
var cam: Camera3D

func _ready() -> void:
	var out := "res://models/backdrops"
	var only := []
	var kind := "webp"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--only="): only = Array(x.get_slice("=", 1).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	var view := SubViewport.new()
	view.size = SIZE
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	for id in SHOTS:
		if not only.is_empty() and id not in only: continue
		var s := stage(SHOTS[id])
		view.add_child(s)
		_people(s, SHOTS[id])
		if SHOTS[id].get("props", "") == "bills": _bills(s)
		for i in 4: await RenderingServer.frame_post_draw
		_save(view.get_texture().get_image(), out.path_join(id + "." + kind))
		view.remove_child(s)
		s.free()
	if only.is_empty() or "city_map" in only: await _city_map(view, out)
	get_tree().quit()

## The town from up high, and where its districts are in the picture (data/city_marks.json): scenes/city.gd hangs the live
## signs on those spots.
func _city_map(view: SubViewport, out: String) -> void:
	view.size = MAP
	var s := Node3D.new()
	Look.world(s, Color(.62, .50, .66), Color(.70, .62, .80), .62)
	var sun := Look.sun(s, -38, -48, Color(1, .74, .50), .95)
	sun.directional_shadow_max_distance = 110
	for q in [[-12.4, 11.2, Color(1, .3, .8), 6.0], [-17.4, 11.0, Color(1, .5, .7), 4.5], [-7.4, 11.0, Color(.4, .8, 1), 4.5], [-11.4, 4.0, Color(1, .7, .4), 4.0]]:
		Look.lamp(s, Vector3(q[0], 2.2, q[1]), q[2], 1.6, q[3])
	SetKit.forget()
	var k := SetKit.new()
	Town.build(k, s)
	k.done(s, 1.5)
	cam = Camera3D.new()
	s.add_child(cam)
	cam.fov = 27
	cam.rotation_degrees.x = -41
	cam.position = Vector3(1.5, 0, -7) + cam.basis.z * 78
	cam.current = true
	view.add_child(s)
	for i in 5: await RenderingServer.frame_post_draw
	_save(view.get_texture().get_image(), out.path_join("city_map.webp"), 215000)
	var marks := {}
	for id in Town.SIGNS:
		var g: Rect2 = Town.GROUND[id]
		var pts := PackedVector2Array()
		for c in [g.position, g.position + Vector2(g.size.x, 0), g.end, g.position + Vector2(0, g.size.y)]:
			for y in [0.0, Town.TALL[id]]: pts.append(_spot(Vector3(c.x, y, c.y)))
		var hull := Geometry2D.convex_hull(pts)
		hull.remove_at(hull.size() - 1)
		marks[id] = {"sign": _pair(_spot(Town.SIGNS[id])), "ground": Array(hull).map(_pair)}
	if out.begins_with("res://"):
		FileAccess.open("res://data/city_marks.json", FileAccess.WRITE).store_string(JSON.stringify(marks, "  ", true) + "\n")
	print("MARKS ", marks)

## A place in the town -> how far across and down the picture it is, 0 to 1.
func _spot(p: Vector3) -> Vector2:
	return cam.unproject_position(p) / Vector2(MAP)

static func _pair(v: Vector2) -> Array:
	return [snappedf(v.x, .001), snappedf(v.y, .001)]

static func _save(img: Image, path: String, budget := 58000) -> void:
	img.convert(Image.FORMAT_RGB8)
	var full := ProjectSettings.globalize_path(path)
	for q in [.82, .74, .66, .58, .50, .42, .36, .30]:  # as good as it can be under the budget
		img.save_webp(full, true, q)
		if FileAccess.get_file_as_bytes(full).size() <= budget: break
	print("SHOT %s %.0f KB" % [path.get_file(), FileAccess.get_file_as_bytes(full).size() / 1024.0])

## The place, lit as the game lights it.
func stage(shot: Dictionary) -> Node3D:
	var s := Node3D.new()
	if shot.set == "home":
		_home(s, shot)
	else:
		var st = load("res://scenes/street.gd").new()  # the game's own sky and lamps for each place
		st.f = FightRules.new([], [])
		st._build_set(shot.set)
		for c in st.get_children():
			st.remove_child(c)
			s.add_child(c)
		st.free()
	cam = Camera3D.new()
	s.add_child(cam)
	cam.fov = shot.get("fov", FOV)
	cam.position = shot.get("cam", Vector3(0, 1.5, 5.5))
	cam.rotation_degrees.x = shot.get("tilt", 3.0)
	cam.current = true
	return s

func _people(s: Node3D, shot: Dictionary) -> void:
	for w in shot.who:
		var a := Art.actor(s, w[0], 3.2)
		var half: float = tan(deg_to_rad(cam.fov / 2)) * w[2] * SIZE.x / SIZE.y
		a.position = Vector3(cam.position.x + (w[1] + (shot.get("out", 0.0) if w[1] > .5 else -shot.get("out", 0.0)) - .5) * 2 * half, 0, cam.position.z - w[2])
		a.face(PI)
		a.hold(w[4], w[5])
		if w.size() > 6: a.scale = Vector3.ONE * w[6]
		a.skeleton.force_update_all_bone_transforms()  # every clip looks its own way: turn him by where his head points
		var head: Vector3 = (a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("Head"))).basis.z
		var to_cam := atan2(cam.position.x - a.position.x, w[2])
		a.face(PI + to_cam + deg_to_rad(w[3]) - atan2(head.x, head.z))
		if shot.set == "nightmare": Look.back_light(a, Color(.62, .58, 1.0))

## The night's bills: the kitchen table pulled up close, with the envelopes, the calculator and the jar on it.
func _bills(s: Node3D) -> void:
	var k := SetKit.new()
	var at := Vector3(cam.position.x - 1.42, 0, cam.position.z - 2.7)
	k.at(at, 14)
	k.box(Vector3(1.5, .07, .95), Vector3(0, .84, 0), "wood", Color(1.45, 1.2, 1.0))
	for x in [-.62, .62]:
		for z in [-.36, .36]: k.box(Vector3(.09, .82, .09), Vector3(x, .41, z), "wood", Color(1.2, 1.0, .85))
	for i in 9:  # unpaid, final, very final: a drift of them across the table
		var red := i in [3, 7]
		var p := Vector3(-.55 + .27 * (i % 5) + .10 * (i / 5), .885 + i * .008, .30 - .24 * (i / 5) + .03 * sin(i * 2.0))
		_envelope(k, p, Vector3(-90, 22 * sin(i * 2.4), 0), red, .30)
	for i in 5:  # and the thick ones propped against the jar
		_envelope(k, Vector3(-.52 + i * .165, 1.02 + .012 * (i % 2), -.16 + .03 * i), Vector3(-14, 8 - i * 5, 7 * sin(i * 1.9)), i % 2 == 1, .40)
	k.box(Vector3(.20, .035, .28), Vector3(.46, .895, .20), "paint", P.INKY, Vector3(0, -16, 0))
	k.box(Vector3(.15, .01, .06), Vector3(.43, .918, .11), "paint", Color(.62, .82, .60), Vector3(0, -16, 0), .002, "flat")
	for i in 12:
		k.box(Vector3(.035, .012, .03), Vector3(.40 + (i % 3) * .05 + (i / 3) * .012, .916, .17 + (i / 3) * .042), "paint", P.MUSTARD if i == 11 else P.CREAM, Vector3(0, -16, 0), .003, "flat")
	Rooms.jar(k, Vector3(-.16, .875, -.34), .35)
	k.lathe([Vector2(.001, 0), Vector2(.05, 0), Vector2(.055, .11), Vector2(.045, .11), Vector2(.04, .02), Vector2(.001, .02)], Vector3(.60, .875, -.14), "paint", P.TEAL, Vector3.ZERO, 14)
	k.done(s)
	Look.lamp(s, at + Vector3(.3, 2.2, .7), Color(1, .84, .60), 1.5, 3.4)

## An envelope `w` wide, facing +Z before it's turned: a window, a stamp, three lines of who sent it.
func _envelope(k: SetKit, p: Vector3, turn: Vector3, red: bool, w: float) -> void:
	var b := Basis.from_euler(turn * PI / 180.0)
	var ink := P.CREAM * 1.4 if red else P.RED
	k.box(Vector3(w, w * .62, .014), p, "cardboard", Color(1.6, .40, .32) if red else P.CREAM * 1.45, turn, .002)
	k.box(Vector3(w * .40, w * .17, .004), p + b * Vector3(w * .05, -w * .08, .009), "paint", Color(.62, .86, .95), turn, .002, "flat")
	k.box(Vector3(w * .15, w * .17, .004), p + b * Vector3(w * .37, w * .17, .009), "paint", ink, turn, .002, "flat")
	for i in 3:
		k.box(Vector3(w * (.26 - .05 * i), w * .035, .004), p + b * Vector3(-w * (.31 + .025 * i), w * (.22 - .07 * i), .009), "paint", P.CREAM if red else P.INKY, turn, .002, "flat")

func _home(s: Node3D, shot: Dictionary) -> void:
	var win: ShaderMaterial = Rooms.apartment(s, "baby").window
	var look: Array = {"morning": [Color(1, .95, .85), 1.15, Color(.78, .78, .85), Color(.62, .85, 1)],
		"evening": [Color(1, .66, .42), .95, Color(.7, .58, .62), Color(1, .55, .32)],
		"night": [Color(.45, .55, .9), .4, Color(.46, .47, .64), Color(.12, .16, .35)]}[shot.slot]
	Look.world(s, Color(.12, .1, .14), look[2], .55)
	Look.sun(s, -50, -25, look[0], look[1])
	win.set_shader_parameter("albedo", look[3])
	if shot.slot != "morning":
		Look.lamp(s, Vector3(1.2, 2.4, -1.0), Color(1, .8, .55), 1.6, 7.0)
