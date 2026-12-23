class_name PlacesStrip
## The Strip after dark: a taco window, a club, a bar, a chapel with a returns policy, and all of it twice in the wet road.
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.
## Neon is drawn, not modelled: every tube is three flat ribbons facing the camera (a dark halo, the colour, a hot
## core), so a sign costs a few dozen triangles instead of thousands. The buildings stand back at FACE to leave the
## kerb free for bikes and a car, and the signs sit above everybody's head.

const P := preload("res://scripts/prop_shapes.gd")
const W := Places.W
const BACK := Places.BACK
const FACE := -7.2                         ## the face of the buildings
const KERB := -5.25                        ## where the road stops
const PINK := Color(1.75, .34, 1.02)
const CYAN := Color(.26, 1.42, 1.62)
const AMBER := Color(1.85, 1.10, .24)
const LIME := Color(.62, 1.62, .34)
const HOT := Color(1.85, .36, .26)
const VIOLET := Color(.86, .46, 1.75)
const DUSK := Color(.52, .40, .62)         ## painted walls with no light on them

static func light(parent: Node3D, _kind: String) -> void:
	Look.world(parent, Color(.09, .04, .15), Color(.62, .50, .78), .62)
	Look.sun(parent, -58, 22, Color(.80, .76, 1.0), .52)
	Look.lamp(parent, Vector3(-7.6, 3.0, -4.6), Color(1, .66, .26), 1.7, 6.5)
	Look.lamp(parent, Vector3(-.6, 3.0, -4.4), Color(1, .30, .74), 2.0, 7.5)
	Look.lamp(parent, Vector3(6.6, 3.0, -4.6), Color(.24, .86, 1), 1.7, 6.5)

# ---------------------------------------------------------------- neon
## Flat ribbon through 2D points, facing +Z at `o` (or lying on the road when `down`).
static func _ribbon(k: SetKit, pts: Array, w: float, o: Vector3, col: Color, mode := "glow") -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized() * w * .5
		var s := Vector2(-d.y, d.x)
		var base := v.size()
		for q: Vector2 in [a - d * .7 + s, b + d * .7 + s, b + d * .7 - s, a - d * .7 - s]:
			v.append(Vector3(q.x, q.y, 0)); n.append(Vector3(0, 0, 1)); uv.append(q / 1.6)
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	k._add("paint", mode, v, n, uv, idx, Transform3D(Basis(), o), col)

static func _tubes(k: SetKit, lines: Array, o: Vector3, col: Color, w := .055, s := 1.0, tilt := 0.0) -> void:
	for l: Array in lines:
		var q := []
		for p: Vector2 in l:
			q.append((p * s).rotated(deg_to_rad(tilt)))
		_ribbon(k, q, w * 3.6, o, Color(col.r * .24 + .02, col.g * .24 + .01, col.b * .24 + .03))
		_ribbon(k, q, w * 1.5, o + Vector3(0, 0, .015), col)
		_ribbon(k, q, w * .55, o + Vector3(0, 0, .03), col.lerp(Color(1.9, 1.85, 1.8), .72))

## The same sign upside down in the wet road, where the eye would see it: broken into ripples, and dim.
static func _mirror(k: SetKit, lines: Array, o: Vector3, col: Color, w := .06, s := 1.0, tilt := 0.0) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var c := Vector2(-1.4, 8.2)
	for l: Array in lines:
		for i in l.size() - 1:
			var a: Vector2 = (l[i] * s).rotated(deg_to_rad(tilt)) + Vector2(o.x, o.y)
			var b: Vector2 = (l[i + 1] * s).rotated(deg_to_rad(tilt)) + Vector2(o.x, o.y)
			var steps := maxi(1, int(a.distance_to(b) / .16))
			for j in steps:
				var e := [a.lerp(b, (j + .02) / steps), a.lerp(b, (j + .90) / steps)]
				var g := []
				for p: Vector2 in e:
					var t := 4.6 / (4.6 + p.y)
					var z := lerpf(c.y, o.z, t)
					g.append(Vector2(lerpf(c.x, p.x, t) + .05 * sin(z * 17.0), z))
				var base := v.size()
				var ww: float = w * (1.0 + .5 * sin(j * 2.3 + i))
				for q: Vector2 in [g[0] - Vector2(ww, 0), g[0] + Vector2(ww, .05), g[1] + Vector2(ww, .05), g[1] - Vector2(ww, 0)]:
					v.append(Vector3(q.x, 0, q.y)); n.append(Vector3.UP); uv.append(q / 6.5)
				var up: bool = (g[1] - g[0]).y > 0
				idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3] if up else [base, base + 2, base + 1, base, base + 3, base + 2])
	k._add("paint", "glow", v, n, uv, idx, Transform3D(Basis(), Vector3(0, .014, 0)), col)

## Light smeared toward you down the wet road: a stack of ripples, thinner as they come.
static func _smear(k: SetKit, x: float, col: Color, w := .9, z0 := -5.0, z1 := -.4, seed_ := 1) -> void:
	var n := int((z1 - z0) / .25)
	for i in n:
		var t := float(i) / n
		var rx := w * (1.0 - .55 * t) * (.66 + .40 * absf(sin(i * 2.4 + seed_)))
		_ripple(k, rx, .115 + .05 * t, Vector3(x + .18 * sin(i * 1.9 + seed_), .009, lerpf(z0, z1, t)), Color(.17, .11, .27).lerp(col * .74, .92 - .74 * t), i + seed_ * 7)
		if i % 3 == 1:
			_ripple(k, rx * .42, .05, Vector3(x + .18 * sin(i * 1.9 + seed_), .012, lerpf(z0, z1, t)), col.lerp(Color(1.7, 1.6, 1.6), .45) * (.95 - .55 * t), i + seed_)

## One wet lick of light, pointed at both ends.
static func _ripple(k: SetKit, rx: float, rz: float, p: Vector3, col: Color, seed_: int) -> void:
	var v := PackedVector3Array([Vector3.ZERO]); var n := PackedVector3Array([Vector3.UP]); var uv := PackedVector2Array([Vector2.ZERO]); var idx := PackedInt32Array()
	for i in 10:
		var a := TAU * i / 10
		var r := 1.0 + .22 * sin(i * 2.7 + seed_)
		v.append(Vector3(cos(a) * rx * r, 0, sin(a) * rz * r * absf(sin(a)))); n.append(Vector3.UP); uv.append(Vector2(v[-1].x, v[-1].z) / 1.6)
		idx.append_array([0, 1 + i, 1 + (i + 1) % 10])
	k._add("paint", "glow", v, n, uv, idx, Transform3D(Basis(), p), col)

static func _bulb(k: SetKit, p: Vector3, r := .06, col := Color(1.9, 1.62, .92)) -> void:
	var v := PackedVector3Array([Vector3.ZERO]); var n := PackedVector3Array([Vector3(0, 0, 1)]); var uv := PackedVector2Array([Vector2.ZERO]); var idx := PackedInt32Array()
	for i in 7:
		var a := TAU * i / 7
		v.append(Vector3(cos(a) * r, sin(a) * r, 0)); n.append(Vector3(0, 0, 1)); uv.append(Vector2(cos(a), sin(a)) * .1)
		idx.append_array([0, 1 + (i + 1) % 7, 1 + i])
	k._add("paint", "glow", v, n, uv, idx, Transform3D(Basis().scaled(Vector3.ONE * 1.7), p), Color(col.r * .34, col.g * .26, col.b * .22))
	k._add("paint", "glow", v, n, uv, idx, Transform3D(Basis(), p + Vector3(0, 0, .015)), col)

## Bulbs every `gap` metres round a 2D outline; every third one is resting.
static func _chase(k: SetKit, pts: Array, o: Vector3, gap := .24, r := .055, shut := true) -> void:
	var c := 0
	for i in (pts.size() if shut else pts.size() - 1):
		var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % pts.size()]
		var n := maxi(1, int(roundf(a.distance_to(b) / gap)))
		for j in n:
			var q := a.lerp(b, float(j) / n)
			_bulb(k, o + Vector3(q.x, q.y, 0), r, Color(1.9, 1.62, .92) if c % 3 else Color(1.05, .62, .26))
			c += 1

static func _arc(c: Vector2, rx: float, ry: float, from: float, to: float, n := 12) -> Array:
	var out := []
	for i in n + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / n))
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out

static func _v(q: Array) -> Array:
	var out := []
	for i in range(0, q.size(), 2):
		out.append(Vector2(q[i], q[i + 1]))
	return out

## Neon capitals, one unit tall. Only the letters the block needs.
static func _letter(c: String) -> Array:
	match c:
		"A": return [_v([0, 0, .33, 1, .66, 0]), _v([.13, .36, .53, .36])]
		"B": return [_v([0, 0, 0, 1, .38, 1, .54, .88, .54, .66, .38, .54, 0, .54]), _v([.38, .54, .60, .40, .60, .14, .42, 0, 0, 0])]
		"C": return [_v([.62, .80, .48, .97, .20, 1, .02, .78, 0, .24, .18, 0, .48, .03, .62, .20])]
		"K": return [_v([0, 0, 0, 1]), _v([.60, 1, .02, .46]), _v([.18, .60, .64, 0])]
		"L": return [_v([0, 1, 0, 0, .52, 0])]
		"O": return [_v([.20, 0, .02, .22, .02, .78, .20, 1, .48, 1, .66, .78, .66, .22, .48, 0, .20, 0])]
		"R": return [_v([0, 0, 0, 1, .40, 1, .58, .86, .58, .62, .40, .48, 0, .48]), _v([.32, .48, .62, 0])]
		"S": return [_v([.56, .84, .42, 1, .14, 1, 0, .84, .02, .64, .54, .40, .58, .18, .42, 0, .14, 0, 0, .16])]
		"T": return [_v([0, 1, .66, 1]), _v([.33, 1, .33, 0])]
		"U": return [_v([0, 1, 0, .22, .16, 0, .44, 0, .60, .22, .60, 1])]
		".": return [_v([0, .0, .06, .0])]
	return []

static func _word(text: String, s: float) -> Array:
	var out := []
	var x := 0.0
	for c in text:
		for l: Array in _letter(c):
			var q := []
			for p: Vector2 in l:
				q.append(Vector2(p.x + x, p.y) * s)
			out.append(q)
		x += .30 if c == "." else .90
	return out

static func _fist() -> Array:
	var out := []
	for i in 4:  # four knuckles
		var x := -.62 + i * .30
		var y: float = [.50, .60, .58, .46][i]
		out.append(_v([x, .02, x, y - .08, x + .06, y, x + .20, y, x + .26, y - .08, x + .26, .02, x, .02]))
	out.append(_v([-.62, -.02, -.74, -.22, -.66, -.44, -.36, -.66, -.36, -1.0]))
	out.append(_v([.56, -.02, .52, -.46, .34, -.68, .34, -1.0]))
	out.append(_v([-.52, -.06, .10, -.04, .26, -.14, .22, -.30, .02, -.34, -.30, -.30]))  # the thumb
	return out

static func _taco() -> Array:
	return [[_arc(Vector2(0, 0), 1.25, 1.12, 0, 180, 16) + [Vector2(1.25, 0)]], [_arc(Vector2(.16, .20), 1.22, 1.10, 14, 158, 14)]]

static func _heart(s := 1.0) -> Array:
	var out := []
	for i in 21:
		var a := TAU * i / 20
		out.append(Vector2(pow(sin(a), 3) * 1.0, (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 16.0) * s)
	return out

# ---------------------------------------------------------------- the kerb
## Pushed by legs, paid by the crumb: a bicycle with a hot box on the back. Stands along X, nose to +X.
static func bike(k: SetKit, p: Vector3, yaw: float, frame: Color, box: Color, fallen := false) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(Vector3(-78 if fallen else -5, yaw, 0)), p)
	var g := P.INKY
	for x in [-.56, .56]:
		k.lathe([Vector2(.29, -.028), Vector2(.345, -.028), Vector2(.345, .028), Vector2(.29, .028)], Vector3(x, .35, 0), "leather", Color(.34, .32, .38), Vector3(90, 0, 0), 16)
		for i in 4:
			k.box(Vector3(.60, .012, .012), Vector3(x, .35, 0), "steel", Color(.8, .82, .9), Vector3(0, 0, i * 45 + 10), .002)
		k.tube([Vector3(x, .35, -.06), Vector3(x, .35, .06)], .035, "steel", Color(.7, .7, .78), 6)
	var crank := Vector3(-.05, .33, 0); var seat := Vector3(-.22, .80, 0); var neck := Vector3(.38, .82, 0)
	for q in [[crank, seat], [crank, neck], [seat, neck], [Vector3(-.56, .35, .04), seat], [Vector3(-.56, .35, .04), crank], [neck + Vector3(-.02, .10, 0), Vector3(.56, .35, .04)]]:
		k.tube(q, .026, "paint", frame, 6)
	k.tube([seat, Vector3(-.25, .93, 0)], .02, "steel", Color(.8, .8, .86), 6)
	k.box(Vector3(.30, .07, .16), Vector3(-.26, .96, 0), "leather", g, Vector3(0, 0, 4), .03)
	k.tube([neck, Vector3(.36, 1.02, 0)], .02, "steel", Color(.8, .8, .86), 6)
	k.tube([Vector3(.30, 1.05, .27), Vector3(.40, 1.03, .10), Vector3(.40, 1.03, -.10), Vector3(.30, 1.05, -.27)], .022, "leather", g, 6)
	k.cyl(.10, .03, crank + Vector3(0, 0, .05), "steel", Color(.7, .7, .76), Vector3(90, 0, 0), -1, 10)
	k.box(Vector3(.05, .22, .03), crank + Vector3(.03, -.09, .08), "steel", Color(.6, .6, .66), Vector3(0, 0, 14), .008)
	k.box(Vector3(.62, .03, .30), Vector3(-.62, .76, 0), "steel", Color(.6, .6, .66), Vector3.ZERO, .008)  # the rack
	k.box(Vector3(.64, .58, .54), Vector3(-.64, 1.07, 0), "leather", box, Vector3.ZERO, .05)            # the hot box
	k.box(Vector3(.67, .10, .57), Vector3(-.64, 1.33, 0), "leather", box.darkened(.22), Vector3.ZERO, .04)
	k.box(Vector3(.65, .05, .55), Vector3(-.64, .90, 0), "paint", Color(1.6, 1.6, 1.5), Vector3.ZERO, .004)  # reflective tape
	k.xf = k.xf * Transform3D(Basis(), Vector3(-.64, 1.06, .28))
	k.cut(PackedVector2Array(_arc(Vector2(0, -.02), .17, .16, 0, 180, 8)), .012, Vector3.ZERO, "paint", P.MUSTARD * 1.25, Vector3(0, 0, 8), "flat")
	k.xf = keep * Transform3D(SetKit._rot(Vector3(-78 if fallen else -5, yaw, 0)), p)
	k.ball(.055, Vector3(.47, .92, 0), "paint", Color(1.9, 1.7, 1.2), Vector3.ONE, "glow", 6)
	k.box(Vector3(.03, .06, .10), Vector3(-.98, .92, 0), "paint", HOT, Vector3.ZERO, .004, "glow")
	k.xf = keep

## Somebody's own car, working nights. Nose to +X, built from two side outlines.
static func ride(k: SetKit, p: Vector3, yaw: float, col: Color) -> void:
	k.at(p, yaw)
	var o := PackedVector2Array()
	for q in [[1.98, .30], [2.04, .52], [1.96, .78], [1.84, .85], [.95, .95], [-1.20, .98], [-1.90, .94], [-2.02, .84], [-2.04, .52], [-1.98, .30]]:
		o.append(Vector2(q[0], q[1]))
	for x in [-1.22, 1.22]:
		for i in 7:
			var a := PI - PI * i / 6.0
			o.append(Vector2(x + cos(a) * .42, .30 + sin(a) * .42))
	k.cut(o, 1.62, Vector3.ZERO, "paint", col)
	k.cut(PackedVector2Array([Vector2(1.0, .93), Vector2(.42, 1.40), Vector2(-.72, 1.42), Vector2(-1.34, .95)]), 1.40, Vector3.ZERO, "paint", col)
	k.box(Vector3(1.20, .05, 1.36), Vector3(-.15, 1.43, 0), "paint", col.lightened(.08))
	k.cut(PackedVector2Array([Vector2(.80, .99), Vector2(.38, 1.33), Vector2(-.12, 1.34), Vector2(-.12, .99)]), .02, Vector3(0, 0, .702), "steel", Color(.62, .70, 1.05), Vector3.ZERO, "flat")
	k.cut(PackedVector2Array([Vector2(-.20, .99), Vector2(-.20, 1.34), Vector2(-.70, 1.35), Vector2(-1.12, .99)]), .02, Vector3(0, 0, .702), "steel", Color(1.10, .62, 1.10), Vector3.ZERO, "flat")
	k.cut(PackedVector2Array([Vector2(-.42, .99), Vector2(-.36, 1.14), Vector2(-.46, 1.18), Vector2(-.46, 1.28), Vector2(-.60, 1.28), Vector2(-.62, 1.16), Vector2(-.74, 1.12), Vector2(-.80, .99)]), .01, Vector3(0, 0, .716), "paint", Color(.16, .12, .20), Vector3.ZERO, "flat")  # a fare
	for x in [-.16, .92, -1.26]:
		k.box(Vector3(.018, .52, .01), Vector3(x, .68, .812), "paint", col.darkened(.5), Vector3.ZERO, .002, "flat")
	for q in [[-1.84, .30], [0, 1.5], [1.84, .30]]:
		k.box(Vector3(q[1], .07, .02), Vector3(q[0], .60, .815), "paint", Color(1.3, 1.3, 1.3), Vector3.ZERO, .004, "flat")
	for x in [-.30, .66]:
		k.box(Vector3(.16, .04, .03), Vector3(x - .24, .84, .82), "steel", Color(1.2, 1.2, 1.3), Vector3.ZERO, .004)
	for x in [-1.22, 1.22]:
		for s in [-1, 1]:
			k.lathe([Vector2(.001, -.10), Vector2(.33, -.10), Vector2(.34, .06), Vector2(.28, .10), Vector2(.001, .10)], Vector3(x, .34, s * .70), "leather", Color(.32, .30, .36), Vector3(90, 0, 0), 16)
			if s > 0:
				k.cyl(.19, .03, Vector3(x, .34, .815), "steel", Color(1.1, 1.1, 1.25), Vector3(90, 0, 0), .16, 12, "flat")
				k.cyl(.06, .04, Vector3(x, .34, .825), "steel", Color(.5, .5, .6), Vector3(90, 0, 0), -1, 8, "flat")
	k.box(Vector3(.10, .15, 1.5), Vector3(2.0, .38, 0), "steel", Color(.9, .9, 1.0))
	k.box(Vector3(.10, .15, 1.5), Vector3(-2.0, .38, 0), "steel", Color(.9, .9, 1.0))
	k.box(Vector3(.14, .13, .30), Vector3(1.94, .68, .62), "paint", Color(1.9, 1.75, 1.3), Vector3.ZERO, .02, "glow")
	k.box(Vector3(.10, .13, .30), Vector3(-1.98, .72, .62), "paint", HOT, Vector3.ZERO, .02, "glow")
	k.at()

# ---------------------------------------------------------------- the block
static func _wall(k: SetKit, x0: float, x1: float, h: float, surf: String, col: Color, trim: Color) -> void:
	var w := x1 - x0
	var c := (x0 + x1) / 2
	k.box(Vector3(w, h, .7), Vector3(c, h / 2, FACE - .35), surf, col, Vector3.ZERO, .04)
	k.box(Vector3(w + .06, .42, .10), Vector3(c, .32, FACE + .04), "paint", trim.darkened(.35))
	if h < 4.6:
		k.box(Vector3(w + .14, .22, .95), Vector3(c, h + .06, FACE - .30), "paint", trim)

static func _chapel(k: SetKit, parent: Node) -> void:
	var c := -12.7
	_wall(k, -15.6, -9.9, 2.9, "stucco", Color(1.10, .82, 1.02), Color(1.2, 1.1, 1.15))
	k.cut(PackedVector2Array([Vector2(-3.05, 0), Vector2(3.05, 0), Vector2(0, 1.72)]), .7, Vector3(c, 2.95, FACE - .35), "stucco", Color(1.10, .82, 1.02))
	for s in [-1, 1]:
		k.box(Vector3(3.62, .16, 1.0), Vector3(c + s * 1.55, 3.86, FACE - .28), "paint", Color(1.2, 1.1, 1.15), Vector3(0, 0, -s * 29.4))
		k.lathe([Vector2(.17, 0), Vector2(.17, .10), Vector2(.12, .16), Vector2(.11, 2.0), Vector2(.17, 2.08), Vector2(.17, 2.2)], Vector3(c + s * 1.05, .15, FACE + .42), "stucco", Color(1.4, 1.3, 1.35), Vector3.ZERO, 10)
		var win := PackedVector2Array([Vector2(-.36, -.6), Vector2(.36, -.6), Vector2(.36, .35), Vector2(.0, .82), Vector2(-.36, .35)])
		k.cut(win, .06, Vector3(c + s * 2.05, 1.50, FACE + .04), "paint", Color(1.2, 1.1, 1.15))
		k.xf = Transform3D(Basis().scaled(Vector3(.78, .84, 1)), Vector3(c + s * 2.05, 1.52, FACE + .08))
		k.cut(win, .02, Vector3.ZERO, "paint", Color(1.15, .62, 1.35) if s > 0 else Color(1.45, .60, .70), Vector3.ZERO, "glow")
		k.at()
	k.box(Vector3(2.7, .18, .70), Vector3(c, 2.36, FACE + .36), "paint", Color(1.2, 1.1, 1.15))
	P.door(k, Vector3(c, .16, FACE + .05), Vector2(1.36, 2.02), Color(.86, .34, .52), false, true, Color(1.2, 1.1, 1.15))
	var h := _heart(.52)
	k.cut(PackedVector2Array(_heart(.66).slice(0, 20)), .08, Vector3(c - .22, 3.62, FACE + .08), "paint", Color(.30, .12, .26))
	_tubes(k, [h], Vector3(c - .22, 3.62, FACE + .16), PINK, .05)
	_tubes(k, [_v([.10, .40, -.08, .12, .12, -.02, -.02, -.46])], Vector3(c - .22, 3.62, FACE + .20), CYAN, .035)  # it has a crack in it
	_mirror(k, [h], Vector3(c - .22, 3.62, FACE), PINK * .63)
	Places.sign_(k, parent, "QUICK VOWS · NO REFUNDS", Vector3(c, 2.68, FACE + .46), Vector2(3.5, .40), Color(.40, .14, .34), Color(1.0, .86, .92), P.BRASS, 0, true)
	for i in 9:  # a picket fence with ambitions
		if absf(i - 4.0) > 1.0:
			k.cut(PackedVector2Array([Vector2(-.09, 0), Vector2(.09, 0), Vector2(.09, .62), Vector2(0, .74), Vector2(-.09, .62)]), .04, Vector3(c - 2.4 + i * .6, .15, FACE + 1.15), "paint", Color(1.25, 1.2, 1.25))

static func _tacos(k: SetKit, parent: Node) -> void:
	var c := -7.3
	_wall(k, -9.8, -4.95, 3.05, "stucco", Color(1.35, .82, .34), P.TEAL)
	k.box(Vector3(3.3, 1.26, .12), Vector3(c, 1.62, FACE + .02), "paint", P.TEAL)
	k.box(Vector3(3.06, 1.06, .04), Vector3(c, 1.62, FACE + .08), "paint", Color(1.80, 1.22, .50), Vector3.ZERO, .004, "glow")  # the kitchen, on fire in a good way
	k.box(Vector3(3.06, .16, .04), Vector3(c, 1.98, FACE + .10), "paint", Color(1.15, .60, .22), Vector3.ZERO, .004, "glow")
	for i in 7:  # pans and peppers on the rail
		k.box(Vector3(.10 + .10 * (i % 2), .22, .02), Vector3(c - 1.3 + i * .42, 1.86, FACE + .115), "paint", [P.INKY, P.RED, P.INKY, P.LEAF][i % 4], Vector3(0, 0, i * 9 - 20), .003, "flat")
	P.watcher(k, Vector3(c - .55, .42, FACE + .14), 1.38, Color(.34, .22, .24), false, 1)
	P.watcher(k, Vector3(c + .85, .36, FACE + .13), 1.30, Color(.30, .20, .24), true)
	k.box(Vector3(3.5, .09, .62), Vector3(c, 1.06, FACE + .34), "steel", Color(1.1, 1.05, 1.1))
	for i in 6:  # sauces, in order of regret
		k.cyl(.045, .20, Vector3(c - 1.45 + i * .13, 1.20, FACE + .46), "paint", [P.RED, P.LEAF, P.MUSTARD, P.RED, P.CREAM, P.LEAF][i], Vector3.ZERO, .025, 7)
	P.awning(k, Vector3(c, 2.62, FACE + .06), 3.7, P.RED, P.CREAM, .86)
	for i in 4:
		k.box(Vector3(.52, .52, .05), Vector3(c - 1.2 + i * .80, .64, FACE + .10), "paint", [P.TEAL, P.RED, P.CREAM, P.MUSTARD][i] * .9, Vector3(0, 0, 45), .01)
	for s in [-1, 1]:
		k.box(Vector3(.07, 1.1, .07), Vector3(c + s * 1.0, 3.5, FACE - .1), "steel", Color(.5, .5, .58), Vector3(0, 0, s * 6))
	# the taco: a board cut to shape, two shells, salad, three tomatoes
	var o := Vector3(c, 3.02, FACE + .30)
	k.cut(PackedVector2Array(_arc(Vector2(.06, -.10), 1.50, 1.52, -4, 184, 16)), .14, o + Vector3(0, 0, -.09), "paint", Color(.30, .16, .22))
	var fill := []
	for i in 13:
		var a := deg_to_rad(lerpf(160, 20, i / 12.0))
		fill.append(Vector2(cos(a), sin(a)) * (1.24 if i % 2 == 0 else 1.05) * Vector2(1.0, .98) + Vector2(.08, .10))
	var shell := _arc(Vector2.ZERO, 1.16, .92, 0, 180, 16) + [Vector2(1.16, 0)]
	_tubes(k, [_arc(Vector2(.14, .22), 1.18, 1.08, 8, 164, 14)], o, AMBER, .045)
	_tubes(k, [fill], o + Vector3(0, 0, .04), LIME, .045)
	_tubes(k, [shell], o + Vector3(0, 0, .08), AMBER, .065)
	for q in [[-.55, .32], [.05, .55], [.50, .26], [-.12, .20]]:
		_tubes(k, [_arc(Vector2(q[0], q[1]), .055, .055, 0, 360, 6)], o + Vector3(0, 0, .09), HOT, .035)
	_mirror(k, [shell], Vector3(o.x, o.y, FACE), AMBER * .60, .07)
	_mirror(k, [fill], Vector3(o.x, o.y, FACE), LIME * .48, .05)
	k.mark("neon", o + Vector3(0, .6, 0))
	k.box(Vector3(.80, .98, .05), Vector3(-5.35, .62, -5.85), "paint", P.RED, Vector3(14, 0, 0))
	Places.sign_(k, parent, "3 TACOS\n1 REGRET", Vector3(-5.35, .66, -5.60), Vector2(.72, .80), P.INKY, P.MUSTARD * 1.2, P.RED, 32, true)

static func _club(k: SetKit, parent: Node) -> void:
	var c := -.7
	_wall(k, -4.85, 3.25, 5.4, "brick_dark", Color(.92, .62, 1.10), Color(.34, .20, .40))
	for x in [-4.65, 3.05]:
		k.box(Vector3(.40, 5.4, .50), Vector3(x, 2.7, FACE + .06), "brick_dark", Color(.72, .48, .90))
	# door: padded, brass studs, a slice of pink where it isn't quite shut
	k.box(Vector3(2.5, 2.55, .20), Vector3(c, 1.40, FACE + .06), "paint", P.BRASS)
	k.box(Vector3(2.20, 2.36, .06), Vector3(c, 1.33, FACE + .16), "paint", Color(1.75, .50, 1.20), Vector3.ZERO, .004, "glow")
	for s in [-1, 1]:
		k.box(Vector3(.98, 2.30, .12), Vector3(c + s * (.56 + (.05 if s > 0 else 0.0)), 1.32, FACE + .24), "leather", Color(.92, .22, .34), Vector3(0, 0 if s < 0 else 9, 0), .04)
		for i in 9:
			k.box(Vector3(.05, .05, .03), Vector3(c + s * (.36 + .22 * (i % 3)) + s * .02, .66 + .56 * (i / 3), FACE + .32), "paint", P.BRASS, Vector3(0, 0, 45), .008)
		k.tube([Vector3(c + s * .20, 1.05, FACE + .38), Vector3(c + s * .20, 1.55, FACE + .38)], .03, "paint", P.BRASS * 1.2, 6)
	# canopy and marquee
	k.box(Vector3(4.6, .62, 1.5), Vector3(c, 2.98, FACE + .78), "paint", Color(.36, .16, .40))
	k.box(Vector3(4.7, .08, 1.56), Vector3(c, 3.31, FACE + .80), "paint", P.BRASS)
	k.box(Vector3(4.7, .08, 1.56), Vector3(c, 2.66, FACE + .80), "paint", P.BRASS)
	k.box(Vector3(4.16, .40, .03), Vector3(c, 2.985, FACE + 1.55), "paint", Color(1.62, 1.50, 1.20), Vector3.ZERO, .004, "glow")
	var m := Look.label(parent, "TONIGHT: SOMEBODY'S GROOM", Vector3(c, 2.975, FACE + 1.59), 46, Color(.30, .06, .16))
	m.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	m.outline_size = 0
	m.shaded = false
	for y in [2.665, 3.305]:
		_chase(k, [Vector2(-2.3, y), Vector2(2.3, y)], Vector3(c, 0, FACE + 1.62), .23, .05, false)
	# K.O., a fist and an arrow
	_tubes(k, _word("K.O.", 1.02), Vector3(c - 1.28, 3.52, FACE + .62), PINK, .085)
	_mirror(k, _word("K.O.", 1.02), Vector3(c - 1.28, 3.52, FACE), PINK * .63, .10)
	var f := Vector3(-3.72, 3.62, FACE + .20)
	k.cut(PackedVector2Array([Vector2(-1.0, .62), Vector2(-.62, .98), Vector2(.56, .98), Vector2(.92, .62), Vector2(.88, -.70), Vector2(.56, -1.18), Vector2(-.58, -1.18), Vector2(-.98, -.60)]), .12, f + Vector3(0, 0, -.09), "paint", Color(.22, .12, .30))
	_tubes(k, _fist(), f + Vector3(.03, -.05, 0), HOT, .05, .92, -8)
	for i in 5:
		var a := deg_to_rad(38 + i * 26)
		_tubes(k, [[Vector2(cos(a), sin(a)) * .82, Vector2(cos(a), sin(a)) * (1.02 if i % 2 else 1.12)]], f + Vector3(0, .02, .03), AMBER, .04)
	_mirror(k, _fist(), Vector3(f.x, f.y, FACE), HOT * .63, .07, .92, -8)
	var arrow := _v([-1.35, .56, .05, .56, .40, .22, .40, -.36, .80, -.36, .10, -1.12, -.60, -.36, -.18, -.36, -.18, .04, -1.35, .04])
	k.cut(PackedVector2Array(arrow), .16, Vector3(2.42, 3.98, FACE + .34), "paint", Color(.92, .30, .22))
	_chase(k, arrow, Vector3(2.42, 3.98, FACE + .45), .235, .055)
	k.mark("club_door", Vector3(c, 1.3, FACE + .3))
	# red carpet, rope, the man's stand, the queue
	k.floor_(Vector2(2.1, 3.05), Vector3(c, .165, FACE + 1.52), "curtain", Color(1.35, .50, .50))
	k.box(Vector3(2.1, .02, .10), Vector3(c, .10, KERB + .13), "curtain", Color(1.1, .42, .42), Vector3(80, 0, 0), .003, "flat")
	k.floor_(Vector2(2.1, 1.1), Vector3(c, .014, KERB + .74), "curtain", Color(1.25, .46, .46))
	for s in [-1, 1]:
		k.floor_(Vector2(.09, 3.05), Vector3(c + s * .98, .170, FACE + 1.52), "curtain", P.BRASS * 1.5)
	var posts := [Vector3(c + 1.30, .15, -6.55), Vector3(c + 1.30, .15, -5.50), Vector3(c + 2.45, .15, -5.50), Vector3(c + 3.60, .15, -5.50), Vector3(c - 1.30, .15, -6.55), Vector3(c - 1.30, .15, -5.50)]
	for q: Vector3 in posts:
		k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.15, .05), Vector2(.03, .08), Vector2(.03, .84), Vector2(.065, .88), Vector2(.06, .95), Vector2(.001, .99)], q, "paint", P.BRASS * 1.15, Vector3.ZERO, 9)
	for e in [[0, 1], [1, 2], [2, 3], [4, 5]]:
		var a: Vector3 = posts[e[0]] + Vector3(0, .84, 0); var b: Vector3 = posts[e[1]] + Vector3(0, .84, 0)
		k.tube([a, a.lerp(b, .25) - Vector3(0, .20, 0), a.lerp(b, .5) - Vector3(0, .27, 0), a.lerp(b, .75) - Vector3(0, .20, 0), b], .045, "curtain", Color(1.6, .55, .75), 6)
	for q in [[2.05, -6.05, 1.72, 0, 1], [2.62, -6.20, 1.60, 1, 0], [3.16, -6.02, 1.80, 2, 0], [3.74, -6.18, 1.66, 0, 0], [4.30, -6.05, 1.75, 1, 1], [4.86, -6.22, 1.62, 2, 0]]:
		P.watcher(k, Vector3(q[0], .15, q[1]), q[2], [Color(.52, .26, .56), Color(.26, .36, .58), Color(.58, .28, .34)][q[3]], q[0] > 3.0 and q[0] < 3.3, q[4])
	for q in [[2.05, 1.18, CYAN], [2.62, 1.08, CYAN], [4.30, 1.20, CYAN], [4.86, 1.10, PINK]]:  # everybody's phone; nobody's in yet
		k.box(Vector3(.16, .11, .02), Vector3(q[0] + .05, .15 + q[1], -5.92), "paint", q[2], Vector3(0, 0, 8), .003, "glow")
	for q in [[2.05, 1.30, -5.97, P.CREAM], [3.16, 1.35, -5.93, P.MUSTARD], [3.74, 1.24, -6.09, PINK * .7]]:  # a bow tie, a sash, a boa
		k.box(Vector3(.40 if q[3] == P.MUSTARD else .20, .08, .02), Vector3(q[0], .15 + q[1] - .02, q[2] + .01), "paint", q[3], Vector3(0, 0, -38 if q[3] == P.MUSTARD else 0), .003, "flat")
	k.box(Vector3(.50, .98, .36), Vector3(c - 1.72, .64, -5.72), "leather", Color(.30, .24, .36))
	k.box(Vector3(.60, .06, .46), Vector3(c - 1.72, 1.16, -5.72), "paint", P.BRASS, Vector3(14, 0, 0))
	Places.sign_(k, parent, "THE LIST:\nNO", Vector3(c - 1.72, .72, -5.50), Vector2(.40, .44), P.CREAM, P.RED.darkened(.3), P.BRASS, 22)
	for s in [-1, 1]:
		P.poster(k, Vector3(c + s * 1.86, 1.62, FACE + .06), Vector2(.72, 1.02), [P.MUSTARD, P.TEAL][int(s > 0)] * 1.15, [P.RED, P.CREAM][int(s > 0)], s * 2, int(s > 0))
	P.poster(k, Vector3(c - 2.84, 1.50, FACE + .06), Vector2(.66, .92), P.RED * 1.2, P.CREAM, -5, 2)

static func _bar(k: SetKit, parent: Node) -> void:
	var c := 5.95
	_wall(k, 3.45, 8.45, 3.15, "block", Color(.42, .80, .92), Color(.24, .34, .46))
	k.box(Vector3(2.9, 1.40, .10), Vector3(c - .75, 1.68, FACE + .03), "paint", Color(.24, .34, .46))
	k.box(Vector3(2.7, 1.20, .04), Vector3(c - .75, 1.68, FACE + .08), "paint", Color(.44, 1.05, 1.15), Vector3.ZERO, .004, "glow")
	for i in 10:  # bottles against the light
		k.box(Vector3(.09, .26 + .10 * (i % 3), .02), Vector3(c - 1.92 + i * .26, 1.98 + .05 * (i % 3), FACE + .11), "paint", [P.RED, P.LEAF, P.MUSTARD, P.INKY][i % 4], Vector3.ZERO, .003, "flat")
	k.box(Vector3(2.7, .05, .06), Vector3(c - .75, 1.84, FACE + .11), "paint", Color(.24, .34, .46), Vector3.ZERO, .004)
	for q in [[-1.5, 1.05], [-.62, 1.15], [.14, 1.0]]:
		k.cut(PackedVector2Array([Vector2(-.30, 0), Vector2(.30, 0), Vector2(.24, .34), Vector2(.10, .42), Vector2(.13, .62), Vector2(0, .72), Vector2(-.13, .62), Vector2(-.10, .42), Vector2(-.24, .34)]), .02, Vector3(c + q[0], 1.10, FACE + .13), "paint", Color(.14, .16, .26), Vector3.ZERO, "flat")
	P.door(k, Vector3(c + 1.72, .16, FACE + .05), Vector2(.98, 2.10), Color(.22, .42, .52), true, true, Color(.24, .34, .46))
	Places.sign_(k, parent, "HAPPY HOUR 4 TO 4", Vector3(c, 2.80, FACE + .16), Vector2(4.2, .46), Color(.10, .22, .32), Color(.80, 1.0, 1.0), P.BRASS, 0, true)
	var o := Vector3(c + 1.05, 3.72, FACE + .12)
	var glass := [_v([-.86, .92, .86, .92, 0, .02, -.86, .92]), _v([0, .02, 0, -.52]), _v([-.44, -.54, .44, -.54])]
	for s in [-1, 1]:
		k.box(Vector3(.06, 1.7, .06), o + Vector3(s * .5, .1, -.30), "steel", Color(.46, .46, .56))
	_tubes(k, glass, o, CYAN, .065)
	_tubes(k, [_v([-.56, .60, .56, .60])], o, VIOLET, .045)
	_tubes(k, [_v([-.30, .36, .62, 1.18])], o + Vector3(0, 0, .04), AMBER, .035)
	_tubes(k, [_arc(Vector2(.02, .64), .15, .15, 0, 360, 9)], o + Vector3(0, 0, .06), LIME, .045)
	_mirror(k, glass, Vector3(o.x, o.y, FACE), CYAN * .60, .08)
	_tubes(k, _word("BAR", .72), Vector3(c - 2.0, 3.54, FACE + .12), VIOLET, .06)
	for i in 3:
		k.box(Vector3(.05, 1.0, .05), Vector3(c - 1.9 + i * .7, 3.7, FACE - .05), "steel", Color(.46, .46, .56))
	_mirror(k, _word("BAR", .72), Vector3(c - 2.0, 3.54, FACE), VIOLET * .57, .07)

static func _bail(k: SetKit, parent: Node) -> void:
	var c := 11.4
	_wall(k, 8.65, 14.2, 3.7, "brick_dark", Color(1.25, .95, .80), Color(.62, .24, .22))
	k.box(Vector3(3.2, 1.42, .10), Vector3(c - .7, 1.66, FACE + .03), "paint", Color(.62, .24, .22))
	k.box(Vector3(3.0, 1.22, .04), Vector3(c - .7, 1.66, FACE + .08), "paint", Color(1.55, 1.05, .42), Vector3.ZERO, .004, "glow")
	for i in 11:  # bars, for the regulars to feel at home
		k.box(Vector3(.05, 1.3, .05), Vector3(c - 2.15 + i * .29, 1.66, FACE + .16), "steel", Color(.42, .40, .48), Vector3.ZERO, .008)
	P.watcher(k, Vector3(c - .9, .62, FACE + .11), 1.35, Color(.26, .18, .22), false, 1)
	P.door(k, Vector3(c + 1.85, .16, FACE + .05), Vector2(1.0, 2.1), Color(.72, .28, .24), true, true, P.CREAM)
	Places.sign_(k, parent, "BAIL BONDS", Vector3(c - .2, 2.86, FACE + .14), Vector2(4.0, .62), Color(.40, .10, .12), Color(1.0, .86, .40), P.BRASS, 0, true)
	_chase(k, [Vector2(-2.12, -.40), Vector2(2.12, -.40), Vector2(2.12, .40), Vector2(-2.12, .40)], Vector3(c - .2, 2.86, FACE + .24), .27, .05)
	var o := Vector3(c + 1.9, 3.72, FACE + .16)
	k.cyl(.62, .10, o + Vector3(0, .12, -.09), "paint", Color(.16, .26, .16), Vector3(90, 0, 0), -1, 18)
	_tubes(k, [_v([.30, .32, .18, .44, -.18, .44, -.32, .30, -.28, .14, .28, -.02, .32, -.20, .18, -.34, -.18, -.34, -.32, -.20]), _v([0, .58, 0, -.48])], o + Vector3(0, .07, 0), LIME, .05)
	_mirror(k, [_arc(Vector2(0, .1), .4, .5, 0, 360, 10)], Vector3(o.x, o.y, FACE), LIME * .51, .07)

static func _sky(k: SetKit) -> void:
	k.box(Vector3(W * 2 + 10, 7, .2), Vector3(0, 3.5, FACE - 7.0), "night", Color(1.25, .80, 1.55), Vector3.ZERO, .004, "glow")
	for i in 17:  # the rest of the town, trying to sleep
		var h := 2.6 + 2.0 * absf(sin(i * 2.1))
		var x := -20.0 + i * 2.5
		k.box(Vector3(2.0, h, .4), Vector3(x, h / 2, FACE - 5.6), "paint", Color(.22, .13, .33) * (.9 + .3 * (i % 2)), Vector3.ZERO, .01, "flat")
		for j in 5:
			if (i * 3 + j * 5) % 4 < 2:
				k.box(Vector3(.20, .26, .02), Vector3(x - .6 + .34 * j, h - .5 - .5 * ((i + j) % 3), FACE - 5.38), "paint", [AMBER, PINK, CYAN][(i + j) % 3] * .62, Vector3.ZERO, .002, "glow")

static func strip(k: SetKit, parent: Node) -> void:
	k.tint = Color(.92, .86, 1.08)
	_sky(k)
	# the road, soaked
	k.floor_(Vector2(W * 2, 11.4), Vector3(0, 0, .45), "asphalt", Color(.56, .46, .66))
	k.floor_(Vector2(W * 2, FACE * -1 + KERB + .1), Vector3(0, .15, (FACE + KERB) / 2), "sidewalk", Color(.86, .74, .98))
	var x := -W
	while x < W:
		k.box(Vector3(1.55, .20, .22), Vector3(x + .8, .08, KERB), "concrete", (Color(1.10, .42, .36) if int(x * 1.3) % 3 == 0 else Color(1.0, .92, 1.08)) * (.94 + .10 * absf(sin(x * 3.1))), Vector3.ZERO, .03)
		x += 1.6
	for q in [[-5.4, .4, 2.6, .8, 3], [1.6, -1.0, 3.2, .7, 8], [5.6, 1.6, 2.2, .7, 5], [-10.5, 1.8, 2.4, .7, 6], [-1.6, 3.0, 2.4, .6, 9], [11.0, -.6, 2.4, .7, 4]]:
		k.blot(q[2], q[3], Vector3(q[0], .005, q[1]), Color(.24, .17, .36), "steel", q[4], .3, 26)
	for i in [0, 1, 2, 5, 6]:  # lane paint, mostly rubbed out
		for j in 3:
			k.box(Vector3(.62 - .1 * ((i + j) % 3), .004, .11), Vector3(-14.1 + i * 4.5 + j * .62, .010, 2.7 + .01 * j), "concrete", Color(.92, .76, .52), Vector3.ZERO, .001, "flat")
	for q in [[-12.9, PINK, 1.0, 1], [-7.3, AMBER, 1.6, 2], [-3.7, HOT, .7, 3], [-.7, PINK, 1.5, 4], [1.7, AMBER, .7, 5], [5.0, VIOLET, .9, 6], [7.0, CYAN, .9, 7], [11.2, AMBER, 1.5, 8], [13.3, LIME, .5, 9], [-16.8, CYAN, 1.0, 10], [16.6, PINK, 1.0, 11]]:
		_smear(k, q[0], q[1], q[2], KERB + .35, 1.3, q[3])
	_chapel(k, parent)
	_tacos(k, parent)
	_club(k, parent)
	_bar(k, parent)
	_bail(k, parent)
	for s in [-1, 1]:  # a motel at each end, neither with room
		_wall(k, -19.6 if s < 0 else 14.4, -15.8 if s < 0 else 19.6, 5.2, "stucco", Color(.52, .60, .92) if s < 0 else Color(.92, .52, .72), Color(.30, .28, .46))
		for i in 4:
			P.window(k, Vector3(s * (16.5 + 1.5 * (i % 2)), 1.7 + 1.9 * (i / 2), FACE), Vector2(.86, 1.1), Color(.30, .28, .46), (i + s) % 3 == 0)
	# the kerb
	bike(k, Vector3(-8.6, 0, -4.35), 12, P.TEAL, P.RED * 1.15)
	bike(k, Vector3(-6.6, 0, -4.25), -10, P.MUSTARD, P.TEAL * 1.15)
	bike(k, Vector3(-10.9, .08, -4.35), 24, P.RED, P.MUSTARD * 1.1, true)
	k.mark("delivery_bike", Vector3(-6.7, .8, -4.25))
	ride(k, Vector3(6.6, 0, -4.42), 0, Color(.98, .80, .30))
	Places.sign_(k, parent, "SURGE ×9", Vector3(6.75, 1.68, -4.42), Vector2(1.10, .32), Color(.42, .08, .38), Color(1.0, .90, .55), PINK, 0, true)
	P.hydrant(k, Vector3(3.35, .15, -5.55))
	P.trash_can(k, Vector3(-4.6, .15, -5.75), Color(.62, .56, .80))
	P.news_box(k, Vector3(8.9, .15, -5.9), Color(.80, .36, .62))
	P.cone_(k, Vector3(9.7, 0, -4.4))
	P.cone_(k, Vector3(10.4, 0, -4.6), 0)
	var x0 := 1.6
	for ch in "CABS":  # painted on the road, driven over since
		for l: Array in _letter(ch):
			var pts := []
			for q: Vector2 in l:
				pts.append(q * Vector2(1.0, 1.35))
			k.xf = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x0, .008, 3.95))
			_ribbon(k, pts, .15, Vector3.ZERO, Color(.46, .36, .48), "flat")
			k.at()
		x0 += .98
	for q in [[-1.9, 2.75, PINK, .9], [-1.2, 3.1, AMBER, .7], [-2.3, 3.35, CYAN, .5], [6.0, 1.75, CYAN, .8], [5.3, 1.45, VIOLET, .8], [-10.2, 1.9, AMBER, .9], [-11.2, 1.6, PINK, .8]]:  # what the near puddles caught
		for j in 3:
			_ripple(k, q[3] * (1.0 - .22 * j), .055, Vector3(q[0] + .12 * j, .011, q[1] + .15 * j), Color(.24, .17, .36).lerp(q[2] * .7, .55 - .13 * j), j + int(q[0]))
	for q in [[-2.9, 1.9, 20], [3.1, .7, -35]]:  # tacos that didn't make it
		k.blot(.34, .16, Vector3(q[0], .013, q[1]), Color(.86, .30, .20), "concrete", int(q[2]) + 50, .4, 14)
		k.box(Vector3(.30, .03, .16), Vector3(q[0], .03, q[1]), "paint", P.MUSTARD * 1.1, Vector3(0, q[2], 0), .012, "flat")
		k.box(Vector3(.26, .02, .05), Vector3(q[0] + .02, .045, q[1] + .09), "paint", P.LEAF * 1.3, Vector3(0, q[2] + 6, 0), .003, "flat")
	k.lathe([Vector2(.001, .012), Vector2(.36, .012), Vector2(.40, .004)], Vector3(.9, 0, 2.0), "steel", Color(.52, .46, .66), Vector3.ZERO, 18, "flat")
	for i in 4:
		k.box(Vector3(.46, .006, .035), Vector3(.9, .016, 1.82 + i * .12), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	for i in 46:  # confetti: somebody is getting married, somebody isn't
		var a := i * 2.399
		k.box(Vector3(.07, .004, .045), Vector3(-1.2 + cos(a) * .55 * sqrt(i), .015, -1.5 + sin(a) * .34 * sqrt(i)), "paint", [PINK * .8, AMBER * .8, CYAN * .8, P.CREAM][i % 4], Vector3(0, i * 47, 0), .001, "flat")
	for i in 18:  # flyers, a wristband, a napkin
		var a := i * 2.399
		k.box(Vector3(.17, .004, .11), Vector3(-9 + i * 1.12, .016, -2.6 + 3.0 * absf(sin(a * 1.7))), "paint", [P.CREAM, PINK * .6, P.MUSTARD, P.TEAL][i % 4] * .9, Vector3(0, i * 47, 0), .001, "flat")
