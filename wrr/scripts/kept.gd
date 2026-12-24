class_name Kept
## A browser keeps a file in memory first and puts it in its own storage a moment later, so a tab closed too soon loses it.
## `await Kept.wait(node)` holds a result back until the browser's storage has the newest save, so what the player has seen is
## what they still have when they come back. On a phone app or a desktop a written file is kept, and this returns at once.
## The same idea as Wildmade's scripts/kept.gd.

enum { YES, LATE, FAILED, NEVER }  ## kept; not yet, and he went on; the file itself wasn't written; a browser that keeps nothing

const ASK_MS := 8000           ## by the clock: after this long he's told, and it's his choice to stay or go on. It never goes on without him
const AGAIN_MS := 1000         ## once he has gone on, the next save's card comes this soon, until the browser answers again
const RETRY_MS := 5000         ## no answer in this long and the file is written once more, so the browser copies it again
const SAY_AFTER_MS := 700
const DRAW_MS := 400           ## once SAVING is up it draws only this often: on a slow phone the drawing is what holds the copying up
const SAVING := "SAVING..."
const NOT_YET := "Not saved yet. Keep this page open."
const WORDS := {LATE: "Your browser hasn't kept that yet. Stay on this page and it carries on by itself once it's safe.",
	FAILED: "That didn't save. You may be out of space.", NEVER: "This browser doesn't keep saves. Close the page and tonight's gone."}

static var web := OS.has_feature("web")
static var gave_up := false  ## he went on once and nothing has landed since: the card needn't take eight seconds to say so again
static var _waived := -1     ## the one save he said go on about (Game.save_no). The next save is a new question
static var said_never := false
static var stand_in := Callable()  ## tests answer for the browser with this: is the newest save in there yet?
static var _id := 0
static var _asked := ""
static var _asked_at := 0
static var _kept := ""  ## the last save the browser said yes to
static var _watching := false

const ASK := """(function (file, want, id, giveUp) {
	window.wrrAsk = id;
	var end = Date.now() + giveUp;
	function again() { if (window.wrrAsk === id && Date.now() < end) setTimeout(look, 40); }
	function look() {
		try {
			var o = indexedDB.open('/userfs');
			o.onerror = again;
			o.onsuccess = function () {
				var db = o.result;
				if (!db.objectStoreNames.contains('FILE_DATA')) { db.close(); return again(); }
				var q = db.transaction('FILE_DATA').objectStore('FILE_DATA').get(file);
				q.onerror = function () { db.close(); again(); };
				q.onsuccess = function () {
					db.close();
					var e = q.result;
					if (e && e.contents && new TextDecoder().decode(e.contents) === want) window.wrrKept = id; else again();
				};
			};
		} catch (err) { again(); }
	}
	look();
})(%s, %s, %d, %d);"""

## YES once the newest save is kept. Until then nothing is called finished: past ASK_MS a card says so and waits with him, and
## goes away by itself the moment the save's in. LATE and FAILED only ever mean he was told about this save and chose to go on: the
## next save asks for itself. A line at the foot of the screen keeps saying it until a save does land. `offer`: false for a caller with its own card for FAILED.
static func wait(on: Node, offer := true) -> int:
	if not on.is_inside_tree():
		return LATE  # he left that screen first, so there's nobody to tell and nothing to hold back
	var tree := on.get_tree()
	var g := tree.root.get_node("Game")
	if g.save_no == _waived and not _landed(g):
		return FAILED if g.save_failed else LATE  # he has answered for this very save
	while g.save_failed:
		if not offer:
			return FAILED
		var said := [""]
		var card := _card(tree, "NOT SAVED", WORDS[FAILED], ["TRY AGAIN", "GO ON ANYWAY"], said)
		while said[0] == "":
			await tree.process_frame
		card.queue_free()
		if said[0] == "GO ON ANYWAY":
			_waived = g.save_no
			_watch(tree, g)
			return FAILED
		g.save_game()
	if not web:
		return YES
	if not OS.is_userfs_persistent():
		if not said_never:
			said_never = true  # once is enough
			_say(tree, WORDS[NEVER], 6.0)
		return NEVER
	var from := Time.get_ticks_msec()
	var drawn := from
	var answer := [""]
	var up: CanvasLayer = null
	var asking := false
	while not _landed(g) and answer[0] == "":
		var ms := Time.get_ticks_msec() - from
		if up == null and ms > SAY_AFTER_MS:
			up = _say(tree, SAVING)
		elif not asking and ms > (AGAIN_MS if gave_up else ASK_MS):
			asking = true
			up.queue_free()
			up = _card(tree, "STILL SAVING", WORDS[LATE], ["GO ON ANYWAY"], answer)
			drawn = 0
		if up:
			var draw := Time.get_ticks_msec() - drawn > DRAW_MS
			RenderingServer.render_loop_enabled = draw
			if draw:
				drawn = Time.get_ticks_msec()
		await tree.process_frame
	RenderingServer.render_loop_enabled = true
	if up:
		up.queue_free()
	if _landed(g):
		return YES
	gave_up = true
	_waived = g.save_no
	_watch(tree, g)
	return LATE

## Asks the browser about the newest save, and again after a while with the file written afresh, in case its copy went wrong.
static func _landed(g: Node) -> bool:
	if g.save_failed:
		return false
	if not web:
		return true
	if stand_in.is_valid():
		return stand_in.call()
	var now: String = g.saved_path + g.saved_text
	if now == _kept:
		return true
	if _asked != now or Time.get_ticks_msec() - _asked_at > RETRY_MS:
		if _asked == now:
			g.save_again()
		_asked = now
		_asked_at = Time.get_ticks_msec()
		_id += 1
		JavaScriptBridge.eval(ASK % [JSON.stringify(ProjectSettings.globalize_path(g.saved_path)), JSON.stringify(g.saved_text), _id, RETRY_MS * 4], true)
	if said_yes(JavaScriptBridge.eval("window.wrrKept || 0", true), _id):
		_kept = now
		return true
	return false

## He went on without it. This stays on screen, whatever screen that is, until a save is really kept.
static func _watch(tree: SceneTree, g: Node) -> void:
	if _watching:
		return
	_watching = true
	var tag := _say(tree, NOT_YET)
	while not _landed(g):
		await tree.create_timer(.25, true, false, true).timeout
	_watching = false
	gave_up = false
	tag.queue_free()
	_say(tree, "Saved.", 2.0)

## The browser names the newest question it could say yes to. An older one's yes doesn't count.
static func said_yes(answer: Variant, id: int) -> bool:
	return (answer is int or answer is float) and int(answer) == id

static func _say(tree: SceneTree, words: String, seconds := 0.0) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.add_to_group("kept")
	layer.layer = 90
	var l: Label = load("res://scripts/ui.gd").label(layer, words, 20, Color.WHITE, 7)  # loaded here, so the rule tests can read this file alone
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	tree.root.add_child(layer)
	if seconds > 0:
		layer.create_tween().tween_callback(layer.queue_free).set_delay(seconds)
	return layer

static func _card(tree: SceneTree, title: String, body: String, words: Array, said: Array) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 91
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	(tree.current_scene if tree.current_scene else tree.root).add_child(layer)
	var ui: Script = load("res://scripts/ui.gd")
	ui.card(root, title, body, words.map(func(w): return [w, func(): said[0] = w, ui.PLUM if w == "GO ON ANYWAY" else ui.TEAL]), ui.RED)
	return layer
