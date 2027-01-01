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

const SAID := 24  ## the size of a word that belongs to one man, up by his head
const SAID_FOR := .75  ## seconds
const SAID_INK := 3.0  ## black round the letters
const SAID_STEP := Vector2(12, 10)
const SAID_REACH := Vector2i(11, 9)  ## steps to the side, and up or down, it will look for a clear spot
const COUNT := ["Nobody", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten"]
static var _spots: Array = []

## "Five down." for the card after a win.
static func down(line: String, how_many: int) -> String:
	return line.replace("{count}", COUNT[how_many] if how_many < COUNT.size() else str(how_many))

## Which line goes on the card when he's knocked out. `cash` is what he has after it.
static func lost(took: float, cash: float, owed: float) -> String:
	return "fight_lose" if took > 0 else "fight_lose_behind" if cash > 0 and owed > 0 else "fight_lose_broke"

## What a lost fight cost him, for the card after it: a share of his cash, or nothing and why.
static func purse(took: float, cash: float, jar: float, owed: float) -> String:
	var went := "You had no cash to lose."
	if took > 0:
		went = "They got %s off you. You have %s left." % [Economy.money(took), Economy.money(cash)]
	elif cash > 0 and owed > 0:
		went = "You're %s behind on bills, so they took nothing. You still have %s." % [Economy.money(owed), Economy.money(cash)]
	elif cash > 0:  # a quarter of a cent or two rounds to nothing
		went = "There was only %s on you, so they left it." % Economy.money(cash)
	return "%s Octavia's jar is safe: %s." % [went, Economy.money(jar)]

## How much room a word up by somebody's head takes, ink included.
static func said_size(word: String) -> Vector2:
	return Vector2(wide(word, SAID), SAID * .8) + Vector2.ONE * SAID_INK * 2

## Where a word about the man with this `head` goes, as an offset from right over it: clear of every health bar, the words and
## the buttons (`taken`), clear of everybody's face, and nearer his head than anybody else's. `now` = where it is already:
## it stays there while that will do. When it can't have all of that, it keeps off what's `taken`.
static func said_spot(size: Vector2, head: Rect2, now: Vector2, taken: Array, heads: Array) -> Vector2:
	if _spots.is_empty():
		for y in range(-SAID_REACH.y, SAID_REACH.y + 1):
			for x in range(-SAID_REACH.x, SAID_REACH.x + 1):
				_spots.append(Vector2(x, y) * SAID_STEP)
		_spots.sort_custom(func(a, b): return a.length() < b.length())
	var next := [Vector2.INF, Vector2.INF]  # off every face but nearer somebody else's; and just off what's taken
	for off in ([now] if now != Vector2.INF else []) + _spots:
		var r := said_rect(size, head, off)
		if taken.any(func(q): return r.intersects(q)):
			continue
		var mid := r.get_center()
		var own := mid.distance_to(mid.clamp(head.position, head.end))
		var over: bool = r.intersects(head) or heads.any(func(q): return r.intersects(q))
		if not over and not heads.any(func(q): return mid.distance_to(mid.clamp(q.position, q.end)) <= own):
			return off
		if next[int(over)] == Vector2.INF:
			next[int(over)] = off
	for off in next + [now]:
		if off != Vector2.INF:
			return off
	return Vector2.ZERO

static func said_rect(size: Vector2, head: Rect2, off: Vector2) -> Rect2:
	return Rect2(Vector2(head.get_center().x - size.x / 2, head.position.y - size.y - 16) + off, size)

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
