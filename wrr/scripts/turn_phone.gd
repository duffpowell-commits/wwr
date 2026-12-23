extends CanvasLayer
## The game is played sideways. The app is locked that way (project setting); a browser page usually can't lock an
## iPhone, so held upright it gets this instead: the game waits, and says to turn the phone.

var on := false  ## set by main.gd: true in the browser build
var root: Control
var icon: Control
var art: TextureRect
var words: Label
var small: Label
var _t := 0.0
var _paused_it := false

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = Ui.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var back := ColorRect.new()
	back.color = Ui.INK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.modulate = Color(.62, .56, .66)
	root.add_child(art)
	icon = Control.new()
	icon.draw.connect(_draw_icon)
	root.add_child(icon)
	words = Ui.label(root, "TURN YOUR PHONE\nSIDEWAYS", 96, Ui.YELLOW, 26)
	small = Ui.label(root, "Nothing happening? Turn off your phone's rotation lock.", 33, Color.WHITE, 14)
	for l in [words, small]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	visible = false
	get_viewport().size_changed.connect(check)
	check()

func check() -> void:
	var full := get_viewport().get_visible_rect().size
	var show_it := on and Tune.upright(full)
	if show_it:
		_lay_out(full)
		_lay_out.call_deferred(full)  # on a cold start the labels don't know how to wrap yet the first time
	if show_it == visible:
		return
	visible = show_it
	if show_it and not get_tree().paused:
		get_tree().paused = true
		_paused_it = true
	elif not show_it and _paused_it:
		get_tree().paused = false
		_paused_it = false

func _lay_out(full: Vector2) -> void:
	if art.texture == null:
		art.texture = load(Art.data().title_card.tall)
	var marks: Array = JSON.parse_string(FileAccess.get_file_as_string(Art.data().title_card.marks)).tall.duff
	var pic := art.texture.get_size()
	art.size = pic * maxf(full.x / pic.x, full.y / pic.y)
	art.position = (Vector2(full.x / 2, full.y * .98) - Vector2((marks[0] + marks[2]) / 2.0, marks[3]) * art.size).clamp(full - art.size, Vector2.ZERO)
	var w := full.x * .9
	icon.position = Vector2(full.x / 2, full.y * .11)
	var k := clampf(full.y / 1700.0, .7, 1.0)  # a tablet's page is wider for its height: smaller words, so they stay over his head
	icon.scale = Vector2.ONE * k
	words.add_theme_font_size_override("font_size", int(96 * k))
	small.add_theme_font_size_override("font_size", int(33 * maxf(k, .85)))
	words.custom_minimum_size = Vector2(w, 0)
	words.size = Vector2(w, 0)
	words.position = Vector2(full.x * .05, full.y * .185)
	small.custom_minimum_size = Vector2(w, 0)
	small.size = Vector2(w, 0)
	small.position = Vector2(full.x * .05, maxf(full.y * .325, words.position.y + words.size.y))  # a wider page has less height for the big words

func _process(dt: float) -> void:
	if visible:
		_t += dt
		icon.queue_redraw()

func _draw_icon() -> void:  # a phone that keeps tipping over onto its side
	var turn := smoothstep(.25, .6, fmod(_t / 2.4, 1.0)) * PI / 2.0
	icon.draw_set_transform(Vector2.ZERO, -turn, Vector2.ONE)
	var body := Rect2(-62, -112, 124, 224)
	icon.draw_style_box(Ui.box_style(Color.WHITE, 12, 26, 0), body)
	icon.draw_rect(Rect2(-44, -86, 88, 164), Ui.TEAL)
	icon.draw_circle(Vector2(0, 94), 7, Ui.INK)
