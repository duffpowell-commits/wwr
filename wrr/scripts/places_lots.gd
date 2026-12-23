class_name PlacesLots
## Two parking lots: Price Pharaoh's and Little Lambs'.
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.
## The camera stands 4.6 m up, so a car parked behind the fight hides almost nothing of the wall behind it: both
## fronts stand well back (z -9.5) with a row of cars, carts and toys between them and the fighters.

const P := preload("res://scripts/prop_shapes.gd")
const W := Places.W
const BACK := Places.BACK
const FACE := -9.6                         ## the face of both buildings
const SAND := Color(1.10, .93, .68)
const NILE := Color(.24, .46, .50)         ## Price Pharaoh's teal, as inside
const BRICKY := Color(.80, .32, .22)
const PLUM := Color(.46, .28, .52)         ## Little Lambs' sign
const GLASS := Color(.34, .44, .56)
const CHROME := Color(.92, .94, 1.0)

static func light(parent: Node3D, kind: String) -> void:
	if kind == "store_lot":  # high noon: a hard yellow sun on hot asphalt
		Look.world(parent, Color(.50, .76, .92), Color(.90, .86, .86), .62)
		Look.sun(parent, -52, 32, Color(1, .94, .80), 1.12)
	else:                    # ten to eight in the morning
		Look.world(parent, Color(.99, .84, .76), Color(.92, .86, .93), .70)
		Look.sun(parent, -36, -38, Color(1, .88, .74), .95)

# ---------------------------------------------------------------- shapes SetKit doesn't have
static func _step(k: SetKit, p: Vector3, rot := Vector3.ZERO, s := 1.0) -> Transform3D:
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(rot).scaled(Vector3.ONE * s), p)
	return keep

## One flat polygon in space, seen from the side `n` points to. For glass, decals, dents.
static func _pane(k: SetKit, pts: Array, n: Vector3, surf: String, col: Color, mode := "flat") -> void:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var side := n.cross(Vector3.UP if absf(n.y) < .9 else Vector3.RIGHT).normalized()
	var up := side.cross(n)
	for p: Vector3 in pts:
		v.append(p); nn.append(n); uv.append(Vector2(p.dot(side), p.dot(up)) / SetKit.SURFACES[surf])
	for i in range(1, pts.size() - 1):
		var out: bool = (v[i] - v[0]).cross(v[i + 1] - v[0]).dot(n) > 0
		idx.append_array([0, i + 1, i] if out else [0, i, i + 1])
	k._add(surf, mode, v, nn, uv, idx, Transform3D.IDENTITY, col)

## A side outline (x, y) pulled across the width (z) with soft edges, leaning in as it rises. Car bodies, slides.
static func _hull(k: SetKit, o: PackedVector2Array, w: float, surf: String, col: Color, bevel := .07, lean := 0.0, y0 := 0.0) -> void:
	if Geometry2D.is_polygon_clockwise(o):
		o = o.duplicate()
		o.reverse()
	var m := o.size()
	var tile: float = SetKit.SURFACES[surf]
	var inner := PackedVector2Array(); var norm := []
	for i in m:
		var a := (o[i] - o[(i + m - 1) % m]).normalized()
		var b := (o[(i + 1) % m] - o[i]).normalized()
		var t := (Vector2(a.y, -a.x) + Vector2(b.y, -b.x)).normalized()
		norm.append(t)
		inner.append(o[i] - t * bevel)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var half := func(y: float) -> float: return w / 2 - lean * maxf(0.0, y - y0)
	var add := func(q: Array, want: Vector3) -> void:
		var base := v.size()
		var out: bool = (q[1][0] - q[0][0]).cross(q[2][0] - q[0][0]).dot(want) > 0
		for c in q:
			v.append(c[0]); n.append(c[1]); uv.append(Vector2(c[0].x + c[0].z * .6 * absf(c[1].y), -c[0].y + c[0].z * absf(c[1].x)) / tile)
		idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2] if out else [base, base + 1, base + 2, base, base + 2, base + 3])
	for i in m:
		var j := (i + 1) % m
		var d := (o[j] - o[i]).normalized()
		var flat := Vector3(d.y, -d.x, 0)
		var smooth: Array = []
		for c in [i, j]:
			smooth.append(Vector3(norm[c].x, norm[c].y, 0) if flat.dot(Vector3(norm[c].x, norm[c].y, 0)) > .88 else flat)
		var hi: float = half.call(o[i].y) - bevel; var hj: float = half.call(o[j].y) - bevel
		add.call([[Vector3(o[i].x, o[i].y, hi), smooth[0]], [Vector3(o[j].x, o[j].y, hj), smooth[1]], [Vector3(o[j].x, o[j].y, -hj), smooth[1]], [Vector3(o[i].x, o[i].y, -hi), smooth[0]]], flat)
		for s in [-1.0, 1.0]:
			var z := Vector3(0, 0, s)
			add.call([[Vector3(o[i].x, o[i].y, s * hi), smooth[0]], [Vector3(o[j].x, o[j].y, s * hj), smooth[1]], [Vector3(inner[j].x, inner[j].y, s * (hj + bevel)), z], [Vector3(inner[i].x, inner[i].y, s * (hi + bevel)), z]], flat + z)
	var tri := Geometry2D.triangulate_polygon(inner)
	for s in [-1.0, 1.0]:
		var base := v.size()
		for p in inner:
			v.append(Vector3(p.x, p.y, s * half.call(p.y + bevel * .5))); n.append(Vector3(0, 0, s)); uv.append(Vector2(p.x * s, -p.y) / tile)
		for t in range(0, tri.size(), 3):
			var q := [base + tri[t], base + tri[t + 1], base + tri[t + 2]]
			var out: bool = (v[q[1]] - v[q[0]]).cross(v[q[2]] - v[q[0]]).z * s > 0
			idx.append_array([q[0], q[2], q[1]] if out else q)
	k._add(surf, "", v, n, uv, idx, Transform3D.IDENTITY, col)

## A thin square bar between two points: 12 triangles, for wire and railings.
static func _bar(k: SetKit, a: Vector3, b: Vector3, r := .02, surf := "steel", col := CHROME, mode := "") -> void:
	var d := b - a
	var up := d.normalized()
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Quaternion(Vector3.UP, up) if up.dot(Vector3.UP) > -.999 else Quaternion(Vector3.RIGHT, PI)), (a + b) / 2)
	k.box(Vector3(r, d.length() + r * .5, r), Vector3.ZERO, surf, col, Vector3(0, .01, 0), .004, mode)
	k.xf = keep

## A painted or chalked line on the ground through (x, z) points.
static func _stroke(k: SetKit, pts: Array, w: float, col: Color, surf := "plaster", y := .008, shut := false) -> void:
	var n := pts.size()
	for i in (n if shut else n - 1):
		var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % n]
		var d := (b - a).normalized() * w / 2
		var s := Vector2(-d.y, d.x)
		var wob := .82 + .30 * absf(sin(i * 5.3 + a.x * 3.0))
		_pane(k, [Vector3(a.x - d.x + s.x, y, a.y - d.y + s.y), Vector3(b.x + d.x + s.x * wob, y, b.y + d.y + s.y * wob), Vector3(b.x + d.x - s.x * wob, y, b.y + d.y - s.y * wob), Vector3(a.x - d.x - s.x, y, a.y - d.y - s.y)], Vector3.UP, surf, col)

static func _ring(c: Vector2, rx: float, rz: float, n := 14, from := 0.0, to := TAU) -> Array:
	var out := []
	for i in n + (0 if to - from > 6.2 else 1):
		var a := lerpf(from, to, float(i) / n)
		out.append(c + Vector2(cos(a) * rx, sin(a) * rz))
	return out

static func _write(parent: Node, text: String, p: Vector3, px: int, ink: Color, rot := Vector3.ZERO, edge := 0) -> Label3D:
	var l := Look.label(parent, text, p, px, ink)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees = rot
	l.outline_size = edge
	return l

# ---------------------------------------------------------------- cars
## A parked car, nose toward local +X (yaw turns it like any other prop). Wheels, glass, bumpers, lamps and the wear
## of a car that shops here. kind: "sedan", "wagon", "minivan", "coupe" (the one that's worth more than the school).
static func car(k: SetKit, pos: Vector3, yaw: float, color: Color, kind := "sedan", wear := 1) -> void:
	var keep := _step(k, pos, Vector3(0, yaw, 0))
	var wx := 1.18; var r := .335; var w := 1.72; var nose := 1.98; var belt := .98
	var body: Array; var top: Array
	match kind:
		"minivan":
			wx = 1.42; nose = 2.28; w = 1.84; belt = 1.06
			body = [[2.26, .30], [2.30, .55], [2.22, .84], [1.45, 1.04], [1.30, 1.08], [-2.12, 1.08], [-2.24, .98], [-2.28, .55], [-2.24, .30]]
			top = [[1.62, .98], [.72, 1.72], [.45, 1.80], [-1.90, 1.80], [-2.04, 1.72], [-2.18, .98]]
		"wagon":
			wx = 1.26; nose = 2.12
			body = [[2.08, .30], [2.13, .52], [2.06, .82], [1.96, .88], [.98, .97], [.90, 1.0], [-1.98, 1.0], [-2.08, .92], [-2.12, .55], [-2.08, .30]]
			top = [[1.02, .92], [.48, 1.46], [.34, 1.52], [-1.70, 1.52], [-1.80, 1.46], [-2.0, .92]]
		"coupe":
			wx = 1.34; nose = 2.18; w = 1.80; belt = .84; r = .35
			body = [[2.10, .24], [2.19, .42], [2.08, .62], [1.86, .70], [.80, .84], [-1.55, .88], [-2.02, .86], [-2.14, .70], [-2.14, .40], [-2.06, .24]]
			top = [[.96, .78], [.20, 1.20], [-.05, 1.24], [-.62, 1.22], [-.80, 1.17], [-1.62, .80]]
		_:
			body = [[1.94, .30], [1.99, .52], [1.93, .80], [1.84, .86], [.98, .95], [.90, .98], [-1.12, .98], [-1.86, .94], [-1.95, .86], [-1.98, .52], [-1.94, .30]]
			top = [[1.00, .92], [.46, 1.38], [.32, 1.43], [-.62, 1.43], [-.76, 1.38], [-1.24, .92]]
	var o := PackedVector2Array()
	for q in body:
		o.append(Vector2(q[0], q[1]))
	for x in [-wx, wx]:  # wheel arches bitten out of the bottom edge
		for i in 8:
			var a := PI - PI * i / 7.0
			o.append(Vector2(x + cos(a) * (r + .085), .30 + sin(a) * (r + .10)))
	_hull(k, o, w, "paint", color, .075)
	var t := PackedVector2Array()
	for q in top:
		t.append(Vector2(q[0], q[1]))
	var lean := .20
	var gw := w - .10
	_hull(k, t, gw, "paint", color.lightened(.03), .06, lean, belt)
	var side := func(x: float, y: float, s: float, off := .012) -> Vector3: return Vector3(x, y, s * (gw / 2 - lean * maxf(0.0, y - belt) + off))
	# --- glass: windscreen, back window, side windows between the pillars
	var y1: float = belt + .07
	var y2: float = top[2][1] - .13
	var front := func(y: float) -> float: return remap(y, top[0][1], top[1][1], top[0][0], top[1][0])
	var rear := func(y: float) -> float: return remap(y, top[-2][1], top[-1][1], top[-2][0], top[-1][0])
	for e in [[front, 1.0], [rear, -1.0]]:
		var f: Callable = e[0]
		var hz: float = gw / 2 - .13
		var yb: float = belt + .05
		var yt: float = (top[1][1] if e[1] > 0 else top[-2][1]) - .02
		var a := Vector3(f.call(yb), yb, 0); var b := Vector3(f.call(yt), yt, 0)
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized() if e[1] > 0 else Vector3(a.y - b.y, b.x - a.x, 0).normalized()
		var off := n * .014
		_pane(k, [a + off + Vector3(0, 0, hz), a + off - Vector3(0, 0, hz), b + off - Vector3(0, 0, hz - .09), b + off + Vector3(0, 0, hz - .09)], n, "steel", GLASS)
		off = n * .020  # a slash of sky
		_pane(k, [a.lerp(b, .06) + off + Vector3(0, 0, .30), a.lerp(b, .06) + off + Vector3(0, 0, .08), a.lerp(b, .94) + off - Vector3(0, 0, .16), a.lerp(b, .94) + off + Vector3(0, 0, .06)], n, "steel", Color(.62, .78, .88))
	var cuts: Array = {"minivan": [1.0, .30, -.95, -1.95], "wagon": [.75, -.12, -1.0, -1.72], "coupe": [.62, -.60], "sedan": [.70, -.10, -.88]}.get(kind, [.70, -.10, -.88])
	for s in [-1.0, 1.0]:
		var nn := Vector3(0, .2, s).normalized()
		for i in cuts.size() - 1:
			var xa: float = cuts[i] - (.045 if i > 0 else 0.0)
			var xb: float = cuts[i + 1] + .045
			var xat: float = minf(xa, front.call(y2) - .05)
			var xbt: float = maxf(xb, rear.call(y2) + .07)
			_pane(k, [side.call(minf(xa, front.call(y1) - .10), y1, s), side.call(xat, y2, s), side.call(xbt, y2, s), side.call(xb, y1, s)], nn, "steel", GLASS)
			var m := lerpf(xa, xb, .55)
			_pane(k, [side.call(m + .02, y1 + .02, s, .018), side.call(m + .15, y2 - .02, s, .018), side.call(m + .05, y2 - .02, s, .018), side.call(m - .08, y1 + .02, s, .018)], nn, "steel", Color(.62, .78, .88))
			var seam: float = cuts[i + 1]
			if absf(seam) < wx - .1:  # the shut line and a handle
				k.box(Vector3(.022, belt - .42, .012), Vector3(seam, belt / 2 + .20, s * (w / 2 + .001)), "paint", color.darkened(.62), Vector3.ZERO, .003, "flat")
				k.box(Vector3(.17, .045, .035), Vector3(seam + .17, belt - .14, s * (w / 2 + .012)), "steel", CHROME, Vector3.ZERO, .01)
		k.box(Vector3((wx - r) * 2 - .16, .06, .03), Vector3(0, .50, s * (w / 2 + .004)), "paint", P.INKY if kind != "coupe" else color.darkened(.3), Vector3.ZERO, .01)  # rub strip
		k.box(Vector3(.12, .12, .16), Vector3(front.call(belt + .10) - .14, belt + .10, s * (gw / 2 + .08)), "paint", color, Vector3.ZERO, .03)
		for x in [-wx, wx]:
			k.lathe([Vector2(.001, -.11), Vector2(r - .05, -.11), Vector2(r, -.06), Vector2(r, .06), Vector2(r - .05, .11), Vector2(.20, .11), Vector2(.18, .07), Vector2(.001, .07)], Vector3(x, r, s * (w / 2 - .10)), "paint", P.INKY, Vector3(90 * s, 0, 0), 11)
			var bare: bool = wear > 1 and x > 0 and s > 0  # one hubcap went its own way
			k.lathe([Vector2(.17, .075), Vector2(.17, .10), Vector2(.10, .125), Vector2(.05, .12), Vector2(.001, .13)], Vector3(x, r, s * (w / 2 - .10)), "steel", Color(.42, .34, .32) if bare else CHROME * (1.1 if kind == "coupe" else .92), Vector3(90 * s, 0, 0), 8)
	# --- both ends: bumper, lamps, grille, plate
	for e in [1.0, -1.0]:
		var bx: float = (nose if e > 0 else -nose) + e * .02
		var tilt := -4.0 if wear > 1 and e > 0 else 0.0
		k.box(Vector3(.16, .17, w + .06), Vector3(bx, .42, 0), "steel" if kind != "coupe" else "paint", CHROME if kind != "coupe" else color.darkened(.35), Vector3(tilt, 0, 0), .04)
		k.box(Vector3(.02, .11, .34), Vector3(bx + e * .085, .43, 0), "paint", P.CREAM, Vector3(tilt, 0, 0), .004)
		k.box(Vector3(.01, .035, .24), Vector3(bx + e * .098, .43, 0), "paint", P.TEAL.darkened(.3), Vector3(tilt, 0, 0), .003, "flat")
		var ly: float = .68 if kind != "coupe" else .60
		for s in [-1.0, 1.0]:
			if e > 0:
				k.lathe([Vector2(.001, 0), Vector2(.135, 0), Vector2(.135, .05), Vector2(.115, .06), Vector2(.10, .075), Vector2(.001, .10)], Vector3(bx - .08, ly, s * (w / 2 - .26)), "steel", CHROME, Vector3(0, 0, -90), 8)
				k.cyl(.095, .02, Vector3(bx + .012, ly, s * (w / 2 - .26)), "paint", Color(1.25, 1.18, .92), Vector3(0, 0, -90), -1, 8, "flat")
				k.box(Vector3(.05, .08, .13), Vector3(bx - .05, ly - .02, s * (w / 2 - .08)), "paint", Color(1.1, .56, .20), Vector3.ZERO, .015)
			else:
				var tall := .52 if kind == "minivan" else .20
				k.box(Vector3(.07, tall, .17), Vector3(bx + .03, ly + (.17 if kind == "minivan" else .06), s * (w / 2 - .16)), "paint", Color(.92, .20, .16), Vector3.ZERO, .02)
				k.box(Vector3(.02, .07, .12), Vector3(bx - .008, ly + (.30 if kind == "minivan" else .06), s * (w / 2 - .16)), "paint", P.CREAM, Vector3.ZERO, .004, "flat")
		if e > 0:
			k.box(Vector3(.05, .20, w - .86), Vector3(bx - .055, ly, 0), "paint", P.INKY, Vector3.ZERO, .01)
			for i in 4:
				k.box(Vector3(.02, .018, w - .92), Vector3(bx - .025, ly - .07 + i * .046, 0), "steel", CHROME, Vector3.ZERO, .004, "flat")
	if kind == "wagon" or kind == "minivan":  # roof bars
		var ry: float = top[2][1] + .05
		for s in [-1.0, 1.0]:
			_bar(k, Vector3(top[2][0] - .20, ry, s * .56), Vector3(top[3][0] + .15, ry, s * .56), .045, "steel", CHROME)
	for i in 2:  # wipers
		var yb: float = belt + .07
		_bar(k, Vector3(front.call(yb) + .03, yb, -.10 + i * .5), Vector3(front.call(yb + .22) + .03, yb + .22, -.42 + i * .5), .02, "paint", P.INKY, "flat")
	# --- wear: rust over the arches, a dent with a bright lip, a primer patch, dust
	if wear > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(absf(pos.x) * 100) + 3
		for s in [-1.0, 1.0]:
			for x in [-wx, wx]:
				var pts := []
				for i in 9:
					var a := PI * i / 8.0
					var rr: float = r + .10
					pts.append(Vector3(x + cos(a) * rr, .30 + sin(a) * rr, s * (w / 2 + .004)))
				for i in range(8, -1, -1):
					var a := PI * i / 8.0
					var rr: float = r + .12 + rng.randf() * .07 * wear
					pts.append(Vector3(x + cos(a) * rr, .30 + sin(a) * rr, s * (w / 2 + .004)))
				for i in 8:
					_pane(k, [pts[i], pts[i + 1], pts[16 - i], pts[17 - i]], Vector3(0, 0, s), "paint", Color(.60, .33, .22))
			if wear > 1:
				_dent(k, Vector3(-.42, .72, s * (w / 2 + .005)), s, .27, color)
				_pane(k, [Vector3(wx - .62, .44, s * (w / 2 + .005)), Vector3(wx - .55, .88, s * (w / 2 + .005)), Vector3(wx - .98, .86, s * (w / 2 + .005)), Vector3(wx - .90, .46, s * (w / 2 + .005))], Vector3(0, 0, s), "paint", Color(.60, .58, .58))
	k.xf = keep

static func _dent(k: SetKit, p: Vector3, s: float, r: float, col: Color) -> void:
	for q in [[r, .0, .0, .30], [r * .72, -.03, .03, .46]]:
		var pts := []
		for i in 12:
			var a := TAU * i / 12
			pts.append(p + Vector3(cos(a) * q[0] * (1.0 + .18 * sin(a * 3)) + q[1], sin(a) * q[0] * .62 + q[2], s * (.002 + (r - q[0]) * .02)))
		_pane(k, pts, Vector3(0, 0, s), "paint", col.darkened(q[3]))
	_stroke_wall(k, p + Vector3(0, 0, s * .012), r, s, col.lightened(.45))

static func _stroke_wall(k: SetKit, p: Vector3, r: float, s: float, col: Color) -> void:
	for i in 5:
		var a := PI + .35 + i * .45; var b := a + .42
		_pane(k, [p + Vector3(cos(a) * r, sin(a) * r * .62, 0), p + Vector3(cos(b) * r, sin(b) * r * .62, 0), p + Vector3(cos(b) * r * .88, sin(b) * r * .52, 0), p + Vector3(cos(a) * r * .88, sin(a) * r * .52, 0)], Vector3(0, 0, s), "paint", col)

# ---------------------------------------------------------------- shopping carts
## A wire cart, handle at local -X, pushed toward +X. `rot` tips it over (z 90 = on its nose, x 90 = on its side).
static func cart(k: SetKit, p: Vector3, yaw: float, rot := Vector3.ZERO, grip := P.RED, s := 1.0, full := 0) -> void:
	var keep := _step(k, p, Vector3(0, yaw, 0), s)
	k.xf = k.xf * Transform3D(SetKit._rot(rot), Vector3.ZERO)
	var c := Color(1.02, 1.05, 1.12)
	# basket corners: back is taller and wider than the front
	var b := func(t: float, u: float, side: float) -> Vector3:  # t 0 back..1 front, u 0 floor..1 rim
		return Vector3(lerpf(-.42, .50, t) + u * (.09 * t - .06 * (1 - t)), lerpf(lerpf(.44, .50, t), lerpf(1.0, .90, t), u), side * lerpf(lerpf(.24, .19, t), lerpf(.30, .24, t), u))
	for z in [-1.0, 1.0]:
		for u in [.34, .67]:
			_bar(k, b.call(0.0, u, z), b.call(1.0, u, z), .020, "steel", c, "flat")
		for i in 6:
			_bar(k, b.call(i / 5.0, 0.0, z), b.call(i / 5.0, 1.0, z), .020, "steel", c, "flat")
		_bar(k, b.call(0.0, 1.0, z), b.call(1.0, 1.0, z), .040, "steel", c)
		_bar(k, b.call(0.0, 0.0, z), b.call(1.0, 0.0, z), .034, "steel", c)
		_bar(k, b.call(0.0, 1.0, z), Vector3(-.60, 1.05, z * .29), .038, "steel", c)
		_bar(k, Vector3(-.40, .46, z * .22), Vector3(-.40, .15, z * .24), .036, "steel", c)
		_bar(k, Vector3(-.42, .17, z * .24), Vector3(.44, .20, z * .19), .040, "steel", c)
		_bar(k, Vector3(.10, .48, z * .21), Vector3(-.36, .18, z * .24), .032, "steel", c)
		for x in [-.42, .42]:
			k.cyl(.075, .045, Vector3(x, .075, z * .22), "paint", P.INKY, Vector3(90, 0, 0), -1, 6)
	for t in [0.0, 1.0]:
		for u in [0.0, 1.0]:
			_bar(k, b.call(t, u, -1.0), b.call(t, u, 1.0), .036, "steel", c)
		for u in [.34, .67]:
			_bar(k, b.call(t, u, -1.0), b.call(t, u, 1.0), .020, "steel", c, "flat")
		for i in 3:
			_bar(k, b.call(t, 0.0, -.5 + i * .5), b.call(t, 1.0, -.5 + i * .5), .020, "steel", c, "flat")
	for i in 5:
		_bar(k, b.call(i / 5.0 + .1, 0.0, -1.0), b.call(i / 5.0 + .1, 0.0, 1.0), .020, "steel", c, "flat")
	k.box(Vector3(.055, .055, .60), Vector3(-.61, 1.05, 0), "paint", grip, Vector3.ZERO, .018)
	k.box(Vector3(.03, .16, .34), Vector3(-.50, .84, 0), "paint", grip)
	if full > 0:  # what they came for
		for i in full:
			var x := -.26 + (i % 3) * .27
			var y := .62 + .20 * (i / 3)
			if i % 2 == 0:
				k.box(Vector3(.23, .30, .30), Vector3(x, y + .06, .02), "cardboard", [P.MUSTARD, P.CREAM, P.RED][i % 3] * 1.35, Vector3(0, 9 * i, 5 - i * 3), .03)
			else:
				k.ball(.16, Vector3(x, y + .06, .04), "cloth", [P.CREAM, P.TEAL, P.CREAM][i % 3] * 1.4, Vector3(1, .85, 1), "", 6)
	k.xf = keep

## Somebody brought a shopping cart with spikes on it.
static func war_cart(k: SetKit, parent: Node, p: Vector3, yaw: float, s := 1.0) -> void:
	cart(k, p, yaw, Vector3.ZERO, P.INKY, s, 6)
	var keep := _step(k, p, Vector3(0, yaw, 0), s)
	var spike := func(at_: Vector3, rot: Vector3, l: float, r := .055) -> void:
		k.lathe([Vector2(r * 1.5, 0), Vector2(r * 1.5, .03), Vector2(r, .035), Vector2(.004, l)], at_, "steel", Color(1.25, 1.27, 1.35), rot, 6)
	for z in [-1.0, 1.0]:  # roof tin bolted down both flanks
		k.box(Vector3(.98, .40, .035), Vector3(.05, .66, z * .315), "corrugated", Color(.98, .52, .40), Vector3(-4 * z, 0, 2), .01)
		for i in 4:
			spike.call(Vector3(-.32 + i * .25, .74 if i % 2 else .58, z * .33), Vector3(90 * z, 0, 0), .34)
		for x in [-.40, .50]:
			k.ball(.028, Vector3(x, .80, z * .34), "steel", P.BRASS, Vector3.ONE, "", 6)
		spike.call(Vector3(.42, .075, z * .25), Vector3(90 * z, 0, 0), .26, .04)
		spike.call(Vector3(-.42, .075, z * .25), Vector3(90 * z, 0, 0), .26, .04)
	k.box(Vector3(.07, .46, .60), Vector3(.60, .66, 0), "planks", Color(1.05, .82, .62), Vector3(0, 0, -6), .015)  # the ram
	for q in [[.80, -.20], [.80, .20], [.55, -.20], [.55, .20], [.68, 0.0]]:
		spike.call(Vector3(.62, q[0], q[1]), Vector3(0, 0, -90), .52 if q[1] == 0.0 else .38, .06)
	k.tube([Vector3(-.50, .55, -.22), Vector3(-.54, 1.95, -.22)], .024, "planks", Color(1.0, .8, .6), 6)  # and its colours
	k.cut(PackedVector2Array([Vector2(0, 0), Vector2(.74, .04), Vector2(.60, .17), Vector2(.80, .30), Vector2(.66, .40), Vector2(.72, .50), Vector2(0, .50)]), .025, Vector3(-.53, 1.42, -.21), "cloth", P.RED * 1.35, Vector3(0, 0, 4))
	k.box(Vector3(.10, .035, .10), Vector3(-.10, 1.02, .24), "paint", P.MUSTARD, Vector3(0, 0, 12), .01)
	var f := k.xf * Transform3D(SetKit._rot(Vector3(0, 0, 4)), Vector3(-.20, 1.70, -.185))
	var l := _write(parent, "½ OFF", f.origin, int(46 * s), P.CREAM * 1.05, Vector3(0, yaw, 4), 6)
	l.outline_modulate = Color(.40, .08, .08)
	k.xf = keep

static func _coupons(k: SetKit, n: int, x0: float, x1: float, z0: float, z1: float, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	for i in n:
		var keep := _step(k, Vector3(r.randf_range(x0, x1), .010 + .002 * (i % 4), r.randf_range(z0, z1)), Vector3(0, r.randf() * 360, 0), r.randf_range(.85, 1.5))
		var c: Color = [P.CREAM, P.MUSTARD, P.CREAM, Color(1.0, .72, .66), Color(.70, .92, .90)][i % 5] * 1.15
		var torn := r.randf_range(-.03, .05)
		_pane(k, [Vector3(-.13, 0, -.075), Vector3(.10 + torn, 0, -.075), Vector3(.13 - torn, 0, .0), Vector3(.09 + torn, 0, .075), Vector3(-.13, 0, .075)], Vector3.UP, "paint", c)
		_pane(k, [Vector3(-.10, .002, -.045), Vector3(.03, .002, -.045), Vector3(.03, .002, -.005), Vector3(-.10, .002, -.005)], Vector3.UP, "paint", P.RED)
		_pane(k, [Vector3(-.10, .002, .02), Vector3(.06, .002, .02), Vector3(.06, .002, .04), Vector3(-.10, .002, .04)], Vector3.UP, "paint", P.INKY)
		k.xf = keep

## The far side of town over the roofs: rows of dusty blocks and a few clouds. A sky needs something in it.
static func _far(k: SetKit, z: float, cols: Array, cloud: Color, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var x := -34.0
	var i := 0
	while x < 34.0:
		var w := r.randf_range(2.4, 4.6)
		var h := r.randf_range(2.9, 4.1)
		k.box(Vector3(w - .1, h, .4), Vector3(x + w / 2, h / 2, z), "plaster", cols[i % cols.size()], Vector3.ZERO, .004, "flat")
		x += w
		i += 1
	for q in [[-21, 4.5, 1.1], [-9.5, 4.65, .9], [4, 4.6, 1.0], [13.5, 4.45, 1.2], [24, 4.6, 1.0]]:
		for b in [[0, 0, .5], [.62, -.08, .36], [-.62, -.10, .34], [.20, .24, .34], [1.0, -.16, .22]]:
			k.cyl(b[2] * q[2], .02, Vector3(q[0] + b[0] * q[2] * 1.6, q[1] + b[1] * q[2], z - 1.0), "plaster", cloud, Vector3(90, 0, 0), -1, 7, "flat")

## String of little flags from a to b.
static func _pennants(k: SetKit, a: Vector3, b: Vector3, sag: float, cols: Array, n := 12) -> void:
	var last := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, sag * sin(t * PI), 0)
		_bar(k, last, p, .018, "paint", P.INKY, "flat")
		var m := (last + p) / 2
		k.cut(PackedVector2Array([Vector2(-.13, 0), Vector2(.13, 0), Vector2(.02, -.34)]), .012, m, "cloth", cols[i % cols.size()] * 1.3, Vector3(0, 0, 6 * sin(i * 2.7)), "flat")
		last = p

static func _lot_lamp(k: SetKit, p: Vector3, col := P.MUSTARD) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.30, 0), Vector2(.30, .06), Vector2(.27, .70), Vector2(.22, .76), Vector2(.001, .76)], p, "concrete", Color(1.1, 1.05, 1.0), Vector3.ZERO, 14)
	for i in 2:
		k.lathe([Vector2(.288 - i * .012, .14 + i * .28), Vector2(.283 - i * .012, .30 + i * .28)], p, "paint", col, Vector3.ZERO, 14)
	k.box(Vector3(.13, 5.6, .13), p + Vector3(0, 3.5, 0), "paint", Color(.30, .34, .36), Vector3.ZERO, .02)

# ---------------------------------------------------------------- DOUBLE COUPON DAY
static func store_lot(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(50, 24), Vector3(0, 0, -4.0), "asphalt", Color(1.02, .98, .98))
	_store_front(k, parent)
	_store_floor(k, parent)
	# the parked cars: a dented teal sedan with a cart through its hood, a mustard wagon, two more past the ends
	car(k, Vector3(-6.7, 0, -5.75), -38, Color(.34, .68, .68), "sedan", 2)
	k.mark("parked_car", Vector3(-6.7, .8, -5.75))
	cart(k, Vector3(-5.72, .72, -4.95), 28, Vector3(0, 0, -34), P.RED, 1.0)
	car(k, Vector3(9.0, 0, -5.7), 180 + 36, Color(.96, .68, .24), "wagon", 2)
	for i in 3:  # a roof full of toilet paper
		k.box(Vector3(.62, .34, .92), Vector3(8.55 + i * .55, 1.80, -5.98 + i * .36), "cloth", Color(1.45, 1.42, 1.38) if i != 1 else P.TEAL * 1.6, Vector3(0, 36, 0), .05)
	car(k, Vector3(-12.4, 0, -5.9), -38, Color(.78, .32, .26), "minivan", 1)
	car(k, Vector3(15.0, 0, -5.8), 180 + 36, Color(.52, .48, .62), "sedan", 1)
	# the cart corral, half empty
	_corral(k, parent, Vector3(3.9, 0, -5.0))
	war_cart(k, parent, Vector3(-1.1, 0, -4.48), -14, 1.32)
	k.mark("cart", Vector3(-1.1, .9, -4.35))
	# carts that didn't make it
	cart(k, Vector3(-3.35, .30, -4.75), 60, Vector3(94, 0, 0), P.TEAL)
	cart(k, Vector3(8.3, .32, -.6), 200, Vector3(-94, 0, 0), P.RED)
	cart(k, Vector3(-8.5, 0, -2.1), 40, Vector3.ZERO, P.TEAL, 1.0, 5)
	cart(k, Vector3(6.95, 0, -4.05), 150, Vector3.ZERO, P.RED, 1.0, 4)
	# the sugar-sack barricade
	for i in 9:
		var row := 0 if i < 5 else 1
		var c := i - (0 if row == 0 else 5)
		k.box(Vector3(.62, .24, .40), Vector3(8.0 + c * .60 + row * .30, .13 + row * .23, -3.15 + .05 * sin(i * 3.0)), "cloth", [Color(1.5, 1.42, 1.25), Color(1.35, 1.25, 1.05)][i % 2], Vector3(0, 7 * sin(i * 2.0), 3 * sin(i * 5.0)), .10)
	for q in [[-9.6, .8, 4], [9.3, 1.4, -8]]:
		P.cone_(k, Vector3(q[0], 0, q[1]))
	_lot_lamp(k, Vector3(-9.35, 0, -4.05))
	_lot_lamp(k, Vector3(6.35, 0, -6.6))
	_pennants(k, Vector3(-9.35, 4.3, -4.05), Vector3(-5.0, 4.35, FACE + .5), .5, [P.RED, P.MUSTARD, P.CREAM, P.TEAL], 12)
	_pennants(k, Vector3(6.35, 4.2, -6.6), Vector3(16.0, 4.5, FACE + .3), .7, [P.RED, P.MUSTARD, P.CREAM, P.TEAL], 18)

static func _corral(k: SetKit, parent: Node, p: Vector3) -> void:
	var c := NILE * 1.25
	for z in [-.62, .62]:
		for y in [.42, .92]:
			_bar(k, p + Vector3(-1.7, y, z), p + Vector3(1.7, y, z), .065, "paint", c)
		for x in [-1.7, 0.0, 1.7]:
			_bar(k, p + Vector3(x, 0, z), p + Vector3(x, .95, z), .075, "paint", c)
	for y in [.42, .92]:
		_bar(k, p + Vector3(1.7, y, -.62), p + Vector3(1.7, y, .62), .065, "paint", c)
	for i in 3:  # nested, the way they never are
		cart(k, p + Vector3(.95 - i * .42, 0, .02), 180 + 2 * i, Vector3.ZERO, [P.RED, P.TEAL, P.RED][i])
	_bar(k, p + Vector3(1.7, .9, -.62), p + Vector3(1.7, 2.2, -.62), .07, "paint", c)
	_bar(k, p + Vector3(-.1, .9, -.62), p + Vector3(-.1, 2.2, -.62), .07, "paint", c)
	Places.sign_(k, parent, "RETURN CARTS. OR ELSE.", p + Vector3(.8, 2.0, -.58), Vector2(2.35, .40), P.MUSTARD, Color(.40, .12, .10), NILE)

## Asphalt with a day's shopping on it: stall lines, a crossing up to the doors, oil, skids, torn coupons.
static func _store_floor(k: SetKit, _parent: Node) -> void:
	var white := Color(1.42, 1.38, 1.28)
	var yellow := Color(1.42, 1.08, .40)
	for i in 5:  # the stalls lean toward the doors from both sides
		var x := -4.2 - i * 2.75
		_stroke(k, [Vector2(x, -3.62), Vector2(x - 3.3, -8.0)], .11, white, "concrete")
		x = 6.55 + i * 2.9
		_stroke(k, [Vector2(x, -3.62), Vector2(x + 3.0, -8.0)], .11, white, "concrete")
	for i in 12:  # crossing: from the doors to the front row
		k.blot(.92, .15, Vector3(-.6 + .02 * (i % 2), .006, -7.6 + i * .56), yellow if i % 2 else white, "concrete", i + 3, .10, 12)
	for i in 7:  # and the front row's stalls, coming toward us
		var x := -9.6 + i * 3.2
		if absf(x) > 1.0:
			_stroke(k, [Vector2(x, 1.7), Vector2(x - .55, 5.6)], .11, white, "concrete")
	for q in [[-4.6, -1.0, 1.0], [4.4, -1.0, 1.0], [11.2, -.6, 1.0], [-11.2, -.6, 1.0]]:  # arrows down the aisle
		_stroke(k, [Vector2(q[0] - .9, q[1]), Vector2(q[0] + .5, q[1])], .16, white, "concrete")
		_pane(k, [Vector3(q[0] + .45, .008, q[1] - .34), Vector3(q[0] + 1.15, .008, q[1]), Vector3(q[0] + .45, .008, q[1] + .34)], Vector3.UP, "concrete", white)
	for q in [[-6.0, .9, .9, .42, 3], [2.3, -2.5, 1.1, .4, 7], [3.0, 2.7, 1.2, .5, 11], [-2.6, 2.8, .8, .4, 13], [7.9, -2.5, .9, .4, 17], [-8.9, 3.2, 1.0, .4, 19]]:  # oil
		k.blot(q[2], q[3], Vector3(q[0], .004, q[1]), Color(.56, .52, .60), "asphalt", q[4], .32)
		k.blot(q[2] * .45, q[3] * .45, Vector3(q[0] + .1, .007, q[1]), Color(.34, .32, .42), "asphalt", q[4] + 1, .35, 14)
	for q in [[1.4, .2, 1.0], [1.4, .56, 1.0]]:  # two skids where a cart took the corner
		_stroke(k, _ring(Vector2(q[0], q[1] - 3.2), 3.4, 3.0, 9, .35, 2.1), .07, Color(.36, .34, .40), "asphalt", .009)
	k.blot(.62, .36, Vector3(-2.3, .010, .7), Color(1.5, 1.42, 1.25), "plaster", 21, .45)    # burst flour
	k.blot(.30, .20, Vector3(5.6, .010, 1.9), Color(1.6, 1.15, .35), "plaster", 23, .30, 14) # eggs
	k.blot(.36, .22, Vector3(.6, .010, 2.3), Color(1.05, .30, .22), "plaster", 27, .45, 16)   # and tomatoes
	_coupons(k, 46, -9.0, 9.0, -3.3, 3.6, 12)
	_coupons(k, 16, -13.5, 13.5, -4.6, -3.4, 5)
	for i in 5:  # flattened cans
		k.cyl(.07, .02, Vector3(-6.6 + i * 3.1, .02, 1.2 + 1.3 * sin(i * 4.0)), "steel", [P.RED * 1.3, CHROME, P.TEAL * 1.4][i % 3], Vector3.ZERO, -1, 10, "flat")

static func _store_front(k: SetKit, parent: Node) -> void:
	_far(k, -22.0, [Color(.78, .84, .96), Color(.88, .88, .96), Color(.72, .80, .92)], Color(1.24, 1.24, 1.24), 4)
	for q in [[10.5, 7.4, 6.2], [-13.5, 5.0, 5.0]]:  # the pyramids on the roof are plywood
		k.cut(PackedVector2Array([Vector2(-q[1], 2.4), Vector2(q[1], 2.4), Vector2(0, q[2])]), .3, Vector3(q[0], 0, -15.0), "plaster", Color(1.20, .90, .48))
		k.cut(PackedVector2Array([Vector2(0, 2.4), Vector2(q[1], 2.4), Vector2(0, q[2])]), .02, Vector3(q[0], 0, -14.8), "plaster", Color(.92, .62, .34), Vector3.ZERO, "flat")
		for i in 3:
			k.box(Vector3(q[1] * (1.7 - i * .42), .035, .02), Vector3(q[0], 2.95 + i * .55, -14.78), "paint", Color(.60, .40, .24), Vector3.ZERO, .004, "flat")
	# pavement along the front
	k.box(Vector3(50, .16, .22), Vector3(0, .06, -8.20), "concrete", Color(1.55, 1.10, .42), Vector3.ZERO, .03)
	k.floor_(Vector2(50, 1.7), Vector3(0, .13, -9.1), "sidewalk", Color(1.10, 1.06, 1.0))
	# the wings
	for s in [-1.0, 1.0]:
		var c: float = -.6 + s * 14.6
		k.box(Vector3(20.6, 3.5, .5), Vector3(c, 1.75, FACE - .25), "plaster", SAND, Vector3.ZERO, .03)
		k.box(Vector3(20.6, .62, .10), Vector3(c, .44, FACE + .03), "paint", BRICKY)
		k.box(Vector3(20.6, .12, .14), Vector3(c, .80, FACE + .04), "paint", P.MUSTARD)
		k.box(Vector3(20.6, .26, .12), Vector3(c, 3.02, FACE + .04), "paint", NILE)
		k.box(Vector3(20.8, .22, .80), Vector3(c, 3.58, FACE - .10), "plaster", SAND.lightened(.1), Vector3.ZERO, .05)
	for i in 34:
		var x := -17.0 + i * 1.0
		if x < -4.6 or x > 3.4:
			k.cut(PackedVector2Array([Vector2(-.30, 0), Vector2(.30, 0), Vector2(0, .30)]), .05, Vector3(x, 3.16, FACE + .05), "paint", P.MUSTARD if i % 2 else BRICKY)
	# windows with today's offers
	for q in [[-7.6, 0], [-12.4, 1], [6.2, 2], [11.0, 3], [15.8, 0]]:
		k.box(Vector3(3.5, 1.86, .10), Vector3(q[0], 1.92, FACE + .02), "paint", NILE)
		k.box(Vector3(3.26, 1.62, .04), Vector3(q[0], 1.92, FACE + .07), "shelfstock", Color(.62, .66, .74), Vector3.ZERO, .004, "flat")
		for i in 3:
			_pane(k, [Vector3(q[0] - 1.35 + i * 1.05, 1.14, FACE + .095), Vector3(q[0] - 1.10 + i * 1.05, 1.14, FACE + .095), Vector3(q[0] - .62 + i * 1.05, 2.70, FACE + .095), Vector3(q[0] - .87 + i * 1.05, 2.70, FACE + .095)], Vector3(0, 0, 1), "steel", Color(.60, .76, .84))
		for x in [-.55, .55]:
			k.box(Vector3(.09, 1.70, .10), Vector3(q[0] + x, 1.92, FACE + .09), "paint", NILE, Vector3.ZERO, .01)
	var offers := [["SUGAR", -8.7, P.MUSTARD, Color(.45, .12, .10), -4], ["MORE\nSUGAR", -6.55, P.RED, P.CREAM, 3], ["LIMIT 1\nPER MUMMY", 6.2, P.CREAM, Color(.60, .14, .12), -3]]
	for q in offers:
		k.box(Vector3(.98 if q[1] < 0 else 1.30, .92, .02), Vector3(q[1], 1.95, FACE + .15), "cardboard", q[2] * 1.25, Vector3(0, 0, q[4]), .004)
		_write(parent, q[0], Vector3(q[1], 1.95, FACE + .18), 44 if q[1] < 0 else 38, q[3], Vector3(0, 0, q[4]))
	# columns, painted like the ones inside
	for x in [-10.0, -5.15, 3.95, 8.6, 13.4, -14.9]:
		var z := FACE + .55
		k.lathe([Vector2(.001, 0), Vector2(.36, 0), Vector2(.36, .20), Vector2(.25, .28), Vector2(.22, 2.75), Vector2(.36, 3.20), Vector2(.42, 3.34), Vector2(.001, 3.36)], Vector3(x, .13, z), "plaster", Color(1.18, .94, .62), Vector3.ZERO, 10)
		for j in 5:
			k.cyl(.245, .12, Vector3(x, .75 + j * .46, z), "paint", [BRICKY, NILE, P.MUSTARD][j % 3], Vector3.ZERO, -1, 10)
	# the temple front
	for s in [-1.0, 1.0]:
		var x: float = -.6 + s * 2.75
		k.cut(PackedVector2Array([Vector2(-1.45, .1), Vector2(1.45, .1), Vector2(1.10, 6.4), Vector2(-1.10, 6.4)]), 1.1, Vector3(x, 0, FACE + .10), "plaster", SAND * 1.06)
		k.box(Vector3(2.96, .50, 1.16), Vector3(x, .38, FACE + .10), "paint", BRICKY)
		for y in [.70, 3.02]:
			k.box(Vector3(2.90 - y * .08, .10, 1.18), Vector3(x, y, FACE + .10), "paint", NILE)
		_shopper(k, Vector3(x - .15 * s, .80, FACE + .67), s)
	k.box(Vector3(3.2, .55, .9), Vector3(-.6, 3.05, FACE + .10), "plaster", SAND * 1.02)
	# sliding doors, light on inside, one of them off its rail
	k.box(Vector3(3.0, 2.75, .10), Vector3(-.6, 1.48, FACE + .02), "paint", NILE.darkened(.3))
	k.box(Vector3(2.8, 2.45, .04), Vector3(-.6, 1.36, FACE + .10), "shelfstock", Color(1.15, .95, .62), Vector3.ZERO, .004, "glow")
	for q in [[-1.62, 0.0], [.42, 3.5]]:
		for x in [-.42, .42]:
			k.box(Vector3(.09, 2.34, .08), Vector3(q[0] + x, 1.32, FACE + .22), "paint", P.BRASS, Vector3(0, 0, q[1]), .012)
		for y in [.22, 1.30, 2.44]:
			k.box(Vector3(.92, .09, .08), Vector3(q[0], y, FACE + .22), "paint", P.BRASS, Vector3(0, 0, q[1]), .012)
		_pane(k, [Vector3(q[0] - .30, .30, FACE + .20), Vector3(q[0] - .05, .30, FACE + .20), Vector3(q[0] + .32, 2.35, FACE + .20), Vector3(q[0] + .07, 2.35, FACE + .20)], Vector3(0, 0, 1), "steel", Color(.86, .96, 1.0))
	for q in [[-.75, 1.62], [-.35, 1.72]]:  # two of them already back for more
		P.watcher(k, Vector3(q[0], .13, FACE + .19), q[1], Color(.30, .24, .28), q[1] > 1.7)
	k.box(Vector3(3.1, .10, 1.2), Vector3(-.6, 2.72, FACE + .62), "corrugated", Color(1.0, .50, .40), Vector3(6, 0, 0))
	# the signs
	Places.sign_(k, parent, "PRICE PHARAOH", Vector3(-.6, 3.92, FACE + .82), Vector2(7.4, 1.10), NILE, P.MUSTARD * 1.1, P.BRASS)
	k.mark("price_pharaoh", Vector3(-.6, 3.92, FACE + .82))
	for s in [-1.0, 1.0]:  # an eye on each side: they are watching the prices
		_eye(k, Vector3(-.6 + s * 4.35, 3.95, FACE + .72), s)
	k.box(Vector3(4.9, .74, .03), Vector3(10.4, 2.72, FACE + 1.05), "cloth", Color(1.22, .32, .26), Vector3(0, 0, -1.5), .012)
	for s in [-1.0, 1.0]:
		_bar(k, Vector3(10.4 + s * 2.4, 2.72 - s * .06 + .3, FACE + 1.05), Vector3(10.4 + s * 2.9, 3.45, FACE + .3), .025, "paint", P.INKY, "flat")
	var bl := _write(parent, "DOUBLE COUPONS TODAY", Vector3(10.4, 2.72, FACE + 1.09), 64, P.CREAM * 1.05, Vector3(0, 0, -1.5), 8)
	bl.outline_modulate = Color(.42, .08, .08)
	for x in [-2.35, 1.15]:
		Places.sphinx(k, Vector3(x, .13, FACE + 1.15), 0)

## Tomb painting: somebody in a headdress, late for a sale.
static func _shopper(k: SetKit, p: Vector3, s: float) -> void:
	var skin := Color(.66, .34, .22)
	var f := func(o: Array, col: Color, z := 0.0) -> void:
		var pts := []
		for q in o:
			pts.append(p + Vector3(q[0] * s * -1.0, q[1], z))
		_pane(k, pts, Vector3(0, 0, 1), "paint", col)
	f.call([[-.42, .02], [-.28, .02], [-.16, .75], [-.36, .75]], skin)                        # legs, striding
	f.call([[.06, .02], [.20, .02], [-.10, .78], [-.28, .74]], skin)
	f.call([[-.46, .55], [.00, .55], [-.10, 1.02], [-.34, 1.02]], P.CREAM * 1.1, .004)        # kilt
	f.call([[-.38, 1.00], [-.10, 1.00], [.02, 1.46], [-.46, 1.46]], skin, .002)               # shoulders to the front
	f.call([[-.02, 1.44], [-.04, 1.34], [.44, 1.14], [.46, 1.22]], skin, .003)                # arm on the handle
	f.call([[-.30, 1.46], [-.12, 1.46], [-.02, 1.72], [-.10, 1.90], [-.32, 1.90]], skin, .003)
	f.call([[-.48, 1.40], [-.26, 1.42], [-.20, 1.80], [-.02, 1.84], [-.10, 2.02], [-.34, 2.02], [-.46, 1.80]], NILE, .006)
	f.call([[-.14, 1.76], [-.04, 1.74], [-.04, 1.78], [-.14, 1.80]], P.INKY, .008)
	f.call([[.40, .62], [.92, .70], [1.0, 1.10], [.42, 1.18]], P.MUSTARD, .003)               # the cart
	f.call([[.48, .70], [.86, .76], [.91, 1.03], [.49, 1.09]], BRICKY, .006)
	for x in [.50, .84]:
		k.cyl(.075, .01, p + Vector3(-s * x, .10, .002), "paint", P.INKY, Vector3(90, 0, 0), -1, 10, "flat")
	f.call([[.48, .16], [.53, .16], [.50, .64], [.45, .64]], P.INKY, .002)

static func _eye(k: SetKit, p: Vector3, s: float) -> void:
	k.cut(PackedVector2Array([Vector2(-.46, 0), Vector2(-.20, .20), Vector2(.10, .24), Vector2(.46, .02), Vector2(.12, -.16), Vector2(-.20, -.14)]), .05, p, "paint", P.CREAM * 1.05)
	k.cyl(.15, .06, p + Vector3(.02, .04, .01), "paint", NILE.darkened(.2), Vector3(90, 0, 0), -1, 14)
	k.box(Vector3(.80, .08, .06), p + Vector3(0, .34, 0), "paint", P.INKY, Vector3(0, 0, -4 * s), .012)
	k.box(Vector3(.09, .34, .06), p + Vector3(-.04, -.30, 0), "paint", P.INKY, Vector3(0, 0, 10 * s), .012)

# ---------------------------------------------------------------- THE OTHER PARENTS
static func daycare_lot(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(50, 14), Vector3(0, 0, 3.4), "asphalt", Color(1.42, 1.34, 1.34))
	_school(k, parent)
	_playground(k)
	_drop_off(k, parent)
	_chalk(k)

static func _school(k: SetKit, parent: Node) -> void:
	_far(k, -24.0, [Color(1.12, .92, .92), Color(1.02, .88, .96), Color(1.16, .98, .90)], Color(1.26, 1.18, 1.14), 9)
	k.floor_(Vector2(76, 21.4), Vector3(0, .0, -14.3), "grass", Color(1.30, 1.22, 1.02))
	k.floor_(Vector2(23, 5.5), Vector3(8.0, .02, -6.05), "asphalt", Color(1.36, 1.28, 1.30))
	k.floor_(Vector2(20, 1.6), Vector3(7.0, .13, -9.0), "sidewalk", Color(1.16, 1.08, 1.06))
	k.box(Vector3(20, .16, .2), Vector3(7.0, .06, -8.18), "concrete", Color(1.60, 1.30, .60), Vector3.ZERO, .03)
	var cx := 3.4
	k.box(Vector3(14.6, 3.6, .5), Vector3(cx + 2.6, 1.8, FACE - .25), "siding", Color(.80, 1.02, 1.08), Vector3.ZERO, .03)
	k.box(Vector3(14.7, .80, .08), Vector3(cx + 2.6, .50, FACE + .04), "planks", Color(1.5, 1.42, 1.28))
	k.box(Vector3(14.7, .10, .14), Vector3(cx + 2.6, .92, FACE + .06), "paint", P.CREAM)
	for x in [cx - 4.62, cx + 9.82]:
		k.box(Vector3(.22, 3.6, .60), Vector3(x, 1.8, FACE - .22), "paint", P.CREAM)
	for i in 6:  # a plum shingle roof, course on course
		k.box(Vector3(15.6, .10, .62), Vector3(cx + 2.6, 3.66 + i * .30, FACE + .42 - i * .46), "planks", Color(.86, .56, .92) * (1.0 + .06 * (i % 2)), Vector3(33, 0, 0), .02)
	k.box(Vector3(15.6, .20, .12), Vector3(cx + 2.6, 3.56, FACE + .70), "paint", P.CREAM)
	# windows full of paper flowers and sheep
	for q in [[cx - 3.05, 0], [cx + 4.9, 1], [cx + 7.9, 2]]:
		P.window(k, Vector3(q[0], 2.12, FACE + .04), Vector2(2.1, 1.35), P.CREAM, true, true, 2)
		for i in 3:
			var c := Vector3(q[0] - .66 + i * .66, 1.80 + .10 * (i % 2), FACE + .16)
			if (i + q[1]) % 2 == 0:
				_paper_lamb(k, c + Vector3(-.05, .05, 0), .52)
			else:
				for a in 5:
					k.cyl(.075, .01, c + Vector3(cos(a * TAU / 5) * .11, sin(a * TAU / 5) * .11 + .1, 0), "paint", [P.RED, P.TEAL, P.MUSTARD][(i + a * 0 + q[1]) % 3] * 1.2, Vector3(90, 0, 0), -1, 6, "flat")
				k.cyl(.06, .02, c + Vector3(0, .1, .004), "paint", P.CREAM, Vector3(90, 0, 0), -1, 8, "flat")
		k.box(Vector3(2.0, .20, .30), Vector3(q[0], 1.18, FACE + .28), "paint", PLUM * 1.25)
		for i in 6:
			k.ball(.12, Vector3(q[0] - .84 + i * .28, 1.33, FACE + .30), "grass", [Color(3.0, .9, 1.4), Color(1.2, 1.2, 1), Color(3.0, 2.1, .9)][i % 3], Vector3.ONE, "flat", 5)
	# the porch
	k.box(Vector3(4.4, .16, 1.5), Vector3(cx + .6, .16, FACE + .75), "concrete", Color(1.22, 1.14, 1.10))
	for s in [-1.0, 1.0]:
		k.lathe([Vector2(.001, 0), Vector2(.20, 0), Vector2(.20, .14), Vector2(.13, .20), Vector2(.12, 2.55), Vector2(.20, 2.66), Vector2(.20, 2.76), Vector2(.001, 2.76)], Vector3(cx + .6 + s * 1.95, .24, FACE + 1.25), "paint", P.CREAM, Vector3.ZERO, 12)
		P.door(k, Vector3(cx + .6 + s * .56, .24, FACE + .04), Vector2(1.02, 2.1), PLUM * 1.5, true, true)
		P.bush(k, Vector3(cx + .6 + s * 2.75, .13, FACE + .75), 1.1, Color(1.2, 1.25, .95), int(5 + s))
	k.box(Vector3(4.7, .20, 1.7), Vector3(cx + .6, 3.06, FACE + .72), "paint", P.CREAM)
	k.cut(PackedVector2Array([Vector2(-2.6, 0), Vector2(2.6, 0), Vector2(0, 1.85)]), 1.5, Vector3(cx + .6, 3.16, FACE + .72), "siding", Color(1.16, 1.02, 1.04))
	Places.sign_(k, parent, "LITTLE LAMBS ACADEMY", Vector3(cx + .6, 3.60, FACE + 1.62), Vector2(6.2, .84), PLUM, P.CREAM * 1.05, P.MUSTARD)
	k.mark("little_lambs", Vector3(cx + .6, 3.60, FACE + 1.62))
	Places.sign_(k, parent, "WAITLIST: 2 YEARS", Vector3(cx + .6, 2.90, FACE + 1.66), Vector2(3.0, .40), P.CREAM, Color(.62, .16, .14), PLUM)
	for s in [-1.0, 1.0]:
		_paper_lamb(k, Vector3(cx + .6 + s * 3.75, 3.18, FACE + .80), .9)

## A lamb cut out of paper for a classroom window: the wall's lamb (Places.lamb) with half the corners.
static func _paper_lamb(k: SetKit, p: Vector3, s := 1.0) -> void:
	for b in [[0, 0, .30], [.22, .10, .20], [-.22, .10, .20], [.24, -.08, .19], [-.24, -.08, .19], [0, .18, .20]]:
		k.cyl(b[2] * s, .02, p + Vector3(b[0], b[1], 0) * s, "plaster", Color(1.22, 1.20, 1.16), Vector3(90, 0, 0), -1, 7, "flat")
	k.cyl(.14 * s, .03, p + Vector3(.42, .16, .01) * s, "paint", Color(.36, .30, .34), Vector3(90, 0, 0), -1, 7, "flat")
	for x in [-.18, .18]:
		k.box(Vector3(.06, .24, .02) * s, p + Vector3(x, -.36, 0) * s, "paint", Color(.36, .30, .34), Vector3.ZERO, .004, "flat")

## A tree far behind a fence: the street's tree (P.tree) in five clumps, not nine.
static func _far_tree(k: SetKit, p: Vector3, h: float, col: Color, seed_: int) -> void:
	k.tube([p, p + Vector3(.04, h * .30, 0), p + Vector3(-.03, h * .55, .02)], .11, "planks", Color(.8, .66, .55), 6)
	for i in 5:
		var a := TAU * i / 4.0 + seed_
		var ring := .55 if i < 4 else 0.0
		k.ball(h * (.24 + .02 * sin(seed_ + i * 2.0)), p + Vector3(cos(a) * ring * h * .32, h * (.64 + .08 * sin(a * 2) + (.16 if i == 4 else 0.0)), sin(a) * ring * h * .22), "grass", col * (.90 + .05 * (i % 4)), Vector3(1.08, .86, 1.0), "", 8)

## One clump of a far hedge.
static func _hedge(k: SetKit, p: Vector3, col: Color, seed_: int) -> void:
	for i in 2:
		k.ball(.72 + .05 * sin(seed_ * 1.7 + i), p + Vector3((i - .5) * .92, .42 + .06 * sin(seed_ * 2.3 + i), 0), "grass", col * (.94 + .06 * i), Vector3(1.05, .9, .8), "flat", 8)

## Left of the school, behind the picket fence.
static func _playground(k: SetKit) -> void:
	for i in 11:  # hedge
		_hedge(k, Vector3(-19.5 + i * 1.75, 0, -11.2), Color(1.02, 1.05, .90) * (1.0 + .08 * (i % 2)), i + 20)
	_far_tree(k, Vector3(-13.6, 0, -9.6), 4.4, Color(1.35, 1.15, .82), 3)
	_far_tree(k, Vector3(-3.0, 0, -10.2), 3.8, Color(1.45, 1.00, .78), 12)
	# the slide: a ladder, a little house on legs, a long yellow chute
	var keep := _step(k, Vector3(-7.6, 0, -7.3), Vector3(0, 16, 0), 1.12)
	for x in [-.45, .45]:
		for z in [-.45, .45]:
			_bar(k, Vector3(x, 0, z), Vector3(x, 2.35, z), .10, "paint", P.RED)
	k.box(Vector3(1.10, .10, 1.10), Vector3(0, 1.28, 0), "planks", Color(1.4, 1.2, 1.0))
	for z in [-.45, .45]:
		k.box(Vector3(.90, .42, .05), Vector3(0, 1.58, z), "paint", P.TEAL * 1.2)
	k.cut(PackedVector2Array([Vector2(-.78, 0), Vector2(.78, 0), Vector2(0, .62)]), 1.2, Vector3(0, 2.32, 0), "paint", PLUM * 1.45)
	var ch := PackedVector2Array([Vector2(.50, 1.34), Vector2(.95, 1.16), Vector2(2.05, .36), Vector2(2.45, .24), Vector2(2.80, .24), Vector2(2.80, .16), Vector2(2.40, .16), Vector2(1.98, .27), Vector2(.90, 1.06), Vector2(.50, 1.25)])
	_hull(k, ch, .62, "paint", P.MUSTARD * 1.05, .02)
	for z in [-.31, .31]:
		var rail := PackedVector2Array([Vector2(.50, 1.52), Vector2(1.0, 1.34), Vector2(2.10, .54), Vector2(2.80, .40), Vector2(2.80, .16), Vector2(2.40, .16), Vector2(1.98, .27), Vector2(.90, 1.06), Vector2(.50, 1.25)])
		k.cut(rail, .06, Vector3(0, 0, z), "paint", P.MUSTARD)
	_bar(k, Vector3(2.3, 0, 0), Vector3(2.3, .22, 0), .10, "paint", P.RED)
	for i in 5:
		_bar(k, Vector3(-.80 + i * .07, .14 + i * .25, -.26), Vector3(-.80 + i * .07, .14 + i * .25, .26), .06, "paint", P.CREAM)
	for z in [-.28, .28]:
		_bar(k, Vector3(-.86, 0, z), Vector3(-.48, 1.36, z), .07, "paint", P.CREAM)
	k.xf = keep
	k.mark("playground", Vector3(-7.4, 1.3, -7.3))
	# swings
	keep = _step(k, Vector3(-11.6, 0, -6.9), Vector3(0, 8, 0), 1.08)
	for s in [-1.0, 1.0]:
		for z in [-.75, .75]:
			_bar(k, Vector3(s * 1.55, 0, z), Vector3(s * 1.35, 2.25, 0), .09, "paint", P.TEAL * 1.1)
	_bar(k, Vector3(-1.45, 2.25, 0), Vector3(1.45, 2.25, 0), .10, "paint", P.TEAL * 1.1)
	for q in [[-.62, .0, P.RED], [.62, .42, P.MUSTARD]]:
		for s in [-.18, .18]:
			_bar(k, Vector3(q[0] + s, 2.22, 0), Vector3(q[0] + s, .56 + q[1] * .16, q[1]), .025, "steel", Color(.7, .7, .76))
		k.box(Vector3(.48, .06, .22), Vector3(q[0], .54 + q[1] * .16, q[1]), "paint", q[2], Vector3(-q[1] * 40, 0, 0))
	k.xf = keep
	k.blot(1.5, .7, Vector3(-11.6, .012, -6.7), Color(1.5, 1.15, .82), "concrete", 5, .2)
	# sandbox: a castle with better walls than the school
	keep = _step(k, Vector3(-4.9, 0, -5.9), Vector3(0, -10, 0))
	for q in [[0, -.75, 1.9, .14], [0, .75, 1.9, .14], [-.90, 0, .14, 1.5], [.90, 0, .14, 1.5]]:
		k.box(Vector3(q[2], .26, q[3]), Vector3(q[0], .13, q[1]), "planks", Color(1.4, 1.1, .85))
	k.box(Vector3(1.7, .16, 1.4), Vector3(0, .10, 0), "concrete", Color(1.75, 1.42, .95))
	k.box(Vector3(.62, .24, .44), Vector3(-.1, .28, -.1), "concrete", Color(1.65, 1.32, .86))
	for q in [[-.42, -.32], [.22, -.32], [-.42, .12], [.22, .12]]:
		k.lathe([Vector2(.13, 0), Vector2(.11, .30), Vector2(.14, .32), Vector2(.001, .52)], Vector3(q[0], .18, q[1]), "concrete", Color(1.7, 1.38, .92), Vector3.ZERO, 9)
	k.lathe([Vector2(.001, 0), Vector2(.09, 0), Vector2(.13, .22), Vector2(.11, .22), Vector2(.001, .18)], Vector3(.60, .18, .34), "paint", P.RED, Vector3(0, 0, -20), 10)
	_bar(k, Vector3(-.1, .5, -.1), Vector3(-.1, .92, -.1), .025, "paint", P.INKY)
	k.cut(PackedVector2Array([Vector2(0, 0), Vector2(.28, .08), Vector2(0, .17)]), .015, Vector3(-.09, .74, -.1), "cloth", P.RED * 1.4)
	k.xf = keep
	# a sheep on a spring
	k.lathe([Vector2(.10, 0), Vector2(.13, .06), Vector2(.09, .11), Vector2(.13, .17), Vector2(.09, .23), Vector2(.13, .29), Vector2(.09, .35)], Vector3(-9.9, 0, -5.4), "steel", Color(.7, .7, .76), Vector3.ZERO, 9)
	statue(k, Vector3(-9.9, .22, -5.4), 28, .62, Color(1.12, 1.10, 1.06), Color(.36, .30, .34))
	# pickets
	var x := -20.0
	var i := 0
	while x < -3.55:
		_picket(k, Vector3(x, 0, -4.35), i)
		x += .27
		i += 1
	for y in [.30, .66]:
		k.box(Vector3(16.6, .07, .04), Vector3(-11.8, y, -4.39), "paint", P.CREAM * .95, Vector3.ZERO, .008)
	for z in 14:
		k.box(Vector3(.04, .86, .11), Vector3(-3.5, .45, -4.6 - z * .30), "paint", P.CREAM * (.94 + .08 * (z % 2)), Vector3.ZERO, .008)

static func _picket(k: SetKit, p: Vector3, i: int) -> void:
	var c: Color = [P.CREAM, P.CREAM, P.CREAM, Color(1.0, .74, .76), P.CREAM, P.CREAM, Color(.70, .90, .92)][i % 7]
	k.cut(PackedVector2Array([Vector2(-.075, 0), Vector2(.075, 0), Vector2(.075, .84), Vector2(0, .97), Vector2(-.075, .84)]), .035, p, "paint", c * (.92 + .10 * absf(sin(i * 1.9))), Vector3(0, 0, 2.2 * sin(i * 3.1)))

## A lamb in the round, feet on `p`, looking toward local +X.
static func statue(k: SetKit, p: Vector3, yaw: float, s := 1.0, wool := Color(1.2, 1.18, 1.12), face := Color(.42, .36, .40)) -> void:
	var keep := _step(k, p, Vector3(0, yaw, 0), s)
	for q in [[-.26, -.15], [-.26, .15], [.24, -.15], [.24, .15]]:
		k.cyl(.065, .40, Vector3(q[0], .20, q[1]), "paint", face, Vector3.ZERO, .055, 8)
	for q in [[0, .62, 0, .36], [-.32, .66, .06, .24], [.30, .72, 0, .26], [-.10, .82, .12, .22], [.12, .60, .22, .22], [-.18, .56, .20, .20], [.10, .84, -.12, .22], [-.44, .74, 0, .12]]:
		k.ball(q[3], Vector3(q[0], q[1], q[2]), "plaster", wool, Vector3.ONE, "", 6)
	k.ball(.19, Vector3(.58, .92, 0), "paint", face, Vector3(1.15, 1.0, .85), "", 8)
	k.ball(.15, Vector3(.48, 1.08, 0), "plaster", wool, Vector3(1, .8, 1.1), "", 7)
	for z in [-1.0, 1.0]:
		k.ball(.09, Vector3(.48, .98, z * .20), "paint", face, Vector3(.7, .5, 1.5), "", 7)
		k.ball(.035, Vector3(.70, .98, z * .10), "paint", P.CREAM * 1.1, Vector3.ONE, "", 7)
		k.ball(.018, Vector3(.728, .98, z * .108), "paint", P.INKY, Vector3.ONE, "", 6)
	k.xf = keep

## The lane, and what three parents bring to a fight: their cars, a stroller and their own snacks.
static func _drop_off(k: SetKit, parent: Node) -> void:
	k.box(Vector3(3.4, .14, 4.4), Vector3(-1.75, .05, -6.2), "concrete", Color(1.25, 1.15, 1.08), Vector3.ZERO, .05)
	k.floor_(Vector2(3.1, 4.1), Vector3(-1.75, .13, -6.2), "grass", Color(1.35, 1.25, 1.02))
	# the founder
	k.box(Vector3(1.5, .20, 1.0), Vector3(-1.9, .20, -5.6), "concrete", Color(1.25, 1.18, 1.12))
	k.box(Vector3(1.25, .55, .78), Vector3(-1.9, .55, -5.6), "concrete", Color(1.16, 1.10, 1.06))
	k.box(Vector3(.80, .26, .03), Vector3(-1.9, .58, -5.20), "paint", P.BRASS)
	_write(parent, "OUR FOUNDER", Vector3(-1.9, .58, -5.17), 24, Color(.30, .18, .12))
	statue(k, Vector3(-2.0, .82, -5.6), -22, 1.25, Color(1.24, 1.20, 1.10), Color(.78, .62, .40))
	for i in 12:
		var a := TAU * i / 12
		k.ball(.13, Vector3(-1.9 + cos(a) * 1.12, .22, -5.6 + sin(a) * .85), "grass", [Color(3.0, .9, 1.3), Color(2.8, 2.0, .8), Color(1.3, 1.3, 1.1)][i % 3], Vector3.ONE, "flat", 6)
	minivan(k, parent, Vector3(4.4, 0, -5.75), 34)
	k.mark("minivan", Vector3(4.4, 1.0, -5.75))
	car(k, Vector3(10.0, 0, -5.7), 180 + 32, Color(.36, .26, .42), "coupe", 0)
	car(k, Vector3(15.6, 0, -5.9), 180 + 32, Color(.86, .82, .74), "wagon", 1)
	# snacks, three coolers of them
	for q in [[.35, -4.15, 8, P.RED, .0], [1.02, -4.35, -12, P.TEAL, .0], [.62, -4.25, 20, P.MUSTARD, .47]]:
		cooler(k, Vector3(q[0], q[4], q[1]), q[2], q[3])
	for i in 5:
		k.box(Vector3(.12, .19, .09), Vector3(1.55 + (i % 3) * .17, .10 + (.19 if i > 2 else 0.0), -3.95 + .05 * i), "cardboard", [P.TEAL, P.RED, P.MUSTARD][i % 3] * 1.4, Vector3(0, 14 * i, 0), .012)
		_bar(k, Vector3(1.58 + (i % 3) * .17, .19 + (.19 if i > 2 else 0.0), -3.95 + .05 * i), Vector3(1.62 + (i % 3) * .17, .29 + (.19 if i > 2 else 0.0), -3.95 + .05 * i), .014, "paint", P.CREAM, "flat")
	_bar(k, Vector3(-.28, 0, -4.25), Vector3(-.28, 1.45, -4.25), .06, "planks", Color(1.2, 1.0, .85))
	Places.sign_(k, parent, "HUGS: 5 SEC MAX", Vector3(-.28, 1.52, -4.20), Vector2(1.35, .42), P.CREAM, Color(.62, .16, .14), PLUM)
	Places.stroller(k.at(Vector3(7.75, 0, -2.6), 0, 1.15), Vector3.ZERO, 24)
	k.at()
	for q in [[-8.2, -3.0], [8.3, 1.0], [-8.8, 1.6]]:
		P.cone_(k, Vector3(q[0], 0, q[1]))

static func cooler(k: SetKit, p: Vector3, yaw: float, col: Color) -> void:
	var keep := _step(k, p, Vector3(0, yaw, 0))
	k.box(Vector3(.60, .34, .38), Vector3(0, .18, 0), "paint", col, Vector3.ZERO, .04)
	k.box(Vector3(.64, .11, .42), Vector3(0, .405, 0), "paint", P.CREAM * 1.05, Vector3.ZERO, .03)
	for s in [-1.0, 1.0]:
		k.box(Vector3(.05, .20, .24), Vector3(s * .325, .34, 0), "paint", P.CREAM, Vector3.ZERO, .015)
	k.box(Vector3(.09, .10, .03), Vector3(0, .33, .205), "paint", P.INKY, Vector3.ZERO, .008)
	k.xf = keep

## Seven seats, one car seat, a family of stick figures with a dog. Seen from behind.
static func minivan(k: SetKit, parent: Node, p: Vector3, yaw: float) -> void:
	var col := Color(.52, .70, .84)
	car(k, p, yaw, col, "minivan", 1)
	var keep := _step(k, p, Vector3(0, yaw, 0))
	# the side door, slid back, and what's behind it
	var z := .925
	_pane(k, [Vector3(.28, .36, z), Vector3(.28, 1.06, z), Vector3(-.90, 1.06, z), Vector3(-.90, .36, z)], Vector3(0, 0, 1), "paint", Color(.20, .18, .24))
	_pane(k, [Vector3(.28, 1.05, z), Vector3(.28, 1.62, z - .11), Vector3(-.90, 1.62, z - .11), Vector3(-.90, 1.05, z)], Vector3(0, .2, 1).normalized(), "paint", Color(.20, .18, .24))
	k.box(Vector3(1.16, .74, .07), Vector3(-1.52, .74, z + .06), "paint", col.lightened(.06), Vector3.ZERO, .03)
	k.box(Vector3(.20, .05, .04), Vector3(-1.08, .92, z + .12), "steel", CHROME, Vector3.ZERO, .01)
	# the car seat
	var seat := Color(.96, .44, .50)
	k.box(Vector3(.50, .16, .30), Vector3(-.32, .62, z + .02), "cloth", seat * 1.2, Vector3.ZERO, .05)
	k.box(Vector3(.50, .66, .14), Vector3(-.32, .98, z - .06), "cloth", seat * 1.2, Vector3(-6, 0, 0), .06)
	for s in [-1.0, 1.0]:
		k.box(Vector3(.12, .52, .28), Vector3(-.32 + s * .24, .94, z + .03), "cloth", seat * 1.05, Vector3.ZERO, .05)
		k.box(Vector3(.045, .46, .02), Vector3(-.32 + s * .09, .96, z + .04), "paint", P.INKY, Vector3(0, 0, -s * 7), .004, "flat")
	k.box(Vector3(.10, .08, .03), Vector3(-.32, .74, z + .14), "paint", P.MUSTARD, Vector3.ZERO, .01)
	# stick family on the back glass, tallest first
	var back := func(q: Vector2, off := .032) -> Vector3:  # (across, up) on the rear window
		return Vector3(remap(q.y, 1.72, .98, -2.04, -2.18) - off, q.y, q.x)
	var fam := [[-.60, .36], [-.34, .33], [-.10, .24], [.10, .20], [.28, .16], [.45, .12]]
	for i in fam.size():
		var x: float = fam[i][0]; var h: float = fam[i][1]
		var y := 1.17
		var pts := [[Vector2(x, y + h * .30), Vector2(x, y + h * .74)], [Vector2(x, y + h * .32), Vector2(x - h * .20, y)], [Vector2(x, y + h * .32), Vector2(x + h * .20, y)], [Vector2(x - h * .26, y + h * .52), Vector2(x + h * .26, y + h * .60)]]
		if i == fam.size() - 1:  # the dog
			pts = [[Vector2(x - .07, y + .09), Vector2(x + .09, y + .09)], [Vector2(x - .06, y + .09), Vector2(x - .06, y)], [Vector2(x + .07, y + .09), Vector2(x + .07, y)], [Vector2(x - .07, y + .09), Vector2(x - .12, y + .16)]]
		for q in pts:
			_bar(k, back.call(q[0]), back.call(q[1]), .022, "paint", P.CREAM * 1.15, "flat")
		if i < fam.size() - 1:
			k.ball(h * .15, back.call(Vector2(x, y + h * .88)), "paint", P.CREAM * 1.15, Vector3(.25, 1, 1), "flat", 8)
	k.box(Vector3(.02, .15, .62), Vector3(-2.31, .72, -.30), "paint", P.MUSTARD, Vector3(3, 0, 0), .004)
	var xf := k.xf * Transform3D(SetKit._rot(Vector3(0, -90, 0)), Vector3(-2.325, .72, -.30))
	_write(parent, "HONOR ROLL\n(PENDING)", xf.origin, 15, Color(.40, .12, .10), Vector3(0, yaw - 90, 0))
	k.xf = keep

## The kids got here first.
static func _chalk(k: SetKit) -> void:
	var pink := Color(1.60, .98, 1.12); var sky := Color(.92, 1.36, 1.62); var sun := Color(1.62, 1.42, .72); var white := Color(1.5, 1.48, 1.46)
	# hopscotch across the middle
	var sq := [[0, 0], [1, 0], [2, -.5], [2, .5], [3, 0], [4, -.5], [4, .5], [5, 0]]
	for i in sq.size():
		var c := Vector2(-2.6 + sq[i][0] * .80, .55 + sq[i][1] * .80 + sq[i][0] * .06)
		_stroke(k, [c + Vector2(-.37, -.37), c + Vector2(.37, -.35), c + Vector2(.36, .37), c + Vector2(-.36, .36)], .06, [white, pink, sky, sun][i % 4], "plaster", .008, true)
		_digit(k, c, i + 1, [pink, white, sun, sky][i % 4])
	_stroke(k, _ring(Vector2(2.2, .92), .42, .42, 9, -1.6, 1.6), .06, sun)
	# a sun, a flower, a lamb, a house with smoke, a wobbly heart
	_stroke(k, _ring(Vector2(-6.2, -2.1), .52, .42), .07, sun, "plaster", .008, true)
	for i in 9:
		var a := TAU * i / 9
		_stroke(k, [Vector2(-6.2 + cos(a) * .68, -2.1 + sin(a) * .55), Vector2(-6.2 + cos(a) * .98, -2.1 + sin(a) * .80)], .06, sun)
	for i in 6:
		var a := TAU * i / 6
		_stroke(k, _ring(Vector2(4.6 + cos(a) * .30, 2.55 + sin(a) * .28), .17, .16, 8), .05, pink, "plaster", .008, true)
	_stroke(k, _ring(Vector2(4.6, 2.55), .13, .12, 8), .07, sun, "plaster", .009, true)
	_stroke(k, [Vector2(4.62, 2.95), Vector2(4.55, 3.4), Vector2(4.72, 3.9)], .06, Color(.95, 1.45, .95))
	var lc := Vector2(-4.9, 2.5)
	var wool := []
	for i in 20:
		var a := TAU * i / 20
		var rr := 1.0 + (.14 if i % 2 else -.02)
		wool.append(lc + Vector2(cos(a) * .78 * rr, sin(a) * .50 * rr))
	_stroke(k, wool, .06, white, "plaster", .008, true)
	_stroke(k, _ring(lc + Vector2(.95, -.28), .26, .20, 9), .06, sky, "plaster", .008, true)
	for x in [-.42, -.16, .22, .46]:
		_stroke(k, [lc + Vector2(x, .48), lc + Vector2(x, .86)], .06, sky)
	for x in [.88, 1.04]:
		_stroke(k, [lc + Vector2(x, -.32), lc + Vector2(x + .01, -.27)], .06, pink)
	var h := Vector2(6.3, -2.0)
	_stroke(k, [h + Vector2(-.55, .6), h + Vector2(-.55, -.2), h + Vector2(0, -.7), h + Vector2(.55, -.2), h + Vector2(.55, .6)], .06, sky, "plaster", .008, true)
	_stroke(k, [h + Vector2(-.12, .6), h + Vector2(-.12, .15), h + Vector2(.16, .15), h + Vector2(.16, .6)], .05, pink)
	var heart := []
	for i in 16:
		var a := TAU * i / 16
		heart.append(Vector2(1.6, -2.3) + Vector2(sin(a) ** 3 * .42, -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) * .024))
	_stroke(k, heart, .07, pink, "plaster", .008, true)
	for q in [[-3.4, -1.9, pink], [3.4, -.9, sky], [7.4, .4, sun], [-1.2, 2.9, sky], [-7.8, .2, white]]:  # dropped sticks of it
		k.cyl(.035, .20, Vector3(q[0], .036, q[1]), "plaster", q[2], Vector3(90, 40 * q[0], 0), -1, 7)
	for q in [[2.6, 3.1, 1.2, .45, 4], [-8.4, -1.4, 1.0, .4, 9], [8.6, 2.6, 1.1, .4, 14]]:
		k.blot(q[2], q[3], Vector3(q[0], .004, q[1]), Color(1.12, 1.04, 1.08), "asphalt", q[4], .3)
	for x in [-9.4, 9.4, 12.6]:  # the visitors' stalls, worn
		_stroke(k, [Vector2(x, 1.6), Vector2(x - .4, 5.4)], .11, Color(1.62, 1.52, 1.42), "concrete")

static func _digit(k: SetKit, c: Vector2, n: int, col: Color) -> void:
	var a := Vector2(-.11, -.18); var b := Vector2(.11, -.18); var m := Vector2(-.11, 0); var e := Vector2(.11, 0); var f := Vector2(-.11, .18); var g := Vector2(.11, .18)
	var path: Array = [[Vector2(0, -.18), Vector2(0, .18)], [a, b, e, f, g], [a, b, e, g, f], [a, m, e, b, g], [b, a, m, e, g, f], [b, m, f, g, e, m], [a, b, f], [a, b, g, f, a, m, e]][n - 1]
	var out := []
	for q in path:
		out.append(c + q)
	_stroke(k, out, .05, col)
