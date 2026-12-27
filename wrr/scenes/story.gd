extends Control
## A run of comic cards ("pages") over a coloured backdrop, then the next screen.
## data: pages [{title, body, color?, backdrop?}], next (scene), next_data, music, on_done (Callable, optional),
## backdrop: the picture behind them (Backdrops); a page's own takes over from there on. Without one: the dark dots.

var main: Node
var data := {}
var _i := 0
var root: Control
var back: Control

func _ready() -> void:
	back = Ui.layer(self, 0)
	var bg := ColorRect.new()
	bg.color = data.get("bg", Color(.13, .1, .17))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(bg)
	_dots(bg)
	Backdrops.show(back, _picture())
	root = Ui.layer(self)
	root.set_meta("dim", .20)
	if data.has("music"):
		Game.music(data.music)
	await get_tree().process_frame
	_page()

## The picture it is given, or the one its own first page says. Failing both, the fight it leads into: its title is on the card.
func _picture() -> String:
	if data.has("backdrop"):
		return data.backdrop
	var pages: Array = data.get("pages", [])
	if pages.is_empty():
		return ""
	if pages[0].has("backdrop"):
		return pages[0].backdrop
	for enc in Encounters.LIST:
		if Encounters.LIST[enc].title == pages[0].get("title", ""):
			return Backdrops.for_fight(enc)
	return ""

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
	if p.has("backdrop"):
		Backdrops.show(back, p.backdrop)
	Ui.card(root, p.get("title", ""), p.get("body", ""), [[p.get("button", "NEXT"), _page]],
		p.get("color", Ui.RED), p.get("who", ""), p.get("scroll_body", false))
