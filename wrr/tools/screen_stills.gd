extends Node
## Pictures of the screens round the fights and the shift, as a phone shows them: quest pages, story cards, the city map.
## godot ... --resolution 844x390 res://tools/screen_stills.tscn -- --out=dir [--only=league,map]
const PAGES := {"truck": ["brittanys_big_idea", 0, 0], "truck_choice": ["brittanys_big_idea", 0, 1], "league": ["the_league", 0, 0], "champ": ["the_league", 3, 0],
	"queen": ["coupon_wars", 2, 0], "tour": ["daycare_waitlist", 0, 0], "sandman": ["no_sleep", 2, 0], "vic": ["the_rival", 0, 0], "attic": ["grandmas_recipe", 1, 0],
	"grimes": ["the_inspector", 0, 1], "boffo": ["the_debt", 1, 0], "blaze": ["gentrified", 2, 0], "offer": ["gentrified", 3, 0], "finals": ["cutest_baby_pageant", 1, 0],
	"lobby": ["the_landlord", 0, 0], "crib": ["garage_sale_gauntlet", 1, 0], "gig": ["gig_night", 0, 0], "recipe": ["grandmas_recipe", 0, 0]}
var out := "/tmp/screens"
var only := []
var on: Node
var shape := ""

func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--only="): only = Array(x.get_slice("=", 1).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	shape = "%dx%d" % [get_window().size.x, get_window().size.y]
	Game.save_path = "user://screen_stills_save.json"
	Game.new_game()
	for id in PAGES:
		var p: Array = PAGES[id]
		Game.quest_state = {p[0]: {"step": p[1], "next_day": 0}}
		await _up(id, "quest", {"id": p[0]}, p[2])
	var flow: Node = load("res://scripts/main.gd").new()
	Game.day = 9
	for enc in ["bus_stop", "bus_seat", "dine_dash", "porch_pirate"]: await _up("intro_" + enc, "story", flow.fight_steps(enc)[0].data)
	await _up("bus", "story", {"backdrop": "bus_ride", "pages": [{"title": "THE BUS", "body": Game.line("bus_to_work") + "\n\nBus fare: $2.50."}]})
	var bills := {"pages": [{"title": "BILLS", "color": Ui.PLUM, "backdrop": "home_bills", "body": Game.line("bills") + "\n\nRent: $18\nPower: $6\nPhone: $4\nDiapers: $8\n\nPaid $36. Cash left $126.50.\nOctavia's fund: $62."},
		{"title": "DAY 9", "color": Ui.TEAL, "backdrop": "home_morning", "who": "octavia", "body": "Sat Sep, Year 1. Octavia is 8 months old.\n\nHELPING YOU TODAY\nMADISON: +3 damage, customers wait 20% longer", "button": "WAKE UP"}]}
	await _up("bills", "story", bills)
	await _up("morning", "story", bills, 1)
	flow.free()
	Game.quest_state = {}
	Game.set_slot("evening")
	for m in [
			["map_early", 3, 40.0, 62.0, ["downtown"], ["no_sleep", "brittanys_big_idea"], ""],
			["map_mid", 33, 197.5, 1562.0, ["downtown", "eastside", "uptown"], ["the_league", "coupon_wars", "daycare_waitlist", "the_rival", "grandmas_recipe", "the_inspector", "no_sleep", "gentrified"], "eastside"],
			["map_late", 197, 1234.0, 31287.0, Quests.data().districts.keys(), Quests.data().quests.map(func(q): return q.id), ""],
			["map_strip", 197, 1234.0, 31287.0, Quests.data().districts.keys(), Quests.data().quests.map(func(q): return q.id), "strip"],
			["map_wait", 197, 1234.0, 31287.0, Quests.data().districts.keys(), Quests.data().quests.map(func(q): return q.id), "eastside"],
			["map_shut", 33, 197.5, 1562.0, ["downtown", "eastside"], ["the_league", "no_sleep"], "uptown"]]:
		Game.day = m[1]
		Game.cash = m[2]
		Game.fund = m[3]
		Game.districts = m[4]
		Game.quests = m[5]
		Game.quest_state = {"the_league": {"step": 3, "next_day": 0}, "coupon_wars": {"step": 1, "next_day": Game.day + 2}} if m[0] == "map_wait" else {}
		await _up(m[0], "city", {}, 0, m[6])
	DirAccess.remove_absolute(Game.save_path)
	get_tree().quit()

func _up(id: String, scene: String, data: Dictionary, page := 0, district := "") -> void:
	if not only.is_empty() and not only.any(func(o): return id.begins_with(o)): return
	if on: on.free()
	on = load("res://scenes/%s.gd" % scene).new()
	on.main = self
	on.data = data
	add_child(on)
	await _frames(4)
	for i in page:
		Ui.press(on, "NEXT")
		await _frames(3)
	if district != "":
		on.open_district(district)
		await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [id, shape]))

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func advance() -> void: pass
func goto(_s: String, _d := {}) -> void: pass
func run(_s: Array) -> void: pass
