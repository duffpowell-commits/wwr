extends RefCounted
## WRR art lane: station food sprites, drawn only (no state, no input, no scoring).
## Sprites live in res://wrr_food/ in the staged preview (copied from tools/after_work/full_day/art/food by
## prepare_full_day.sh; built by art/make_food.py from drawn shapes and the repo's own kf_* food art).
## Every call returns false when a sprite is missing, so callers keep their original placeholder shape.
const DIR := "res://wrr_food/"
static var _cache := {}

static func tex(id: String) -> Texture2D:
	if _cache.has(id): return _cache[id]
	var path := DIR + id + ".png"
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[id] = t
	return t

## Fit the sprite inside `rect` (aspect kept, centred).
static func fit(ci: CanvasItem, id: String, rect: Rect2, tint := Color.WHITE) -> bool:
	var t := tex(id)
	if t == null or rect.size.x <= 0.0 or rect.size.y <= 0.0: return false
	var ts := Vector2(t.get_size())
	var k := minf(rect.size.x / ts.x, rect.size.y / ts.y)
	var sz := ts * k
	ci.draw_texture_rect(t, Rect2(rect.get_center() - sz * .5, sz), false, tint)
	return true

## Draw the sprite centred at `at`, longest side `span`, rotated by `angle`.
static func at(ci: CanvasItem, id: String, center: Vector2, span: float, angle := 0.0, tint := Color.WHITE) -> bool:
	var t := tex(id)
	if t == null: return false
	if span <= 0.0: return true # nothing to draw yet (an item mid-drop), but the sprite exists
	var ts := Vector2(t.get_size()); var sz := ts * (span / maxf(ts.x, ts.y))
	ci.draw_set_transform(center, angle, Vector2.ONE)
	ci.draw_texture_rect(t, Rect2(-sz * .5, sz), false, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

## High contrast: the same sprite on a black tile inside a 3 px white frame (labels and gold selection stay as they
## are). Returns false if the sprite is missing, so callers keep their old high-contrast shapes.
static func hc_tile(ci: CanvasItem, id: String, rect: Rect2) -> bool:
	if tex(id) == null or rect.size.x <= 8.0 or rect.size.y <= 8.0: return false
	ci.draw_rect(rect, Color.BLACK)
	ci.draw_rect(rect.grow(-1.5), Color.WHITE, false, 3.0)
	return fit(ci, hc_id(id), rect.grow(-7))

## The high-contrast copy of a sprite (white halo around its silhouette, art/make_food.py), or the sprite itself.
static func hc_id(id: String) -> String:
	return id + "_hc" if tex(id + "_hc") != null else id

## The scatter piece for a sprite (WRR-ART-002): bowls and prep tubs draw `<id>_bits` (a tomato slice and chunks,
## a clump of cheddar shreds) instead of shrinking the whole hero sprite. Falls back to the sprite itself.
static func piece(id: String) -> String:
	return id + "_bits" if tex(id + "_bits") != null else id
