extends Node3D
## The story's end: Octavia's first day of college. Shows the ending the run earned, what the jar
## covers, then the credits. The calendar keeps going afterwards.

var main: Node
var data := {}
var ui: Control
var roll: Label
var column: Control  ## what the credits pass through
var rolling := false
var cam: Camera3D
var family: Array = []  ## Duff, Octavia, Madison: they keep the left of the screen, words keep the right
var card: PanelContainer
const WORDS_FROM := .43  ## share of the screen's width where the words may start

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
	if Look.OctaviaMoves.on(kid):
		Look.OctaviaMoves.on(kid).goodbye(madison, duff)  # Madison first, then Duff, then Duff again, longer
	family = [duff, kid, madison]
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH  # so the three of them take the same share of every screen's width
	cam.fov = 84
	cam.h_offset = 2.45
	cam.position = Vector3(0, 1.7, 6.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.4, -1))
	ui = Ui.layer(self)
	ui.resized.connect(_place_words)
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
	card = Ui.card(ui, c[0], c[1], [["NEXT", func(): _show(cards, i + 1)]], c[2])
	(card.get_parent() as ColorRect).color.a = .12  # everybody stays lit
	_place_card()

## The card sits in the words' side of the screen, whatever its shape, and never on the family.
func _place_card() -> void:
	if not is_instance_valid(card):
		return
	var side := words_side()
	var wide := minf(620, side.size.x)
	card.custom_minimum_size = Vector2(wide, 0)
	var labels := card.find_children("*", "Label", true, false)
	for l in labels:
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(l as Label).custom_minimum_size = Vector2(wide - 40, 0)
	(labels[0] as Label).add_theme_font_size_override("font_size", 36 if wide >= 620 else 31)
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.reset_size()
	card.position = side.position + (side.size - card.size) / 2

## The screen changed shape: whatever words are up move with it. The names keep their place in the roll.
func _place_words() -> void:
	_place_card()
	if column == null:
		return
	var side := words_side()
	var passed := column.size.y - roll.position.y  # how far up they've come
	column.position = side.position
	column.size = side.size - Vector2(0, 84)  # stop short of the button
	roll.size = Vector2(side.size.x, 0)
	roll.position = Vector2(0, column.size.y - passed)

func words_side() -> Rect2:
	var full := ui.size
	return Rect2(full.x * WORDS_FROM, 0, full.x * (.98 - WORDS_FROM), full.y)

## Where each of the family is on screen, hair to boots.
func family_on_screen() -> Array:
	return family.map(func(who):
		var points := []
		for sk in who.find_children("*", "Skeleton3D", true, false):
			for i in sk.get_bone_count():
				var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
				points += [at + Vector3(-.14, -.08, 0), at + Vector3(.14, .22, 0)]
		if points.is_empty():  # somebody without bones (Octavia's stand-in shapes)
			for mi in who.find_children("*", "MeshInstance3D", true, false):
				for i in 8:
					points.append(mi.global_transform * (mi.get_aabb() as AABB).get_endpoint(i))
		var out := Rect2(cam.unproject_position(points[0]), Vector2.ZERO)
		for q in points:
			out = out.expand(cam.unproject_position(q))
		return out)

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
	dim.anchor_left = WORDS_FROM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	column = Control.new()
	column.clip_contents = true
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(column)
	roll = Ui.label(column, "\n".join(lines), 30, Color.WHITE, 8)
	roll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place_words()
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
