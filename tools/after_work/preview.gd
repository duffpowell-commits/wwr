extends Control
## Explicitly launched preview; production entry point is untouched.
const Evening = preload("evening.gd")
const Art = preload("res://scripts/art.gd")
const UI = preload("res://scripts/ui_style.gd")
const IDS := ["eat", "rest", "bill", "social", "chores"]
var loop = Evening.new()
var storage_path := Evening.SAVE
var controls := {}
var status := ""
var background: Texture2D
var actor: Texture2D
func _ready() -> void:
	UI.install()
	background = Art.tex("bg_living_night")
	actor = Art.tex("duff_home")
	loop.resume(storage_path)
	for i in IDS.size():
		var id: String = IDS[i]
		var btn := make_button(id, Rect2(244 + (i % 2) * 192, 92 + (i / 2) * 66, 182, 58), UI.BTN_ALT)
		btn.pressed.connect(_choose.bind(id))
	var done := make_button("finish", Rect2(436, 224, 182, 58), UI.BTN_MAIN)
	done.pressed.connect(_finish)
	var reset := make_button("reset", Rect2(244, 312, 182, 44), UI.BTN_EXIT)
	reset.pressed.connect(_reset)
	refresh()
func make_button(id: String, rect: Rect2, color: Color) -> Button:
	var b := Button.new()
	b.name = id
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_override("font", UI.body)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", UI.CREAM)
	b.add_theme_color_override("font_disabled_color", Color("#bcb1a6"))
	for pair in [["normal", color], ["hover", color.lightened(.15)], ["pressed", color.darkened(.18)], ["disabled", Color("#403c42")], ["focus", Color.TRANSPARENT]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = pair[1]
		sb.set_corner_radius_all(7)
		sb.set_border_width_all(2)
		sb.border_color = UI.GOLD if pair[0] == "focus" else Color("#b69359")
		b.add_theme_stylebox_override(pair[0], sb)
	add_child(b)
	controls[id] = b
	return b
func _choose(id: String) -> void:
	if loop.choose(id):
		status = "Saved" if loop.save(storage_path) else "Save unavailable"
		refresh()
func _finish() -> void:
	loop.finish()
	status = "Saved" if loop.save(storage_path) else "Save unavailable"
	refresh()
func _reset() -> void:
	loop.reset(storage_path)
	status = "Preview reset"
	refresh()
func refresh() -> void:
	var s: Dictionary = loop.state
	for id in IDS:
		var a: Dictionary = loop.action(id)
		var b: Button = controls[id]
		var reason: String = loop.reason(id)
		b.visible = not s.finished
		b.disabled = not reason.is_empty()
		var effects: String = "%+d energy" % a.energy if a.energy else ""
		if a.relationship: effects += (" / " if effects != "" else "") + "%+d rapport" % a.relationship
		if id == "bill": effects = "Clears shoe bill"
		if id == "chores": effects = "-10 energy / +5 rapport"
		b.text = "%s\n%d min   $%d\n%s" % [a.title, a.minutes, a.cash, reason if reason != "" else effects]
	controls.finish.visible = not s.finished
	controls.finish.text = "End evening\nUnused time = more rest\nSee tomorrow"
	controls.reset.text = "Replay evening" if s.finished else "Reset preview"
	queue_redraw()
func _draw() -> void:
	if not background or not actor: return
	var s: Dictionary = loop.state
	var morning: bool = s.finished
	var scene := Art.tex("bg_bedroom") if morning else background
	if not morning and not s.choices.is_empty() and s.choices.back() == "social":
		scene = Art.tex("bg_symphony_street")
	draw_texture_rect(scene, Rect2(0, 0, 640, 360), false)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.06, 0.04, 0.04, .38))
	UI.box(self, Rect2(8, 8, 624, 70), Color("#26211f", .96), 8)
	UI.label(self, Vector2(20, 30), "NEXT MORNING" if morning else "AFTER WORK", 23, UI.CREAM)
	var clock := Evening.START + Evening.WINDOW - int(s.minutes)
	var when := "7:00 AM" if morning else "%d:%02d PM  |  %d min left" % [int(clock / 60) - 12, clock % 60, s.minutes]
	UI.label(self, Vector2(330, 29), "DAY %d   •   %s" % [s.day, when], 13, UI.GOLD)
	UI.label(self, Vector2(20, 57), "Cash $%d   |   Energy %d/100   |   Neighbor rapport %d/100" % [s.cash, s.energy, s.relationship], 14, UI.CREAM)
	UI.box(self, Rect2(8, 88, 226, 262), Color("#292421", .92), 9)
	UI.label(self, Vector2(20, 110), "SHIFT RECEIPT", 15, UI.GOLD)
	draw_texture_rect_region(actor, Rect2(60, 116, 112, 112), Rect2(0, 0, 128, 128))
	UI.label(self, Vector2(20, 237), "Grade A   +$%d" % s.shift_pay, 15, UI.CREAM)
	UI.label(self, Vector2(20, 255), "Shift: -20 energy / -5 rapport", 11, UI.CREAM)
	UI.label(self, Vector2(20, 276), "Today's obligations" if morning else "Tomorrow's obligations", 13, UI.GOLD)
	UI.label(self, Vector2(20, 295), "Shoes: $70 due" if s.obligations.has("work_shoes") else "Shoes: paid", 12, UI.CREAM)
	UI.label(self, Vector2(20, 313), "Laundry: still waiting" if s.obligations.has("laundry") else "Laundry: done", 12, UI.CREAM)
	UI.label(self, Vector2(20, 337), status if status != "" else "Fictional preview save", 11, UI.GOLD)
	if morning:
		UI.box(self, Rect2(244, 88, 374, 211), Color("#292421", .95), 9)
		var y := 112
		for line in s.morning:
			for text in UI.wrap_words(str(line), 348, 13):
				UI.label(self, Vector2(255, y), text, 13, UI.CREAM)
				y += 17
			y += 5
	else:
		UI.box(self, Rect2(244, 286, 374, 22), Color("#292421", .95), 5)
		UI.label(self, Vector2(250, 301), str(s.last), 10, UI.CREAM)
