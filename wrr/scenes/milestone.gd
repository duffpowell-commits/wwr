extends Node3D
## A college-fund milestone: the three of them celebrate it (scripts/party.gd, each amount its own way), the fridge photo catches the best
## of it (a real capture of this scene, saved and hung on the fridge), then the perk and the story unlock.

const RigActor = preload("res://rig_actor.gd")
const Nursery = preload("res://scripts/nursery.gd")
const Party = preload("res://scripts/party.gd")
const AFTER := 1.1   ## seconds it goes on after the flash, before the first card covers it
const WIDE := 5.0    ## metres: where the camera starts, and
const CLOSE := 4.4   ## where it is for the picture

var main: Node
var data := {}
var ui: Control
var cam: Camera3D
var flash: ColorRect
var photo_path := ""
var banner: Label3D
var duff: Node3D
var madison: Node3D
var party: Node3D

func _ready() -> void:
	var m: int = data.get("m", 0)
	var key := str(m) if m > 0 else "%s_%d" % [data.get("event", "moment"), Game.day]
	Look.world(self, Color(.12, .1, .14), Color(.7, .62, .68), .45)
	Look.sun(self, -40, -20, Color(1, .82, .62), .75)
	Look.lamp(self, Vector3(-1.5, 2.4, 1.2), Color(1, .85, .65), .5, 5)
	var stage := Cal.stage(Game.day)
	var show := Party.pick(m, data.get("event", ""), stage)
	Rooms.photo_wall(self, show not in ["lift", "champ", "aloft"])
	banner = Look.label(self, Economy.money(m) + "!" if m > 0 else data.get("title", ""), Vector3(0, 2.68, -1.6), 140 if m > 0 else 90, Ui.YELLOW)
	banner.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	duff = Art.actor(self, "duff")
	duff.position = Vector3(-.55, 0, 0)
	duff.face(PI)
	madison = Art.actor(self, "madison")
	madison.position = Vector3(.55, 0, 0)
	madison.face(PI)
	# Octavia between them: in her bouncer seat as a baby, standing after
	var kid: Node3D
	var seat: Node3D
	if stage == "baby":
		seat = Nursery.photo_bouncer(self, Vector3(0, 0, .6))
		kid = seat.get_node_or_null("Octavia")
	else:
		kid = Look.kid(self, stage, Vector3(0, 0, .45))
		kid.rotation_degrees.y = 180
	party = Party.new()
	add_child(party)
	party.start(show, duff, madison, kid, stage, seat)
	cam = Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0, 1.45, WIDE)
	add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0))
	ui = Ui.layer(self)
	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash)
	Game.music("mus_edm_home")
	Game.sfx("achievement")
	Game.note("Photo moment: %s." % key)
	_run(m, key)

func _run(m: int, key: String) -> void:
	var open_line := Game.line("milestone_opens/%d" % m)  # each amount has a line of its own
	if open_line == "": open_line = Game.line("milestone_open").replace("MONEY", Economy.money(m))
	Ui.toast(ui, open_line if m > 0 else data.get("caption", ""), Color.WHITE, 2.4, -.04)  # along the bottom: the top is the amount's
	create_tween().tween_property(cam, "position:z", CLOSE, party.what.peak - .3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await party.until(party.what.peak - 1.35)  # said and gone (1.17 s) before the shutter: the words stay out of the picture
	Ui.toast(ui, Game.line("milestone_cheese"), Ui.YELLOW, .75, -.04)
	await party.until(party.what.peak)
	await RenderingServer.frame_post_draw
	photo_path = _snap(key)
	# Records the photo and clears the moment in one save only if the PNG really landed; otherwise
	# the moment stays queued for a later load (Game.photo_failed stops it looping right now).
	Game.photo_taken(m, key, photo_path)
	Game.sfx("whoosh", 1.5)
	flash.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, .6)
	await tw.finished
	await get_tree().create_timer(AFTER).timeout
	var r := Economy.reward(m) if m > 0 else {"caption": data.get("caption", ""), "perk": "", "quest": ""}
	var pages := [
		{"title": "ON THE FRIDGE", "body": r.caption, "color": Ui.TEAL},
	]
	if r.perk != "":
		pages.append({"title": "PERK: " + r.perk_name.to_upper(), "body": r.perk_text, "color": Ui.GREEN.darkened(.2)})
	if r.quest != "":
		pages.append({"title": "NEW QUEST", "body": Economy.quest_card(r), "color": Ui.PLUM})
	_show(pages, 0)

func _show(pages: Array, i: int) -> void:
	if i >= pages.size():
		var nxt := Game.moment_to_show()
		if nxt > 0:
			main.goto("milestone", {"m": nxt})
		else:
			main.goto("home", {"quiet": true, "at": Vector2(3.0, -1.6)})
		return
	var p: Dictionary = pages[i]
	var card := Ui.card(ui, p.title, p.body, [["NEXT", func(): _show(pages, i + 1)]], p.color)
	if i == 0 and photo_path != "" and FileAccess.file_exists(photo_path):
		var img := Image.load_from_file(photo_path)
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(img)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(300, 170)
		var v := card.get_child(0)
		v.add_child(tr)
		v.move_child(tr, 1)

## Saves what the camera sees as the fridge photo. Returns the file path, or "" if the renderer
## gave no pixels (headless runs) or the PNG couldn't be written.
func _snap(key: String) -> String:
	var tex := get_viewport().get_texture()
	var img := tex.get_image() if tex else null
	if img == null or img.is_empty():
		return ""
	var w := img.get_width()
	var h := img.get_height()
	var side := mini(w, int(h * 1.35))
	img = img.get_region(Rect2i((w - side) / 2, 0, side, h))
	img.resize(400, int(400.0 * h / side))
	var path := Game.photo_path + "%s.png" % key
	if img.save_png(path) != OK:
		return ""
	return path
