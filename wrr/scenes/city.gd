extends Control
## The city map (evening): pick where to spend the evening. Each open quest shows its next step;
## Eastside is a bus ride away once it opens. Picking one spends the evening's activity.

var main: Node
var data := {}
var root: Control

func _ready() -> void:
	var back := Ui.layer(self, 0)
	var bg := ColorRect.new()
	bg.color = Color(.93, .88, .75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(bg)
	var streets := Control.new()
	streets.set_anchors_preset(Control.PRESET_FULL_RECT)
	streets.draw.connect(func():
		var s := streets.size
		for i in 9:
			streets.draw_line(Vector2(0, s.y * i / 8.0), Vector2(s.x, s.y * i / 8.0 + 40), Color(0, 0, 0, .08), 10)
			streets.draw_line(Vector2(s.x * i / 8.0, 0), Vector2(s.x * i / 8.0 - 60, s.y), Color(0, 0, 0, .08), 10))
	bg.add_child(streets)
	root = Ui.layer(self)
	var title := Ui.label(root, "WHERE TONIGHT?", 40, Ui.RED, 10)
	title.position = Vector2(20, 10)
	var bar: Control = Ui.top_bar(root).get_parent()
	bar.name = "TopBar"
	bar.position = Vector2(352, 14)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(20, 76)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var cols := GridContainer.new()
	cols.columns = 3
	cols.add_theme_constant_override("h_separation", 14)
	cols.add_theme_constant_override("v_separation", 18)
	scroll.add_child(cols)
	var board := Quests.board(Game)
	for did in Quests.data().districts:
		var dist := Quests.district(did)
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(340, 0)
		col.add_theme_constant_override("separation", 8)
		cols.add_child(col)
		var head := PanelContainer.new()
		var c: Array = dist.color
		head.add_theme_stylebox_override("panel", Ui.box_style(Color(c[0], c[1], c[2]), 5, 12, 6))
		col.add_child(head)
		var hl := Ui.label(head, dist.name + ("" if Game.districts.has(did) else "  (CLOSED)"), 30, Color.WHITE, 8)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var blurb := Ui.label(col, dist.blurb if Game.districts.has(did) else "Opens when the jar hits a bigger milestone.", 18, Ui.INK, 0)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.custom_minimum_size = Vector2(330, 0)
		for entry in board:
			if entry.quest.district != did:
				continue
			var label: String = "%s\n%s" % [entry.quest.name, entry.step.title]
			if entry.blocked != "":
				label += "\n(" + entry.blocked + ")"
			var b := Ui.button(col, label, _go.bind(entry.quest.id), Ui.YELLOW if entry.blocked == "" else Color(.7, .68, .64), 20)
			b.disabled = entry.blocked != ""
			b.custom_minimum_size = Vector2(330, 84)
	var home := Ui.button(root, "STAY HOME", func(): main.goto("home", {"quiet": true}), Ui.PLUM, 24)
	home.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	await get_tree().process_frame
	if bar.position.x + bar.size.x > root.size.x - 12:  # late in the game the bar needs the whole width of a 16:9 phone
		bar.position = Vector2(12, 10)
		title.position.y = 66
		scroll.position.y = 131
	cols.columns = maxi(1, int((root.size.x - 40) / 356))
	await get_tree().process_frame  # the list can only get as narrow as its columns, so let those settle first
	if not is_inside_tree():
		return
	scroll.size = Vector2(root.size.x - 40, root.size.y - scroll.position.y - 80)
	Game.music("mus_edm_neighborhood")

func _go(id: String) -> void:
	var q := Quests.get_quest(id)
	Game.add_buff("out")
	Game.set_slot("night")  # the evening is spent the moment you leave (saved), so a reload can't give it back
	var fare := 0.0
	if q.district != "downtown":
		fare = Game.pay_bus()
		Game.save_game()
	Game.note("Evening out: %s (%s)." % [q.name, Game.quest_step(id).title])
	main.goto("quest", {"id": id, "fare": fare})
