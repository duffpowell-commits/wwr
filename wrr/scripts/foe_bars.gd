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
const ON_HUD := 600.0  ## or to stay off the HUD
const STRAY := 30.0  ## a moved bar further out than this keeps looking for a nearer spot
const ON_BODY := 250.0  ## or to stay off another man: a bar across somebody's chest reads as his, line or no line
const ON_KNOT := 400.0 ## or to keep its line from crossing another man's: then nobody can say whose is whose
const KNOTTED := .1   ## seconds of that, or of two bars touching, before a bar looks for another spot out of turn
const BETWEEN := 6.0  ## air between two bars, or their black edges run together and read as one
const BRUSH := 2.5    ## with nowhere clear at all, a line may run this far over the edge of somebody's hair: better than no bar
const LOOKS := 2      ## bars that may look for a nicer spot in one frame. One that isn't safe where it is may always look
const GIVE_UP := .1   ## seconds before it looks everywhere again, when there was nothing anywhere: that's the slowest look there is
const FIRST := 1.0    ## seconds a bar that found no good spot gets to pick before the others
const LINE := 5.0     ## how wide a line is drawn, ink included
const PIN := 3.75     ## and the pin at the end of a solid one
const RING := 7.5     ## how far the hollow ring at the end of a dashed line reaches, ink included
const BARE := .4     ## seconds a sliding bar may go without its line while a face is in the line's way. Only while no other head is
                     ## anywhere near it: if somebody else could claim it, it goes at once
const CHASE := .4    ## seconds a bar may slide about under a thumb button. He may be walking the same way: then it fades over instead
const SHARED := .2   ## seconds two bars may lie over each other while one slides out: after that it fades over to its new spot
const HIDDEN := .5   ## how much of one head has to lie over the other for that (see _sort_heads)
const COVER := .3    ## how much of a bar, the smaller of the two, may lie over another man's while one slides past
const SLOW := .05    ## at fewer frames a second than this a slide is a row of still pictures: every bar is whole and somewhere safe in each of them
const STRIDE := 36.0 ## how far a bar may go between two of those pictures, canvas px. Further reads as a jump, so it only does it with nowhere safe to stand
const BLINK := .12   ## seconds
const TIED := 10.0   ## a bar this far from its usual spot gets a line

static var _spots: Array = []  ## every place to try, nearest first
var state := {}   ## foe id -> {"off", "alpha", "dwell", "hid" (not drawn last frame) ...}
var slow := false ## was the last frame a slow one
var fades := 0    ## how many times a bar has had to fade over to a new spot (for the tests)

## `foes`: [{"id", "top" (the point just over his head where the bar usually hangs), "face", "size", "body" (neck to feet, if known),
## "deep" (how far his head is from the camera)}]. `others` = everybody else's face, `other_deep` how far each of those is from the
## camera (left out: near enough to hide anybody), and `other_bodies` what else there is of Duff and Madison. `hud` = Duff's own bars, the thumb controls and the screen's edges: kept off whenever there's room.
## Returns id -> {"rect" (ink included), "alpha", "line" ([from, to] or [])}. What comes back is safe to draw as it is: no
## bar on a face and no line across somebody else's. With nowhere safe, that bar and its line are left out this frame.
func step(foes: Array, others: Array, hud: Array, dt: float, other_bodies := [], other_deep := []) -> Dictionary:
	slow = dt > SLOW
	_make_spots()
	var faces: Array = foes.map(func(f): return f.face) + others
	var hair := []  # everybody's head again, up to the top of his hair: a line through that reads as his
	for f in foes:
		if f.has("body"):
			hair.append({"face": f.face, "box": _hair(f.face, f.body)})
	for b in other_bodies:
		for q in others:
			if b.encloses(q):
				hair.append({"face": q, "box": _hair(q, b)})
	var out := {}
	var laid := []
	var lines := []  # of the bars laid so far
	var looks := 0
	var looked := false  # looking for a new spot is the slow part: one bar a frame, unless it isn't safe where it is
	for foe in _in_turn(foes, dt):
		var f: Dictionary = foe.duplicate()
		_sort_heads(f, foes, others, other_deep, hair)
		f.tight = false
		f.aim = _clear_part(f.face, hair.filter(func(h): return h.face != f.face and h.face not in f.behind and h.face not in f.over).map(func(h): return h.box))
		f.hair = hair.filter(func(h): return h.face != f.face and h.face not in f.behind).map(func(h): return h.box) + f.over  # better round what shows of a head behind his too
		var bodies: Array = foes.filter(func(o): return o.id != f.id and o.has("body")).map(func(o): return o.body) + other_bodies
		var full: Vector2 = f.size + Vector2.ONE * EDGE * 2
		var usual := Rect2(f.top - Vector2(full.x / 2, full.y), full)
		var s: Dictionary = state.get(f.id, {})
		var fresh := s.is_empty()
		if fresh:
			s = {"off": Vector2.ZERO, "alpha": 1.0, "dwell": 0.0, "boxed": false, "wait": 0.0, "bare": 0.0, "under": 0.0, "over": 0.0, "across": 0.0, "knot": 0.0, "none": 0.0, "none_tight": 0.0, "first": 0.0, "hid": false, "gone": 0.0, "at": Vector2.ZERO}
			state[f.id] = s
		if slow:
			looked = false
			s.wait = 0.0
			s.none = 0.0
			s.none_tight = 0.0
		s.none = maxf(0, s.none - dt)
		s.none_tight = maxf(0, s.none_tight - dt)
		s.dwell = maxf(0, s.dwell - dt)
		s.wait = maxf(0, s.wait - dt)
		s.alpha = minf(1, s.alpha + dt / FADE)
		s.gone = s.gone + dt if s.hid else 0.0
		var hard: Array = faces + laid.map(func(q): return q.grow(BETWEEN))
		var to: Vector2 = s.off
		var clear := _off_faces(_at(usual, s.off), faces) and not _covers(_at(usual, s.off), laid)
		var safe := _safe(_at(usual, s.off), f, faces) and clear
		var on_hud := hud.any(func(q): return _at(usual, s.off).intersects(q))
		var on_body := not _off_faces(_at(usual, s.off), bodies)
		var on_knot := _knots(_at(usual, s.off), f, faces, laid, lines)
		s.knot = s.knot + dt if on_knot else 0.0
		if not on_hud:
			s.boxed = false
		if on_hud and s.under == 0.0:
			s.wait = 0.0  # just drifted under it: whatever it was waiting for doesn't matter now
		s.under = s.under + dt if on_hud else 0.0
		s.across = s.across + dt if on_body else 0.0
		if s.off != Vector2.ZERO and s.dwell <= 0 and _fits(usual, f, hard + hud, SETTLE) and _off_faces(usual, bodies) and not _knots(usual, f, faces, laid, lines):
			to = Vector2.ZERO
		elif not safe or ((fresh or not looked or ((s.under > .1 or s.knot > KNOTTED) and (looks < LOOKS or slow))) and s.wait <= 0 and (on_hud or on_body or on_knot or not _fits(_at(usual, s.off), f, hard, AVOID))):
			looked = true
			looks += 1
			to = Vector2.INF if s.none > 0 and not safe else _find(usual, s.off, f, hard, hud, faces, bodies, laid, lines, 2.0, 60.0 if on_hud or on_body or on_knot else DETOUR)  # under a button it can't be read anyway: take the short way
			if to == Vector2.INF and s.none <= 0:
				s.none = GIVE_UP
			s.boxed = to == Vector2.INF or hud.any(func(q): return _at(usual, to).intersects(q))  # no room off the HUD
			if safe and (to == Vector2.INF or (s.boxed and on_hud) or (on_body and not on_hud and not _off_faces(_at(usual, to), bodies) and _fits(_at(usual, s.off), f, hard)) or (on_knot and not on_hud and not on_body and not _touches(_at(usual, s.off), laid) and _knots(_at(usual, to), f, faces, laid, lines))):
				to = s.off
				s.wait = .25  # nothing better: look again in a moment, not every frame
			elif to == Vector2.INF:  # hemmed in on every side, or right behind a man his own size
				f.tight = true
				_sort_heads(f, foes, others, other_deep, hair, true)
				var here := _at(usual, s.off)
				if not fresh and not s.hid and not on_hud and not on_knot and _safe(here, f, faces) and not _covers(here, laid):
					to = s.off
				elif s.none_tight <= 0:
					to = _find(usual, s.off, f, hard, hud, faces, bodies, laid, lines, 2.0, 60.0)
					s.none_tight = GIVE_UP / 2 if to == Vector2.INF else 0.0
				if to == Vector2.INF:
					s.alpha = 0.0
					s.hid = true
					continue
		elif not looked and s.dwell <= 0 and s.off.length() > STRAY:  # settled, but far off: come back in if there's a nearer spot
			looked = true
			var near := _find(usual, s.off, f, hard, hud, faces, bodies, laid, lines, .3)
			if near != Vector2.INF and near.length() < s.off.length() - STRAY * .5:
				to = near
			s.dwell = .25
		if slow and not fresh and not s.hid and to != s.off:  # a stride at a time, if every place it stops at is a good one
			var stride: Vector2 = s.off.move_toward(to, minf(GLIDE * dt, STRIDE))
			var there := _at(usual, stride)
			var lined: bool = _safe(there, f, faces) or (s.bare + dt * 2 < BARE and _off_faces(there, faces) and not _claimed(there, f, faces))  # his line may be missing for a moment, as at full speed
			if lined and not _covers(there, laid) and _off_faces(there, bodies) and not _knots(there, f, faces, laid, lines) and not hud.any(func(q): return there.intersects(q)):
				to = stride
			elif safe and not on_body and not on_hud and not on_knot:
				to = s.off  # no good way there, and nothing wrong with here
			else:  # it can't stay and it can't go straight there: any good spot within a stride beats a jump
				var step_to := _beside(usual, s.off, to, f, faces, bodies, hud, laid, lines)
				if step_to != Vector2.INF:
					to = step_to
		if to != s.off:
			var part: Vector2 = s.off.move_toward(to, GLIDE * dt)
			if fresh or s.hid or slow:  # nobody can see it move, so it comes up where it's going
				s.off = to
				s.alpha = maxf(s.alpha, .35)  # and it has been missed long enough
			elif (s.under > CHASE and not s.boxed) or s.over > SHARED or (s.knot > SHARED and not _knots(_at(usual, to), f, faces, laid, lines)):
				s.off = to
				s.alpha = 0.0
				s.under = 0.0
				s.over = 0.0
				s.knot = 0.0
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
		if _knots(r, f, faces, laid, lines) and s.first <= 0:
			s.first = FIRST  # everybody before him took the good spots: next time he picks first
		laid.append(r)
		var whole := line(r, f.aim)
		var drawn := _stop_at(whole, f.stops)
		out[f.id] = {"rect": r, "alpha": s.alpha, "line": drawn if needs and not bare else [], "tight": f.tight,
			"behind": needs and not bare and drawn[1] != whole[1] and not f.face.grow(.01).has_point(drawn[1])}  # a head really in front of his cuts his line short
		lines.append(out[f.id].line)
	return out

## Too close to another bar to tell the two apart?
static func _touches(r: Rect2, laid: Array) -> bool:
	var wide := r.grow(BETWEEN - .1)
	for q in laid:
		if wide.intersects(q):
			return true
	return false

## Would his bar make a knot from here, or lie over somebody's hair, or his line run through it?
static func _knots(r: Rect2, f: Dictionary, faces: Array, laid: Array, lines: Array) -> bool:
	for q in f.get("hair", []):
		if r.intersects(q):
			return true
	var own := line(r, f.get("aim", f.face)) if tied(r, f, faces) else []
	if not own.is_empty():
		for q in f.get("hair", []):
			if crosses(own[0], own[1], q.grow(LINE / 2)) or own[1].distance_to(own[1].clamp(q.position, q.end)) < PIN:
				return true
	return tangled(r, own, laid, lines)

## The part of his face a line can end on without its pin landing in the hair of somebody right beside him: his face with that
## side cut off. All of it, when that would leave next to nothing.
static func _clear_part(face: Rect2, hair: Array) -> Rect2:
	var out := face
	for q in hair:
		var h: Rect2 = q.grow(PIN + .5)
		if not h.intersects(out):
			continue
		var best := Rect2()
		for part in [Rect2(out.position, Vector2(h.position.x - out.position.x, out.size.y)), Rect2(h.end.x, out.position.y, out.end.x - h.end.x, out.size.y),
				Rect2(out.position, Vector2(out.size.x, h.position.y - out.position.y)), Rect2(out.position.x, h.end.y, out.size.x, out.end.y - h.end.y)]:
			if part.size.x > 0 and part.size.y > 0 and part.get_area() > best.get_area():
				best = part
		if best.get_area() > face.get_area() * .15:
			out = best
	return out

static func _hair(face: Rect2, body: Rect2) -> Rect2:
	return Rect2(face.position.x, body.position.y, face.size.x, face.end.y - body.position.y)

## Do these make a knot: a bar over another man's bar or over his line, or their lines across each other?
static func tangled(r: Rect2, own_line: Array, laid: Array, lines: Array) -> bool:
	if _touches(r, laid):
		return true
	for q in laid:
		if not own_line.is_empty() and crosses(own_line[0], own_line[1], q.grow(LINE / 2)):
			return true
	for l in lines:
		if l.is_empty():
			continue
		if crosses(l[0], l[1], r.grow(LINE / 2)) or (not own_line.is_empty() and Geometry2D.segment_intersects_segment(own_line[0], own_line[1], l[0], l[1]) != null):
			return true
	return false

## Sorts out the heads that share a place on screen with his. Only somebody with no bar out here (Duff, Madison, a man who's
## down) or a boss, whose long bar nobody takes for a small one; or, when there's no other way to show his bar, any man at all
## (`anyone`). `behind` = the ones nearer the camera, really hiding his: a line to him stops short of them, at `stops`.
## `over` = the ones his own head hides: a line to him may run over what's left of those, because it ends on his own face.
static func _sort_heads(f: Dictionary, foes: Array, others: Array, other_deep: Array, hair: Array, anyone := false) -> void:
	f.behind = []
	f.over = []
	var deep: float = f.get("deep", INF)
	for i in others.size():
		if lap(others[i], f.face) > HIDDEN:
			(f.behind if (other_deep[i] if i < other_deep.size() else 0.0) < deep else f.over).append(others[i])
	for o in foes:
		if (anyone or o.size.x > f.size.x) and o.face != f.face and lap(o.face, f.face) > HIDDEN:
			(f.behind if o.get("deep", INF) < deep else f.over).append(o.face)
	f.stops = f.behind.map(func(q):  # up to the top of his hair, or the ring lands in it
		for h in hair:
			if h.face == q: return h.box
		return q)

## The order they pick their spots in: whoever was left without a good one goes first for a while.
func _in_turn(foes: Array, dt: float) -> Array:
	var first := []
	var rest := []
	for f in foes:
		var s: Dictionary = state.get(f.id, {})
		if not s.is_empty() and s.first > 0:
			s.first = maxf(0, s.first - dt)
			first.append(f)
		else:
			rest.append(f)
	return first + rest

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
	var own_line := line(r, f.get("aim", f.face))
	var from: Vector2 = own_line[0]
	var to: Vector2 = own_line[1]
	var behind: Array = f.get("behind", [])
	var known: Array = behind + f.get("over", [])
	var wide: float = LINE / 2 + .5 + air if not f.get("tight", false) else -BRUSH
	for q in in_way:
		if crosses(from, to, q.grow(wide)) and q != f.face and q not in known:
			return false
	if not behind.is_empty():  # it stops at the head in front of his. From there, his still has to be the nearest of the others
		for q in f.stops:
			if q.grow(RING + .5).has_point(from):
				return false
		var end: Vector2 = _stop_at([from, to], f.stops)[1]
		if end != to and end.distance_to(from) < RING:
			return false  # the bar would lie over its own ring
		var own := end.distance_to(end.clamp(f.face.position, f.face.end))
		for q in in_way:
			if end.distance_to(end.clamp(q.position, q.end)) <= own and q != f.face and q not in known:
				return false
	return true

## Does anything of this bar as it's drawn touch the rectangle: the bar, its line at full width, the ring or the pin at its end?
static func inks(b: Dictionary, q: Rect2) -> bool:
	if b.rect.intersects(q):
		return true
	if b.line.is_empty():
		return false
	var end: float = RING if b.behind else PIN
	return crosses(b.line[0], b.line[1], q.grow(LINE / 2)) or b.line[1].distance_to(b.line[1].clamp(q.position, q.end)) < end

## Does the segment a-b touch the rectangle?
static func crosses(a: Vector2, b: Vector2, q: Rect2) -> bool:
	if (a.x < q.position.x and b.x < q.position.x) or (a.x > q.end.x and b.x > q.end.x) or (a.y < q.position.y and b.y < q.position.y) or (a.y > q.end.y and b.y > q.end.y):
		return false  # nearly always: all of it off to one side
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

## The same line, stopped short of the heads he's behind.
static func _stop_at(l: Array, heads: Array) -> Array:
	for q in heads:
		var near: Rect2 = q.grow(RING + .5)
		if crosses(l[0], l[1], near) and not near.has_point(l[0]):
			var from: Vector2 = l[0]
			var way: Vector2 = l[1] - from
			var lo := 0.0
			var hi := 1.0
			for i in 12:
				var mid := (lo + hi) / 2
				if crosses(from, from + way * mid, near): hi = mid
				else: lo = mid
			l = [from, from + way * lo]
	return l

## A bar needs its line when it has moved off, or when somebody else's head is about as close to it as his own.
static func tied(r: Rect2, f: Dictionary, faces: Array) -> bool:
	return not f.get("behind", []).is_empty() or not f.get("over", []).is_empty() or Vector2(r.get_center().x, r.end.y).distance_to(f.top) > TIED or _claimed(r, f, faces)

## Is somebody else's head about as close to this bar as his own, or closer?
static func _claimed(r: Rect2, f: Dictionary, faces: Array) -> bool:
	var low := Vector2(r.get_center().x, r.end.y)
	var own := low.distance_to(low.clamp(f.face.position, f.face.end))
	var known: Array = f.get("behind", []) + f.get("over", [])
	for q in faces:
		if low.distance_to(low.clamp(q.position, q.end)) < own + GAP and q != f.face and q not in known:
			return true
	return false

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
static func _find(usual: Rect2, now: Vector2, f: Dictionary, hard: Array, hud: Array, faces: Array, bodies := [], laid := [], lines := [], lean := 2.0, detour := DETOUR) -> Vector2:
	var best := Vector2.INF
	var cost := INF
	var reach := Vector2(REACH) * STEP  # only what a bar in here, or its line, could ever touch
	var area := Rect2(usual.position - reach, usual.size + reach * 2).merge(f.face).grow(SETTLE + BETWEEN)
	hard = _within(area, hard)
	hud = _within(area, hud)
	bodies = _within(area, bodies)
	for off in _spots:
		var far: float = off.length()
		if far >= cost:
			break
		var c: float = far + off.distance_to(now) * lean
		if c >= cost:
			continue
		# the cheap questions first: every one only adds, so a spot that can't win any more is dropped on the way
		var r := Rect2(usual.position + off, usual.size)
		for q in hud:
			if r.intersects(q):
				c += ON_HUD
				break
		if c >= cost:
			continue
		for q in bodies:
			if r.intersects(q):
				c += ON_BODY
				break
		if c >= cost or not _fits(r, f, hard):
			continue
		if not _fits(r, f, hard, SETTLE):
			c += TIGHT
		if c < cost and _knots(r, f, faces, laid, lines):
			c += ON_KNOT
		if c < cost:
			for k in [.25, .5, .75]:
				if not _safe(Rect2(usual.position + now.lerp(off, k), usual.size), f, faces):
					c += detour
					break
		if c < cost:
			cost = c
			best = off
	return best

## The good spot nearest to `to`, no more than a stride away from here. Vector2.INF when there's none.
static func _beside(usual: Rect2, now: Vector2, to: Vector2, f: Dictionary, faces: Array, bodies: Array, hud: Array, laid: Array, lines: Array) -> Vector2:
	var best := Vector2.INF
	for far in [STRIDE, STRIDE * .66, STRIDE * .33]:
		for way in 12:
			var off: Vector2 = now + Vector2(far, 0).rotated(TAU / 12 * way)
			if best != Vector2.INF and off.distance_to(to) >= best.distance_to(to):
				continue
			var r := _at(usual, off)
			if _safe(r, f, faces) and not _touches(r, laid) and _off_faces(r, bodies) and not hud.any(func(q): return r.intersects(q)) and not _knots(r, f, faces, laid, lines):
				best = off
	return best

static func _within(area: Rect2, rects: Array) -> Array:
	var out := []
	for q in rects:
		if area.intersects(q):
			out.append(q)
	return out

static func _make_spots() -> void:
	if _spots.is_empty():
		for down in range(-REACH.y, REACH.y + 1):
			for side in range(-REACH.x, REACH.x + 1):
				_spots.append(Vector2(side, down) * STEP)
		_spots.sort_custom(func(a, b): return a.length() < b.length())
