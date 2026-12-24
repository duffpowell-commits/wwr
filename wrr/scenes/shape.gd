extends Node3D
## Between rounds: Duff in the ring, straightening up while you watch. What the night has done for him, in his own back
## and in three bars.

const BARS := [["FEET", "pace"], ["FISTS", "strength"], ["BACK", "slouch"]]
const TOOK := 1.4

var main: Node
var data := {}
var duff: Node3D
var ui: Control
var bars: Control
var was: Dictionary
var now: Dictionary
var t := -.7
var stamped := false

func _ready() -> void:
	var level := Game.level()
	was = Night.shape(level - 1)
	now = Night.shape(level)
	GymSet.build(self)
	duff = Art.duff(self, level - 1, 3.0)
	duff.position = Vector3(-.95, GymSet.FLOOR, .3)
	duff.face(PI + 1.05)  # side on, so his back's what you see
	var sonny := Art.actor(self, "sonny", 3.0)
	sonny.position = Vector3(-2.7, GymSet.FLOOR, -.9)
	sonny.face(PI + 1.0)
	var cam := Camera3D.new()
	cam.fov = 36
	cam.position = Vector3(0, 1.7, 4.9)
	add_child(cam)
	cam.look_at(Vector3(0, 1.38, 0))
	ui = Ui.layer(self)
	bars = Control.new()
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(_draw_bars)
	ui.add_child(bars)
	Game.music("mus_edm_kitchen")
	Game.sfx("whoosh")

## 0 as he was, 1 as he is.
func _k() -> float:
	return ease(clampf(t / TOOK, 0, 1), .35)

func _process(dt: float) -> void:
	t += dt
	var p: Posture = duff.get_meta("posture")
	p.slouch = lerpf(was.slouch, now.slouch, _k())
	p.belly = lerpf(was.belly, now.belly, _k())
	bars.queue_redraw()
	if t >= TOOK and not stamped:
		stamped = true
		Game.sfx("achievement")
		duff.strike("jab", .5)
		_done()

func _done() -> void:
	var next: String = ["", "ROUND TWO", "ROUND THREE", "GO SEE WHO IT IS"][Game.level()]
	var stamp := Ui.label(ui, now.name, 72, Ui.YELLOW, 20)
	stamp.rotation_degrees = -4
	stamp.position = Vector2(ui.size.x * .52, 46)
	stamp.pivot_offset = stamp.get_combined_minimum_size() / 2
	stamp.scale = Vector2.ONE * 2.2
	create_tween().tween_property(stamp, "scale", Vector2.ONE, .16)
	var line := Ui.label(ui, Game.line("shape/%d" % Game.level()), 22, Color.WHITE, 9)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(ui.size.x * .42, 0)
	line.set_deferred("size", line.custom_minimum_size)
	line.position = Vector2(ui.size.x * .52, 306)
	var b := Ui.button(ui, next, main.night_goes_on, Ui.RED, 28)
	b.position = Vector2(ui.size.x * .52, ui.size.y - 88)

func _draw_bars() -> void:
	var at := Vector2(ui.size.x * .52, 152)
	for i in BARS.size():
		var old := _share(BARS[i][1], was)
		var full := lerpf(old, _share(BARS[i][1], now), _k())
		var r := Rect2(at + Vector2(110, i * 50), Vector2(ui.size.x * .42 - 110, 32))
		bars.draw_string_outline(Ui.FONT, r.position + Vector2(-110, 27), BARS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 9, Ui.INK)
		bars.draw_string(Ui.FONT, r.position + Vector2(-110, 27), BARS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
		bars.draw_rect(r.grow(5), Ui.INK)
		bars.draw_rect(r, Color(.25, .2, .25))
		bars.draw_rect(Rect2(r.position, Vector2(r.size.x * full, r.size.y)), Ui.GREEN)
		bars.draw_rect(Rect2(r.position, Vector2(r.size.x * old, r.size.y)), Ui.YELLOW)

## How much of the bar a shape fills: from the way he came in tonight to the best he gets.
static func _share(what: String, s: Dictionary) -> float:
	var lo: float = Night.SHAPES[0][what]
	var hi: float = Night.SHAPES[-1][what]
	return .14 + .86 * (float(s[what]) - lo) / (hi - lo)
