extends Node3D
## A milestone's celebration: what Duff, Madison and Octavia do when the jar gets there, each amount its own (Duff, Dec 31: "Need more
## celebration animations for these milestones"). The clips are written in tools/party/moves.json and baked for every age she can be. This
## plays them together, and looks after what flies: the bills, the receipt, the jar, the caps.
## No class_name: scenes and tests preload it.

const SHOWS := {100: "count", 500: "fives", 1000: "receipt", 2500: "lift", 5000: "dance", 10000: "tears", 25000: "caps"}
const MOMENTS := {"birthday": "dance", "first_steps": "fives", "holidays": "tears", "kindergarten": "lift", "science_fair": "champ", "permit": "count", "prom": "tears"}
const BIG := ["big_kid", "teen", "college"]  ## too big to lift, or to kneel to: he holds her arm up like the champ's instead
const HELD := Vector3(0, .12, .06)  ## a baby in the air: his wrists are at her waist, so his fingers are under her arms, and she's in front of them
const AGES := {"baby": "baby", "toddler": "toddler", "kid": "adolescent", "big_kid": "adolescent", "teen": "teen", "college": "teen"}
const MARKS := {"duff": [-.62, 0.0], "madison": [.62, 0.0], "kid": [0.0, .45]}
const SMILE := preload("res://models/duff_smile.png")  ## tools/paint_smile.py
const PAPER := Color(.97, .93, .80)
const GREEN := Color(.42, .66, .44)
const GOLD := Color(.93, .70, .24)
const CONFETTI := [Color(.86, .24, .22), Color(.96, .76, .27), Color(.20, .62, .58), Color(.97, .93, .84), Color(.80, .42, .66)]

var doing := ""         ## which celebration
var what := {}          ## its times and props (from the baked clips)
var t := 0.0            ## how far into it they are
var round_ := 0         ## and how many times round: it goes on behind the cards
var duff: Node3D
var madison: Node3D
var kid: Node3D
var seat: Node3D        ## a baby's bouncer
var bits: Array = []    ## everything in the air: {node, v, spin, axis, fall, sway}
var caps := {}          ## who -> the cap on their head
var frame: Node3D
var jar: Node3D
var hand: Array = []    ## the bills he's counting
var tissue: Node3D
var _arms: Reach       ## Octavia's hands to theirs
var _hers: Reach       ## Madison's to Duff's
var _his: Reach        ## and his to her feet, up on his shoulders
var _done := {}
var _face: Array = []    ## Duff's skin: it can smile
var _pit := 0.0         ## how high her armpits are
var _seat := 0.0        ## and her hips
var _over := .27        ## how far over his neck she sits: a little one has to see past his hair
var _rng := RandomNumberGenerator.new()

static func pick(m: int, event: String, stage: String) -> String:
	var name: String = SHOWS.get(m, "fives") if m > 0 else MOMENTS.get(event, "fives")
	if name == "lift" and stage == "baby":
		return "aloft"  # she doesn't leave his hands till she can hold on
	return {"lift": "champ", "fives": "fives_big", "tears": "tears_big"}.get(name, name) if stage in BIG else name

## `kid_` stands on the floor, or sits in `seat_`.
func start(name: String, duff_: Node3D, madison_: Node3D, kid_: Node3D, stage: String, seat_: Node3D = null) -> void:
	process_priority = 100  # after everybody's moved
	doing = name
	duff = duff_
	madison = madison_
	kid = kid_
	seat = seat_
	var lib: AnimationLibrary = load("res://models/party/duff.res")
	what = lib.get_meta("shows")[name]
	for who in [duff, madison]:
		who.player.add_animation_library("party", lib if who == duff else load("res://models/party/madison.res"))
		who.current = "party"
		who.locked = 1e6
		who.player.speed_scale = 1.0
		who.player.stop()
		who.player.play("party/" + name, 0.0)
		who.player.seek(0.0, true)
	_over = .27 if stage in ["baby", "toddler"] else .18
	var marks: Dictionary = what.get("marks", MARKS)
	duff.position = Vector3(marks.duff[0], 0, marks.duff[1])
	madison.position = Vector3(marks.madison[0], 0, marks.madison[1])
	var at := Vector3(marks.kid[0], 0, marks.kid[1])
	if seat:
		seat.position = at
	elif kid:
		kid.position = at
	if kid:
		var moves := kid.get_node_or_null("Moves")
		if moves:  # she's got her own idea of what to do with herself. Not now
			moves.queue_free()
		var ap := kid.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			ap.add_animation_library("party", load("res://models/party/%s.res" % AGES[stage]))
			ap.stop()
			ap.play("party/" + name, 0.0)
			ap.seek(0.0, true)
		var sk := kid.find_child("Skeleton3D", true, false) as Skeleton3D
		if sk:
			_arms = Reach.new()
			sk.add_child(_arms)
			_pit = (kid.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_rest(sk.find_bone("LeftArm")).origin).y * .92
			_seat = (kid.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_rest(sk.find_bone("Hips")).origin).y
	if what.has("feet"):
		_his = Reach.new()
		duff.skeleton.add_child(_his)
	if what.has("meet"):
		_hers = Reach.new()
		madison.skeleton.add_child(_hers)
	_home = kid.global_transform if kid else Transform3D.IDENTITY
	for m: MeshInstance3D in duff.find_children("*", "MeshInstance3D", true, false):
		for i in m.get_surface_override_material_count():
			var mat := m.get_surface_override_material(i) as ShaderMaterial
			if mat and mat.get_shader_parameter("use_tex") == 1.0:
				mat.set_shader_parameter("over", SMILE)
				_face.append(mat)
	_props()
	_hold_props()
	visible = false  # a body's first frame is drawn before it's been posed
	for who in [duff, madison, seat if seat else kid]:
		if who: who.visible = false

var _home := Transform3D.IDENTITY

# ---------------------------------------------------------------- props
func _props() -> void:
	for p in what.props:
		match p:
			"bills":
				for i in 4: hand.append(_bill(self))
			"frame":
				frame = Node3D.new()
				add_child(frame)
				var k := SetKit.new()
				k.box(Vector3(.30, .38, .024), Vector3.ZERO, "wood", Color(1.1, .92, .74), Vector3.ZERO, .012)
				k.box(Vector3(.235, .315, .010), Vector3(0, 0, .009), "paint", PAPER * 1.5, Vector3.ZERO, .002, "flat")
				for i in 6: k.box(Vector3([.17, .14, .16, .12, .15, .13][i], .009, .003), Vector3(-.01, .112 - i * .033, .0155), "paint", Color(.45, .42, .44), Vector3.ZERO, .001, "flat")
				k.box(Vector3(.17, .034, .003), Vector3(0, -.108, .0155), "paint", Color(.86, .26, .20), Vector3.ZERO, .001, "flat")
				k.done(frame, 1.6)
			"jar":
				jar = Node3D.new()
				add_child(jar)
				var k := SetKit.new()
				Rooms.jar(k, Vector3.ZERO)
				k.done(jar, 1.6)
			"tissue":
				tissue = Look.box(self, Vector3(.09, .11, .012), Vector3.ZERO, PAPER, false)
			"caps":
				for who in [duff, madison, kid]:
					if who: caps[who] = _cap(self, {duff: .34, madison: .32}.get(who, .32 * clampf(_head(kid).size / .24, .6, 1.0)))

func _bill(parent: Node) -> Node3D:
	var b := Look.box(parent, Vector3(.17, .078, .004), Vector3.ZERO, GREEN.darkened(.35), false)
	Look.box(b, Vector3(.152, .060, .0048), Vector3.ZERO, GREEN, false)
	Look.box(b, Vector3(.046, .046, .0056), Vector3.ZERO, PAPER, false)
	return b

func _cap(parent: Node, wide: float) -> Node3D:
	var c := Node3D.new()
	parent.add_child(c)
	var ink := Color(.36, .34, .50)
	var k := SetKit.new()
	k.lathe([Vector2(.001, wide * .22), Vector2(wide * .34, wide * .22), Vector2(wide * .36, 0), Vector2(wide * .33, -.004)], Vector3.ZERO, "cloth", ink, Vector3.ZERO, 18)
	k.box(Vector3(wide, wide * .05, wide), Vector3(0, wide * .245, 0), "cloth", ink, Vector3(0, 45, 0), .006)
	k.ball(wide * .045, Vector3(0, wide * .285, 0), "paint", GOLD, Vector3.ONE, "", 8)
	k.tube([Vector3(0, wide * .28, 0), Vector3(wide * .30, wide * .285, wide * .28), Vector3(wide * .33, wide * .02, wide * .33)], wide * .018, "paint", GOLD, 6)
	k.done(c, 1.6)
	return c

## Her head's (or anybody's) place, and how far it is from the bone to the crown.
func _head(who: Node3D) -> Dictionary:
	var sk := who.find_child("Skeleton3D", true, false) as Skeleton3D
	var at := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))
	var size := .34 if who == duff else .30  # how far up a cap sits, hair and all
	if who == kid:
		var top := 0.0
		for m: MeshInstance3D in kid.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (sk.global_transform.affine_inverse() * m.global_transform * m.get_aabb()).end.y)
		size = (top - sk.get_bone_global_rest(sk.find_bone("Head")).origin.y) * sk.global_transform.basis.get_scale().y
	return {"at": Transform3D((at.basis * sk.get_bone_global_rest(sk.find_bone("Head")).basis.inverse()).orthonormalized(), at.origin), "size": size}

func _hand(who: Node3D, side: String) -> Transform3D:
	var sk := who.find_child("Skeleton3D", true, false) as Skeleton3D
	var bone := sk.find_bone(side + "Hand")
	var at := sk.global_transform * sk.get_bone_global_pose(bone)
	return Transform3D((at.basis * sk.get_bone_global_rest(bone).basis.inverse()).orthonormalized(), at.origin)

# ---------------------------------------------------------------- the clock
## Waits for the celebration to get to `when` (its first time round).
func until(when: float) -> void:
	while is_inside_tree() and round_ == 0 and t < when:
		await get_tree().process_frame

func _process(dt: float) -> void:
	if what.is_empty():
		return
	t = duff.player.current_animation_position if str(duff.player.current_animation).begins_with("party/") else t + dt
	if t < _last - 1.0:
		round_ += 1
		_done.clear()
	_last = t
	if not visible:
		visible = true
		for who in [duff, madison, seat if seat else kid]:
			if who: who.visible = true
	for mat: ShaderMaterial in _face: mat.set_shader_parameter("over_in", smiling())
	_cues()
	_carry()
	_reach()
	_hold_props()
	_fly(dt)

var _last := 0.0

## True once, when the clock passes `when`.
func _at(when: float, name: String) -> bool:
	if t < when or t > when + .6 or _done.has(name):
		return false
	_done[name] = true
	return true

## 0 to 1. He starts with the face he's got (counting money is serious, and he's not crying); once he's gone he stays gone.
func smiling() -> float:
	return 1.0 if round_ > 0 else smoothstep(what.get("smile", -1.0), what.get("smile", -1.0) + .18, t)

func _cues() -> void:
	var loud := round_ == 0
	for c in what.get("claps", []):
		if _at(c, "clap%s" % c):
			if loud: Game.sfx("hit", 1.7)
			var l := _hand(duff, "Left").origin
			for at in ([(l + _hand(madison, "Right").origin) / 2] if c < 3.0 else [l, _hand(madison, "Right").origin]):
				_burst(at, 7, [GOLD, PAPER], 1.5, .035)
	if what.has("throw") and _at(what.throw, "throw"):
		if loud: Game.sfx("whoosh", 1.2)
		if doing == "count":
			for i in 26:
				var from := _hand(duff, "Left" if i % 2 else "Right").origin
				_toss(_bill(self), from, Vector3(_rng.randf_range(-1.0, 2.6), _rng.randf_range(.6, 2.2), _rng.randf_range(-.3, .7)), 1.6)
		if doing == "caps":
			if loud: Game.sfx("win", 1.0)
			for who in caps:
				var h := _head(who)
				var rise: float = .80 if who == kid else .46
				var v := 2.0 * rise / .80  # at the top of its flight when the picture's taken
				_toss(caps[who], h.at.origin + h.at.basis.y * h.size * .72, Vector3(0, v, -.55), v / .80, false)
			for x in [-1.9, 1.9]:
				for i in 46:
					_paper(Vector3(x, .3, .6), Vector3(-signf(x) * _rng.randf_range(.4, 2.6), _rng.randf_range(2.6, 5.2), _rng.randf_range(-.9, .3)))
	if doing in ["lift", "champ", "aloft"]:
		for i in 9:
			if _at(1.9 + i * .28, "coin%d" % i):
				if loud and i % 3 == 0: Game.sfx("cash", 1.1 + i * .04)
				for j in 3:
					var c := Look.cyl(self, .030, .008, Vector3.ZERO, GOLD.darkened(.25), false)
					Look.cyl(c, .022, .0095, Vector3.ZERO, GOLD, false)
					_toss(c, jar.global_position + Vector3(0, .36, 0), Vector3(_rng.randf_range(-.8, .5), _rng.randf_range(1.6, 2.6), _rng.randf_range(.1, .8)), 5.0)
	if doing == "dance" and _at(4.42, "spin"):
		if loud: Game.sfx("whoosh", 1.5)
		for x in [-1.9, 1.9]:
			for i in 16: _paper(Vector3(x, .3, .4), Vector3(-signf(x) * _rng.randf_range(.3, 2.0), _rng.randf_range(2.4, 4.4), _rng.randf_range(-.6, .3)))
	if what.has("spin"):  # all the way round in the air
		var k := smoothstep(what.spin[0], what.spin[1], t)
		for who in [duff, madison, kid if not seat else null]:
			if who: who.rotation.y = PI + TAU * k * (-1.0 if who == madison else 1.0)

## She's off the floor: she hangs from his hands and tips when they do, then sits up on his shoulders.
func _carry() -> void:
	if not what.has("carry") or not kid:
		return
	var on := _in(what.carry, .3)
	var up := _in(what.ride, .35) if what.has("ride") else 0.0
	var l := _hand(duff, "Left").origin
	var r := _hand(duff, "Right").origin
	var tilt := Basis(Vector3.BACK, atan2(l.y - r.y, l.x - r.x))
	var front := Basis(Vector3.UP, _home.basis.get_euler().y)  # the way she was already looking: at us
	var there := Transform3D(tilt * front, (l + r) / 2 + (Vector3(0, 0, .03) if what.has("ride") else HELD) - tilt.y * _pit)
	there.origin.y = maxf(there.origin.y, 0.0)
	var neck: Transform3D = duff.skeleton.global_transform * duff.skeleton.get_bone_global_pose(duff.skeleton.find_bone("neck"))
	var lean: Basis = (neck.basis * duff.skeleton.get_bone_global_rest(duff.skeleton.find_bone("neck")).basis.inverse()).orthonormalized()  # his glTF faces us
	var astride := Transform3D(lean * front, neck.origin + lean * Vector3(0, _over, -.05) - lean.y * _seat)
	there = Transform3D(Basis(there.basis.get_rotation_quaternion().slerp(astride.basis.get_rotation_quaternion(), up)), there.origin.lerp(astride.origin, up))
	kid.global_transform = Transform3D(Basis(_home.basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), on)), _home.origin.lerp(there.origin, on))

## 0 to 1 and back: how much of the way into [from, to] the clock is.
func _in(span: Array, ease_: float) -> float:
	return smoothstep(span[0], span[0] + ease_, t) * (1.0 - smoothstep(span[1] - ease_, span[1], t))

func _reach() -> void:
	if _arms:
		_arms.amount = 0.0
		for w in what.get("reach", []): _arms.amount = maxf(_arms.amount, _in(w, .22))
		var theirs := {"Right": _hand(duff, "Left").origin, "Left": _hand(madison, "Right").origin}
		for side in what.get("by", theirs.keys()): _arms.to[side] = theirs[side]
	if _his and kid:  # she's up on his shoulders: he's got hold of her feet
		_his.amount = _in([what.ride[0] + .35, what.ride[1] - .3], .2)
		var sk := kid.find_child("Skeleton3D", true, false) as Skeleton3D
		for side in ["Left", "Right"]:
			_his.to[side] = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "Foot"))).origin + Vector3(.10 if side == "Left" else -.10, -.10, .02)
	if _hers:
		_hers.amount = 0.0
		for w in what.meet: _hers.amount = maxf(_hers.amount, _in(w, .16))
		_hers.to["Right"] = _hand(duff, "Left").origin + Vector3(.07, 0, .02)

func _hold_props() -> void:
	for i in hand.size():
		var h := _hand(duff, "Left")
		hand[i].visible = t < what.throw
		hand[i].global_transform = Transform3D(Basis(Vector3.BACK, .35 - i * .24) * Basis(Vector3.RIGHT, -.35), h.origin + Vector3(.03, .06 + i * .004, .03 + i * .006))
	var l := _hand(madison, "Left").origin
	var r := _hand(madison, "Right").origin
	var across := (l - r).normalized()
	if frame:
		var out := across.cross(Vector3.UP).normalized()
		frame.global_transform = Transform3D(Basis(across, out.cross(across), out), (l + r) / 2 + out * .03 + Vector3(0, .05 + .13 * smoothstep(1.55, 1.8, l.y), 0))  # up there she's got it by the bottom edge
	if jar:
		var mid := (l + r) / 2
		jar.global_transform = Transform3D(Basis(Vector3.BACK, atan2(l.y - r.y, absf(l.x - r.x) + .001)).scaled(Vector3.ONE * .80), mid + Vector3(0, -.10, .02))
	if tissue:
		tissue.visible = t < 4.0
		tissue.global_transform = Transform3D(Basis(Vector3.BACK, .4), r + Vector3(0, .05, .035))
	for who in caps:
		if t < what.throw:
			var h := _head(who)
			caps[who].visible = true
			caps[who].global_transform = Transform3D(h.at.basis * Basis(Vector3.RIGHT, -.12), h.at.origin + h.at.basis.y * h.size * .62)

# ---------------------------------------------------------------- what flies
func _toss(node: Node3D, from: Vector3, v: Vector3, fall: float, gone := true) -> void:
	node.global_position = from
	bits.append({"node": node, "v": v, "axis": Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-.4, .4)).normalized() if gone else Vector3(.12, 1, 0).normalized(),
		"spin": _rng.randf_range(3, 9) if gone else 2.4, "fall": fall, "sway": _rng.randf() * TAU, "gone": gone, "age": 0.0})

func _paper(from: Vector3, v: Vector3) -> void:
	_toss(Look.box(self, Vector3(.055, .035, .004), Vector3.ZERO, CONFETTI[_rng.randi() % CONFETTI.size()], false), from, v, 3.4)

func _burst(at: Vector3, n: int, cols: Array, speed: float, size: float) -> void:
	for i in n:
		var a := TAU * i / n
		_toss(Look.box(self, Vector3(size, size * .5, .006), Vector3.ZERO, cols[i % cols.size()], false), at + Vector3(0, 0, .08), Vector3(cos(a), sin(a) + .4, .2) * speed, 6.0)

func _fly(dt: float) -> void:
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]
		b.age += dt
		b.v.y -= b.fall * dt * (2.2 if b.gone and b.fall < 1.0 and b.v.y > 0 else 1.0)
		if b.gone:
			b.v = Vector3(b.v.x * exp(-1.1 * dt), maxf(b.v.y, -.75 if b.fall < 4 else -4.0), b.v.z * exp(-1.1 * dt))
		var n: Node3D = b.node
		n.global_position += b.v * dt + (Vector3(sin(b.age * 3.0 + b.sway) * .22 * dt, 0, 0) if b.gone and b.fall < 4 else Vector3.ZERO)
		if n.global_position.y > .02:
			n.global_rotate(b.axis, b.spin * dt)
		else:  # on the floor
			n.global_position.y = .02
			b.v = Vector3.ZERO
		if b.age > (4.0 if b.gone else 2.0) or (round_ > 0 and not b.gone and t < 1.0):
			if b.gone:
				n.queue_free()
			bits.remove_at(i)

## Octavia's own hands, taken to somebody else's: a palm to slap, a champ's arm held up. Laid over whatever clip she's in.
class Reach extends SkeletonModifier3D:
	var amount := 0.0
	var to := {}  ## "Left"/"Right" -> where, in the world

	func _process_modification_with_delta(_delta: float) -> void:
		if amount <= .001:
			return
		var sk := get_skeleton()
		for side: String in to:
			var a := sk.find_bone(side + "Arm")
			var b := sk.find_bone(side + "ForeArm")
			var c := sk.find_bone(side + "Hand")
			var goal: Vector3 = sk.global_transform.affine_inverse() * (to[side] as Vector3)
			var from := sk.get_bone_global_pose(a).origin
			var elbow := sk.get_bone_global_pose(b).origin
			var tip := sk.get_bone_global_pose(c).origin
			goal = tip.lerp(goal, amount)
			var one := from.distance_to(elbow)
			var two := elbow.distance_to(tip)
			var way := goal - from
			var far := clampf(way.length(), absf(one - two) + .001, (one + two) * .995)
			way = way.normalized()
			var bend := elbow - from
			bend = (bend - way * bend.dot(way)).normalized()
			var along := (one * one + far * far - two * two) / (2 * far)
			var joint := from + way * along + bend * sqrt(maxf(0, one * one - along * along))
			_aim(sk, a, elbow - from, joint - from)
			_aim(sk, b, sk.get_bone_global_pose(c).origin - sk.get_bone_global_pose(b).origin, from + way * far - joint)

	func _aim(sk: Skeleton3D, bone: int, was: Vector3, now: Vector3) -> void:
		var pose := sk.get_bone_global_pose(bone)
		pose.basis = Basis(Quaternion(was.normalized(), now.normalized())) * pose.basis
		sk.set_bone_global_pose(bone, pose)
