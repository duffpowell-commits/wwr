class_name Backdrops
## The picture behind every card: stills of the game's own places with the people the page is about, staged and
## rendered by tools/backdrop_art.gd (one command does them all again). Quests, fight intros, the bus and the bills
## ask here for theirs.

const DIR := "res://models/backdrops/"
const LIFT := 1.16    ## a card dims the whole screen behind it (Ui.card), so the picture starts brighter
const DRIFT := .035   ## how far the picture creeps in, so it isn't dead
const DRIFT_TIME := 12.0

## The picture for each quest fight and everyday fight: its own place, with its own foes in it.
const FIGHT := {
	"bus_stop": "bus_stop", "bus_seat": "bus_seat", "dine_dash": "alley_dash", "porch_pirate": "doorstep_pirate",
	"scheme_brawl": "garage_mob", "league_10": "pit_tryout", "league_7": "pit_twins", "league_3": "pit_gauntlet", "league_title": "pit_champ",
	"coupon_aisle": "store_aisle", "coupon_lot": "store_lot", "coupon_queen": "store_queen",
	"daycare_parents": "daycare_lot", "daycare_director": "daycare_prim",
	"nosleep_1": "nursery_shadows", "nosleep_2": "nursery_sheep", "nosleep_boss": "nursery_sandman",
	"rival_crew": "vargas_crew", "rival_cookoff": "vargas_cookoff", "cousins": "attic_dales",
	"inspector_goons": "alley_goons", "inspector_enforcers": "alley_goons", "inspector_boss": "kitchen_grimes",
	"debt_1": "door_tracksuit", "debt_2": "door_boffo", "debt_boss": "door_silk",
	"gent_hr": "office_hr", "gent_managers": "office_managers", "gent_ceo": "freezer_blaze",
	"pageant_prelims": "stage_prelims", "pageant_finals": "stage_finals",
	"landlord_lobby": "tower_lobby", "landlord_lawyers": "tower_lawyers", "landlord_boss": "tower_roof",
	"garage_1": "sale_clothes", "garage_2": "sale_crib",
	"gig_1": "strip_groom", "gig_2": "strip_surge", "gig_boss": "strip_tipper",
	"falcor_aisle": "pet_aisle", "fare_reader": "bus_reader",
}
## The quest steps with no fight of their own.
const STEP := {
	"brittanys_big_idea/0": "garage_truck", "brittanys_big_idea/1": "garage_truck",
	"brittanys_big_idea/2": "garage_friends", "brittanys_big_idea/3": "garage_friends",
	"daycare_waitlist/0": "daycare_tour", "the_rival/2": "vargas_after", "grandmas_recipe/0": "home_evening",
	"the_inspector/0": "kitchen_grimes", "gentrified/3": "block_offer", "the_landlord/3": "tower_deed",
	"falcors_fleas/0": "home_evening", "bus_pass_math/1": "home_evening",
}

static func path(id: String) -> String:
	return DIR + id + ".webp"

static func has(id: String) -> bool:
	return id != "" and ResourceLoader.exists(path(id))

static func for_fight(enc: String) -> String:
	return FIGHT.get(enc, "")

## A quest step's own picture: its fight's place, or the one it is given here.
static func for_step(quest: String, i: int, step: Dictionary) -> String:
	return for_fight(step.fight) if step.has("fight") else str(STEP.get("%s/%d" % [quest, i], ""))

## After a choice: if it turns into a fight, that fight's picture. Otherwise the page stays where he chose.
static func for_outcome(quest: String, i: int, step: Dictionary, out: Dictionary) -> String:
	return for_fight(out.fight) if out.has("fight") else for_step(quest, i, step)

## The way to work: on the bus, or on foot when he couldn't pay the fare (Game.start_shift gives -1).
static func for_commute(fare: float) -> String:
	return "walk_to_work" if fare < 0 else "bus_ride"

## Puts picture `id` over the whole of `layer`. False (and nothing put up) if there is no such picture, so the
## screen's own plain backdrop shows.
static func show(layer: Control, id: String) -> bool:
	if not has(id):
		return false
	var old := layer.get_node_or_null("Backdrop")
	if old:
		if old.get_meta("id") == id:
			return true
		layer.remove_child(old)
		old.queue_free()
	var b := Control.new()
	b.name = "Backdrop"
	b.set_meta("id", id)
	b.clip_contents = true
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.texture = load(path(id))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.self_modulate = Color(LIFT, LIFT, LIFT)
	b.add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := Control.new()
	shade.name = "Shade"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(_draw_shade.bind(shade))
	b.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not Look.lite and layer.is_inside_tree():
		var centre := func(): pic.pivot_offset = b.size / 2
		b.resized.connect(centre)
		centre.call()
		var tw := pic.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		tw.tween_property(pic, "scale", Vector2.ONE * (1.0 + DRIFT), DRIFT_TIME)
		tw.tween_property(pic, "scale", Vector2.ONE, DRIFT_TIME)
	return true

## Darker in the middle, where the card goes, and clear at the sides, where the people are.
static func _draw_shade(c: Control) -> void:
	var s := c.size
	var dark := Color(.05, .03, .08, .16)
	var none := Color(dark, 0)
	var mid := s / 2
	var r := Vector2(s.x * .40, s.y * .62)
	var pts := PackedVector2Array([mid])
	var cols := PackedColorArray([dark])
	for ring in [[.55, dark], [1.0, none]]:
		for k in 33:
			var a := TAU * k / 32
			pts.append(mid + Vector2(cos(a) * r.x, sin(a) * r.y) * ring[0])
			cols.append(ring[1])
	var idx := PackedInt32Array()
	for k in 32:
		idx.append_array([0, 1 + k, 2 + k, 1 + k, 34 + k, 35 + k, 1 + k, 35 + k, 2 + k])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols)
