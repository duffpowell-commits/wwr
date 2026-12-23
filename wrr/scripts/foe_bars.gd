class_name FoeBars
extends RefCounted
## Where the foes' health bars go: small, just over each man, never on a face, and never in doubt about whose is whose.
## A bar that can't sit right over its man gets a short line to his head, and that line never crosses anybody else.
## Screen rectangles in, screen rectangles out, no nodes, so the rule tests can check it at 60 steps a second.

const SIZE := Vector2(48, 8)
const BOSS_SIZE := Vector2(84, 10)
const EDGE := 2.0    ## ink round the bar
const GAP := 7.0     ## between a head and its bar
const STEP := Vector2(16, 10)
const REACH := Vector2i(9, 11)  ## how many steps to the side, and up or down, it will look for a clear spot
const AVOID := 14.0  ## how close a face may come before a bar starts to slide out of its way
const SETTLE := 18.0  ## clear air a moved bar wants round its usual spot before it goes home, so it doesn't flicker
const DWELL := 1.0   ## seconds a moved bar stays put before it thinks of going home
const GLIDE := 260.0 ## how fast a bar slides to a new spot, canvas px a second
const FADE := .1    ## seconds to come up in a new spot, when the way there crosses a face
const DETOUR := 140.0 ## how much further it will go for a spot it can slide to without crossing a face
const TIGHT := 40.0  ## or for one with room to spare
const ON_HUD := 400.0  ## or to stay off the HUD
const STRAY := 30.0  ## a moved bar further out than this keeps looking for a nearer spot
const ON_BODY := 250.0  ## or to stay off another man: a bar across somebody's chest reads as his, line or no line
const LINE := 5.0     ## how wide a line is drawn, ink included
const BARE := .4     ## seconds a sliding bar may go without its line while a face is in the line's way. Only while no other head is
                     ## anywhere near it: if somebody else could claim it, it goes at once
const CHASE := .4    ## seconds a bar may slide about under a thumb button. He may be walking the same way: then it fades over instead
const SHARED := .2   ## seconds two bars may lie over each other while one slides out: after that it fades over to its new spot
const COVER := .3    ## how much of a bar, the smaller of the two, may lie over another man's while one slides past
const SLOW := .05    ## at fewer frames a second than this a slide is a row of still pictures: every bar is whole and somewhere safe in each of them
const STRIDE := 36.0 ## how far a bar may go between two of those pictures, canvas px. Further reads as a jump, so it only does it with nowhere safe to stand
const BLINK := .12   ## seconds
const TIED := 10.0   ## a bar this far from its usual spot gets a line

static var _spots: Array = []  ## every place to try, nearest first
var state := {}   ## foe id -> {"off", "alpha", "dwell", "hid" (not drawn last frame) ...}
var slow := false ## was the last frame a slow one
var fades := 0    ## how many times a bar has had to fade over to a new spot (for the tests)

## `foes`: [{"id", "top" (the point just over his head where the bar usually hangs), "face", "size", "body" (neck to feet, if known)}]. `others` = everybody
## else's face, and `other_bodies` what else there is of Duff and Madison. `hud` = Duff's own bars, the thumb controls and the screen's edges: kept off whenever there's room.
## Returns id -> {"rect" (ink included), "alpha", "line" ([from, to] or [])}. What comes back is safe to draw as it is: no
## bar on a face and no line across somebody else's. With nowhere safe, that bar and its line are left out this frame.
func step(foes: Array, others: Array, hud: Array, dt: float, other_bodies := []) -> Dictionary:
	slow = dt > SLOW
	_make_spots()
	var faces: Array = foes.map(func(f): return f.face) + others
	var out := {}
	var laid := []
	var looked := false  # looking for a new spot is the slow part: one bar a frame, unless it isn't safe where it is
	for f in foes:
		var bodies: Array = foes.filter(func(o): return o.id != f.id and o.has("body")).map(func(o): return o.body) + other_bodies
		var full: Vector2 = f.size + Vector2.ONE * EDGE * 2
		var usual := Rect2(f.top - Vector2(full.x / 2, full.y), full)
		var s: Dictionary = state.get(f.id, {})
		var fresh := s.is_empty()
		if fresh:
			s = {"off": Vector2.ZERO, "alpha": 1.0, "dwell": 0.0, "boxed": false, "wait": 0.0, "bare": 0.0, "under": 0.0, "over": 0.0, "across": 0.0, "hid": false, "gone": 0.0, "at": Vector2.ZERO}
			state[f.id] = s
		if slow:
			looked = false
			s.wait = 0.0
		s.dwell = maxf(0, s.dwell - dt)
		s.wait = maxf(0, s.wait - dt)
		s.alpha = minf(1, s.alpha + dt / FADE)
		s.gone = s.gone + dt if s.hid else 0.0
		var hard: Array = faces + laid
		var to: Vector2 = s.off
		var clear := _off_faces(_at(usual, s.off), faces) and not _covers(_at(usual, s.off), laid)
		var safe := _safe(_at(usual, s.off), f, faces) and clear
		var on_hud := hud.any(func(q): return _at(usual, s.off).intersects(q))
		var on_body := not _off_faces(_at(usual, s.off), bodies)
		if not on_hud:
			s.boxed = false
		s.under = s.under + dt if on_hud else 0.0
		s.across = s.across + dt if on_body else 0.0
		if s.off != Vector2.ZERO and s.dwell <= 0 and _fits(usual, f, hard + hud, SETTLE) and _off_faces(usual, bodies):
			to = Vector2.ZERO
		elif not safe or ((fresh or not looked or s.under > .1) and s.wait <= 0 and (on_hud or on_body or not _fits(_at(usual, s.off), f, hard, AVOID))):
			looked = true
			to = _find(usual, s.off, f, hard, hud, faces, bodies, 2.0, 60.0 if on_hud or on_body else DETOUR)  # under a button it can't be read anyway: take the short way
			s.boxed = to == Vector2.INF or hud.any(func(q): return _at(usual, to).intersects(q))  # no room off the HUD
			if safe and (to == Vector2.INF or (s.boxed and on_hud) or (on_body and not on_hud and not _off_faces(_at(usual, to), bodies) and _fits(_at(usual, s.off), f, hard))):
				to = s.off
				s.wait = .25  # nothing better: look again in a moment, not every frame
			elif to == Vector2.INF:
				s.alpha = 0.0
				s.hid = true
				continue
		elif not looked and s.dwell <= 0 and s.off.length() > STRAY:  # settled, but far off: come back in if there's a nearer spot
			looked = true
			var near := _find(usual, s.off, f, hard, hud, faces, bodies, .3)
			if near != Vector2.INF and near.length() < s.off.length() - STRAY * .5:
				to = near
			s.dwell = .25
		if slow and not fresh and not s.hid and to != s.off:  # a stride at a time, if every place it stops at is a good one
			var stride: Vector2 = s.off.move_toward(to, minf(GLIDE * dt, STRIDE))
			var there := _at(usual, stride)
			var lined: bool = _safe(there, f, faces) or (s.bare + dt * 2 < BARE and _off_faces(there, faces) and not _claimed(there, f, faces))  # his line may be missing for a moment, as at full speed
			if lined and not _covers(there, laid) and _off_faces(there, bodies) and not hud.any(func(q): return there.intersects(q)):
				to = stride
			elif safe and not on_body and not on_hud:
				to = s.off  # no good way there, and nothing wrong with here
		if to != s.off:
			var part: Vector2 = s.off.move_toward(to, GLIDE * dt)
			if fresh or s.hid or slow:  # nobody can see it move, so it comes up where it's going
				s.off = to
				s.alpha = maxf(s.alpha, .35)  # and it has been missed long enough
			elif (s.under > CHASE and not s.boxed) or s.over > SHARED:
				s.off = to
				s.alpha = 0.0
				s.under = 0.0
				s.over = 0.0
				fades += 1
			elif _off_faces(_at(usual, part), faces):  # on the way it may brush another bar, never a face
				s.off = part
			elif on_hud or s.across > CHASE or s.bare > BARE * .5 or not _off_faces(_at(usual, s.off), faces):  # no way round, and it can't stay
				s.off = to
				s.alpha = 0.0
				fades += 1
			if to != Vector2.ZERO:
				s.dwell = DWELL
		var r := _at(usual, s.off)
		var needs := tied(r, f, faces)
		var bare := needs and not _line_clear(r, f, faces)
		s.bare = s.bare + dt if bare else 0.0
		s.over = s.over + dt if _covers(r, laid) else 0.0
		if slow:
			s.alpha = 1.0
		s.hid = not _off_faces(r, faces) or s.over > SHARED + dt * 2 or (bare and (fresh or s.bare > BARE or _claimed(r, f, faces)))
		if s.hid:
			s.alpha = 0.0  # nowhere safe: neither the bar nor its line
			continue
		if s.gone > 0.0 and s.gone < BLINK and s.off.distance_to(s.at) < GLIDE * BLINK:
			s.alpha = maxf(s.alpha, .6)  # gone for a frame or two and back where it was: no need to come up from nothing
		s.gone = 0.0
		s.at = s.off
		laid.append(r)
		out[f.id] = {"rect": r, "alpha": s.alpha, "line": line(r, f.face) if needs and not bare else []}
	return out

## Is this bar lying over another man's, enough to be taken for it?
static func _covers(r: Rect2, laid: Array) -> bool:
	for q in laid:
		if lap(r, q) > COVER:
			return true
	return false

## How much of the smaller one is under or over the other: a boss's long bar can hide all of a small one.
static func lap(a: Rect2, b: Rect2) -> float:
	return a.intersection(b).get_area() / minf(a.get_area(), b.get_area())

static func _off_faces(r: Rect2, faces: Array) -> bool:
	for q in faces:
		if r.intersects(q):
			return false
	return true

## Fine to draw right here: off every face, and its line (if it needs one) clear of everybody else's, as wide as it's drawn.
static func _safe(r: Rect2, f: Dictionary, faces: Array) -> bool:
	return _off_faces(r, faces) and (not tied(r, f, faces) or _line_clear(r, f, faces))

static func _line_clear(r: Rect2, f: Dictionary, in_way: Array, air := 0.0) -> bool:
	var l := line(r, f.face)
	for q in in_way:
		if q != f.face and crosses(l[0], l[1], q.grow(LINE / 2 + .5 + air)):
			return false
	return true

## Does the segment a-b touch the rectangle?
static func crosses(a: Vector2, b: Vector2, q: Rect2) -> bool:
	var enter := 0.0
	var leave := 1.0
	for axis in 2:
		var d := b[axis] - a[axis]
		var low := q.position[axis] - a[axis]
		var high := q.end[axis] - a[axis]
		if absf(d) < .0001:
			if low > 0 or high < 0:
				return false
			continue
		enter = maxf(enter, minf(low / d, high / d))
		leave = minf(leave, maxf(low / d, high / d))
	return enter <= leave

static func _at(usual: Rect2, off: Vector2) -> Rect2:
	return Rect2(usual.position + off, usual.size)

## The line from a bar to the head it belongs to: the shortest way between the two.
static func line(r: Rect2, face: Rect2) -> Array:
	var from := face.get_center().clamp(r.position, r.end)
	return [from, from.clamp(face.position, face.end)]

## A bar needs its line when it has moved off, or when somebody else's head is about as close to it as his own.
static func tied(r: Rect2, f: Dictionary, faces: Array) -> bool:
	return Vector2(r.get_center().x, r.end.y).distance_to(f.top) > TIED or _claimed(r, f, faces)

## Is somebody else's head about as close to this bar as his own, or closer?
static func _claimed(r: Rect2, f: Dictionary, faces: Array) -> bool:
	var low := Vector2(r.get_center().x, r.end.y)
	var own := low.distance_to(low.clamp(f.face.position, f.face.end))
	return faces.any(func(q): return q != f.face and low.distance_to(low.clamp(q.position, q.end)) < own + GAP)

## Clear of everything in the way, and so is the line to his own head. `air` = extra room wanted round it, which his own
## face doesn't count against.
static func _fits(r: Rect2, f: Dictionary, in_way: Array, air := 0.0) -> bool:
	var wide := r.grow(air)
	for q in in_way:
		if wide.intersects(q) and (q != f.face or r.intersects(q)):
			return false
	return _line_clear(r, f, in_way, air * .4)

## The nearest clear spot to his head, leaning toward where the bar is now, with room to spare if it can be (so it lasts),
## off the HUD if it can be, and reached without crossing a face if it can be. Vector2.INF when nowhere is clear of faces.
## One pass over the spots, nearest first, and plain loops: this is the only slow thing here.
static func _find(usual: Rect2, now: Vector2, f: Dictionary, hard: Array, hud: Array, faces: Array, bodies := [], lean := 2.0, detour := DETOUR) -> Vector2:
	var best := Vector2.INF
	var cost := INF
	for off in _spots:
		var far: float = off.length()
		if far >= cost:
			break
		var c: float = far + off.distance_to(now) * lean
		if c >= cost:
			continue
		var r := Rect2(usual.position + off, usual.size)
		if not _fits(r, f, hard):
			continue
		if not _fits(r, f, hard, SETTLE):
			c += TIGHT
		for q in hud:
			if r.intersects(q):
				c += ON_HUD
				break
		for q in bodies:
			if r.intersects(q):
				c += ON_BODY
				break
		if c < cost:
			for k in [.25, .5, .75]:
				if not _safe(Rect2(usual.position + now.lerp(off, k), usual.size), f, faces):
					c += detour
					break
		if c < cost:
			cost = c
			best = off
	return best

static func _make_spots() -> void:
	if _spots.is_empty():
		for down in range(-REACH.y, REACH.y + 1):
			for side in range(-REACH.x, REACH.x + 1):
				_spots.append(Vector2(side, down) * STEP)
		_spots.sort_custom(func(a, b): return a.length() < b.length())
