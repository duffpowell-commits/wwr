## How each W5 food state looks in the Ninth Round kitchen (scenes/kitchen.gd). Kept in its own file
## so the rule tests can check it without the kitchen scene (which needs the game's autoloads).
## Dec 21 (Duff): the kitchen set is KayKit Restaurant Bits. KayKit has a model per patty state
## (uncooked, cooked, trash), a burger and a plated dinner; it has no fries, so fries stay Kenney's
## (the fallback the swap allows) and are told apart by tint.

const KK := "res://models/props/kaykit/"
const KENNEY := "res://models/props/kenney/food/"

## id -> [model, uniform scale, lift in metres]
const MODEL := {
	"patty_raw": [KK + "food_ingredient_burger_uncooked.gltf", .5, .0],
	"patty": [KK + "food_ingredient_burger_cooked.gltf", .5, .0],
	"patty_burnt": [KK + "food_ingredient_burger_trash.gltf", .5, .0],
	"fries_raw": [KENNEY + "fries.glb", 1.0, .0],
	"fries": [KENNEY + "fries.glb", 1.0, .0],
	"fries_burnt": [KENNEY + "fries.glb", 1.0, .0],
	"burger": [KK + "food_burger.gltf", .4, .05],
	"dinner": [KK + "food_dinner.gltf", .5, .0],
}

## Kenney fries: one model, tinted per state.
const TINT := {"fries_raw": Color(1, .97, .86), "fries": Color.WHITE, "fries_burnt": Color(.24, .19, .16)}
## Raw fries also fade their texture toward white first (Look.model "~"): pale raw, gold cooked, dark burnt.
const WASH := {"fries_raw": .6}

## The Look.model palette for a food state: KayKit models get the flat WRR atlas, Kenney fries a tint.
static func palette(id: String) -> Dictionary:
	if str(MODEL.get(id, [""])[0]).begins_with(KK):
		return {"@atlas": {}}
	var pal := {"*": TINT.get(id, Color.WHITE)}
	if WASH.has(id):
		pal["~"] = WASH[id]
	return pal

## Which way he holds it (models/held/carry_<this>.res): a patty's a patty however it's cooked.
static func carried(key: String) -> String:
	return key if key == "lettuce_raw" else key.get_slice("_", 0)
