extends Node

const Campaign = preload("res://scripts/campaign.gd")
const Kitchen = preload("res://scripts/kitchen.gd")
const Arena = preload("res://scripts/arena.gd")
const Stick = preload("res://scripts/stick.gd")
const Art = preload("res://scripts/art_slots.gd")
const CREAM := Color("#f7ddae")
const DARK := Color("#142538")
const BLUE := Color("#28465e")
const ORANGE := Color("#ed9a62")

var c := Campaign.new()
var kitchen := Kitchen.new()
var arena := Arena.new()
var mode := "title"
var return_mode := "city"
var quest: Dictionary = {}
var choice := 0
var clock := 0.0
var update_gate := 0.0
var stage_title: Label
var hud: Label
var text: Label
var work: Label
var rows: VBoxContainer
var footer: PanelContainer
var ui_layer: CanvasLayer
var buttons: Dictionary = {}
var stick: Control
var notice := ""
var save_path := Campaign.SLOT
var autoplay := false

func _ready() -> void:
	add_child(arena)
	arena.start_world("home",false,0,0,[],false)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	var shell := VBoxContainer.new()
	ui_layer.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 12
	shell.offset_right = -12
	shell.offset_top = 10
	shell.offset_bottom = -10
	shell.add_theme_constant_override("separation",8)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_stylebox_override("panel",panel_style(Color("#16283e"),Color("#627d92")))
	shell.add_child(top)
	var head := VBoxContainer.new()
	top.add_child(head)
	stage_title = make_label(27)
	hud = make_label(15)
	head.add_child(stage_title)
	head.add_child(hud)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(gap)
	footer = PanelContainer.new()
	footer.add_theme_stylebox_override("panel",panel_style(DARK,Color("#627d92")))
	shell.add_child(footer)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation",6)
	footer.add_child(controls)
	text = make_label(17)
	controls.add_child(text)
	work = make_label(15)
	work.modulate = Color("#b7d4e0")
	controls.add_child(work)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 215
	controls.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	render()

func panel_style(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	return sb

func make_label(px: int) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color",CREAM)
	l.add_theme_font_size_override("font_size",px)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func btn(parent_node: Container, id: String, title: String, call: Callable) -> Button:
	var node := Button.new()
	node.text = title
	node.custom_minimum_size = Vector2(0,46)
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_theme_font_size_override("font_size",15)
	node.add_theme_color_override("font_color",CREAM)
	node.add_theme_stylebox_override("normal",panel_style(BLUE,Color("#496c83")))
	node.add_theme_stylebox_override("pressed",panel_style(ORANGE,CREAM))
	node.add_theme_stylebox_override("hover",panel_style(BLUE.lightened(.13),CREAM))
	node.pressed.connect(call)
	parent_node.add_child(node)
	buttons[id] = node
	return node

func pair() -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation",5)
	rows.add_child(box)
	return box

func save() -> void:
	if not c.save_game(save_path): notice = "Could not save. Keep the game open."

func to_city() -> void:
	mode = "city"
	quest = {}
	arena.start_world(c.s.district,false,0,0,[],false)
	render()

func new_run() -> void:
	c.new_game(int(Time.get_unix_time_from_system()))
	save()
	to_city()

func resume() -> void:
	if c.load_game(save_path):
		to_city()
	else:
		notice = "No usable save."
		render()

func city_action(id: String) -> void:
	match id:
		"cook":
			if c.s.slot != 1: return
			open_kitchen(false)
			return
		"fight":
			open_fight(false)
			return
		"rest": c.rest()
		"family": c.family()
		"train": c.train()
		"gig": c.errand()
		"groceries":
			if not c.groceries(): notice = "Not enough cash for dinner supplies."
		"college":
			if c.college_day(): mode = "credits"
		"plus":
			if c.new_game_plus():
				save()
				to_city()
				return
		"title":
			mode = "title"
	save()
	render()

func open_kitchen(authored: bool) -> void:
	if not authored: quest = {}
	mode = "cook"
	var count := clampi(7+c.age()*2+int(c.s.plus),7,18)
	kitchen.setup(c.day_key(4),count)
	arena.build_line()
	render()

func open_fight(authored: bool) -> void:
	if not authored: quest = {}
	mode = "fight"
	var count := 2+c.day_key(7)%4
	if authored: count = mini(5,2+int(c.s.progress.get(quest.id,0)))
	arena.start_world(c.s.district,true,count,int(c.s.plus),c.s.moves,c.s.relation >= 2,"kitchen" if quest.get("id","") in ["rival","inspector","gentrified"] else "")
	render()

func stage_choice(option: int) -> void:
	if quest.is_empty(): return
	choice = option
	var kind: String = c.quest_stage(quest).objective
	match kind:
		"fight": open_fight(true)
		"cook": open_kitchen(true)
		_:
			c.resolve_quest(quest,choice,kind,true)
			save()
			to_city()

func settlement() -> void:
	if mode == "fight":
		var was_quest := not quest.is_empty()
		if arena.won and was_quest:
			var q := quest
			c.fight_result(true,arena.hits)
			c.resolve_quest(q,choice,"fight",true)
		else:
			c.fight_result(arena.won,arena.hits)
		notice = "" if arena.won else "You can retry or do something else. No life penalty."
	elif mode == "cook":
		var good := kitchen.served*2 >= kitchen.total
		if quest.is_empty():
			c.cook_result(kitchen.served,kitchen.total)
		else:
			var q := quest
			var shift: bool = c.s.slot == 1
			c.resolve_quest(q,choice,"cook",good)
			if shift:
				var story_note: String = c.s.note
				c.cook_result(kitchen.served,kitchen.total)
				if good: c.s.note = story_note+"\n"+c.s.note
			if not good: notice = "Serve at least half the tickets to complete this quest."
		notice += ("\n" if not notice.is_empty() else "") + "%d/%d tickets served. %d station mistakes." % [kitchen.served,kitchen.total,kitchen.mistakes]
	save()
	to_city()

func _process(dt: float) -> void:
	if not is_instance_valid(work) or autoplay: return
	if mode in ["city","fight","walk"]:
		var key := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		if is_instance_valid(stick): arena.move = stick.vector if key.is_zero_approx() else key.normalized()
	if mode == "cook": kitchen.tick(dt)
	if mode not in ["cook","fight"]: return
	update_gate += dt
	if update_gate > .18:
		update_gate = 0
		update_live()
		if (mode == "cook" and kitchen.finished) or (mode == "fight" and arena.ended):
			if not buttons.has("finish_activity"): btn(rows,"finish_activity","See result",settlement)

func action(kind: String) -> void:
	arena.strike(kind)
	update_live()

func update_live() -> void:
	if mode == "fight":
		hud.text = "DUFF  %d HP    •    %d left    •    %d momentum" % [arena.hp,arena.remaining(),arena.flow]
		text.text = "Round won." if arena.ended and arena.won else ("Round lost. No life penalty." if arena.ended else arena.message)
		work.text = ("Holding %s ×%d. " % [arena.weapon,arena.weapon_uses] if arena.weapon_uses > 0 else "") + ("Madison ready." if arena.assist else "Madison unavailable or already tagged.")
	elif mode == "cook":
		text.text = kitchen.message
		hud.text = "LINE  %d/%d served    •    %ds" % [kitchen.served,kitchen.total,int(kitchen.clock)]
		var lines: PackedStringArray = []
		for t in kitchen.orders:
			var step: String = t.recipe.steps[t.step]
			var time := maxi(0,ceili(t.deadline-kitchen.clock))
			var marker := "▶ " if t.id == kitchen.active else "   "
			lines.append("%s%d  %s · %s · %ds" % [marker,int(t.id)+1,t.recipe.name,step,time])
		work.text = "\n".join(lines) if not lines.is_empty() else "Rail is clear for now."
		for i in range(3):
			var b: Button = buttons.get("ticket"+str(i))
			if b:
				b.disabled = i >= kitchen.orders.size()
				b.text = "Ticket %d" % (int(kitchen.orders[i].id)+1) if not b.disabled else "—"

func render() -> void:
	for old in rows.get_children():
		rows.remove_child(old)
		old.queue_free()
	buttons.clear()
	arena.move = Vector2.ZERO
	work.text = ""
	text.text = ""
	hud.text = ""
	arena.visible = true
	match mode:
		"title":
			stage_title.text = "Wash, Rinse, Regret"
			hud.text = "3i’d Fox Studios   •   LIFE SIM / STREET BRAWLER"
			text.text = "The restaurant closes at ten. The bills don't."
			work.text = notice
			btn(rows,"new","New game",new_run)
			btn(rows,"continue","Continue",resume)
			btn(rows,"help","How to play",func(): mode = "help"; render())
		"help":
			stage_title.text = "How to play"
			text.text = "Pick one life activity per time slot. Work the shift for pay. Save for Octavia, take the bus when districts open, and follow the city’s stories. Fights improve moves, not money, and losing never costs rent or your job."
			work.text = "In a shift: choose a ticket, Prep, use its station, and Plate. In a fight: move the stick, watch windups, Dodge, then strike. Grab nearby props."
			btn(rows,"back","Back",func(): mode = "title"; render())
		"city":
			stage_title.text = Campaign.DISTRICT_NAMES[c.s.district]
			hud.text = "Day %d  •  %s  •  Octavia: %s   |   Cash $%d  Fund $%d" % [c.s.day+1,Campaign.SLOTS[c.s.slot],Campaign.AGES[c.age()],c.s.wallet,c.s.fund]
			text.text = c.s.note if notice.is_empty() else c.s.note+"\n"+notice
			notice = ""
			work.text = Campaign.EVENTS[c.day_key(0)%Campaign.EVENTS.size()]
			var a := pair()
			btn(a,"cook","Work shift" if c.s.slot == 1 else "No shift",func(): city_action("cook")).disabled = c.s.slot != 1
			btn(a,"quest_board","City stories",func(): mode = "quests"; render())
			var b := pair()
			btn(b,"fight","Street fight",func(): city_action("fight"))
			btn(b,"bus","Bus",func(): mode = "bus"; render())
			var d := pair()
			btn(d,"deposit","College fund",func(): mode = "bank"; render())
			btn(d,"family","Family time",func(): city_action("family"))
			var e := pair()
			btn(e,"train","Train with Sonny",func(): city_action("train"))
			btn(e,"rest","Pass time",func(): city_action("rest"))
			var f := pair()
			btn(f,"gig","Small delivery",func(): city_action("gig"))
			btn(f,"groceries","Groceries $%d" % (4+c.day_key(9)%11),func(): city_action("groceries"))
			if c.can_finish(): btn(rows,"college","Octavia’s first day of college",func(): city_action("college"))
			if c.s.credits: btn(rows,"plus","New Game+",func(): city_action("plus"))
			var roam := pair()
			btn(roam,"walk","Walk the block",func(): mode = "walk"; render())
			btn(roam,"title","Save and title",func(): city_action("title"))
		"walk":
			stage_title.text = "Around "+Campaign.DISTRICT_NAMES[c.s.district]
			text.text = "Take a look around. The bus and stories are always on the city menu."
			stick = Stick.new()
			rows.add_child(stick)
			stick.moved.connect(func(v: Vector2): arena.move=v)
			btn(rows,"back","City menu",to_city)
		"bus":
			stage_title.text = "Night & Day Bus"
			text.text = "Travel does not use a time slot."
			for key: String in Campaign.DISTRICT_NAMES:
				btn(rows,"bus_"+key,Campaign.DISTRICT_NAMES[key],func(): c.bus(key); save(); to_city()).disabled = key not in c.s.districts
			btn(rows,"back","Back",to_city)
		"bank":
			stage_title.text = "Octavia’s college fund"
			hud.text = "Wallet $%d  •  Saved $%d   |   Fridge photos %d/5" % [c.s.wallet,c.s.fund,c.s.photos.size()]
			var captions: PackedStringArray = []
			for amount in c.s.photos: captions.append("$%d  %s" % [amount,c.photo_caption(Campaign.FUND.find(amount))])
			text.text = "No photos yet. Start at $100." if captions.is_empty() else "\n".join(captions)
			var b := pair()
			for a in [10,50,100]: btn(b,"deposit_"+str(a),"+$%d" % a,func(): c.deposit(a); save(); render()).disabled = c.s.wallet < a
			btn(rows,"all","Deposit all",func(): c.deposit(c.s.wallet); save(); render()).disabled = c.s.wallet <= 0
			btn(rows,"back","Back",to_city)
		"quests":
			stage_title.text = "City stories"
			text.text = "Stories in %s. Other districts have their own." % Campaign.DISTRICT_NAMES[c.s.district]
			for q in c.quests:
				if not c.quest_available(q): continue
				btn(rows,q.id,q.title+"  %d/%d" % [int(c.s.progress.get(q.id,0))+1,q.stages.size()],func(): quest=q; mode="story"; render())
			if buttons.is_empty(): work.text = "No new stories at this stop right now. Try another district or the college fund."
			btn(rows,"back","Back",to_city)
		"story":
			var stage := c.quest_stage(quest)
			stage_title.text = quest.title
			hud.text = stage.title+"   /   "+stage.objective.capitalize()
			text.text = stage.dialogue
			btn(rows,"a",stage.a,func(): stage_choice(0))
			btn(rows,"b",stage.b,func(): stage_choice(1))
			btn(rows,"back","Not now",func(): mode = "quests"; render())
		"fight":
			stage_title.text = quest.title if not quest.is_empty() else "Street fight"
			var b := pair()
			stick = Stick.new()
			b.add_child(stick)
			stick.moved.connect(func(v: Vector2): arena.move=v)
			var rack := VBoxContainer.new()
			rack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_child(rack)
			var bar := HBoxContainer.new()
			rack.add_child(bar)
			btn(bar,"jab","Jab",func(): action("jab"))
			btn(bar,"heavy","Heavy",func(): action("heavy"))
			var bar2 := HBoxContainer.new()
			rack.add_child(bar2)
			btn(bar2,"dodge","Dodge",func(): action("dodge"))
			btn(bar2,"grab","Grab",func(): action("grab"))
			var bar3 := HBoxContainer.new()
			rack.add_child(bar3)
			btn(bar3,"tag","Tag",func(): action("tag"))
			btn(bar3,"finish","Finisher",func(): action("finish"))
			btn(rows,"leave","Leave the fight",to_city)
			update_live()
		"cook":
			stage_title.text = "The Ninth Round" if quest.is_empty() else quest.title
			var t := pair()
			for i in range(3):
				btn(t,"ticket"+str(i),"—",func():
					if i < kitchen.orders.size(): kitchen.active = kitchen.orders[i].id
					update_live())
			var b := pair()
			for station in ["Prep","Grill","Fryer"]: btn(b,station,station,func(): kitchen.use(station); update_live())
			var e := pair()
			for station in ["Cold","Plate"]: btn(e,station,station,func(): kitchen.use(station); update_live())
			btn(rows,"leave","Leave without pay",to_city)
			update_live()
		"credits":
			stage_title.text = "First Day"
			hud.text = "OCTAVIA’S FIRST DAY OF COLLEGE"
			text.text = c.s.note
			work.text = "Wash, Rinse, Regret\n3i’d Fox Studios\nCreative direction: Duff Powell"
			btn(rows,"endless","Keep playing",to_city)
			btn(rows,"plus","New Game+",func(): city_action("plus"))
