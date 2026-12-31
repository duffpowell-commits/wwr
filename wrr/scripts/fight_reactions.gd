class_name FightReactions
extends RefCounted
## Who does what when a punch lands, misses or gets blocked (Duff, Dec 30: "Wrr needs combat reactions too"). The street tells it
## what the rules just said; it moves the bodies. Nothing here feeds back: how long a man reels or stays down is still the rules'.

const FALL := .5           ## seconds from the punch to flat on his back
const BIG := {"jab": .5, "combo3": .85, "counter": 1.2, "heavy": 1.0, "haymaker": 1.3, "sweep": .9, "finisher": 1.3}  ## how hard each of Duff's swings throws a body
const MADISON := {"jab": .55, "bag": 1.0}
const SPIN := {"jab": .35, "combo3": -.8, "counter": 1.0, "haymaker": -1.0, "sweep": -.8}  ## a left turns heads to their own left, a right to their right
const LOW := ["heavy"]     ## the kick goes to the body: they fold over it
const CROWD := 3.2         ## metres: near enough to flinch when somebody takes a big one
const WINDED := .25        ## share of health left when it starts to show
const SLIDE := 10.0        ## how quickly a knocked-back body gets to where the rules have already put it

var st: Node3D             ## the street
var f: FightRules
var slide := []            ## how far each foe's body still is from his real spot
var was := []              ## where the rules had each foe last frame
var falling := {}          ## foe -> seconds till he hits the floor
var ears := {}             ## foes with their hands over their ears
var by := "duff"           ## who's swinging, for the hits being read out now
var kind := ""             ## and what with: one of Duff's swings, "finisher", or one of Madison's
var full := 0.0            ## what Duff walked in with

func _init(street: Node3D) -> void:
	st = street
	f = st.f
	full = f.duff.hp
	for fo in f.foes:
		slide.append(Vector3.ZERO)
		was.append(fo.pos)

## Everybody who fights knows more than his own clips: Duff and Madison have moves of theirs, the rest share the cast's.
static func teach(a: Node3D, id: String) -> void:
	var own: bool = id in ["duff", "madison"]
	a.learn(load("res://models/fight/%s_moves.res" % (id if own else "cast")), "" if own else "fight")

## Before each batch of what the rules said. Duff's turn comes first in it, then Madison's. His finisher isn't one of his swings, and
## `swing` still holds the last one he threw, so the batch is what says which this is.
func fresh(events: Array) -> void:
	by = "duff"
	kind = "finisher" if events.any(func(e): return e.begins_with("finisher_hit")) else str(f.duff.get("swing", ""))

## Did he hit him with something he's holding? (It's gone by the time a finisher's done, and it was never Madison's.)
func armed() -> bool:
	return by == "duff" and kind != "finisher" and st.held_kind != ""

func countered() -> bool:
	return by == "duff" and kind == "counter"

func on_event(p: PackedStringArray) -> void:
	match p[0]:
		"ally_swing":
			by = "madison"
			kind = p[1]
		"hit":
			_hit(int(p[1]), p.size() > 3)
		"finisher_hit":
			falling[int(p[1])] = .7
			_flinch(int(p[1]), .8)
		"ko":
			_ko(int(p[1]))
		"guard_broken":
			st.foe_actors[int(p[1])].react.v[Reaction.OUT] += 22.0  # both hands knocked wide
		"screech":
			for i in f.foes.size():
				if f.foes[i].state == "hurt":
					ears[i] = true
		"duff_hurt":
			_hurt(st.duff, f.duff.face, f.foes[int(p[1])], f.duff.pos)
		"ward_hurt":
			_hurt(st.ward, Vector2.RIGHT, f.foes[int(p[1])], f.ward.pos)
		"whiff":  # nothing there: the swing takes him with it
			st.duff.react.jolt(Vector2(0, 1), .4 if f.duff.state == "heavy" else .15, -.3)

## What Duff (or Madison) just hit him with, and from where.
func _hit(i: int, blocked: bool) -> void:
	var fo: Dictionary = f.foes[i]
	var a: Node3D = st.foe_actors[i]
	var from: Vector2 = f.ally.pos if by == "madison" and not f.ally.is_empty() else f.duff.pos
	var with_it := armed()
	var power: float = (MADISON if by == "madison" else BIG).get(kind, 1.0)
	var spin: float = SPIN.get(kind, 0.0)
	if with_it:
		power = maxf(power, 1.0)
		spin = signf(spin) * .7 if spin != 0 else -.7
	if kind == "jab" and f.duff.combo % 2 == 0:
		spin = -spin  # one, two: not the same nod twice
	var way := local((fo.pos - from).normalized(), fo.face)
	if blocked:
		a.react.jolt(way, .4, 0.0, true)          # his arms take it
		st.duff.react.jolt(Vector2(0, -1), .25)   # and it stings
		return
	if fo.state in ["down", "ko"]:
		power *= .5  # the fall does the rest
	a.react.jolt(way, power, spin, kind in LOW and not with_it)
	if fo.state == "hurt":
		reel(a, Tune.FOE_HURT)
	if power >= 1.0:
		_flinch(i, .35)

## The fall is the one that suits the punch: a big one lifts him, a small one just finishes him. A hook turns him round on the way.
func _ko(i: int) -> void:
	var a: Node3D = st.foe_actors[i]
	var big := kind in ["heavy", "haymaker", "sweep", "bag", "finisher"] or armed()
	a.react.stand("")
	if big:
		drop(i)
	else:
		a.strike("ko")
		falling[i] = .85
	var turn: float = SPIN.get(kind, 0.0) * 1.3
	if absf(turn) > .5:
		a.create_tween().tween_property(a, "rotation:y", a.rotation.y + turn, .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_flinch(i, .5)

func _hurt(a: Node3D, face: Vector2, foe: Dictionary, at: Vector2) -> void:
	var way := local((at - foe.pos).normalized(), face)
	var spin := signf(way.x) * .8 if absf(way.x) > .35 else (.6 if randf() < .5 else -.6)
	a.react.jolt(way, clampf(.45 + float(foe.dmg) / 25.0, .5, 1.1), spin)
	reel(a, Tune.DUFF_HURT_TIME)

## Everybody else near it pulls back.
func _flinch(from: int, power: float) -> void:
	var at: Vector2 = f.foes[from].pos
	for i in f.foes.size():
		var fo: Dictionary = f.foes[i]
		if i != from and fo.state in ["approach", "circle"] and fo.pos.distance_to(at) < CROWD:
			st.foe_actors[i].react.jolt(local((fo.pos - at).normalized(), fo.face), power)
	if st.madison and not f.ally.is_empty() and by == "duff" and f.ally.pos.distance_to(at) < CROWD:
		st.madison.react.jolt(local((f.ally.pos - at).normalized(), f.ally.face), power * .6)
	if st.ward and f.ward.pos.distance_to(at) < CROWD:
		st.ward.react.jolt(local((f.ward.pos - at).normalized(), Vector2.RIGHT), power)

## The hit clip, at a speed an eye can follow. The rules still say when he can move again.
static func reel(a: Node3D, seconds: float) -> void:
	a.strike("hit", seconds)
	a.player.speed_scale = a.player.get_animation("rig/hit").length / .9

## Off his feet and flat on his back.
func drop(i: int) -> void:
	var a: Node3D = st.foe_actors[i]
	a.strike("flyup", FALL * 2.0)
	falling[i] = FALL
	var to: Vector2 = (f.ally.pos if by == "madison" and not f.ally.is_empty() else f.duff.pos) - f.foes[i].pos
	if to.length() > .01:
		a.turn_to(atan2(-to.x, -to.y))  # he goes over backwards, away from it

## Somewhere the rules have him, less what he hasn't slid yet.
func place(i: int, dt: float) -> Vector3:
	var fo: Dictionary = f.foes[i]
	var jump: Vector2 = fo.pos - was[i]
	was[i] = fo.pos
	if jump.length() > .2:
		slide[i] -= Vector3(jump.x, 0, jump.y)
	slide[i] *= exp(-SLIDE * dt)
	return Vector3(fo.pos.x, 0, fo.pos.y) + slide[i]

## FINISH has him: on his feet if he wasn't, and out on them. He can't be kicked through the air off the floor.
func held(i: int) -> void:
	var a: Node3D = st.foe_actors[i]
	falling.erase(i)
	if a.current in ["flyup", "ko"]:
		a.strike("getup", Tune.FINISH_TIME * .5)
	a.react.stand("stumble")

## A man on the floor: down, there, and up again in time for the rules to have him back on his feet.
func floored(i: int) -> void:
	var fo: Dictionary = f.foes[i]
	var a: Node3D = st.foe_actors[i]
	a.react.stand("")
	if a.current not in ["flyup", "getup"]:
		drop(i)
	elif a.current == "flyup" and fo.t <= GetUp.LENGTH and not falling.has(i):
		a.strike("getup", maxf(fo.t, .2))

func step(dt: float) -> void:
	for i in falling.keys():
		falling[i] -= dt
		if falling[i] <= 0:
			falling.erase(i)
			st.shake = maxf(st.shake, .1)
			var sk: Skeleton3D = st.foe_actors[i].skeleton
			var hips: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin
			st.dust(Vector3(hips.x, 0, hips.z))
	for i in f.foes.size():
		var fo: Dictionary = f.foes[i]
		if ears.has(i) and fo.state != "hurt":
			ears.erase(i)
		if fo.state not in ["down", "ko", "held"]:
			st.foe_actors[i].react.stand(foe_stance(fo, f.is_open(fo) and f.mode != "talk", ears.has(i)))
	st.duff.react.stand("winded" if f.duff.state in ["idle", "walk"] and f.duff.hp > 0 and f.duff.hp < full * WINDED else "")
	if st.ward:
		st.ward.react.stand("cower" if f.foes.any(func(fo): return fo.get("on_ward", false) and fo.state in ["windup", "strike", "fake"]) else "")

static func foe_stance(fo: Dictionary, open: bool, deaf: bool) -> String:
	if deaf:
		return "cower"
	if open:
		return "stumble"
	return "winded" if fo.state in ["approach", "circle"] and float(fo.hp) < float(fo.max) * WINDED else ""

## A direction on the street, as the man facing `face` feels it: x to his left, y to his front.
static func local(way: Vector2, face: Vector2) -> Vector2:
	return Vector2(way.dot(Vector2(face.y, -face.x)), way.dot(face))
