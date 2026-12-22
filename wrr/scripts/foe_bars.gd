class_name FoeBars
extends RefCounted
## Where the foes' health bars go: small, just over each man, never on a face, and never in doubt about whose is whose.
## A bar that can't sit right over its man gets a short line to his head, and that line never crosses anybody else.
## Screen rectangles in, screen rectangles out, no nodes, so the rule tests can check it at 60 steps a second.

const SIZE := Vector2(48, 8)
const BOSS_SIZE := Vector2(84, 10)
const EDGE := 2.0    ## ink round the bar
const GAP := 7.0     ## between a head and its bar
const STEP := Vector2(12, 8)
const REACH := Vector2i(8, 11)  ## how many steps to the side, and up or down, it will look for a clear spot
const AVOID := 14.0  ## how close a face may come before a bar starts to slide out of its way
const SETTLE := 18.0  ## clear air a moved bar wants round its usual spot before it goes home, so it doesn't flicker
const DWELL := 1.0   ## seconds a moved bar stays put before it thinks of going home
const GLIDE := 260.0 ## how fast a bar slides to a new spot, canvas px a second
const FADE := .15    ## seconds to come up in a new spot, when the way there crosses a face
const DETOUR := 60.0 ## how much further it will go for a spot it can slide to without crossing a face
const STRAY := 30.0  ## a moved bar further out than this keeps looking for a nearer spot
const TIED := 10.0   ## a bar this far from its usual spot gets a line

static var _spots: Array = []  ## every place to try, nearest first
var state := {}   ## foe id -> {"off", "alpha", "dwell"}
var fades := 0    ## how many times a bar has had to fade over to a new spot (for the tests)

## `foes`: [{"id", "top" (the point just over his head where the bar usually hangs), "face", "size"}]. `faces` = everybody
## else's face. `hud` = Duff's own bars, the thumb controls and the screen's edges: kept off when there's room.
## Returns id -> {"rect" (ink included), "alpha", "line" ([from, to] or [])}. No clear spot at all = no bar this frame.
func step(foes: Array, others: Array, hud: Array, dt: float) -> Dictionary:
	_make_spots()
	var faces: Array = foes.map(func(f): return f.face) + others
	var out := {}
	var laid := []
	var looked := false  # looking for a new spot is the slow part: one bar a frame, unless a face is on top of it
	for f in foes:
		var full: Vector2 = f.size + Vector2.ONE * EDGE * 2
		var usual := Rect2(f.top - Vector2(full.x / 2, full.y), full)
		var s: Dictionary = state.get(f.id, {})
		var fresh := s.is_empty()
		if fresh:
			s = {"off": Vector2.ZERO, "alpha": 1.0, "dwell": 0.0}
			state[f.id] = s
		s.dwell = maxf(0, s.dwell - dt)
		s.alpha = minf(1, s.alpha + dt / FADE)
		var hard: Array = faces + laid
		var to: Vector2 = s.off
		if s.off != Vector2.ZERO and s.dwell <= 0 and _fits(usual, f, hard + hud, SETTLE):
			to = Vector2.ZERO
		elif not _fits(_at(usual, s.off), f, hard, AVOID) and (fresh or not looked or faces.any(func(q): return _at(usual, s.off).intersects(q))):
			looked = true
			to = _find(usual, s.off, f, hard, hud, faces)
			if to == Vector2.INF and _fits(_at(usual, s.off), f, hard):
				to = s.off
			elif to == Vector2.INF:
				s.alpha = 0.0
				continue
		elif not looked and s.dwell <= 0 and s.off.length() > STRAY:  # settled, but far off: come back in if there's a nearer spot
			looked = true
			var near := _find(usual, s.off, f, hard, hud, faces, .3)
			if near != Vector2.INF and near.length() < s.off.length() - STRAY * .5:
				to = near
			s.dwell = .25
		if to != s.off:
			var part: Vector2 = s.off.move_toward(to, GLIDE * dt)
			if fresh or not faces.any(func(q): return _at(usual, part).intersects(q)):  # on the way it may brush another bar, never a face
				s.off = to if fresh else part
			elif faces.any(func(q): return _at(usual, s.off).intersects(q)):  # no way round, and it can't stay
				s.off = to
				s.alpha = 0.0
				fades += 1
			if to != Vector2.ZERO:
				s.dwell = DWELL
		var r := _at(usual, s.off)
		laid.append(r)
		out[f.id] = {"rect": r, "alpha": s.alpha, "line": line(r, f.face) if tied(r, f, faces) else []}
	return out

static func _at(usual: Rect2, off: Vector2) -> Rect2:
	return Rect2(usual.position + off, usual.size)

## The line from a bar to the head it belongs to: the shortest way between the two.
static func line(r: Rect2, face: Rect2) -> Array:
	var from := face.get_center().clamp(r.position, r.end)
	return [from, from.clamp(face.position, face.end)]

## A bar needs its line when it has moved off, or when somebody else's head is about as close to it as his own.
static func tied(r: Rect2, f: Dictionary, faces: Array) -> bool:
	var low := Vector2(r.get_center().x, r.end.y)
	if low.distance_to(f.top) > TIED:
		return true
	var own := low.distance_to(low.clamp(f.face.position, f.face.end))
	return faces.any(func(q): return q != f.face and low.distance_to(low.clamp(q.position, q.end)) < own + GAP)

## Clear of everything in the way, and so is the line to his own head. `air` = extra room wanted round it, which his own
## face doesn't count against.
static func _fits(r: Rect2, f: Dictionary, in_way: Array, air := 0.0) -> bool:
	for q in in_way:
		if r.grow(0.0 if q == f.face else air).intersects(q):
			return false
	var l := line(r, f.face)
	for i in 7:
		var p: Vector2 = l[0].lerp(l[1], i / 6.0)
		for q in in_way:
			if q != f.face and q.has_point(p):
				return false
	return true

## The nearest clear spot to his head, leaning toward where the bar is now. Off the HUD if it can be, anywhere clear of
## faces if not, and Vector2.INF when there's nowhere.
static func _find(usual: Rect2, now: Vector2, f: Dictionary, hard: Array, hud: Array, faces: Array, lean := 2.0) -> Vector2:
	for look in [[hard + hud, SETTLE], [hard + hud, 0.0], [hard, 0.0]]:  # with room to spare first, so it lasts
		var best := Vector2.INF
		var cost := INF
		for off in _spots:
			var far: float = off.length()
			if far >= cost:
				break
			var c: float = far + off.distance_to(now) * lean
			if c < cost and _fits(_at(usual, off), f, look[0], look[1]):
				if range(1, 5).any(func(k): return faces.any(func(q): return _at(usual, now.lerp(off, k / 5.0)).intersects(q))):
					c += DETOUR
				if c < cost:
					cost = c
					best = off
		if best != Vector2.INF:
			return best
	return Vector2.INF

static func _make_spots() -> void:
	if _spots.is_empty():
		for down in range(-REACH.y, REACH.y + 1):
			for side in range(-REACH.x, REACH.x + 1):
				_spots.append(Vector2(side, down) * STEP)
		_spots.sort_custom(func(a, b): return a.length() < b.length())
