extends Node3D
## The story's end: Octavia's first day of college. Shows the ending the run earned, what the jar
## covers, then the credits. The calendar keeps going afterwards.

var main: Node
var data := {}
var ui: Control
var roll: Label
var rolling := false

func _ready() -> void:
	Look.world(self, Color(.55, .78, .98), Color(.85, .85, .85), .55)
	Look.sun(self, -40, -30, Color(1, .95, .85), 1.0)
	Rooms.college(self)
	var duff := Art.actor(self, "duff")
	duff.position = Vector3(-1.1, 0, 1.2)
	duff.face(PI * .9)
	var madison := Art.actor(self, "madison")
	madison.position = Vector3(1.1, 0, 1.2)
	madison.face(-PI * .9)
	var kid := Look.kid(self, "college", Vector3(0, 0, 0))
	kid.rotation_degrees.y = 180
	var cam := Camera3D.new()
	cam.fov = 45
	cam.position = Vector3(0, 1.7, 6.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.4, -1))
	ui = Ui.layer(self)
	Game.music("mus_edm_home")
	Game.note("Credits: Octavia's first day of college (day %d)." % Game.day)
	_pages()

func _pages() -> void:
	var e := Endings.pick(Game.flags)
	var t := Endings.fund_tier(Game.fund)
	var chosen := []
	for f in Game.flags:
		chosen.append(f.replace("_", " "))
	var cards := [
		["OCTAVIA'S FIRST DAY OF COLLEGE", "Eighteen years. One jar. A lot of fights. She hugs Madison first, then Duff, then Duff again, longer.", Ui.TEAL],
		["THE JAR: " + t[1], "%s\n\n%s in Octavia's college fund." % [t[2], Economy.money(Game.fund)], Ui.GREEN.darkened(.2)],
		["ENDING: " + e.title, e.text, Ui.PLUM],
	]
	_show(cards, 0)

func _show(cards: Array, i: int) -> void:
	if i >= cards.size():
		_roll()
		return
	var c: Array = cards[i]
	Ui.card(ui, c[0], c[1], [["NEXT", func(): _show(cards, i + 1)]], c[2])

func _roll() -> void:
	Game.sfx("win")
	var lines := [
		"WASH, RINSE, REGRET", "", "A 3i'd Fox Studios game", "", "Created by Duff Powell", "",
		"STARRING", "Duff", "Madison", "Octavia", "Brittany", "Sonny Dutton", "", "AND", "Sir Sends-It-Back",
		"The Coupon Queen", "Ms. Prim", "Vic Vargas", "Inspector Grimes", "Mr. Silk", "Blaze Bellamy",
		"The Landlord", "The Sandman", "", "Every regular at The Ninth Round", "", "Thanks for playing.",
		"", "The calendar keeps going.", "", "NEW GAME+ is open on the title screen:", "keep your moves, the town hits harder.",
	]
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, .55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	roll = Ui.label(ui, "\n".join(lines), 30, Color.WHITE, 8)
	roll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roll.size = Vector2(ui.size.x, 0)
	roll.position = Vector2(0, ui.size.y)
	rolling = true
	var keep := Ui.button(ui, "KEEP PLAYING", _done, Ui.TEAL, 24)
	keep.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

func _process(dt: float) -> void:
	if rolling and roll:
		roll.position.y -= 60 * dt

func _done() -> void:
	Game.record_finish(Endings.pick(Game.flags).id)
	Game.credits_seen = true
	Game.flags.append("credits")
	Game.save_game()
	main.goto("home")
