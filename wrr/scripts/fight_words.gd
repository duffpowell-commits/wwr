class_name FightWords
extends RefCounted
## Where a fight's words go, so they never cover a health bar: two rows along the top, right of Duff's own bars and over
## everybody's head. The foes' bars are kept out of there. No nodes, so the rule tests can check it.

const FONT = preload("res://fonts/Baloo2-ExtraBold.ttf")
const DUFFS_BARS := Rect2(0, 0, 330, 104)  ## top left: his health, his heat and the tag
const ROWS := Rect2(338, 4, 16, 92)  ## x, y, the gap left on the right, and how tall both rows are together
const MARGIN := 10.0  ## dark backing left and right of the letters
const BIGGEST := 30  ## the size of any other line that pops up
const SMALLEST := 18

## Both rows, on a screen this wide.
static func room(screen_wide: float) -> Rect2:
	return Rect2(ROWS.position, Vector2(screen_wide - ROWS.position.x - ROWS.size.x, ROWS.size.y))

static func row(screen_wide: float, i: int) -> Rect2:
	var r := room(screen_wide)
	return Rect2(r.position + Vector2(0, r.size.y / 2 * i), Vector2(r.size.x, r.size.y / 2))

static func wide(text: String, size: int) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## The biggest letters that put `text` on one line in this much room.
static func line_size(text: String, space: float) -> int:
	for size in range(BIGGEST, SMALLEST, -1):
		if wide(text, size) + MARGIN * 2 <= space:
			return size
	return SMALLEST
