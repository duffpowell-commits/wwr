extends Node
## What Octavia does with herself. Look.octavia_model gives every Octavia one of these, as her child "Moves": it
## finds her AnimationPlayer, idles from a random moment, and plays wave / bounce / pose / hug with a blend back to idle.
## Her bones, weights and clips are made by tools/octavia/rig.py. A model without bones just stands, as before.
## No class_name: scenes and tests preload it.

const BLEND_IN := .25
const BLEND_OUT := {"pose": .55}   ## the photo stance ends as a stance, so it takes longer to let go
const RESTLESS := Vector2(8, 15)   ## seconds between waves or bounces nobody asked for
const NEAR := 1.9                  ## metres: someone this close gets a hello...
const FAR := 2.7                   ## ...and has to go this far away before the next one
const HUG_STEP := .255             ## metres the hug clip carries her forward before it steps back (rig: HUG_STEP)
const HUG_GAP := .30               ## metres between her middle and theirs while they hold each other
const WALK_SPEED := .80            ## metres a second the walk clip's planted feet cover (rig: WALK_STRIDE)

var player: AnimationPlayer
var body: Node3D                   ## Octavia: what the scenes place and turn
var doing := "idle"
var restless := false
var _rng := RandomNumberGenerator.new()  ## her own, so she never shifts the game's dice
var _next := 0.0
var _who := Callable()
var _greeted := false
var _calm: Array = []              ## AnimationPlayers of the parents, kept in the quiet part of their idle
var _calm_t := 0.0
var _cue := ""
var _cue_in := 0.0

static func give(kid: Node3D) -> Node:
	var ap := kid.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null or not ap.has_animation("idle"):
		return null
	var m: Node = (load("res://scripts/octavia_moves.gd") as GDScript).new()
	m.name = "Moves"
	m.player = ap
	m.body = kid
	kid.add_child(m)
	return m

static func on(kid: Node) -> Node:
	return kid.get_node_or_null("Moves") if kid else null

func _ready() -> void:
	_rng.randomize()
	for loop in ["idle", "walk"]:
		if player.has_animation(loop):
			player.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	player.animation_finished.connect(_finished)
	player.play("idle")
	player.seek(_rng.randf() * player.get_animation("idle").length, true)
	_next = _rng.randf_range(RESTLESS.x, RESTLESS.y) * .5

func can(clip: String) -> bool:
	return player.has_animation(clip)

## Plays `clip` once, then idle again. False if she's busy or this age doesn't do that.
func act(clip: String) -> bool:
	if doing != "idle" or not can(clip):
		return false
	doing = clip
	player.play(clip, BLEND_IN)
	return true

func wave() -> bool: return act("wave")
func bounce() -> bool: return act("bounce")
func pose() -> bool: return act("pose")
func hug(to_her_right := false) -> bool: return act("hug_right" if to_her_right else "hug")

func _finished(clip: String) -> void:
	if clip == doing:
		doing = "idle"
		player.play("idle", BLEND_OUT.get(clip, .3))

## At home: a wave or a bounce now and then, and one when whoever `who` returns walks up to her.
func at_home(who: Callable) -> void:
	restless = true
	_who = who

## For the camera: she strikes her photo pose (or waves, when she's too small to pose) `after` seconds from now.
func photo(after: float) -> void:
	restless = false
	_cue = "pose" if can("pose") else "wave"
	_cue_in = after

func _process(dt: float) -> void:
	_calm_t += dt
	for ap in _calm:  # a slow sway round the clip's first frame: its other half checks the street for trouble
		if is_instance_valid(ap):
			ap.speed_scale = .40 * cos(_calm_t * TAU / 4.6)
	if _cue != "":
		_cue_in -= dt
		if _cue_in <= 0 and doing == "idle":
			act(_cue)
			_cue = ""
	if not restless:
		return
	var who: Node3D = _who.call() if _who.is_valid() else null
	if is_instance_valid(who):
		var gap := Vector2(who.global_position.x - body.global_position.x, who.global_position.z - body.global_position.z).length()
		if gap > FAR:
			_greeted = false
		elif gap < NEAR and not _greeted:
			_greeted = _hello()
	_next -= dt
	if _next <= 0:
		_hello()
		_next = _rng.randf_range(RESTLESS.x, RESTLESS.y)

func _hello() -> bool:
	return act("bounce" if can("bounce") and _rng.randf() < .5 else "wave")

# ---------------------------------------------------------------- the first day of college
## "She hugs Madison first, then Duff, then Duff again, longer." Then back to the middle, and a wave.
func goodbye(madison: Node3D, duff: Node3D) -> void:
	if not can("hug") or not can("walk"):
		return
	restless = false
	var home_at := body.position
	var home_yaw := body.rotation.y
	for who: Node3D in [madison, duff]:
		if who.get("player") is AnimationPlayer:
			_calm.append(who.player)
	await _wait(.7)
	for who: Node3D in [madison, duff]:
		if not is_instance_valid(who):
			return
		var yaw := who.rotation.y
		var side := signf(home_at.x - who.position.x)      # which side of them she comes from
		var away := Vector3(side, 0, .12).normalized()     # nearly side on to us, so both faces show
		var spot := who.position + away * (HUG_GAP + HUG_STEP)
		spot.y = body.position.y
		var face_them := _yaw(-away)
		var arms := HugBack.on(who, body)
		var face_her := _yaw(away) + (arms.stance() if arms else 0.0)  # his chest to her, not his boxer's shoulder
		create_tween().tween_property(who, "rotation:y", yaw + wrapf(face_her - yaw, -PI, PI), .9).set_trans(Tween.TRANS_SINE).set_delay(.25)
		await _walk(spot, face_them)
		var right := side < 0                               # her cheek turns our way
		for again in (2 if who == duff else 1):
			doing = "hug"
			player.play("hug_right" if right else "hug", BLEND_IN)
			if again == 1:
				player.seek(.35, false)
			player.speed_scale = 1.0
			await _wait(.45)
			if arms:
				arms.hold(1.0, .7)
			await _wait(.85)
			player.speed_scale = .42 if again == 1 else 1.0  # the longer one
			while player.is_playing() and player.current_animation_position < 3.15:
				await _wait(.05)
			player.speed_scale = 1.0
			if arms:
				arms.hold(0.0 if again == 1 or who != duff else .25, .6)
			await _wait(1.25 if who != duff or again == 1 else .55)
		create_tween().tween_property(who, "rotation:y", yaw, 1.0).set_trans(Tween.TRANS_SINE).set_delay(.4)
		if arms:
			arms.leave(.8)
	await _walk(home_at, home_yaw)
	doing = "idle"
	player.play("idle", .3)
	await _wait(.35)
	wave()

## Turns to the way she's going, walks there, and turns to `yaw` over the last steps.
func _walk(to: Vector3, yaw: float) -> void:
	var from := body.position
	var path := to - from
	path.y = 0
	var time := maxf(path.length() / WALK_SPEED, .3)
	var start := body.rotation.y
	var way := start + wrapf(_yaw(path) - start, -PI, PI)
	var end := way + wrapf(yaw - way, -PI, PI)
	doing = "walk"
	player.speed_scale = 1.0
	player.play("walk", .25)
	var t := 0.0
	while t < time:
		t = minf(t + await _frame(), time)
		body.position = from + path * (t / time)
		var into := smoothstep(0, .35, t)
		var out := smoothstep(time - .45, time, t)
		body.rotation.y = lerpf(lerpf(start, way, into), end, out)

static func _yaw(way: Vector3) -> float:
	return atan2(-way.x, -way.z)

func _frame() -> float:
	if not is_inside_tree():
		await tree_entered
	await get_tree().process_frame
	return 0.0 if is_inside_tree() and get_tree().paused else get_process_delta_time()

func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		t += await _frame()

## A parent's own arms round her, laid over whatever clip they're in (the cast has no hug clip).
class HugBack extends SkeletonModifier3D:
	var amount := 0.0
	var her: Node3D
	var _to: Tween

	static func on(who: Node3D, kid: Node3D) -> HugBack:
		var sk := who.find_child("Skeleton3D", true, false) as Skeleton3D
		if sk == null or sk.find_bone("LeftForeArm") < 0:
			return null
		var h := HugBack.new()
		h.name = "HugBack"
		h.her = kid
		sk.add_child(h)
		return h

	## How far the clip they stand in turns their hips away from straight ahead.
	func stance() -> float:
		var sk := get_parent() as Skeleton3D
		var f := _ahead(sk, "Hips")
		return -atan2(f.x, f.z)

	## Which way a bone looks now, in the skeleton's space (every bone looks along +Z at rest).
	func _ahead(sk: Skeleton3D, bone: String) -> Vector3:
		var i := sk.find_bone(bone)
		return (sk.get_bone_global_pose(i).basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * Vector3.BACK).normalized()

	func hold(much: float, seconds: float) -> void:
		if _to:
			_to.kill()
		_to = create_tween()
		_to.tween_property(self, "amount", much, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	func leave(seconds: float) -> void:
		hold(0.0, seconds)
		_to.tween_callback(queue_free)

	func _process_modification_with_delta(_dt: float) -> void:
		var sk := get_skeleton()
		if sk == null or amount <= .001 or not is_instance_valid(her):
			return
		var into := sk.global_transform.affine_inverse()
		var spine := _bone_at(her, "Chest")                        # the middle of her back, wherever the clip has it
		var ahead := _ahead(sk, "Hips")
		ahead = (sk.global_transform.basis * Vector3(ahead.x, 0, ahead.z)).normalized()
		var left := Vector3.UP.cross(ahead)
		for s in ["Left", "Right"]:
			var m := 1.0 if s == "Left" else -1.0
			var hand := spine + ahead * .11 + left * m * .10 + Vector3.UP * (.09 if m > 0 else -.07)
			var elbow := spine - ahead * .05 + left * m * .55 + Vector3.DOWN * .12
			_reach(sk, s, into * hand, into * elbow)
			# the hand lies across her back instead of sticking out past her
			var b := sk.find_bone(s + "Hand")
			var out := sk.get_bone_global_pose(b).basis.y.normalized()
			var flat := (into.basis * (-left * m + Vector3.UP * .15 - ahead * .12)).normalized()
			_aim(sk, b, out, out.slerp(flat, amount))
		var head := sk.find_bone("Head")                           # and they look down at her
		var look := _ahead(sk, "Head")
		var there := (into * _bone_at(her, "Head") - sk.get_bone_global_pose(head).origin).normalized()
		_aim(sk, head, look, look.slerp((there + look * .6).normalized(), amount))

	func _bone_at(who: Node3D, bone: String) -> Vector3:
		var k := who.find_child("Skeleton3D", true, false) as Skeleton3D
		return k.global_transform * k.get_bone_global_pose(k.find_bone(bone)).origin

	## Two bones to a point, the elbow bending toward `pole`, mixed with the clip by `amount`.
	func _reach(sk: Skeleton3D, side: String, goal: Vector3, pole: Vector3) -> void:
		var b := [sk.find_bone(side + "Arm"), sk.find_bone(side + "ForeArm"), sk.find_bone(side + "Hand")]
		var a: Vector3 = sk.get_bone_global_pose(b[0]).origin
		var e: Vector3 = sk.get_bone_global_pose(b[1]).origin
		var w: Vector3 = sk.get_bone_global_pose(b[2]).origin
		goal = w.lerp(goal, amount)
		pole = e.lerp(pole, amount)
		var up := a.distance_to(e)
		var low := e.distance_to(w)
		var way := goal - a
		var d := clampf(way.length(), absf(up - low) * 1.05, (up + low) * .995)
		way = way.normalized()
		var x := (up * up - low * low + d * d) / (2 * d)
		var out := pole - a
		out = (out - way * out.dot(way)).normalized()
		var bend := a + way * x + out * sqrt(maxf(up * up - x * x, 0))
		_aim(sk, b[0], e - a, bend - a)
		var e2 := sk.get_bone_global_pose(b[1]).origin
		var w2 := sk.get_bone_global_pose(b[2]).origin
		_aim(sk, b[1], w2 - e2, a + way * d - e2)

	func _aim(sk: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
		var t := sk.get_bone_global_pose(bone)
		t.basis = Basis(Quaternion(from.normalized(), to.normalized())) * t.basis
		sk.set_bone_global_pose(bone, t)
