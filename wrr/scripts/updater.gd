extends CanvasLayer
## Autoload "Updater": the phone build offers its own updates, as every game of the studio's does. It reads version.json
## from the public download page (GitHub, Releases, "dev"), and when a newer build is there it says so on the title
## screen: UPDATE NOW or LATER. UPDATE NOW downloads the APK, checks it is the exact file the page named, and hands it to
## Android's installer, which asks the player.
## Off everywhere else: web, desktop, tests, the Play bundle, and any build made without build_code.txt (CI's build number).
## On its own it never speaks during play: the screen has to say it is `on_title()`, and nothing else may be open there.
## LATER turns down that one build until the app restarts or SETTINGS, UPDATE is pressed. The file is checked against the
## page's SHA-256 every time it is handed to Android, not only when it arrives.
##
## The `publish` job in .github/workflows/build.yml writes the page for every build of main. Every build is signed with
## the studio key, so an update goes in over the old app and keeps the save.
## Taken from Total Foxup's project/updater.gd. Tried without a phone by tests/updater_tests.gd against a local server.

const PAGE := "https://github.com/duffpowell-commits/wwr/releases/download/dev/"
const CODE_FILE := "res://build_code.txt"
const APK := "user://update.apk"
const AGAIN := 600.0            # seconds between looks while the game stays open

signal checked                  # a look at the page has ended, whatever it found

var page := PAGE
var on := false                 # this build can update itself
var mine := 0
var offer := {}                 # what version.json said, when it is newer than this build
var put_off := 0                # the newest build the player said LATER to, until the app restarts
var state := "idle"             # idle, looking, offered, loading, asking, ready, failed
var said := ""                  # one line for the settings page
var last := -1e9
var asked_again := false        # this press has already gone back to the page once
var handed := 0                 # times a checked file went to Android
var http: HTTPRequest
var sheet: Control
var words: Label
var go: Button

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() == "Android" and FileAccess.file_exists(CODE_FILE):
		start(FileAccess.get_file_as_string(CODE_FILE).strip_edges().to_int())

func start(code: int) -> void:
	mine = code
	on = mine > 0
	if FileAccess.file_exists(APK):       # the last update's file: installed by now, or unwanted
		DirAccess.remove_absolute(ProjectSettings.globalize_path(APK))

## A page is only believed if it names a build, a file and a checksum.
static func read_page(text: String) -> Dictionary:
	var j := JSON.new()
	var d = j.data if j.parse(text) == OK else null
	if not d is Dictionary or not (d.get("code") is float or d.get("code") is int):
		return {}
	if not d.get("sha256") is String or d.sha256.length() != 64 or not d.get("apk") is String or not d.apk.is_valid_filename():
		return {}
	return {"code": int(d.code), "sha256": d.sha256.to_lower(), "apk": d.apk}

func _process(_delta: float) -> void:
	if not on:
		return
	var here := _on_title()
	if sheet != null and not here:
		_shut()
	if state == "loading" and http != null and words != null and http.get_body_size() > 0:
		words.text = "Downloading build %d: %d%%" % [offer.code, int(100.0 * http.get_downloaded_bytes() / http.get_body_size())]
	if not here:
		return
	if state == "idle" and Time.get_ticks_msec() / 1000.0 - last > AGAIN:
		look()
	elif state == "offered" and sheet == null:
		_open()

func _on_title() -> bool:
	var s := get_tree().current_scene
	if s != null and s.get("current") is Node:  # main.gd keeps the screen on show in `current`
		s = s.current
	return s != null and not s.is_queued_for_deletion() and s.has_method("on_title") and s.on_title()

## Looks at the page now. `asked`: the player pressed SETTINGS, UPDATE, so a build put off counts again.
func look(asked := false) -> void:
	if not on or state in ["looking", "loading", "asking"]:
		return
	if asked:
		put_off = 0
		said = "Looking for a new build..."
	state = "looking"
	last = Time.get_ticks_msec() / 1000.0
	_fetch("version.json?t=%d" % int(Time.get_unix_time_from_system()), _on_page, 20.0)

func _fetch(what: String, done: Callable, wait: float, file := "") -> void:
	if http != null:
		http.queue_free()
	http = HTTPRequest.new()
	http.max_redirects = 8
	http.timeout = wait
	http.download_file = file
	# A megabyte a frame: by default it takes one 64 KB piece, which at 30 frames a second is a minute and a half for this
	# game however good the signal is. Not on a thread of its own: then calling it off waits for the thread, and the
	# thread for the other end's next byte, so Later on a dead signal would freeze the game.
	http.download_chunk_size = 1 << 20
	add_child(http)
	http.request_completed.connect(done, CONNECT_ONE_SHOT)
	if http.request(page + what) != OK:
		done.call(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())

func _on_page(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	state = "idle"
	var d := read_page(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else {}
	if d.is_empty():
		said = "Couldn't reach the download page."
	elif d.code > mine and d.code <= put_off:
		said = "Build %d is out. You chose LATER." % d.code
	elif d.code > mine:
		offer = d
		state = "offered"
		said = "Build %d is ready on the title screen." % d.code
	else:
		said = "You have the newest build."
	checked.emit()

func _open() -> void:
	var root := Ui.layer(self, layer)
	sheet = ColorRect.new()
	sheet.color = Color(0, 0, 0, .6)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(sheet)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box_style(Ui.PAPER, 6, 18, 10))
	sheet.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var title := Ui.label(v, "NEW BUILD", 40, Ui.RED, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words = Ui.label(v, "Build %d is out. You have build %d.\nYour save stays." % [offer.code, mine], 24, Ui.INK, 0)
	words.add_theme_font_override("font", Ui.BODY_FONT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(580, 104)  # three lines, so the card never changes size under a thumb
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	go = Ui.button(row, "UPDATE NOW", _go, Ui.TEAL)
	go.custom_minimum_size.x = 230
	Ui.button(row, "LATER", later, Ui.PLUM)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH

## Not now: this build is turned down, and it keeps looking for the next one.
func later() -> void:
	put_off = offer.code
	_shut()
	state = "idle"
	offer = {}
	said = ""

func _shut() -> void:
	if state in ["loading", "asking"]:
		http.cancel_request()
	if state != "idle":
		state = "offered"
	if sheet != null:
		sheet.get_parent().get_parent().queue_free()  # the layer Ui.layer made for it
	sheet = null
	words = null
	go = null

func _go() -> void:
	asked_again = false
	if state == "ready":
		_install()
	elif state == "failed":
		asked_again = true
		_ask_again()
	elif not state in ["loading", "asking"]:
		_download()

func _download() -> void:
	state = "loading"
	go.disabled = true
	words.text = "Downloading build %d..." % offer.code
	_fetch(offer.apk, _on_apk, 0.0, APK)

## The offer may be old by now: a game left open, or played for a while, and the page only keeps the last two builds. So
## after a download that failed the page is read again, and whatever it names now is what gets downloaded.
func _ask_again() -> void:
	state = "asking"
	go.disabled = true
	words.text = "Looking for the newest build..."
	_fetch("version.json?t=%d" % int(Time.get_unix_time_from_system()), _on_page_again, 20.0)

func _on_page_again(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if sheet == null:
		return
	if not _on_title():
		_shut()
		return
	var d := read_page(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else {}
	if d.is_empty():
		go.disabled = false
		state = "failed"
		words.text = "The download stopped. Check your signal, then press UPDATE NOW again."
	elif d.code <= mine:           # taken back since: there is nothing to update to
		_shut()
		state = "idle"
		offer = {}
		said = "You have the newest build."
	else:
		offer = d
		_download()

func _on_apk(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	if sheet == null:
		return
	if not _on_title():
		_shut()
		return
	go.disabled = false
	if result == HTTPRequest.RESULT_SUCCESS and code == 404 and not asked_again:
		asked_again = true          # once a press, so a broken page can't send it round and round
		_ask_again()
	elif result != HTTPRequest.RESULT_SUCCESS or code != 200:
		state = "failed"
		words.text = "The download stopped. Check your signal, then press UPDATE NOW again."
	else:
		state = "ready"
		_install()

## Hands the file to Android, but only while the title is still up (the scene can change in the very frame a download
## ends or a button is pressed) and only if it is still, byte for byte, the one the page named.
func _install() -> bool:
	if not _on_title():
		_shut()
		return false
	if not FileAccess.file_exists(APK) or FileAccess.get_sha256(APK) != offer.sha256:
		if FileAccess.file_exists(APK):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(APK))
		state = "failed"
		go.text = "UPDATE NOW"
		words.text = "The file isn't whole, so it wasn't opened. Press UPDATE NOW to download it again."
		return false
	go.text = "INSTALL"
	words.text = "Android will ask you to confirm. The first time, allow this game to install apps, then come back and press INSTALL."
	handed += 1
	if OS.get_name() == "Android" and OS.shell_open(ProjectSettings.globalize_path(APK)) != OK:
		words.text = "Android didn't open the installer. Press INSTALL to try again."
	return true
