## How each W5 food state looks in the Ninth Round kitchen (scenes/kitchen.gd). Kept in its own file
## so the rule tests can check it without the kitchen scene (which needs the game's autoloads).

## One model per item, tinted per state so raw, cooked and burnt still read.
const TINT := {"patty_raw": Color(1, .55, .6), "patty": Color.WHITE, "patty_burnt": Color(.16, .13, .12),
	"fries_raw": Color(1, .97, .86), "fries": Color.WHITE, "fries_burnt": Color(.24, .19, .16)}
## Raw fries also fade their texture toward white first (Look.model "~"): pale raw, gold cooked, dark burnt.
const WASH := {"fries_raw": .6}

## The Look.model palette for a food state.
static func palette(id: String) -> Dictionary:
	var pal := {"*": TINT.get(id, Color.WHITE)}
	if WASH.has(id):
		pal["~"] = WASH[id]
	return pal
