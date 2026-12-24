class_name RedRightHand
extends Node3D
## Duff's special: he drops with his fist at his hip and it catches, comes in behind it, stops dead on the man, and settles.
## The clip is tools/bake_red_right_hand.gd's (28 frames at 30). This plays it by the fight's own clock and carries the fire:
## the flame on his fist, the streak it leaves in the dash, and the burst where it lands. All of it red: no yellow anywhere.

const CLIP := "red_right_hand"
const HIT := Tune.FINISH_TIME * .65  ## when the fight lands it (fight_rules.gd)
const COIL := .45       ## seconds he's down on his fist before the dash
const BACK := 1.8       ## he drops back to this far off if the man's closer,
const REACH := 1.3      ## and the dash stops this far off: an arm's length
## second into the move -> frame of the clip. The coil holds while the fire takes, then the dash, the stop and the way out
## run at the clip's own speed or near it.
const BEATS := [[0.0, 0.0], [.24, 5.6], [COIL, 6.0], [HIT, 14.0], [HIT + .135, 18.0], [Tune.FINISH_TIME, 28.0]]
const FLAME := .72        ## metres across the flame's card: the fire on it is about one and a half fists
const STREAK_FOR := .16   ## seconds the streak hangs behind him
const BURST_FOR := .30

const SHADER := preload("res://shaders/fist_flame.gdshader")

var duff: Node3D
var fire: MeshInstance3D
var streak: MeshInstance3D
var burst: MeshInstance3D
var trail: Array = []  ## [where his fist was, seconds ago]
var burst_age := -1.0
var at := 0.0          ## seconds into the move
var far := REACH
var _landing := false

## `far`: how far off the man is as it starts.
static func start(parent: Node3D, who: Node3D, far := REACH) -> RedRightHand:
	var r := RedRightHand.new()
	r.far = far
	r.name = "RedRightHand"
	parent.add_child(r)
	r.duff = who
	r.fire = r._card(FLAME)
	r.streak = MeshInstance3D.new()
	r.streak.mesh = ImmediateMesh.new()
	r.streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(r.streak)
	r.step(0.0, 0.0)
	return r

func _card(size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("seed", randf() * 20.0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

static func frame_at(seconds: float) -> float:
	for i in BEATS.size() - 1:
		if seconds <= BEATS[i + 1][0]:
			return lerpf(BEATS[i][1], BEATS[i + 1][1], (seconds - BEATS[i][0]) / (BEATS[i + 1][0] - BEATS[i][0]))
	return BEATS[-1][1]

## How far ahead of his spot in the fight he's drawn: back for the coil, in for the punch, and home again as he straightens
## up. Only the picture moves. The fight (fight_rules.gd) has him where he was, so who he reaches and who reaches him is as
## it always was.
static func travel(seconds: float, far_off: float) -> float:
	var back := -maxf(BACK - far_off, 0.0)
	var there := far_off - REACH
	if seconds <= COIL:
		return back * smoothstep(0.0, COIL * .6, seconds)
	if seconds <= HIT + .135:
		return lerpf(back, there, ease(clampf((seconds - COIL) / (HIT - COIL), 0, 1), .7))
	return there * (1.0 - smoothstep(HIT + .135, Tune.FINISH_TIME, seconds))

func fist() -> Vector3:
	var sk: Skeleton3D = duff.skeleton
	return sk.global_transform * (sk.get_bone_global_pose(sk.find_bone("RightHand")) * Vector3(0, 9, 0))

## What to draw for this moment of the fight. The frame the punch lands on is always drawn at contact, even when a slow phone
## jumps straight past the stop and into the way out.
func moment(seconds: float) -> float:
	return HIT if _landing else seconds

## `seconds` into the move, by the fight's clock. `dt` is what has gone by for the fire.
func step(seconds: float, dt: float) -> void:
	at = seconds
	var frame := frame_at(at)
	duff.locked = maxf(duff.locked, .05)  # nothing else picks his clip until this is over
	duff.hold(CLIP, frame / 30.0)
	duff.skeleton.force_update_all_bone_transforms()
	var cam := get_viewport().get_camera_3d()
	var here := fist()
	var to_cam := (cam.global_position - here).normalized() if cam else Vector3.BACK
	var lit := smoothstep(1.0, 6.0, frame) * (1.0 - smoothstep(20.0, 26.0, frame))
	fire.visible = lit > .02
	fire.global_position = here + to_cam * .12 + Vector3(0, FLAME * .17, 0)
	var mat: ShaderMaterial = fire.material_override
	mat.set_shader_parameter("grow", lit * (1.0 + .18 * smoothstep(12.0, 14.0, frame)))
	var fast := smoothstep(6.0, 9.0, frame) * (1.0 - smoothstep(14.0, 17.0, frame))
	var ahead: Vector3 = -duff.global_transform.basis.z
	var side := ahead.dot(cam.global_transform.basis.x) if cam else 1.0
	mat.set_shader_parameter("lean", Vector2(-side * .75 * fast, 0))
	for p in trail:
		p[1] += dt
	trail = trail.filter(func(p): return p[1] < STREAK_FOR)
	if frame > 6.5 and frame < 17.0 and dt > 0:
		trail.push_front([here - to_cam * .22, 0.0])  # behind his arm, so it never covers the ink on it
	_draw_streak(cam)
	if _landing:
		_landing = false
		_open(here, to_cam)
	elif burst_age >= 0:
		burst_age += dt / BURST_FOR
		burst.visible = burst_age < 1
		(burst.material_override as ShaderMaterial).set_shader_parameter("age", minf(burst_age, 1))

## It lands. The burst opens in the next step, once he's drawn where the punch really got to: on a slow frame his hand is
## still half a dash behind when the fight says so.
func land() -> void:
	_landing = true

func _open(where: Vector3, to_cam: Vector3) -> void:
	burst = _card(2.1)
	(burst.material_override as ShaderMaterial).set_shader_parameter("ring", true)
	burst.global_position = where + to_cam * .3
	burst_age = 0.0

## Two flat bands, crimson with a red-orange heart, that narrow to nothing where he came from.
func _draw_streak(cam: Camera3D) -> void:
	var im: ImmediateMesh = streak.mesh
	im.clear_surfaces()
	if trail.size() < 2 or cam == null:
		return
	for band in [[.17, Color(.545, .039, .102), 0.0], [.075, Color(1.0, .231, .122), .02]]:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _flat(band[1]))
		for i in trail.size():
			var u := float(i) / (trail.size() - 1)
			var along: Vector3 = (trail[maxi(i - 1, 0)][0] - trail[mini(i + 1, trail.size() - 1)][0])
			var look := (cam.global_position - trail[i][0] as Vector3).normalized()
			var across := along.cross(look).normalized() * float(band[0]) * (1.0 - u)
			var p: Vector3 = trail[i][0] + look * float(band[2])
			im.surface_add_vertex(streak.to_local(p + across))
			im.surface_add_vertex(streak.to_local(p - across))
		im.surface_end()

static var _flats := {}
static func _flat(c: Color) -> StandardMaterial3D:
	if not _flats.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = c
		_flats[c] = m
	return _flats[c]
