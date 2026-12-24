extends Node3D
## "Go here": a bouncing arrow with a few words over a thing and a pulsing ring on the floor in front of it.
## Bright on every floor in the game, and drawn over the furniture so nothing hides it.

var arrow: MeshInstance3D
var ring: MeshInstance3D
var words: Label3D
var _t := 0.0

func _ready() -> void:
	var tip := CylinderMesh.new()
	tip.top_radius = .30
	tip.bottom_radius = 0.0
	tip.height = .46
	tip.radial_segments = 4
	arrow = Look.mesh(self, tip, Vector3.ZERO, Ui.YELLOW, true, false)
	var torus := TorusMesh.new()
	torus.inner_radius = .60
	torus.outer_radius = .74
	ring = Look.mesh(self, torus, Vector3.ZERO, Ui.TEAL.lightened(.25), false, false)
	words = Look.label(self, "", Vector3.ZERO, 58, Ui.YELLOW)
	words.no_depth_test = true
	words.render_priority = 3
	words.outline_render_priority = 2
	visible = false

## `top` = where the arrow's tip hangs, `floor_at` = where to stand.
func point(top: Vector3, floor_at: Vector2, text: String) -> void:
	visible = true
	words.text = text
	set_meta("top", top)
	ring.position = Vector3(floor_at.x, .05, floor_at.y)

func _process(dt: float) -> void:
	if not visible or not has_meta("top"):
		return
	_t += dt
	var top: Vector3 = get_meta("top")
	var y := absf(sin(_t * 4.2)) * .16
	arrow.position = top + Vector3(0, .24 + y, 0)
	arrow.rotation.y = _t * 1.6
	words.position = top + Vector3(0, .78 + y, 0)
	ring.scale = Vector3.ONE * (1.0 + .10 * sin(_t * 5.0))
