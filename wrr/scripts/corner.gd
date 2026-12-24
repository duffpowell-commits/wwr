class_name Corner
extends Node3D
## Brittany in Duff's corner at The Pit (The League). She brought a stool and a juice box, like her page says. She throws the
## big ones with him, ducks when he's hit and lets it all out when somebody goes down. Only to look at: she's outside the
## rope, takes no hits and gives nothing.

const SPOT := Vector3(-.95, 0, -3.86)  ## behind the rope, in front of the crowd: past the end of the floor anybody fights on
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
			_do("taunt", 1.9, true)
		"hit":
			if p.size() == 3 and int(p[2]) >= 15:
				_do("jab", .55)
		"duff_hurt":
			_do("dodge", .7)
		"lose":
			_do("flail", 1.2, true)

func _do(clip: String, seconds: float, whatever := false) -> void:
	if _busy > 0 and not whatever:
		return
	_busy = seconds + .4
	her.strike(clip, seconds)
