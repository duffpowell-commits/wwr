extends Node3D
## A Meshy character on its real 24-bone humanoid skeleton, driven by real clips
## (models/<who>.glb + models/<who>_clips.res, see tools/bake_clips.gd).
## Faces -Z like the rest of the porch code; set rotation.y to turn it.

const BLEND := .12
const TURN_RATE := 16.0  ## rad/s: a half turn takes about a fifth of a second (no more one-frame snaps)
const RUN_FROM := 1.25   ## run once ground speed passes this x the walk clip's own speed (walk again under .85 of it)
## Crown-to-chin of each unit-scale model in metres (hair, hood and bun included), measured from
## front renders (tools/cast_shot.gd --heads). Duff's head is the yardstick for the whole cast.
const HEAD := {"duff": .344, "madison": .271, "brittany": .251}
const CLIP_HIPS := 89.614  ## hip height (cm) of the skeleton the shared clips were made on
## Duff's head in the game world (his model is fitted to DUFF height in porch.gd).
const DUFF_HEAD := .365

var skeleton: Skeleton3D
var player: AnimationPlayer
var current := ""
var idle_animation := "rig/idle"
var walk_animation := "rig/walking"
var run_animation := "rig/running"
var holding := ""      ## what he's got in his hands (models/held): he stands, walks, runs and swings with it
var react: Reaction    ## what hits do to him, on top of the clip
var locked := 0.0  ## seconds a one-shot keeps priority over locomotion
var who := ""
var ground := {}       ## clip -> metres a second its planted feet cover at speed 1 (measured from the clip)
var turn_target := 0.0
var turn_hold := 0.0   ## > 0 while turn_to steers the body

## No class_name: the main project parse-checks every .gd from its own root, where this folder is
## .gdignored, so a global class here would not resolve. porch.gd preloads this script instead.
## `clips` names the clip library (models/<clips>_clips.res) when it isn't the model's own: the hand-built
## cast (tools/cast) shares one library, fitted to each body's hip height.
static func make(parent: Node3D, who: String, height := 1.6, clips := "") -> Node3D:
	var actor = (load("res://rig_actor.gd") as GDScript).new()
	actor.name = who.get_file().capitalize()
	parent.add_child(actor)
	var body: Node3D = (load("res://models/%s.glb" % who) as PackedScene).instantiate()
	return actor.dress(body, who, height, clips)

## Take a loaded body (a GLB scene on the cast's 24 bones), size it, give it its clips and stand it in idle.
func dress(body: Node3D, name_: String, height: float, clips := "") -> Node3D:
	var actor = self
	who = name_
	body.rotation.y = PI  # glTF faces +Z
	actor.add_child(body)
	actor.skeleton = body.find_child("Skeleton3D", true, false)
	var top: float = actor.skeleton.get_bone_global_rest(actor.skeleton.find_bone("Head")).origin.y
	body.scale = Vector3.ONE * (height / ((top + 14.0) * .01))  # head bone sits ~14 cm under the crown
	actor.player = body.find_child("AnimationPlayer", true, false)
	var lib: AnimationLibrary = load("res://models/%s_clips.res" % (clips if clips != "" else who))
	actor.player.add_animation_library("rig", _fitted(lib, clips, actor.skeleton) if clips != "" else lib)
	actor.player.playback_default_blend_time = BLEND
	actor.react = Reaction.on(actor.skeleton)
	for mesh in body.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for clip in ["walking", "running"]:
		actor.ground[clip] = actor._ground_speed(clip)
	actor.play("idle")
	actor.player.seek(0, true)  # pose him now: the title pauses the tree before the first frame (it showed a T-pose)
	return actor

## A shared library with its position tracks moved onto this skeleton: hips at this body's height, thigh
## sockets where this body has them (the clips' own would pull every pelvis to one width). Cached per shape.
static var _fits := {}
static func _fitted(lib: AnimationLibrary, name_: String, sk: Skeleton3D) -> AnimationLibrary:
	var hips := sk.get_bone_rest(sk.find_bone("Hips")).origin
	var leg := sk.get_bone_rest(sk.find_bone("LeftUpLeg")).origin
	var key := "%s|%.2f|%.2f" % [name_, hips.y, leg.x]
	if _fits.has(key):
		return _fits[key]
	var out := AnimationLibrary.new()
	for clip in lib.get_animation_list():
		var a: Animation = lib.get_animation(clip).duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			if not str(a.track_get_path(t)).ends_with(":Hips"):
				a.remove_track(t)
				continue
			for k in a.track_get_key_count(t):
				var at: Vector3 = a.track_get_key_value(t, k)
				if clip == "ko":  # the clip has him a metre back from its first frame. He gets there on the way down
					var gone := smoothstep(0.0, a.length * .4, a.track_get_key_time(t, k))
					at = Vector3(at.x * gone, at.y, at.z * gone)
				a.track_set_key_value(t, k, at * (hips.y / CLIP_HIPS))
		out.add_animation(clip, a)
	if out.has_animation("flyup"):
		out.add_animation("getup", GetUp.clip(out, sk))
	_fits[key] = out
	return out

func _process(delta: float) -> void:
	locked = maxf(0, locked - delta)
	if turn_hold > 0:
		turn_hold -= delta
		var gap := wrapf(turn_target - rotation.y, -PI, PI)
		rotation.y += clampf(gap, -TURN_RATE * delta, TURN_RATE * delta)

## Turn (not snap) to face `yaw`. Call it every frame while the body should be steering; a direct
## rotation.y set (a homing punch, a throw) still snaps, and wins once the calls stop.
## Face `yaw` at once (aim, dash, a door): also drops any turn still in progress, so it doesn't swing back.
func face(yaw: float) -> void:
	rotation.y = yaw
	turn_target = yaw
	turn_hold = 0.0

func turn_to(yaw: float) -> void:
	turn_target = yaw
	turn_hold = .2

## Walk / run at `speed` m/s of real ground movement: the clip runs exactly as fast as the body moves,
## so the planted foot stays put (no skating). Walk or run is picked by speed, with a little hysteresis.
func move_at(speed: float) -> void:
	if locked > 0 or current == "ko":
		return
	var walk: float = ground.get("walking", 1.3)
	var clip := "idle"
	if speed > walk * RUN_FROM or (current == "running" and speed > walk * RUN_FROM * .85):
		clip = "running"
	elif speed > .12:
		clip = "walking"
	play(clip)
	player.speed_scale = clampf(speed / ground.get(clip, 1.0), .45, 1.8) if clip != "idle" else 1.0

## The same by which way he's really going (metres a second, across the floor): forwards, backing off, or sideways with his eyes on somebody.
func move_by(over: Vector3) -> void:
	if side_speed <= 0 or over.length() < .12:
		move_at(over.length())
		return
	var ahead := over.dot(-global_basis.z.normalized())
	var left := over.dot(-global_basis.x.normalized())
	if absf(left) > absf(ahead):
		if locked > 0 or current == "ko":
			return
		_sidestep()
		play("side")
		player.speed_scale = clampf(over.length() / side_speed, .45, 2.2) * signf(left)
	else:
		move_at(over.length())
		if ahead < 0 and current in ["walking", "running"]:
			if current == "running":
				play("walking")
			player.speed_scale = -clampf(over.length() / ground.get("walking", 1.0), .45, 2.2)

## His own arms on the side-step's legs, made the first time he needs it.
var _own_side := false
func _sidestep() -> void:
	if _own_side or guarding:
		return
	_own_side = true
	var walk := player.get_animation(walk_animation)
	var lib: AnimationLibrary = AnimationLibrary.new()
	var clip: Animation = player.get_animation("fight/side").duplicate(true)
	for t in clip.get_track_count():
		var bone := str(clip.track_get_path(t).get_concatenated_subnames())
		if clip.track_get_type(t) != Animation.TYPE_ROTATION_3D or bone == "Hips" or bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe"):
			continue
		var from := walk.find_track(clip.track_get_path(t), Animation.TYPE_ROTATION_3D)
		if from >= 0:
			for k in clip.track_get_key_count(t):
				clip.track_set_key_value(t, k, walk.rotation_track_interpolate(from, 0.0))
	lib.add_animation("side", clip)
	player.add_animation_library("mine", lib)

## Fists up, for as long as he's covering: he stands and walks like that.
var guarding := false
func cover(up: bool) -> void:
	if up == guarding:
		return
	guarding = up
	_stand_as()
	if current in ["idle", "walking", "running", "side"]:
		play("idle", true)

## How fast a clip's planted foot slides back under the body (m/s at speed 1, world units): the
## ground speed the clip was animated for. Measured once from the real clip, so any new body is right.
func _ground_speed(clip: String) -> float:
	if not has_clip(clip):
		return 1.0
	var anim := player.get_animation("rig/" + clip)
	var feet := [skeleton.find_bone("LeftFoot"), skeleton.find_bone("RightFoot")]
	var steps := 48
	var at := []
	var to_actor := Transform3D.IDENTITY  # skeleton space -> this actor's space (works before it is in the tree)
	var node: Node = skeleton
	while node != self:
		to_actor = (node as Node3D).transform * to_actor
		node = node.get_parent()
	player.play("rig/" + clip, 0)
	for i in steps + 1:
		player.seek(anim.length * i / steps, true)
		var pair := []
		for foot in feet:
			pair.append(to_actor * skeleton.get_bone_global_pose(foot).origin)
		at.append(pair)
	var low := INF
	for pair in at:
		low = minf(low, minf(pair[0].y, pair[1].y))
	var total := 0.0
	var count := 0
	for i in steps:
		for f in 2:
			var a: Vector3 = at[i][f]
			var b: Vector3 = at[i + 1][f]
			if a.y < low + .03 and b.y < low + .03:  # this foot is planted: it slides back at ground speed
				total += Vector2(b.x - a.x, b.z - a.z).length()
				count += 1
	player.stop()
	return total / (count * anim.length / steps) if count > 0 else 1.0

## Locomotion picks idle / walk / run from 0..1 pace unless a one-shot is still playing.
func move(pace: float) -> void:
	if locked > 0 or current == "ko":
		return
	var clip := "idle"
	if pace > .62:
		clip = "running"
	elif pace > .08:
		clip = "walking"
	play(clip)
	if clip != "idle":
		player.speed_scale = clampf(pace / (.95 if clip == "running" else .5), .6, 1.4)
	else:
		player.speed_scale = 1.0

## Play a one-shot squeezed into `seconds` of game time (the gameplay timing wins).
func strike(clip: String, seconds := 0.0) -> void:
	var length := player.get_animation(named(clip)).length
	player.speed_scale = length / seconds if seconds > 0 else 1.0
	locked = seconds if seconds > 0 else length
	play(clip, true)

## Freeze on one moment of a clip (a guard: the jab's fists-up start) until the next play or move.
func hold(clip: String, at: float) -> void:
	player.play(named(clip), 0.0)  # no blend: at speed 0 it would never finish
	player.seek(at, true)
	player.speed_scale = 0.0
	current = "hold:" + clip

## Add a scene-specific idle on this actor only. The rig resource keeps all
## original clips and the alias lets movement return to the scene idle.
func use_scene_idle(animation: Animation, library: StringName) -> void:
	if animation == null:
		return
	var local := AnimationLibrary.new()
	local.add_animation("idle", animation)
	if player.add_animation_library(library, local) != OK:
		return
	idle_animation = "%s/idle" % library
	if current == "idle":
		play("idle", true)

## His own idle, and his own walk if he has one (models/idles, baked from tools/idles/cast.json).
func use_manner(manner: AnimationLibrary) -> void:
	if player.add_animation_library("own", manner) != OK:
		return
	idle_animation = "own/idle"
	if manner.has_animation("walking"):
		walk_animation = "own/walking"
	if current == "idle":
		play("idle", true)
		player.seek(randf() * player.current_animation_length)  # two of the same man aren't in step

## Something in his hands: he stands, walks, runs and swings with it (models/held, baked from tools/held/held.json), and `thing` hangs from his
## right hand just where it was posed. "" and he's empty-handed again; whatever clip he's in the middle of, he finishes.
func arm(kind: String, thing: Node3D = null) -> void:
	if kind == holding and thing == null:
		return
	holding = kind
	if kind != "":
		var lib: AnimationLibrary = load("res://models/held/%s.res" % kind)
		if not player.has_animation_library(kind):
			player.add_animation_library(kind, lib)
		if thing:
			var socket := BoneAttachment3D.new()
			socket.bone_name = "RightHand"
			skeleton.add_child(socket)
			socket.add_child(thing)
			thing.transform = lib.get_meta("hang")
			thing.scale = Vector3.ONE * float(lib.get_meta("metre"))
	_stand_as()
	if current in ["idle", "walking", "running"]:
		play(current, true)

## Fists up beat what's in his hands, and that beats his own. His own are put by when the first of them goes on, and come back with the last one off.
var _own := []
func _stand_as() -> void:
	if _own.is_empty():
		_own = [idle_animation, walk_animation, run_animation]
	var now: Array = _own
	if guarding:
		now = ["fight/guard", "fight/guard_walk", "fight/guard_walk"]
	elif holding != "":
		now = [holding + "/idle", holding + "/walking", holding + "/running"]
	idle_animation = now[0]
	walk_animation = now[1]
	run_animation = now[2]
	if not guarding and holding == "":
		_own = []

## Where what he's holding is when he stands still with it, from where he stands.
func carried_at() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * (player.get_animation_library(holding).get_meta("at") as Transform3D)

## How he fights: the moves his own clips haven't got (models/fight, baked from tools/fight/moves.json). One with an old name takes its place.
var lands := {}        ## when each blow gets there (seconds of its clip)
var side_speed := 0.0  ## metres a second the side-step was made for
func learn(moves: AnimationLibrary, shared := "") -> void:
	if player.has_animation_library("fight"):
		return
	lands = moves.get_meta("lands")
	player.add_animation_library("fight", _fitted(moves, shared, skeleton) if shared != "" else moves)
	if moves.has_meta("side"):
		side_speed = moves.get_meta("side") * skeleton.global_basis.get_scale().x * 100.0

## Which animation a clip's name means for him right now.
func named(clip: String) -> String:
	if clip in ["swing", "smash"]:
		return "%s/%s" % [holding, clip]
	if clip == "side" and _own_side and not guarding:
		return "mine/side"
	return {"idle": idle_animation, "walking": walk_animation, "running": run_animation}.get(clip, ("fight/" if player.has_animation("fight/" + clip) else "rig/") + clip)

func play(clip: String, restart := false) -> void:
	if clip == current and not restart:
		return
	current = clip
	player.play(named(clip), BLEND if clip != "ko" else .06)
	if restart:
		player.seek(0, true)

func has_clip(clip: String) -> bool:
	return player.has_animation("rig/" + clip) or player.has_animation("fight/" + clip)

## Something held against a bone (the pirate's parcel).
func attach(bone: String, node: Node3D, offset: Transform3D) -> void:
	var socket := BoneAttachment3D.new()
	socket.bone_name = bone
	skeleton.add_child(socket)
	var holder := Node3D.new()
	socket.add_child(holder)
	holder.transform = offset
	holder.scale = Vector3.ONE / skeleton.get_parent().global_transform.basis.get_scale()
	node.reparent(holder, false)

## Scale the whole body so its head is Duff's size (height follows the character's proportions).
func fit_body_to_head(head := DUFF_HEAD) -> void:
	var body := get_child(0) as Node3D
	body.scale = Vector3.ONE * (head / HEAD.get(who, head))

## Keep the body's height but scale just the head bone so the head is Duff's size.
## Meshy clips carry no scale tracks, so the bone scale stays put while clips play.
func fit_head_bone(head := DUFF_HEAD) -> void:
	var body := get_child(0) as Node3D
	var now: float = HEAD.get(who, head) * body.scale.y
	var bone := skeleton.find_bone("Head")
	skeleton.set_bone_pose_scale(bone, Vector3.ONE * (head / now))
