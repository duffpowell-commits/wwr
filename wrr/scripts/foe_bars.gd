class_name FoeBars
## Where the foes' health bars go: small, just over each head, and never on a face. Pure layout (screen rectangles in,
## screen rectangles out), so the rule tests can check it.

const SIZE := Vector2(60, 8)
const BOSS_SIZE := Vector2(94, 10)
const EDGE := 2.0  ## ink round the bar
const GAP := 7.0   ## between a head and its bar
const STEP := Vector2(12, 6)
const REACH := Vector3i(13, 16, 16)  ## how many steps to the side, up and down it will look for a clear spot
const SETTLE := 5.0  ## how much clear air a bar wants before it moves back to its usual spot, so it doesn't flicker

static var _spots: Array = []  ## every place to try, nearest first

## `faces` = every face on screen (foes first, then Duff, Madison and whoever's down). `sizes` = one per foe. `last` = each foe's offset
## last frame, so a bar stays put while two people jostle. `keep_off` = the HUD's own bars and the edges of the screen.
## `glide` = how far a bar may slide this frame; it only jumps when the way there crosses a face.
## Returns one rect per foe, ink included.
static func place(faces: Array, sizes: Array, last := [], keep_off := [], glide := INF) -> Array:
	if _spots.is_empty():
		for down in range(-REACH.y, REACH.z + 1):
			for side in range(-REACH.x, REACH.x + 1):
				_spots.append(Vector2(side, down) * STEP)
		var far := func(v: Vector2) -> float: return v.length() + (40.0 if v.y > 0 else 0.0)  # below his head only when there's no room above
		_spots.sort_custom(func(a, b): return far.call(a) < far.call(b))
	var out := []
	for i in sizes.size():
		var full: Vector2 = sizes[i] + Vector2.ONE * EDGE * 2
		var usual := Rect2(home(faces[i], full), full)
		var was: Vector2 = last[i] if i < last.size() else Vector2.ZERO
		var in_way: Array = faces + out + keep_off
		if _clear(usual.grow(SETTLE if was != Vector2.ZERO else 0.0), in_way, faces[i]) and _clear(usual, in_way):
			out.append(_slide(usual, was, usual, in_way, glide))
			continue
		var best := Rect2(usual.position + was, full)
		if not _clear(best, in_way):
			var least := INF
			for off in _spots:
				var r := Rect2(usual.position + off, full)
				var hit := 0.0
				for q in in_way:
					hit += r.intersection(q).get_area()
				if hit < least:
					least = hit
					best = r
				if hit == 0.0:
					break
		out.append(_slide(usual, was, best, in_way, glide))
	return out

static func _slide(usual: Rect2, was: Vector2, to: Rect2, in_way: Array, glide: float) -> Rect2:
	var part := Rect2(usual.position + was.move_toward(to.position - usual.position, glide), to.size)
	return part if _clear(part, in_way) else to

static func home(face: Rect2, full: Vector2) -> Vector2:
	return Vector2(face.get_center().x - full.x / 2, face.position.y - GAP - full.y)

## `mine` = his own face: his bar always sits close to it, so it doesn't count against the extra air.
static func _clear(r: Rect2, in_way: Array, mine := Rect2()) -> bool:
	for q in in_way:
		if r.intersects(q) and q != mine:
			return false
	return true

static func offsets(faces: Array, rects: Array) -> Array:
	var out := []
	for i in rects.size():
		out.append(rects[i].position - home(faces[i], rects[i].size))
	return out
