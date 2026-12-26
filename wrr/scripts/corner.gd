class_name Corner
extends Node3D
## Brittany in Duff's corner at The Pit (The League). She brought a stool and a juice box, like her page says. She throws the
## big ones with him, ducks when he's hit and lets it all out when somebody goes down. Only to look at: she's outside the
## rope, takes no hits and gives nothing.

const SPOT := Vector3(-.95, 0, -3.86)  ## behind the rope, in front of the crowd: past the end of the floor anybody fights on
const HOP := .34                       ## how high she jumps when a man goes down: her arms alone don't read on a phone (Vig, Dec 24)
const ROOM := 1.35                     ## the crowd leaves her this much on either side (scripts/places.gd)

var her: Node3D
var _busy := 0.0  ## seconds until she'll react to the next small thing. Somebody going down always counts

static func stand(parent: Node3D) -> Corner:
	var c := Corner.new()
	c.name = "Corner"
	c.position = SPOT
	parent.add_child(c)
	Look.model(c, "res://models/props/dojo/corner-stool.glb", Vector3(-.75, 0, .02), 20, 1.0, {"leather": Color(.44, .13, .11), "chrome": Color(.42, .44, .48), "leatherBlack": Color(.16, .14, .17)})
	c.her = Art.actor(c, "brittany", 3.0)
	c.her.use_scene_idle(preload("res://models/fight/brittany_corner_idle.tres"), &"corner")
	c.her.player.seek(1.3, true)
	var juice := juice_box()
	c.add_child(juice)
	c.her.attach("RightHand", juice, Transform3D(Basis.IDENTITY, Vector3(0, 9, 3)))
	return c

static func juice_box() -> Node3D:
	var j := Node3D.new()
	Look.box(j, Vector3(.12, .18, .08), Vector3.ZERO, Color(.96, .55, .16), false)  # no ink: it's inside her hand's own line
	Look.box(j, Vector3(.124, .06, .084), Vector3(0, .01, 0), Color(.97, .93, .84), false)
	Look.cyl(j, .01, .10, Vector3(.03, .13, 0), Color(.97, .93, .84), false)
	return j

func _process(dt: float) -> void:
	_busy = maxf(0, _busy - dt)
	if her.locked <= 0:
		her.play("idle")
		her.player.speed_scale = 1.0

## Her eyes stay on him.
func watch(at: Vector3) -> void:
	var to := at - global_position
	her.turn_to(atan2(-to.x, -maxf(to.z, 1.2)))  # never so far round that she turns her back on the camera

func react(event: String) -> void:
	var p := event.split(":")
	match p[0]:
		"ko", "finisher_hit":
			_cheer(3)
		"hit":
			if p.size() == 3 and int(p[2]) >= 15:
				_do("jab", .55)
		"duff_hurt":
			_do("dodge", .7)
		"lose":
			_do("flail", 1.2, true)

## Both arms up, jumping on the spot. The "taunt" clip was too small to see from across the ring.
var _jump: Tween
var _arms: ArmsUp
func _cheer(times: int) -> void:
	_busy = times * .38 + .6
	her.locked = 0.0
	if _arms == null:
		_arms = ArmsUp.new()
		her.skeleton.add_child(_arms)
	if _jump:
		_jump.kill()
	_jump = create_tween()
	_jump.tween_property(_arms, "amount", 1.0, .12)
	for i in times:
		_jump.tween_property(her, "position:y", HOP, .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_jump.tween_property(her, "position:y", 0.0, .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_jump.tween_interval(.06)
	_jump.tween_property(_arms, "amount", 0.0, .3)

func cheering() -> bool:
	return _arms != null and _arms.amount > .5

## Arms straight up and a little out, laid over whatever clip she's in (the cast has no cheer).
class ArmsUp extends SkeletonModifier3D:
	var amount := 0.0

	func _process_modification_with_delta(_dt: float) -> void:
		var sk := get_skeleton()
		if sk == null or amount <= .001:
			return
		var across := sk.get_bone_global_pose(sk.find_bone("LeftArm")).origin - sk.get_bone_global_pose(sk.find_bone("RightArm")).origin
		across = Vector3(across.x, 0, across.z).normalized()
		for side in ["Left", "Right"]:
			var out: Vector3 = across * (.42 if side == "Left" else -.42)
			for pair in [["Arm", "ForeArm", 1.0], ["ForeArm", "Hand", .35]]:
				var bone := sk.find_bone(side + pair[0])
				var pose := sk.get_bone_global_pose(bone)
				var now := (sk.get_bone_global_pose(sk.find_bone(side + pair[1])).origin - pose.origin).normalized()
				var turn := Quaternion.IDENTITY.slerp(Quaternion(now, (Vector3.UP + out * pair[2]).normalized()), amount)
				sk.set_bone_global_pose(bone, Transform3D(Basis(turn) * pose.basis, pose.origin))

func _do(clip: String, seconds: float, whatever := false) -> void:
	if _busy > 0 and not whatever:
		return
	_busy = seconds + .4
	her.strike(clip, seconds)
