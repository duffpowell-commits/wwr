extends Control
## A run of comic cards ("pages") over a coloured backdrop, then the next screen.
## data: pages [{title, body, color?}], next (scene), next_data, music, on_done (Callable, optional)

var main: Node
var data := {}
var _i := 0
var root: Control

func _ready() -> void:
	var back := Ui.layer(self, 0)
	var bg := ColorRect.new()
	bg.color = data.get("bg", Color(.13, .1, .17))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(bg)
	_dots(bg)
	root = Ui.layer(self)
	if data.has("music"):
		Game.music(data.music)
	await get_tree().process_frame
	_page()

## Halftone dots behind the cards: comic print texture.
func _dots(bg: ColorRect) -> void:
	var d := Control.new()
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.draw.connect(func():
		var s := d.size
		for y in range(0, int(s.y) + 30, 30):
			for x in range(0, int(s.x) + 30, 30):
				d.draw_circle(Vector2(x + (15 if (y / 30) % 2 else 0), y), 4.0, Color(1, 1, 1, .05)))
	bg.add_child(d)

func _page() -> void:
	var pages: Array = data.get("pages", [])
	if _i >= pages.size():
		if data.has("on_done"):
			data.on_done.call()
		if data.has("next"):
			main.goto(data.next, data.get("next_data", {}))
		elif data.get("advance", false):
			main.advance()
		return
	var p: Dictionary = pages[_i]
	_i += 1
	Ui.card(root, p.get("title", ""), p.get("body", ""), [[p.get("button", "NEXT"), _page]], p.get("color", Ui.RED), p.get("who", ""))
