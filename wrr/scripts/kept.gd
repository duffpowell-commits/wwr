class_name Kept
## A browser keeps a file in memory first and puts it in its own storage a moment later, so a tab closed too soon loses it.
## `await Kept.wait(node)` holds a result back until the browser's storage has the newest save, so what the player has seen is
## what they still have when they come back. On a phone app or a desktop a written file is kept, and this returns at once.
## The same idea as Wildmade's scripts/kept.gd.

const GIVE_UP_MS := 8000       ## by the clock: a browser that never answers can't hold the game up for longer than this
const AGAIN_MS := 1000         ## once it has given up, the next results wait only this long, until the browser answers again
const SAY_AFTER_MS := 700
const SAVING := "SAVING..."
const NOT_KEPT := "This browser hasn't kept your save yet. Leave the page open a little longer."

static var web := OS.has_feature("web")
static var gave_up := false
static var _id := 0
static var _kept := ""  ## the last save the browser said yes to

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

## True once the newest save is kept. False if the browser hadn't answered in time: the game goes on, and says so.
static func wait(on: Node) -> bool:
	if not web or not OS.is_userfs_persistent():  # a browser that keeps nothing has nothing to wait for
		return true
	var tree := on.get_tree()
	var g := tree.root.get_node("Game")
	if g.saved_text == _kept:
		return true
	var from := Time.get_ticks_msec()
	var limit := AGAIN_MS if gave_up else GIVE_UP_MS
	var asked := ""
	var tag: CanvasLayer = null
	while Time.get_ticks_msec() - from < limit:
		if asked != g.saved_text:  # a newer save counts, not the one before it
			asked = g.saved_text
			_id += 1
			JavaScriptBridge.eval(ASK % [JSON.stringify(ProjectSettings.globalize_path(g.save_path)), JSON.stringify(asked), _id, GIVE_UP_MS], true)
		if said_yes(JavaScriptBridge.eval("window.wrrKept || 0", true), _id):
			gave_up = false
			_kept = asked
			if tag:
				tag.queue_free()
			return true
		if tag == null and Time.get_ticks_msec() - from > SAY_AFTER_MS:
			tag = _say(tree, SAVING)
		await tree.process_frame
	gave_up = true
	if tag:
		tag.queue_free()
	tree.create_timer(6.0).timeout.connect(_say(tree, NOT_KEPT).queue_free)
	return false

## The browser names the newest question it could say yes to. An older one's yes doesn't count.
static func said_yes(answer: Variant, id: int) -> bool:
	return (answer is int or answer is float) and int(answer) == id

static func _say(tree: SceneTree, words: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 90
	var l: Label = load("res://scripts/ui.gd").label(layer, words, 20, Color.WHITE, 7)  # loaded here, so the rule tests can read this file alone
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	tree.root.add_child(layer)
	return layer
