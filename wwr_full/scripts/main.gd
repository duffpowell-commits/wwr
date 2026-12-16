extends Node

const BusBook = preload("res://scripts/bus_book.gd")
const Table = preload("res://scripts/family_table.gd")
const Meal = preload("res://scripts/staff_meal.gd")
const Radio = preload("res://scripts/kitchen_radio.gd")
const Partners = preload("res://scripts/partners.gd")
const Neighborhood = preload("res://scripts/neighborhood.gd")
const Regulars = preload("res://scripts/regulars.gd")
const Pageant = preload("res://scripts/pageant.gd")
const Outings = preload("res://scripts/outings.gd")
const Street = preload("res://scripts/street.gd")
const Evenings = preload("res://scripts/evenings.gd")
const Rounds = preload("res://scripts/inspection_rounds.gd")
const Inspection = preload("res://scripts/inspection.gd")
const Dispatch = preload("res://scripts/dispatch.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Drill = preload("res://scripts/sonny_drill.gd")
const HomeLife = preload("res://scripts/home_life.gd")
const Market = preload("res://scripts/market.gd")
const Kitchen = preload("res://scripts/kitchen.gd")
const Arena = preload("res://scripts/arena.gd")
const Stick = preload("res://scripts/stick.gd")
const Art = preload("res://scripts/art_slots.gd")
const CREAM := Color("#f7ddae")
const DARK := Color("#142538")
const BLUE := Color("#28465e")
const ORANGE := Color("#ed9a62")

var calls := preload("res://scripts/calls.gd").new()
var c := Campaign.new()
var kitchen := Kitchen.new()
var market := Market.new()
var drill := Drill.new()
var sonny: Node3D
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
var map_sheet := BusBook.new()
var ui_layer: CanvasLayer
var buttons: Dictionary = {}
var stick: Control
var notice := ""
var encounter_specs: Dictionary = {}
var apartment_note := ""
var save_path := Campaign.SLOT
var autoplay := false
var measure_run := true

func _ready() -> void:
	for line in FileAccess.get_file_as_string("res://content/encounters.txt").split("\n",false):
		if line.begins_with("#"): continue
		var a := line.split("|")
		if a.size() == 5: encounter_specs[a[0]+":"+a[1]] = {"mode":a[2],"a":a[3],"b":a[4]}
	add_child(arena)
	arena.start_world("home",false,0,0,[],false,"",{"showcase":true})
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
	gap.add_child(map_sheet)
	map_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_sheet.hop_requested.connect(func(i: int):
		if mode=="mapbook": BusBook.hop(self,i))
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
	var scroll := preload("res://scripts/menu_scroll.gd").new()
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

const CARDS := [
	["Two shifts · Clear both crews","rounds",3,"The night crew asked for a rematch. The morning crew came early."],
	["Corner duty · Hold the lane","guard",4,"Keep Sonny’s corner clear until the towel is through."],
	["Roadwork · Run the circuit","relay",5,"Five hecklers. Three bells. You don't have to beat the hecklers."]
]
const FUTURE := {
	"meals":["Meal plan",1450,"Octavia circles the dining hall with the late breakfast."],
	"books":["Books & supplies",850,"She writes her name in the new lab book."],
	"bus":["Transit pass",510,"She tapes a spare ticket inside the cover of her phone."],
	"housing":["Housing deposit",2630,"She asks where they keep the forms for next year."]
}
var proposed: Array = []
var challenge := -1

func late_card() -> void:
	stage_title.text = "Sonny’s late card"
	text.text = "‘Hope you saved room for overtime.’ Extra rounds, no calendar cost or cash prizes."
	hud.text = "NINTH ROUND · Win a card to mark it"
	for i in range(CARDS.size()):
		var stamp := "+ " if i in c.s.get("cards_won",[]) else ""
		btn(rows,"bout_"+str(i),stamp+CARDS[i][0],func():
			challenge = i
			var card: Array = CARDS[i]
			mode = "fight"
			arena.start_world("home",true,card[2],c.s.plus+1,c.s.moves,c.s.relation>=2,"",{"mode":card[1],"cue":card[3]})
			render())
	btn(rows,"street","Back to the block",to_city)

func plan_college() -> void:
	stage_title.text = "Three envelopes"
	hud.text = "OCTAVIA · A plan, not a payment"
	var left := 5000
	for item in proposed: left -= FUTURE[item][1]
	text.text = "‘What if we plan for the first week instead of four years?’ Pick three priorities for the first $5,000. The rest stays in reserve."
	work.text = "%d of 3 envelopes · $%d in reserve" % [proposed.size(),left]
	for item in FUTURE:
		var cost: int = FUTURE[item][1]
		var active: bool = item in proposed
		btn(rows,"plan_"+item,"%s%s · $%d" % ["+ " if active else "",FUTURE[item][0],cost],func():
			if active: proposed.erase(item)
			elif cost <= left and proposed.size()<3: proposed.append(item)
			render()).disabled = not active and (cost > left or proposed.size()>=3)
	btn(rows,"sign","Write the plan · One slot",func():
		if mode != "planning" or proposed.size()!=3 or c.s.has("future"): return
		c.s.future = proposed.duplicate()
		c.s.note = FUTURE[proposed[0]][2]+" Madison keeps the envelopes in the jar."
		c.advance()
		save()
		to_city()).disabled = proposed.size()!=3
	btn(rows,"street","Keep thinking",to_city)

func to_city() -> void:
	card_index=-1
	challenge = -1
	mode = "city"
	quest = {}
	arena.start_world(c.s.district,false,0,0,[],false,"",{"showcase":true})
	render()

func request_new_run() -> void:
	if FileAccess.file_exists(save_path):
		mode = "replace_save"
		render()
	else:
		new_run()

func new_run() -> void:
	c.new_game(int(Time.get_unix_time_from_system()))
	save()
	to_city()

func resume() -> void:
	if c.load_game(save_path):
		if c.s.credits and c.s.get("curtain","") in ["epilogue","credits"]:
			mode=c.s.curtain
			render()
			return
		if recover_line(): return
		if c.s.has("seating") and Table.pending(c.s)==c.s.seating.id:
			mode="seating"
			render()
			return
		if c.s.has("sketch") and BusBook.next(c)==c.s.sketch.id:
			mode="mapbook"
			render()
			return
		if c.s.get("following",false) and Rounds.available(c.s):
			Rounds.open(self)
			return
		if c.s.has("promise") and Partners.ready(c.s):
			mode="partners"
			arena.stage_story("big_idea",0)
			render()
			return
		if c.s.has("recording") and Radio.available(c):
			mode="radio"
			arena.family_print(c.age(),c.age())
			render()
			return
		if c.s.has("supper") and Evenings.can_cook(c.s):
			mode="supper"
			render()
			return
		if c.s.has("bags"):
			visit_block()
			if c.s.bags.at>=0:
				arena.walk_target=null
				var pos:Vector2=Street.BLOCKS[c.s.district][c.s.bags.at][2]
				arena.actor.position=Vector3(pos.x,arena.actor.position.y,pos.y)
				mode="handoff"
				render()
			return
		if Pageant.recover(self): return
		if c.s.has("hearing") and c.s.progress.get("gentrified",0)==0:
			for q in c.quests:
				if q.id=="gentrified" and c.quest_available(q):
					quest=q
					choice=c.s.hearing.option
					mode="bargain"
					render()
					return
		if c.s.has("rota") and c.s.progress.get("rival",0)==0:
			for q in c.quests:
				if q.id=="rival" and c.quest_available(q):
					quest=q
					choice=c.s.rota.option
					mode="rota"
					render()
					return
		if c.s.has("pickup") and c.s.progress.get("daycare",0)==2:
			for q in c.quests:
				if q.id=="daycare" and c.quest_available(q):
					quest=q
					choice=c.s.pickup.option
					mode="pickup"
					render()
					return
		for step in [1,2]:
			var scene_id: String="brunch" if step==1 else "meeting"
			if c.s.get(scene_id,{}).get("active",false):
				for q in c.quests:
					if q.id=="big_idea" and c.quest_available(q) and c.s.progress.get("big_idea",0)==step:
						quest=q
						choice=c.s[scene_id].option
						mode=scene_id
						render()
						return
		if c.s.get("watch",{}).get("active",false):
			for q in c.quests:
				if q.id=="no_sleep" and c.quest_available(q) and c.s.progress.get("no_sleep",0)==1:
					quest=q
					choice=c.s.watch.option
					mode="monitor"
					render()
					return
		if c.s.has("cart"):
			for q in c.quests:
				if q.id=="coupon_wars" and c.quest_available(q) and c.s.progress.get(q.id,0)==0:
					quest=q
					shop_floor()
					return
		if c.s.has("outing") and c.s.outing.block==c.s.district and c.s.outing.age==c.age() and Outings.available(c.s,c.age()):
			visit_block()
			return
		if c.s.get("sale",{}).get("active",false):
			for q in c.quests:
				if q.id=="garage_sale" and c.quest_available(q) and c.s.progress.get(q.id,0)==0:
					quest = q
					mode = "sale"
					render()
					return
		if c.s.get("climb",{}).get("active",false):
			for q in c.quests:
				if q.id == "landlord" and c.quest_available(q) and c.s.progress.get("landlord",0)==1:
					quest = q
					choice = c.s.climb.option
					mode = "landing"
					render()
					return
		if c.s.has("departure") and c.can_finish():
			mode = "departure"
			render()
			return
		if c.s.has("evening_plan") and Evenings.ready(c.s):
			mode = "evening"
			render()
			return
		if c.s.get("trip",{}).get("active",false):
			for q in c.quests:
				if q.id == "gig_night" and c.quest_available(q):
					quest = q
					start_delivery()
					return
		if c.s.get("casework",{}).get("active",false):
			for q in c.quests:
				if q.id == c.s.casework.get("story","inspector") and c.quest_available(q):
					quest = q
					choice = c.s.casework.option
					begin_case()
					return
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
		"train":
			open_drill(false)
			return
		"gig":
			Dispatch.collect_job(self)
			save()
			visit_block()
			return
		"groceries":
			open_market(false)
			return
		"college":
			if not c.can_finish(): return
			c.s.departure = {"step":0,"photo":-1,"packed":[],"detours":0}
			mode = "departure"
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
	if quest.get("id","") == "big_idea" and int(c.s.progress.get("big_idea",0)) == 0:
		kitchen.setup_stall(c.day_key(4),choice == 1)
	elif quest.get("id","") in ["grandmas_recipe","rival","gentrified"]:
		var menu: String = quest.id
		if menu == "rival" and int(c.s.progress.get("rival",0)) == 1: menu = "grandmas_recipe"
		kitchen.service(c.day_key(4),count,menu,choice)
		if menu=="gentrified" and c.s.has("tabled"):
			kitchen.shared_board=c.s.tabled==1
			kitchen.service_name="One prep board" if kitchen.shared_board else "Staffed opening"
			if kitchen.shared_board: kitchen.message="No extra prep cook. Sanitize before cold prep."
	elif quest.is_empty() and c.quest_done("grandmas_recipe") and c.s.day % 3 == 0:
		kitchen.service(c.day_key(4),count,"family_special",c.s.choices.get("grandmas_recipe:2",0))
	else:
		if quest.is_empty() and c.s.day > 0: kitchen.weekday(c.day_key(4),count,c.s.day)
		else: kitchen.setup(c.day_key(4),count)
	line={"day":c.s.day,"slot":c.s.slot,"quest":quest.get("id",""),"option":choice,"rounds":3 if (quest.is_empty() and c.s.day>=3) or (quest.get("id","")=="rival" and c.s.progress.get("rival",0)==2) else 1,"index":0,"served":0,"total":0,"mistakes":0}
	if quest.is_empty():
		Radio.request(c.s,line,kitchen)
		Table.request(c.s,kitchen)
		if c.s.has("favorite"):
			kitchen.breakfast=Meal.order(c.s.favorite)
			kitchen.message+=" "+kitchen.breakfast.name+" on #3."
		if Partners.role(c.s)==1:
			kitchen.aid="runner"
			kitchen.message+=" Brittany preps #2."
	arena.build_line()
	store_line()
	render()

const LANDINGS := [
	{"mode":"guard","crew":2,"title":"Second · Fire door","scene":"Two tenants are coming up with a stroller. Somebody has parked a vending machine against the door.","cue":"Keep the marked door clear until everybody is through."},
	{"mode":"relay","crew":3,"title":"Third · Mailboxes","scene":"Somebody changed the locks. Three residents have the only copies left of the old lease.","cue":"Collect the lease copies at the three lit boxes."},
	{"mode":"clear","crew":4,"title":"Fourth · Laundry","scene":"The washers are free today. The superintendents have formed a line to stop anybody finding out.","cue":"Get past the laundry crew. A chair is within reach."},
	{"mode":"rounds","crew":3,"title":"Fifth · Boiler room","scene":"The elevator starts up, and two more managers get out. They have all been telling tenants it doesn't work.","cue":"Clear two shifts of management to reach the roof."}
]

func at_stairs() -> bool:
	return quest.get("id","") == "landlord" and c.s.progress.get("landlord",0)==1

func landing_card() -> void:
	var data: Dictionary = LANDINGS[c.s.climb.floor]
	stage_title.text = data.title
	hud.text = "FLOORS 2–5 · " + ("TENANTS WITH YOU" if choice==0 else "CLEARING THE WAY")
	text.text = data.scene
	work.text = ("Try this floor again. " if c.s.climb.retry else "")+data.cue
	btn(rows,"climb","Try again" if c.s.climb.retry else "Open the stairwell",func(): open_fight(true))
	btn(rows,"street","Return to street · keep floor",func(): c.s.climb.active=false; save(); to_city())

func finish_floor() -> void:
	if not arena.ended: return
	var route: Dictionary = c.s.climb
	c.fight_result(arena.won,arena.hits)
	route.retry = not arena.won
	if arena.won: route.floor += 1
	if route.floor == LANDINGS.size():
		c.resolve_quest(quest,route.option,"fight",true)
		c.s.erase("climb")
		save()
		to_city()
		return
	mode = "landing"
	save()
	render()

func open_fight(authored: bool) -> void:
	if not authored: quest = {}
	mode = "fight"
	var count := 2+c.day_key(7)%4
	if authored: count = mini(5,2+int(c.s.progress.get(quest.id,0)))
	var qid: String = quest.get("id","")
	var raw: Dictionary = encounter_specs.get(qid+":"+str(c.s.progress.get(qid,0)),{})
	var setup := {} if raw.is_empty() else {"mode":raw.mode,"alternate":choice == 1,"cue":raw.b if choice == 1 else raw.a}
	if not authored:
		setup=arena.street_card(c.s.district,c.day_key(71))
	if at_stairs():
		var landing: Dictionary = LANDINGS[c.s.climb.floor]
		count = landing.crew
		setup = {"mode":landing.mode,"cue":landing.cue,"alternate":choice==1,"location":landing.title}
	elif qid == "landlord":
		setup.location = "Roof · Mint garden"
	elif qid in ["inspector","gentrified"] and c.s.progress.get(qid,0)==1:
		var bakery:=qid=="inspector"
		var leaders:=["seal","scale"] if bakery else ["area","district"]
		if choice==1: leaders.reverse()
		if not bakery and c.s.get("tabled",0)!=0: count=2
		setup={"mode":"rounds","leaders":leaders,"location":"Bakery · inspection crew" if bakery else "Regional office","cue":Arena.LESSON[leaders.front()]}
	elif qid == "gentrified" and int(c.s.progress.get(qid,0))==3:
		if c.s.get("tabled",2)!=2: count=4
		setup.location = "Walk-in · Opening night"
	if qid == "league" and int(c.s.progress.get(qid,0)) == 2:
		setup.birthday=true
		setup.corner=c.s.get("title_corner","") if corner_ready(c.s.get("title_corner","")) else ""
	var final_bouts := {"gentrified":3,"landlord":2,"inspector":2,"rival":3,"no_sleep":1,"daycare":1}
	if final_bouts.has(qid) and c.s.progress.get(qid,0)==final_bouts[qid]: setup.boss=qid
	arena.start_world(c.s.district,true,count,int(c.s.plus),c.s.moves,c.s.relation >= 2,"kitchen" if qid in ["rival","inspector","gentrified"] else "",setup)
	render()

func open_market(authored: bool) -> void:
	if authored:
		c.s.cart={"choice":choice,"goods":[],"at":-1}
		shop_floor()
		return
	if not authored: quest = {}
	market.open(c.day_key(9),c.available_cents(),Partners.role(c.s)==0)
	mode = "market"
	render()

func checkout() -> void:
	if not market.valid(): return
	var names: Array = []
	for idx: int in market.basket: names.append(market.products[idx].name)
	if not c.buy_groceries(market.total(),market.shelf_total(),names,not quest.is_empty()): return
	if not quest.is_empty():
		c.s.erase("cart")
		var deposit_note: String = c.s.note
		c.resolve_quest(quest,choice,"errand",true)
		c.s.note += "\n"+deposit_note
	notice = "%s at checkout · %s saved." % [market.dollars(market.total()),market.dollars(market.shelf_total()-market.total())]
	save()
	to_city()

var loan_payment := 0

func show_ledger() -> void:
	stage_title.text = "The Debt · Payment slip"
	hud.text = "Cash $%d · Owed $%d · College money stays put" % [c.s.wallet,c.s.debt]
	var first := int(c.s.progress.get("debt",0)) == 0
	var keep := mini(c.payment_limit(),maxi(0,int(c.s.wallet)-90))
	var left := int(c.s.wallet)-loan_payment
	text.text = ("First installment: up to $30." if first else "Close the account or make another payment.")
	text.text += "\nBills in %d days: up to $90. Cash after: $%d." % [7-int(c.s.day)%7,left]
	work.text = "No money due today if you come back later."
	if loan_payment > 0:
		work.text = "Balance after: $%d. " % (c.s.debt-loan_payment)
		work.text += "Short $%d for bills." % (90-left) if left < 90 else "Bills covered."
	var history: Array = c.s.get("debt_book",[])
	if not history.is_empty():
		var last: Dictionary = history.back()
		text.text += "\nLast receipt: $%d on day %d." % [last.amount,last.day+1]
	var a := pair()
	btn(a,"installment","Up to $30",func(): loan_payment=mini(30,c.payment_limit()); render()).disabled = c.payment_limit()==0
	btn(a,"reserve","Leave $90",func(): loan_payment=keep; render()).disabled = keep==0
	if not first:
		btn(rows,"balance","Pay remaining $%d" % c.s.debt,func(): loan_payment=c.s.debt; render()).disabled = c.payment_limit()<c.s.debt
	btn(rows,"pay","Pay $%d · One slot" % loan_payment,confirm_payment).disabled = loan_payment <= 0
	btn(rows,"later","Come back later",to_city)

func confirm_payment() -> void:
	if mode != "ledger" or not c.resolve_quest(quest,choice,"errand",true,loan_payment): return
	save()
	to_city()

func stage_choice(option: int) -> void:
	if quest.is_empty(): return
	choice = option
	if quest.id=="pageant" and c.s.progress.get("pageant",0)==0:
		Pageant.begin(self)
		return
	if quest.id=="big_idea" and int(c.s.progress.get("big_idea",0)) in [1,2]:
		mode="brunch" if c.s.progress.big_idea==1 else "meeting"
		if not c.s.has(mode): c.s[mode]={"active":true,"option":choice,"pieces":[0,0,0],"step":0}
		c.s[mode].active=true
		choice=c.s[mode].option
		save()
		render()
		return
	if quest.id=="no_sleep" and c.s.progress.get("no_sleep",0)==1:
		if not c.s.has("watch"):
			c.s.watch={"stage":0,"option":choice,"retry":false,"active":true}
		c.s.watch.active=true
		choice=c.s.watch.option
		mode="monitor"
		save()
		render()
		return
	if at_stairs():
		if not c.s.has("climb"):
			c.s.climb = {"floor":0,"option":choice,"active":true,"retry":false}
		choice = c.s.climb.option
		c.s.climb.active = true
		mode = "landing"
		save()
		render()
		return
	if quest.id=="garage_sale" and int(c.s.progress.get("garage_sale",0))==0:
		if not c.s.has("sale"):
			c.s.sale = {"active":true,"index":0,"sales":[],"option":option,"last":"All proceeds go in the college jar.","counter":false}
		c.s.sale.active=true
		mode="sale"
		save()
		render()
		return
	if quest.id == "debt" and c.quest_stage(quest).objective == "errand":
		loan_payment = c.payment_limit()
		if option == 1: loan_payment = mini(loan_payment,maxi(0,int(c.s.wallet)-90))
		mode = "ledger"
		render()
		return
	if quest.id == "gig_night":
		start_delivery()
		return
	if quest.id == "inspector" or (quest.id == "grandmas_recipe" and int(c.s.progress.get(quest.id,0)) == 0):
		begin_case()
		return
	if quest.id=="gentrified" and c.s.progress.get("gentrified",0)==0:
		c.s.hearing={"option":choice,"proven":[],"witness":-1,"omit":-1,"mistake":false}
		mode="bargain"
		save()
		render()
		return
	if quest.id=="rival" and c.s.progress.get("rival",0)==0:
		c.s.rota={"jobs":[],"option":choice}
		mode="rota"
		save()
		render()
		return
	if quest.id=="daycare" and c.s.progress.get("daycare",0)==2:
		c.s.pickup={"step":0,"option":choice,"time":40.0,"untimed":false}
		mode="pickup"
		save()
		render()
		return
	if quest.id == "daycare" and int(c.s.progress.get(quest.id,0)) == 0:
		mode = "paperwork"
		render()
		return
	if quest.id == "coupon_wars" and int(c.s.progress.get(quest.id,0)) == 0:
		open_market(true)
		return
	var kind: String = c.quest_stage(quest).objective
	match kind:
		"fight": open_fight(true)
		"cook": open_kitchen(true)
		"train": open_drill(true)
		_:
			c.resolve_quest(quest,choice,kind,true)
			save()
			to_city()

func open_drill(authored: bool) -> void:
	if not authored: quest = {}
	drill.begin(authored and choice == 1)
	sonny = arena.build_sonny_corner()
	mode = "drill"
	render()

func show_drill_status() -> void:
	text.text = drill.cue()
	work.text = "%d/3 clean reads  ·  %d reset%s" % [drill.progress,drill.missed,"" if drill.missed == 1 else "s"]
	if is_instance_valid(sonny):
		sonny.rotation.z = -.19 if drill.phase == "tell" else (.13 if drill.phase == "open" else 0.0)
		sonny.position.z = -.05 if drill.phase == "tell" else -.35
	if buttons.has("finish_drill"): buttons.finish_drill.disabled = not drill.passed()

func drill_react(action_id: String) -> void:
	drill.react(action_id)
	show_drill_status()

func finish_drill() -> void:
	if not drill.passed(): return
	if quest.is_empty() and not drill.course.is_empty():
		if not c.s.has("lessons"): c.s.lessons=[]
		if not drill.course in c.s.lessons: c.s.lessons.append(drill.course)
		if not drill.course in c.s.moves: c.s.moves.append(drill.course)
		c.s.xp+=8
		c.s.note="Sonny: ‘The city’ll give you plenty of practice.’ "+Drill.CURRICULUM[drill.course][1]
		c.advance()
	elif quest.is_empty(): c.train()
	else: c.resolve_quest(quest,choice,"train",true)
	save()
	to_city()

func daycare_form(action_id: String) -> void:
	if action_id == "submit":
		if c.daycare_action(action_id,choice) and c.resolve_quest(quest,choice,"errand",true):
			notice = "Placement recorded. The director offers an optional spar; it does not decide admission."
			save()
			to_city()
	else:
		c.daycare_action(action_id,choice)
		save()
		render()

func daycare_skip_spar(option: int) -> void:
	if quest.get("id","") != "daycare" or int(c.s.progress.get("daycare",0)) != 1 or c.s.daycare.admission.is_empty(): return
	c.resolve_quest(quest,option,"fight",true)
	c.s.note = "The director puts away the gloves. Your placement still stands."
	save()
	to_city()

func settlement() -> void:
	if mode == "fight":
		if quest.get("id","")=="no_sleep" and c.s.has("watch"):
			finish_watch()
			return
		if at_stairs():
			finish_floor()
			return
		if quest.get("id","")=="big_idea" and arena.won: c.s.erase("brunch")
		if challenge >= 0 and arena.won:
			if not c.s.has("cards_won"): c.s.cards_won = []
			if challenge not in c.s.cards_won: c.s.cards_won.append(challenge)
		var was_quest := not quest.is_empty()
		if arena.won and was_quest:
			var q := quest
			c.fight_result(true,arena.hits)
			c.resolve_quest(q,choice,"fight",true)
			if q.id=="gentrified" and c.quest_done(q.id) and c.s.has("tabled"): c.s.note+=" "+TERMS[c.s.tabled][4]
		else:
			c.fight_result(arena.won,arena.hits)
		notice = "" if arena.won else "You can retry or do something else. No life penalty."
		if card_index>=0 and arena.won: finish_card()
	elif mode == "cook":
		if not kitchen.finished: return
		if not kitchen.local.is_empty(): line.booking=kitchen.local
		if not kitchen.family.is_empty(): line.table=kitchen.family
		line.served+=kitchen.served
		line.total+=kitchen.total
		line.mistakes+=kitchen.mistakes
		if line.index+1<line.rounds:
			line.index+=1
			mode="briefing"
			store_line()
			render()
			return
		c.s.erase("rail")
		var good: bool=line.served*2 >= line.total
		if quest.is_empty():
			c.cook_result(line.served,line.total)
			Regulars.settle(c.s,line)
			Radio.settle(c.s,line)
			Table.settle_shift(c.s,line)
			if line.get("favorite_served",false): c.s.erase("favorite")
			Meal.pack(c.s,line)
			Rounds.settle(c.s,line,kitchen)
			if line.has("booking"): Neighborhood.record(c.s,line.booking)
		else:
			var q := quest
			var shift: bool = c.s.slot == 1
			var resolved: bool = c.resolve_quest(q,choice,"cook",good)
			if resolved and q.id=="gentrified":
				c.s.window_log={"recalls":line.get("recalls",0),"guests":line.get("handoffs",0)}
				if c.s.window_log.guests==3: c.s.note+=" "+("Three clean calls. Nell turns the printer off with her elbow." if c.s.window_log.recalls==0 else "The bus leaves with every box on board.")
			if kitchen.portable:
				var earnings := kitchen.served * (3 if kitchen.walk_up else 2)
				c.s.wallet += earnings
				if shift or not resolved: c.advance()
				if not resolved: c.s.note = "Brittany: “Let’s try again.” No story progress."
				c.s.note += "\nFolding-table sales: $%d." % earnings
				if resolved: c.s.note+=" Brittany returns on day %d." % (c.s.monthly.big_idea+4)
			elif shift:
				var story_note: String = c.s.note
				c.cook_result(line.served,line.total)
				if good: c.s.note = story_note+"\n"+c.s.note
			if not good: notice = "Serve at least half the tickets to complete this quest."
		notice += ("\n" if not notice.is_empty() else "") + "%d/%d tickets served. %d station mistakes." % [line.served,line.total,line.mistakes]
		line={}
	save()
	to_city()

var run_idle := 0.0
var run_focused := true

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventKey:
		run_idle=0.0

func count_run(dt: float) -> void:
	if not measure_run or autoplay or not run_focused or c.s.is_empty() or c.s.get("credits",false): return
	if mode in ["title","help","replace_save","timecard","paused_line","credits"]: return
	var seconds:=clampf(dt,0.0,maxf(0.0,30.0-run_idle))
	run_idle+=seconds
	if seconds<=0: return
	if not c.s.has("timecard"):
		c.s.timecard={}
		c.s.partial_clock=true
	var key: String = c.s.district
	c.s.timecard[key]=c.s.timecard.get(key,0.0)+seconds

func elapsed_text(seconds: float) -> String:
	var n:=int(seconds)
	return "%d:%02d:%02d" % [int(n/3600),int(n/60)%60,n%60]

func show_timecard() -> void:
	stage_title.text="Family calendar"
	var card: Dictionary=c.s.get("timecard",{})
	var seconds: float=card.values().reduce(func(a,b): return a+b,0.0)
	hud.text=("Partial run" if c.s.get("partial_clock",false) else "Time to college" if c.s.credits else "Active play")+"   /   "+elapsed_text(seconds)
	var places:=PackedStringArray()
	for key in Campaign.DISTRICT_NAMES:
		places.append("%s   %s" % [Campaign.DISTRICT_NAMES[key],elapsed_text(card.get(key,0.0))])
	text.text="\n".join(places)
	var done:=0
	for story in c.quests:
		if c.quest_done(story.id): done+=1
	work.text="Day %d   /   %d stories   /   %d walks\nSaved here only. Pauses after 30s idle and stops at credits." % [c.s.day+1,done,c.s.get("album",{}).size()]
	if Partners.role(c.s)>=0: work.text+="\n"+Partners.EFFECT[Partners.role(c.s)]
	btn(rows,"back","Back",func(): mode=clock_origin; render())

var clock_origin := "city"
func open_timecard() -> void:
	clock_origin=mode
	mode="timecard"
	render()

func _process(dt: float) -> void:
	count_run(dt)
	if not is_instance_valid(work) or autoplay: return
	if mode in ["city","fight","walk","apartment"]:
		var key := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		if is_instance_valid(stick): arena.move = stick.vector if key.is_zero_approx() else key.normalized()
	if mode == "walk":
		nearby_door()
		if c.s.has("pickup"): tick_pickup(dt)
	if mode == "aisles": check_aisle()
	if mode == "apartment": show_apartment_status()
	if mode == "inquiry": show_case_status()
	if mode == "drill":
		drill.tick(dt)
		show_drill_status()
	if mode == "cook":
		kitchen.tick(dt)
		checkpoint_age+=dt
		if checkpoint_age>=5: store_line()
	if mode not in ["cook","fight"]: return
	update_gate += dt
	if update_gate > .18:
		update_gate = 0
		update_live()
		if (mode == "cook" and kitchen.finished) or (mode == "fight" and arena.ended):
			if not buttons.has("finish_activity"):
				var leave: Button = buttons.leave if mode=="fight" else buttons.pause_line
				leave.hide()
				buttons.erase("leave" if mode=="fight" else "pause_line")
				btn(rows,"finish_activity","See result" if mode=="fight" else ("Next seating" if line.index+1<line.rounds else "Settle service"),settlement)

func action(kind: String) -> void:
	arena.strike(kind)
	update_live()

func station_tap(station: String) -> void:
	if mode != "cook": return
	var prior:=kitchen.served
	var id:=kitchen.active
	var first:=id==0
	var plated:=""
	if station=="Plate" and line.has("batch") and line.index==1:
		for t in kitchen.orders:
			if t.id==id: plated=t.recipe.steps[1]
	if kitchen.use(station): arena.work_at(station)
	if kitchen.served>prior:
		if plated!="": Meal.plate(line.batch,plated)
		if id==2 and not kitchen.breakfast.is_empty(): line.favorite_served=true
	if kitchen.local.has("slip"):
		mode="slip"
		store_line()
		render()
		return
	if first and kitchen.served>prior and line.has("radio") and line.index==0: line.radio.served=true
	if first and kitchen.served>prior and line.has("regular"): line.regular.served=true
	if kitchen.served>prior and line.get("quest","")=="gentrified" and line.get("handoffs",0)<3 and prior>=int(kitchen.total*line.get("handoffs",0)/3.0):
		line.guest=posmod(kitchen.seed+choice+2*line.get("handoffs",0),3)
		line.recalls=line.get("recalls",0)
		line.callout=kitchen.message
		line.correction=false
		mode="window"
		store_line()
		render()
		return
	update_live()

func update_live() -> void:
	if mode == "fight":
		hud.text = "DUFF  %d HP    •    %d left    •    %d momentum" % [arena.hp,arena.remaining(),arena.flow]
		text.text = "Round won." if arena.ended and arena.won else ("Round lost. No life penalty." if arena.ended else arena.message)
		var hint:=arena.watch_hint()
		if buttons.has("jab"):
			buttons.jab.text="Counter" if hint=="Counter" else ("Jab +" if hint=="Jab" else "Jab")
			buttons.heavy.text="Heavy +" if hint=="Heavy" else "Heavy"
		var tag:=arena.tag_move()
		work.text = ("Holding %s ×%d. " % [arena.weapon,arena.weapon_uses] if arena.weapon_uses > 0 else "") + {"Check":"Madison: body check.","Cover":"Madison: cover at 35 HP or less.","Locked":"Family time twice unlocks Madison.","Wait":"Move closer to tag Madison.","Used":"Madison already tagged."}[tag]
		if buttons.has("tag"):
			buttons.tag.text="Tag" if tag in ["Wait","Locked","Used"] else tag
			buttons.tag.disabled=tag not in ["Check","Cover"] or arena.ended
		var goal: String = arena.objective.hint()
		if not goal.is_empty(): work.text += "\n"+goal
	elif mode == "cook":
		text.text = kitchen.message
		for station in ["Grill","Fryer"]:
			if buttons.has(station):
				buttons[station].text = station+" • busy" if kitchen.busy(station) else station
		arena.rail_state(kitchen.orders,kitchen.clock)
		hud.text = "LINE  %d/%d served    •    %ds" % [kitchen.served,kitchen.total,int(kitchen.clock)]
		var lines: PackedStringArray = []
		for t in kitchen.orders:
			var step: String = t.recipe.steps[t.step]
			if Neighborhood.cue(kitchen,t) and not t.get("miscall",false) and Partners.role(c.s)!=2: step="Finish?"
			if t.ready > kitchen.clock: step = "%.1fs > %s" % [t.ready-kitchen.clock,step]
			var time := maxi(0,ceili(t.deadline-kitchen.clock))
			var marker := "> " if t.id == kitchen.active else "   "
			lines.append("%s%d  %s · %s · %ds" % [marker,int(t.id)+1,t.recipe.name,step,time])
		if not kitchen.local.is_empty(): hud.text=Neighborhood.status(kitchen)
		if line.has("batch") and line.index==1: hud.text=Meal.hint(line.batch)
		if buttons.has("side"):
			buttons.side.disabled=Meal.eligible(line,kitchen).is_empty()
			buttons.side.text="Use side ×"+str(line.batch.pans)
			if kitchen.finished: buttons.side.hide()
		work.text = "\n".join(lines) if not lines.is_empty() else "Rail is clear for now."
		if kitchen.portable or kitchen.shared_board:
			work.text += "\nBoard: " + ("needs sanitation before cold prep." if kitchen.dirty_board else "clean.")
		for i in range(3):
			var b: Button = buttons.get("ticket"+str(i))
			if b:
				b.disabled = i >= kitchen.orders.size()
				b.text = "—"
				if not b.disabled:
					var selected: bool = kitchen.orders[i].id==kitchen.active
					b.text = ("> " if selected else "")+"Ticket %d" % (int(kitchen.orders[i].id)+1)
					b.add_theme_color_override("font_color",ORANGE if selected else CREAM)

func enter_apartment() -> void:
	quest = {}
	mode = "apartment"
	var data := c.home_episode()
	var locations: Array = HomeLife.LOCATIONS.duplicate()
	locations.append(HomeLife.TABLE)
	var tags: Array = data.labels.duplicate()
	tags.append("Kitchen table")
	arena.build_apartment(locations,tags,c.s.photos.size())
	apartment_note = "Walk to a task and tap Interact. The window and the fridge don’t cost a time slot."
	render()

func apartment_near() -> int:
	if not is_instance_valid(arena.actor): return -1
	var where := Vector2(arena.actor.position.x,arena.actor.position.z)
	for i in range(HomeLife.LOCATIONS.size()):
		if where.distance_to(HomeLife.LOCATIONS[i]) <= 1.23: return i
	if where.distance_to(HomeLife.TABLE) <= 1.38: return 2
	return -1

func show_apartment_status() -> void:
	if not buttons.has("home_interact"): return
	var index := apartment_near()
	var data := c.home_episode()
	var b: Button = buttons.home_interact
	b.disabled = index < 0
	b.text = "Interact" if index < 0 else ("Kitchen table" if index == 2 else data.labels[index])
	var count := 0
	for task: String in data.tasks:
		if c.home_task_done(task): count += 1
	work.text = "%d/2 tasks  ·  %d fridge photos  ·  Octavia: %s" % [count,c.s.photos.size(),Campaign.AGES[c.age()]]

func apartment_interact() -> void:
	var index := apartment_near()
	if index < 0: return
	if index == 2:
		if c.home_episode_ready():
			mode = "home_choice"
			render()
		else:
			apartment_note = "Madison is at the table. You can come back after both tasks, or leave for the city."
			text.text = apartment_note
		return
	var data := c.home_episode()
	if c.remember_home_task(data.tasks[index]): save()
	apartment_note = data.task_notes[index]
	text.text = apartment_note
	show_apartment_status()

func apartment_decide(option: int) -> void:
	if not c.complete_home_episode(option): return
	save()
	to_city()

func start_delivery() -> void:
	var index := int(c.s.progress.get("gig_night",0))
	if c.s.get("trip",{}).get("index",-1) != index:
		c.s.trip = Dispatch.start(index,choice)
	c.s.trip.active = true
	choice = c.s.trip.option
	mode = "dispatch"
	save()
	render()

func delivery_controls() -> void:
	var trip: Dictionary = c.s.trip
	var info: Dictionary = Dispatch.TRIPS[trip.index]
	var routed := Dispatch.finished(trip)
	stage_title.text = "Riverside · "+Dispatch.NAMES[trip.at]
	hud.text = "%d min · %s" % [trip.minutes,("Curbside pickup" if trip.index == 1 else "$5 extra by %d min" % info.limit)]
	text.text = trip.log
	if routed:
		work.text = "Drop the fare, then settle his complaint outside." if trip.index == 1 else "Route complete · Extra tip $%d" % Dispatch.bonus(trip)
		btn(rows,"trip_finish","Meet the fare outside" if trip.index == 1 else "Collect delivery pay",finish_trip)
	else:
		work.text = info.tasks[trip.step]+" at "+Dispatch.NAMES[info.stops[trip.step]]+" · "+str(trip.step+1)+"/"+str(info.stops.size())
		if trip.at == info.stops[trip.step]:
			btn(rows,"trip_drop",info.tasks[trip.step],func(): Dispatch.close_stop(trip); save(); render())
		for d in Dispatch.LINKS[trip.at]:
			btn(rows,"drive_"+str(d),"%s · %d min" % [Dispatch.NAMES[d],Dispatch.cost(trip,d)],func(): Dispatch.travel(trip,d); save(); render())
	btn(rows,"map","Read the route card",func(): mode="trip_map"; render())
	btn(rows,"park","Park here · keep route",func(): trip.active=false; save(); to_city())

func finish_trip() -> void:
	var trip: Dictionary = c.s.trip
	if not trip.active or not Dispatch.finished(trip): return
	trip.active = false
	if trip.index == 1:
		save()
		open_fight(true)
		return
	if not c.resolve_quest(quest,trip.option,"errand",true): return
	var result: String = c.s.note
	var extra := Dispatch.bonus(trip)
	c.s.wallet += extra
	if trip.index == 2:
		c.s.wallet += 5 # The marked singles are separate from route pay.
		c.deposit(5)
		result += "\n"+c.s.note
	c.s.note = result+"\nRoute bonus $%d." % extra
	save()
	to_city()

func grocery_ledger() -> void:
	stage_title.text = "The fridge · receipts"
	var ledger: Array = c.s.get("receipts",[] if c.s.last_receipt.is_empty() else [c.s.last_receipt])
	var week := int(c.s.day/7)
	var totals := [0,0]
	var visits := [0,0]
	var discounts := [0,0]
	for receipt in ledger:
		var period := week-int(receipt.day/7)
		if period in [0,1]:
			visits[period] += 1
			totals[period] += receipt.total
			discounts[period] += receipt.savings
	hud.text = "Week %d · Grocery spending" % (week+1)
	text.text = "This week: %s / trips: %d · saved %s\nLast week: %s / trips: %d · saved %s" % [market.dollars(totals[0]),visits[0],market.dollars(discounts[0]),market.dollars(totals[1]),visits[1],market.dollars(discounts[1])]
	if not ledger.is_empty():
		var recent: Dictionary = ledger.back()
		work.text = "Day %d · %s · %s" % [recent.day+1,", ".join(recent.items),market.dollars(recent.total)]
		btn(rows,"refill","Reprice last basket",func():
			market.basket.clear()
			for name_tag in recent.items:
				for n in range(market.products.size()):
					if market.products[n].name == name_tag: market.toggle(n)
			mode="market"
			render()
			var delta := market.total()-int(recent.total)
			work.text = "Same basket: %s %s. No charge until checkout." % [market.dollars(absi(delta)),("more" if delta > 0 else "less") if delta else "difference"])
	else:
		work.text = "No receipts yet. Come back after checkout."
	btn(rows,"back","Back to the aisle",func(): mode="market"; render())

func begin_case() -> void:
	Inspection.begin(c.s,choice,quest.id)
	var info := Inspection.current(c.s)
	arena.open_case_room(info)
	var at: int = c.s.casework.at
	if at != -1:
		var p: Vector2 = info.points[at]
		arena.actor.position = Vector3(p.x,0,p.y+.48)
		arena.update_camera()
	mode = "inquiry"
	save()
	render()

func near_site() -> int:
	var here := Vector2(arena.actor.position.x,arena.actor.position.z)
	var entry := Inspection.current(c.s)
	for i in range(3):
		if here.distance_to(entry.points[i]) < 1.25: return i
	return -1

func examine() -> void:
	var i := near_site()
	if i < 0: return
	c.s.casework.at = i
	if i not in c.s.casework.read: c.s.casework.read.append(i)
	save()
	render()

func case_controls() -> void:
	var entry := Inspection.current(c.s)
	var casework: Dictionary = c.s.casework
	stage_title.text = entry.room
	hud.text = quest.title+" · %d/3 clues · %s" % [casework.read.size(),quest.stages[casework.index].title]
	if mode == "case_book":
		text.text = "Case notes"
		for i in casework.read: text.text += "\n%s: %s" % [entry.sites[i],entry.notes[i]]
		btn(rows,"file_claim","Make the case",func(): mode="theory"; render()).disabled = casework.read.size() < 3
		btn(rows,"case_back","Keep looking",func(): mode="inquiry"; render())
	elif mode == "theory":
		text.text = entry.question
		for i in range(3): btn(rows,"theory_"+str(i),entry.claims[i],func(): make_case(i))
		btn(rows,"case_book","Read notes",func(): mode="case_book"; render())
	else:
		text.text = "Move or tap a station, then inspect it." if casework.at == -1 else entry.notes[casework.at]
		var stations := pair()
		for i in range(3):
			btn(stations,"find_"+str(i),("+ " if i in casework.read else "")+entry.sites[i],func(): arena.walk_to_site(entry.points[i]))
		var hand := pair()
		stick = Stick.new()
		hand.add_child(stick)
		stick.moved.connect(func(v: Vector2): arena.walk_target=null; arena.move=v)
		var actions := VBoxContainer.new()
		actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hand.add_child(actions)
		btn(actions,"inspect_here","Inspect",examine)
		btn(actions,"case_book","Case notes",func(): mode="case_book"; render())
		btn(actions,"case_exit","Leave with notes",func(): c.s.casework.active=false; save(); to_city())
		show_case_status()

func show_case_status() -> void:
	var at := near_site()
	buttons.inspect_here.disabled = at == -1
	buttons.inspect_here.text = "Move closer" if at == -1 else "Read: "+Inspection.current(c.s).sites[at]
	work.text = "Open Case notes to make your case." if c.s.casework.read.size() == 3 else "Look for the missing recipe." if quest.id == "grandmas_recipe" else "Look for mismatched details."

func make_case(i: int) -> void:
	var info := Inspection.current(c.s)
	if c.s.casework.read.size() != 3 or i not in [0,1,2]: return
	if i != info.answer:
		work.text = info.why[i]
		return
	c.s.casework.solved = true
	c.s.casework.active = false
	save()
	if c.s.casework.index == 0:
		c.resolve_quest(quest,choice,"errand",true)
		notice = info.why[i]
		save()
		to_city()
	else:
		open_fight(true)
		arena.message = info.why[i]+" "+arena.message

func visit_block() -> void:
	arena.start_world(c.s.district,false,0,0,[],false)
	Street.place(arena)
	mode = "walk"
	render()

func nearby_door() -> void:
	var at := Street.near(c.s.district,arena.actor.position)
	buttons.enter.disabled = at < 0
	buttons.enter.text = "Enter" if at<0 else "Open · "+Street.BLOCKS[c.s.district][at][0]
	if c.s.has("pickup"): buttons.enter.text="Collect" if at<0 else "Visit · "+Street.BLOCKS.market[at][0]
	if c.s.has("outing"): buttons.enter.text = "Check here" if at<0 else "Check · "+Street.BLOCKS[c.s.district][at][0]

func walk_controls() -> void:
	stage_title.text = Campaign.DISTRICT_NAMES[c.s.district]
	text.text = "Move with the stick, or tap a destination to walk. Open it when you reach the mat."
	if c.s.has("outing"):
		var p: Dictionary = c.s.outing
		hud.text = "OUTING   /   Stop %d of 2   /   One slot to finish" % (p.step+1)
		text.text = Outings.TRAILS[p.block][p.age][2*p.step+1]
		work.text = "Walk to the matching place and check the mat."
	if c.s.has("bags"): Dispatch.docket(self)
	if c.s.has("pickup"): tick_pickup(0)
	var hand := pair()
	stick = Stick.new()
	hand.add_child(stick)
	stick.moved.connect(func(v: Vector2): arena.walk_target=null; arena.move=v)
	var directions := VBoxContainer.new()
	directions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand.add_child(directions)
	for i in range(0,4,2):
		var line := HBoxContainer.new()
		directions.add_child(line)
		for j in [i,i+1]:
			var dest: Array = Street.BLOCKS[c.s.district][j]
			btn(line,"door_"+str(j),"Ninth Round" if dest[1]=="ninth" else dest[0],func(): arena.walk_to_site(dest[2]))
	var actions := pair()
	btn(actions,"enter","Enter",func():
		var at := Street.near(c.s.district,arena.actor.position)
		if at < 0: return
		if c.s.has("bags"):
			Dispatch.at_door(self,at)
			return
		if c.s.has("outing"):
			if not Outings.stop(c,at):
				work.text = "Not here. Try another mat. No time lost."
				return
			save()
			if c.s.has("outing"): render()
			else: to_city()
			return
		if c.s.has("pickup"):
			pickup_visit(at)
			return
		mode = "bus" if at==3 else "venue"
		render())
	btn(actions,"back","Cancel job" if c.s.has("bags") else "Pause route" if c.s.has("pickup") else ("End walk" if c.s.has("outing") else "City menu"),func():
		if c.s.has("pickup"):
			pause_pickup()
			return
		if c.s.has("bags"):
			c.s.erase("bags")
			c.s.note="Delivery returned. No tip or time spent."
			save()
		if c.s.has("outing"):
			c.s.erase("outing")
			save()
		to_city())
	nearby_door()

func venue_controls() -> void:
	var at := Street.near(c.s.district,arena.actor.position)
	if at<0:
		to_city()
		return
	var place: Array = Street.BLOCKS[c.s.district][at]
	stage_title.text = place[0]
	hud.text = Campaign.DISTRICT_NAMES[c.s.district]
	match place[1]:
		"ninth":
			btn(rows,"work","Work the shift",func(): city_action("cook")).disabled = c.s.slot!=1
			btn(rows,"practice","Train with Sonny",func(): city_action("train"))
		"stoop":
			btn(rows,"family","Family · Skip shift" if c.s.slot==1 else "Family time · 1 slot",func(): city_action("family"))
			if c.can_start_home_episode(): btn(rows,"visit","Go upstairs",enter_apartment)
		"grocer": btn(rows,"shop","Shop for groceries",func(): city_action("groceries"))
		"dispatch": btn(rows,"job","Take a delivery",func(): city_action("gig"))
	for q in c.quests:
		if q.id not in place[3]: continue
		if c.quest_done(q.id):
			work.text += "+ "+q.title+"  "
		else:
			btn(rows,"place_"+q.id,q.title+" · "+c.quest_stage(q).title,func(): quest=q; mode="story"; render()).disabled = not c.quest_available(q)
	btn(rows,"outside","Step outside",func(): mode="walk"; render())
	btn(rows,"back","City menu",to_city)

func render() -> void:
	map_sheet.hide()
	for old in rows.get_children():
		rows.remove_child(old)
		old.queue_free()
	buttons.clear()
	rows.get_parent().cancel_swipe()
	rows.get_parent().scroll_vertical = 0
	arena.walk_target = null
	arena.move = Vector2.ZERO
	work.text = ""
	text.text = ""
	hud.text = ""
	arena.visible = mode!="mapbook"
	match mode:
		"ladder": ladder_controls()
		"timecard": show_timecard()
		"aisles": aisle_controls()
		"shelf": look_at_shelf()
		"till": till_controls()
		"followup": Rounds.controls(self)
		"seating": Table.controls(self)
		"pages": BusBook.pages(self)
		"mapbook": BusBook.controls(self)
		"radio": Radio.controls(self)
		"partners": Partners.controls(self)
		"slip": slip_controls()
		"booking": booking_controls()
		"paused_line","briefing": line_controls()
		"sale": sale_controls()
		"planning": plan_college()
		"late_card": late_card()
		"monitor": monitor_card()
		"pickup": pickup_card()
		"journal","story_page": notebook()
		"fridge","snapshot": album_controls()
		"pageant","fair_print": Pageant.controls(self)
		"call","callback","archive": phone_messages()
		"bargain": terms_card()
		"window": window_card()
		"rota": roster_card()
		"brunch","meeting": brittany_card()
		"landing": landing_card()
		"evening": evening_controls()
		"supper","cookbook": Evenings.table(self)
		"departure": departure_controls()
		"ledger": show_ledger()
		"scout": show_scouts()
		"dispatch": delivery_controls()
		"handoff": Dispatch.handoff(self)
		"receipts": grocery_ledger()
		"trip_map":
			stage_title.text = "River route card"
			hud.text = "Every road goes both ways"
			text.text = "Dispatch > Fish sheds > Red steps > Ferry gate\nDispatch > Clinic > Pier 6 > Ferry gate\nShortcuts: Fish sheds <> Clinic, Red steps <> Pier 6."
			work.text = "Roadwork: one extra minute on roads into or out of the fish sheds." if c.s.trip.option == 1 else "All roads open."
			btn(rows,"return_route","Return to route",func(): mode="dispatch";render())
		"inquiry","case_book","theory": case_controls()
		"title":
			stage_title.text = "Wash, Rinse, Regret"
			hud.text = "3i’d Fox Studios   •   LIFE SIM / STREET BRAWLER"
			text.text = "The restaurant closes at ten. The bills don't."
			work.text = notice
			btn(rows,"new","New game",request_new_run)
			btn(rows,"continue","Continue",resume)
			btn(rows,"help","How to play",func(): mode = "help"; render())
		"replace_save":
			stage_title.text = "Start over?"
			text.text = "Starting a new game erases the saved calendar, college fund and story progress."
			btn(rows,"cancel","Keep my save",func(): mode = "title"; render())
			btn(rows,"replace","Erase this save and start over",new_run)
		"help":
			stage_title.text = "How to play"
			text.text = "Pick one life activity per time slot. Work the shift for pay. Save for Octavia, take the bus when districts open, and follow the city’s stories. Fights improve moves, not money, and losing never costs rent or your job."
			work.text = "In a shift: choose a ticket, Prep, use its station, and Plate. Named fighters read repeated hits. Try the + button or dodge on the warning and tap Counter. Madison can tag in once."
			btn(rows,"back","Back",func(): mode = "title"; render())
		"city":
			stage_title.text = Campaign.DISTRICT_NAMES[c.s.district]
			hud.text = "Day %d  •  %s  •  Octavia: %s   |   Cash $%d  Fund $%d" % [c.s.day+1,Campaign.SLOTS[c.s.slot],Campaign.AGES[c.age()],c.s.wallet,c.s.fund]
			text.text = c.s.note if notice.is_empty() else c.s.note+"\n"+notice
			notice = ""
			work.text = Campaign.EVENTS[c.day_key(0)%Campaign.EVENTS.size()]
			if c.s.day==0 and c.s.slot==0:
				work.text="Morning: spend one slot to open Work shift. Family time counts. Browsing is free."
			elif c.s.slot==1:
				work.text="Work shift pays $72. Tips: A $14 / B $10 / C $6 / D $0. Other activities skip pay."
			elif c.s.day==0 and c.s.slot==2 and c.s.fund==0 and c.s.wallet>=100:
				work.text="College fund: deposit $100 to open the first bus route. Saving is free."
			if c.can_finish(): btn(rows,"college","Octavia’s first day of college",func(): city_action("college"))
			var a := pair()
			btn(a,"cook","Work shift" if c.s.slot == 1 else ("Shift next" if c.s.slot == 0 else "Off shift"),func(): city_action("cook")).disabled = c.s.slot != 1
			btn(a,"quest_board","City stories",func(): mode = "quests"; render())
			if calls.arrived(c.s): btn(rows,"callback","Yesterday’s voicemail",func(): mode="callback"; render())
			elif calls.today(c)>=0: btn(rows,"call","A call · "+calls.DECK[calls.today(c)][0],func(): mode="call"; render())
			var b := pair()
			btn(b,"fight","Street fight",func(): city_action("fight"))
			btn(b,"bus","Bus",func(): mode = "bus"; render())
			var d := pair()
			btn(d,"deposit","College fund",func(): mode = "bank"; render())
			btn(d,"family","Family · Skip shift" if c.s.slot==1 else ("Share box · 1 slot" if c.s.has("boxed") else "Family time · 1 slot"),func(): city_action("family"))
			var open_table:=Table.pending(c.s)
			if c.s.slot!=1 and open_table>=0:
				btn(rows,"table","Family table · "+Table.TABLES[open_table].title,func(): Table.begin(self))
			if BusBook.next(c)>=0:
				btn(rows,"mapbook","Octavia’s bus book · plan a ride",func(): BusBook.begin(self))
			if Rounds.available(c.s):
				btn(rows,"followup","Inspection · "+Rounds.FILES[c.s.district].title,func(): Rounds.open(self))
			if Radio.available(c):
				btn(rows,"radio","Octavia · "+Radio.SHOWS[c.age()].title,func(): Radio.begin(self))
			if Partners.ready(c.s):
				btn(rows,"partners","Brittany · "+Partners.MEETINGS[c.s.get("partners",[]).size()][0],func(): Partners.begin(self))
			if c.s.progress.get("league",0)>=1:
				btn(rows,"ladder","League · district cards",func(): mode="ladder"; render())
			if Outings.available(c.s,c.age()):
				btn(rows,"outing","Take Octavia for a walk",func(): Outings.begin(c.s,c.age()); save(); visit_block())
			if Evenings.can_cook(c.s):
				btn(rows,"supper","Make dinner · 1 slot",func(): Evenings.sit(self))
			if Evenings.ready(c.s):
				btn(rows,"date","An evening with Madison",func(): mode="evening"; render())
			if c.s.district == "home" and c.can_start_home_episode():
				btn(rows,"apartment","Apartment: "+c.home_episode().title,enter_apartment)
			var e := pair()
			btn(e,"train","Train with Sonny",func(): city_action("train"))
			btn(e,"rest","Skip shift" if c.s.slot==1 else "Pass time · 1 slot",func(): city_action("rest"))
			var f := pair()
			btn(f,"gig","Delivery · Skip shift" if c.s.slot==1 else "Delivery · 1 slot",func(): city_action("gig"))
			btn(f,"groceries","Shop for groceries",func(): city_action("groceries"))
			if c.s.bus_pass and c.s.district=="home":
				btn(rows,"late_card","Sonny’s late card",func(): mode="late_card";render())
			if c.s.fund>=5000 and c.s.slot!=1 and not c.s.has("future") and not c.s.credits:
				btn(rows,"plan_college","Plan the first week",func(): proposed.clear(); mode="planning";render())
			if c.s.credits: btn(rows,"plus","New Game+",func(): city_action("plus"))
			var roam := pair()
			btn(roam,"walk","Walk the block",visit_block)
			btn(roam,"title","Save and title",func(): city_action("title"))
			btn(rows,"timecard","Family calendar · active time",open_timecard)
			if not c.s.get("messages",[]).is_empty(): btn(rows,"inbox","Saved messages",func(): mode="archive"; render())
		"apartment":
			stage_title.text = "Apartment"
			hud.text = c.home_episode().title
			text.text = apartment_note
			var hand := pair()
			stick = Stick.new()
			hand.add_child(stick)
			stick.moved.connect(func(v: Vector2): arena.move=v)
			var controls := VBoxContainer.new()
			controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hand.add_child(controls)
			btn(controls,"home_interact","Interact",apartment_interact)
			btn(controls,"home_exit","Leave",to_city)
			show_apartment_status()
		"home_choice":
			var episode := c.home_episode()
			stage_title.text = episode.title
			hud.text = "Kitchen table · This choice uses one time slot"
			text.text = episode.decision
			btn(rows,"home_a",episode.choices[0],func(): apartment_decide(0))
			btn(rows,"home_b",episode.choices[1],func(): apartment_decide(1))
			btn(rows,"back","Not yet",func(): mode="apartment"; render())
		"walk": walk_controls()
		"venue": venue_controls()
		"bus":
			stage_title.text = "Night & Day Bus"
			text.text = "Travel does not use a time slot."
			var leads: PackedStringArray=[]
			for key: String in Campaign.DISTRICT_NAMES:
				if key not in c.s.districts: leads.append(Campaign.DISTRICT_NAMES[key]+" · "+c.route_hint(key))
				btn(rows,"bus_"+key,Campaign.DISTRICT_NAMES[key],func(): c.bus(key); save(); to_city()).disabled = key not in c.s.districts
			work.text="\n".join(leads)
			btn(rows,"back","Back",to_city)
		"album":
			stage_title.text = "Our walks"
			hud.text = "%d keepsakes   /   Select a place to remember" % c.s.album.size()
			for name_key in c.s.album:
				var parts: PackedStringArray = name_key.split(":")
				var label: String = Campaign.AGES[int(parts[1])]+" · "+Campaign.DISTRICT_NAMES[parts[0]]
				btn(rows,"memory_"+name_key,label,func(): text.text=c.s.album[name_key])
			btn(rows,"back","Back to the fridge",func(): mode="bank"; render())
		"bank":
			stage_title.text = "Octavia’s college fund"
			hud.text = "Wallet %s  •  Saved %s   |   Fridge photos %d/5" % [market.dollars(c.available_cents()),market.dollars(c.saved_cents()),c.s.photos.size()]
			var captions: PackedStringArray = []
			for amount in c.s.photos: captions.append("$%d  %s" % [amount,c.photo_caption(Campaign.FUND.find(amount))])
			text.text = "No photos yet. Start at $100." if captions.is_empty() else "\n".join(captions)
			var b := pair()
			for a in [10,50,100]: btn(b,"deposit_"+str(a),"+$%d" % a,func(): c.deposit(a); save(); render()).disabled = c.s.wallet < a
			if not c.s.photos.is_empty():
				btn(rows,"fridge","Look at the family photos",func(): mode="fridge"; render())
			if not c.s.get("album",{}).is_empty():
				btn(rows,"album","Read the walking scrapbook",func(): mode="album"; render())
			if c.s.has("bus_book"): btn(rows,"pages","Octavia’s bus book",func(): mode="pages"; render())
			if c.s.has("recipes"): btn(rows,"cookbook","Read the family cookbook",func(): mode="cookbook"; render())
			btn(rows,"all","Deposit all",func(): c.deposit_cents(c.available_cents()); save(); render()).disabled = c.available_cents() <= 0
			btn(rows,"back","Back",to_city)
		"market":
			stage_title.text = "Market Rows · Grocery aisle"
			hud.text = "Wallet %s   ·   Basket %s" % [market.dollars(market.cash_cents),market.dollars(market.total())]
			text.text = "Choose one dairy, one produce and one pantry item. Tap an item again to put it back."
			work.text = "Checkout savings %s. %d/3 categories." % [market.dollars(market.shelf_total()-market.total()),market.basket.size()]
			for i in range(0,6,2):
				var pos := pair()
				for j in range(i,i+2):
					var item: Dictionary = market.products[j]
					var ticked := "+ " if j in market.basket else ""
					var label := "%s%s %s" % [ticked,item.name,market.dollars(item.cents)]
					if item.saving > 0: label += " (offer)"
					btn(pos,"grocery_"+str(j),label,func(): market.toggle(j); render())
			var saving := market.shelf_total()-market.total()
			var story := not quest.is_empty()
			if market.valid() and not story:
				var groceries:Array=[]
				for item_id in market.basket: groceries.append(market.products[item_id].name)
				work.text+=" Dinner: "+Evenings.dish(groceries)[0]+"."
			if story:
				if saving == 0: work.text = "Include a marked offer so the jar gets the savings."
				elif market.shelf_total()>market.cash_cents: work.text = "Choose cheaper items to afford groceries plus savings."
				else: work.text = "Pay %s at the till + %s into the college jar." % [market.dollars(market.total()),market.dollars(saving)]
			btn(rows,"checkout","Checkout",checkout).disabled = not market.valid() or (story and (saving==0 or market.shelf_total()>market.cash_cents))
			btn(rows,"receipts","Compare grocery receipts",func(): mode="receipts"; render())
			btn(rows,"back","Leave basket",to_city)
		"quests":
			stage_title.text = "City stories"
			text.text = "Stories in %s. Other districts have their own." % Campaign.DISTRICT_NAMES[c.s.district]
			if c.s.district == "home" and int(c.s.progress.get("league",0)) == 2 and c.age() == 0:
				text.text += "\nBrittany has reserved the title match for Octavia’s birthday."
			for q in c.quests:
				if not c.quest_available(q): continue
				btn(rows,q.id,q.title+"  %d/%d" % [int(c.s.progress.get(q.id,0))+1,q.stages.size()],func(): quest=q; mode="story"; render())
			if c.s.district == "river" and c.s.progress.get("debt",0) in [1,2] and not buttons.has("debt"):
				work.text = "Next collector: day %d. No new fees." % (c.s.monthly.get("debt",0)+4)
			elif buttons.is_empty(): work.text = "No new stories here. Check the journal for the next step."
			btn(rows,"journal","Story journal · all districts",func(): mode="journal"; render())
			btn(rows,"back","Back",to_city)
		"story":
			arena.stage_story(quest.id,c.s.progress.get(quest.id,0))
			var stage := c.quest_stage(quest)
			stage_title.text = quest.title
			hud.text = stage.title+"   /   "+stage.objective.capitalize()
			text.text = stage.dialogue
			if quest.id=="gentrified" and c.s.has("tabled"):
				work.text="Still pending: "+TERMS[c.s.tabled][0]+". "+TERMS[c.s.tabled][3]
			var stall: bool = quest.id=="big_idea" and c.s.progress.get("big_idea",0)==0
			if stall:
				work.text="Next service: 1 slot · Serve half to advance. Sales only." + (" Replaces your $72 shift." if c.s.slot==1 else " No shift pay.")
			btn(rows,"a","Cook 10 preorders · $2 each" if stall else stage.a,func(): stage_choice(0))
			btn(rows,"b","Cook 13 walk-ups · $3 each" if stall else stage.b,func(): stage_choice(1))
			if quest.id=="league" and c.s.progress.get("league",0)==2:
				btn(rows,"scout","Brittany’s corner notes",func(): mode="scout"; render())
			if quest.id == "daycare" and int(c.s.progress.get("daycare",0)) == 1:
				btn(rows,"skip_spar","Keep the spot without sparring",func(): daycare_skip_spar(0))
			btn(rows,"back","Not now",func(): mode = "quests"; render())
		"paperwork":
			stage_title.text = "Number Forty-Seven"
			hud.text = "DAYCARE PLACEMENT · "+("FULL DAY" if choice == 0 else "TRIAL DAY")
			text.text = "Madison: “They close at five. Everybody keeps saying that like five is a place I can get to.”"
			work.text = ("Pickup plan attached. " if c.s.daycare.notice else "Missing pickup plan. ") + ("Reference attached." if c.s.daycare.contact else "Missing reference.")
			btn(rows,"form_notice","Write down who covers pickup",func(): daycare_form("notice")).disabled = c.s.daycare.notice
			btn(rows,"form_contact","Attach the emergency contact",func(): daycare_form("contact")).disabled = c.s.daycare.contact
			btn(rows,"form_submit","Submit placement packet",func(): daycare_form("submit")).disabled = not (c.s.daycare.notice and c.s.daycare.contact)
			btn(rows,"back","Set it aside",to_city)
		"lessons":
			stage_title.text="Sonny’s gym"
			hud.text="CHOOSE A LESSON · One slot when finished"
			text.text="Sonny: ‘I’m here before prep. So are you. Let’s make a habit of it.’"
			work.text="Read the pair. Wait for TURN, then answer OPEN. Mistakes reset only that pair."
			for skill in Drill.CURRICULUM:
				var label: String=Drill.CURRICULUM[skill][0]+" · "+skill.capitalize()
				if skill in c.s.get("lessons",[]): label+=" (repeat)"
				btn(rows,skill,label,func(): drill.begin(false,skill); mode="drill"; render())
			btn(rows,"back","Leave gym",to_city)
		"drill":
			stage_title.text = "Sonny’s corner"
			hud.text = "LEAGUE QUALIFIER" if not quest.is_empty() else "DEFENSE PRACTICE"
			var r := pair()
			btn(r,"drill_dodge","Dodge",func(): drill_react("dodge"))
			btn(r,"drill_counter","Counter",func(): drill_react("counter"))
			if not drill.course.is_empty():
				hud.text=Drill.CURRICULUM[drill.course][0]+" · "+drill.course.capitalize()
				var r2:=pair()
				btn(r2,"drill_jab","Jab",func(): drill_react("jab"))
				btn(r2,"drill_heavy","Heavy",func(): drill_react("heavy"))
			elif quest.is_empty():
				btn(rows,"lessons","Choose another lesson",func(): mode="lessons"; render())
			btn(rows,"finish_drill","Finish practice",finish_drill)
			btn(rows,"back","Leave practice",to_city)
			show_drill_status()
		"fight":
			stage_title.text = quest.title if not quest.is_empty() else "Street fight"
			if quest.get("id","")=="no_sleep": stage_title.text=WATCH[c.s.watch.stage][0]
			if at_stairs(): stage_title.text = LANDINGS[c.s.climb.floor].title
			if card_index>=0: stage_title.text=LADDER[c.s.district][card_index][0]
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
			btn(rows,"leave","Leave the fight",leave_watch if quest.get("id","")=="no_sleep" else to_city)
			update_live()
		"cook":
			stage_title.text = "The Ninth Round" if quest.is_empty() else quest.title
			if kitchen.service_name != "": stage_title.text = kitchen.service_name
			var t := pair()
			for i in range(3):
				btn(t,"ticket"+str(i),"—",func():
					if i < kitchen.orders.size(): kitchen.active = kitchen.orders[i].id
					update_live())
			var b := pair()
			for station in ["Prep","Grill","Fryer"]: btn(b,station,station,func(): station_tap(station))
			var e := pair()
			btn(e,"Cold","Cold",func(): station_tap("Cold"))
			if kitchen.portable or kitchen.shared_board:
				btn(e,"Sanitize","Sanitize",func(): kitchen.use("Sanitize"); update_live())
			else:
				var space:=Control.new()
				space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				e.add_child(space)
			btn(e,"Plate","Plate",func(): station_tap("Plate"))
			if line.index==2 and line.get("batch",{}).get("pans",0)>0:
				var bar:=pair()
				btn(bar,"side","Use side",func():
					if mode=="cook":
						Meal.serve(line,kitchen)
						update_live())
				btn(bar,"pause_line","Pause · save",pause_line)
			else: btn(rows,"pause_line","Pause · save tickets",pause_line)
			update_live()
		"epilogue":
			arena.arrival(c.s.ending)
			stage_title.text=c.s.ending
			hud.text="OCTAVIA’S FIRST DAY OF COLLEGE"
			text.text=c.s.note.replace(c.s.ending+"\n\n","")
			btn(rows,"roll_credits","Roll credits",func():
				mode="credits"
				c.s.curtain=mode
				save()
				render())
		"credits":
			arena.arrival(c.s.ending)
			stage_title.text = "First Day"
			hud.text = "OCTAVIA’S FIRST DAY OF COLLEGE"
			text.text = c.s.ending
			work.text = "Wash, Rinse, Regret\n3i’d Fox Studios\nCreative direction: Duff Powell"
			btn(rows,"timecard","View time to college",open_timecard)
			btn(rows,"endless","Keep playing",func(): c.s.erase("curtain");save();to_city())
			btn(rows,"plus","New Game+",func(): city_action("plus"))

func evening_controls() -> void:
	var entry: Dictionary = Evenings.NIGHTS[c.s.get("evenings",[]).size()]
	stage_title.text = entry.title
	hud.text = "MADISON · One evening"
	var second: bool = c.s.has("evening_plan")
	text.text = entry.reply[c.s.evening_plan] if second else entry.prompt
	for j in range(2):
		if second:
			btn(rows,"answer_"+str(j),entry.answers[j],func():
				if mode == "evening" and Evenings.answer(c,j):
					save()
					to_city())
		else:
			btn(rows,"plan_"+str(j),entry.plans[j],func():
				c.s.evening_plan = j
				save()
				render())
	btn(rows,"later","Another evening",func(): c.s.erase("evening_plan"); save(); to_city())

func departure_controls() -> void:
	var trip: Dictionary = c.s.departure
	stage_title.text = ["The fridge","One box left","The transfer","The transfer","Room 204"][trip.step]
	hud.text = "OCTAVIA · MOVE-IN DAY   /   %d of 5" % (trip.step+1)
	match trip.step:
		0:
			text.text = "‘Pick one for the dorm,’ Octavia says. ‘Just one. We have to leave something on the fridge.’"
			for i in range(Campaign.FUND.size()):
				if Campaign.FUND[i] in c.s.photos:
					btn(rows,"photo_"+str(i),c.photo_caption(i),func():
						trip.photo = i
						trip.step = 1
						save()
						render())
			btn(rows,"later","Keep packing another day",func(): c.s.erase("departure"); save(); to_city())
		1:
			text.text = "Only two things fit beside the picture. Tap again to unpack."
			for i in range(Evenings.BOX.size()):
				var packed: bool = trip.packed.has(i)
				btn(rows,"pack_"+str(i),("+ " if packed else "")+Evenings.BOX[i],func():
					if packed: trip.packed.erase(i)
					elif trip.packed.size() < 2: trip.packed.append(i)
					save()
					render()).disabled = not packed and trip.packed.size() >= 2
			btn(rows,"seal_box","Tape the box shut",func(): trip.step=2;save();render()).disabled = trip.packed.size()!=2
		2,3:
			text.text = "Octavia traces the route: ‘Change buses where they sell those rolls. Get off where I’ll be returning overdue books.’"
			work.text = "Pick the transfer stop." if trip.step == 2 else "At the bakery. Pick the campus stop."
			var rehearsed: Dictionary=c.s.get("bus_book",{}).get(11,{})
			var via_library: bool=rehearsed.get("pick",0)==1
			if via_library:
				text.text="She opens the bus book to the route she drew. ‘Start with the book return. Then the boat. Remember?’"
				work.text="Pick the first stop." if trip.step==2 else "At the library. Where does she change?"
			elif not rehearsed.is_empty():
				text.text="‘You get the window, remember?’ She points at the bakery on her map, then the campus library."
			if trip.detours > 0: work.text += " The driver points back at the map. No extra fare."
			for i in range(Evenings.STOPS.size()):
				var stops: Array=["Library","Ferry","School"] if via_library else Evenings.STOPS
				btn(rows,"route_"+str(i),stops[i],func():
					if i == (0 if trip.step == 2 else (1 if via_library else 2)):
						trip.step += 1
						trip.detours = 0
					else: trip.detours += 1
					save()
					render())
		4:
			arena.family_print(trip.photo,c.s.get("photo_ages",{}).get(trip.photo,trip.photo))
			text.text = "On the wall: "+c.photo_caption(trip.photo)+"."
			if trip.photo in c.s.get("inscriptions",{}): text.text+="\n‘"+c.s.inscriptions[trip.photo]+"’"
			for item in trip.packed: text.text += "\n"+Evenings.FOLLOW[item]
			var dates: int = c.s.get("evenings",[]).size()
			if c.s.has("future"): text.text += "\n"+FUTURE[c.s.future.back()][2]
			if c.s.has("last_dish"): work.text="Octavia copied the recipe for "+c.s.last_dish+" onto the inside of the box. "
			if dates > 0: work.text += "Madison has tucked a note inside: ‘Ask your dad about "+Evenings.NIGHTS[dates-1].memory+".’"
			if not Radio.on_air(c.s).is_empty() or Partners.role(c.s)>=0:
				btn(rows,"postcard","Play the recording / open the card",func():
					text.text=Radio.on_air(c.s)
					work.text=Partners.farewell(c.s))
			btn(rows,"goodbye_0","Offer to stay for lunch",func(): finish_departure(0))
			btn(rows,"goodbye_1","Let her unpack on her own",func(): finish_departure(1))

func finish_departure(pick: int) -> void:
	if mode != "departure" or c.s.departure.step != 4 or not c.can_finish(): return
	c.s.departure.goodbye = pick
	if not c.college_day(): return
	c.s.note = ("‘Tomorrow, Dad. Today I’m buying.’\n" if pick == 0 else "She gives you the empty box for the ride back.\n")+c.s.note
	mode = "epilogue"
	c.s.curtain=mode
	save()
	render()

## Garage Sale. The money stays in the cashbox until the player settles.
const LOTS := [
	["Lamp","Brittany: “Twenty, with emotional closure.” The buyer has three singles. One is earmarked for bus fare.",1,2],
	["Pan","A first-week cook in pristine whites counts out two fives. “Got a lid to go with this?”",4,8],
	["Stacking chairs","A neighbor needs two for tonight’s card game. His wallet holds a ten and a loyalty stamp.",5,10],
	["Bread maker","She has fifteen dollars and only wants the paddle. The paddle is still in the loaf.",6,12],
	["High chair","A woman checks the buckle twice. “New one costs a shift. I’ve got eight until Friday.”",3,8]]
const BUNDLES := [
	["Lamp + bulbs","The new tenant taps the shade. “I can go to five. That’s my last five.”",2,5],
	["Pan + lid","The cook has eight dollars in tips and needs two back for the bus.",4,6],
	["Chairs + cards","They’re splitting the price three ways. Each can spare four, one insists on paying in quarters.",5,12],
	["Bread maker + tin","Grandma’s neighbor counts twelve dollars. The note in the tin says a loaf is included.",7,12],
	["High chair + bib","The twins’ father has a ten. Both twins are already trying on the same bib.",4,10]]

func sale_take(amount: int) -> void:
	if mode!="sale" or not c.s.sale.active or c.s.sale.index>=LOTS.size(): return
	var slip: Dictionary = c.s.sale
	var item: Array = (LOTS if slip.option==0 else BUNDLES)[slip.index]
	var paid := amount if amount<=item[3] else 0
	slip.sales.append(paid)
	slip.index+=1
	slip.counter=false
	slip.last = item[0] + (" sold for $%d." % paid if paid else ": they walk away. Brittany tries to sell them the sidewalk.")
	save()
	render()

func close_sale() -> void:
	if mode!="sale" or not c.s.sale.active or c.s.sale.index!=LOTS.size(): return
	var result: Dictionary = c.s.sale
	if not c.resolve_quest(quest,result.option,"errand",true): return
	result.active=false
	var total: int = result.sales.reduce(func(x,y):return x+y,0)
	var note: String = "Madison ticks off the receipt. %d of 5 sold." % (5-result.sales.count(0))
	if c.s.note.contains("\n"): note += c.s.note.substr(c.s.note.find("\n"))
	if total>0:
		c.s.wallet += total
		c.deposit(total)
		c.s.note = note+" "+c.s.note
	else:
		c.s.note = note+" Brittany is considering a nickel offer on the lamp."
	save()
	to_city()

func sale_controls() -> void:
	var slip: Dictionary = c.s.sale
	var total: int = slip.sales.reduce(func(x,y):return x+y,0)
	hud.text = "NINTH WARD   /   Cashbox $%d   /   %d of 5" % [total,slip.index]
	work.text = slip.last
	if slip.index==LOTS.size():
		stage_title.text = "The money box"
		text.text = "Five buyers, one receipt. Close the table to put $%d in Octavia’s jar. This uses one slot." % total
		btn(rows,"close_sale","Close the table · $%d" % total,close_sale)
		return
	var item: Array = (LOTS if slip.option==0 else BUNDLES)[slip.index]
	stage_title.text = item[0]
	text.text = item[1]
	if slip.counter:
		work.text = "Ask too much and they walk. No second offer."
		var row := pair()
		var middle: int = item[3]+[0,-1,1,-2,0][slip.index]
		for j in 3:
			var amount := maxi(1,middle+(j-1)*2)
			btn(row,"sale_"+str(j),"$%d" % amount,func(): sale_take(amount))
		btn(rows,"offer","Take their original $%d" % item[2],func(): sale_take(item[2]))
	else:
		btn(rows,"offer","Take $%d" % item[2],func(): sale_take(item[2]))
		btn(rows,"counter","Read the room and counter",func(): slip.counter=true; save(); render())
	btn(rows,"park","Pack up for now",func(): slip.active=false; save(); to_city())

# A shift owns one slot and one paycheck. Only regular services have several seatings.
var line: Dictionary = {}
var checkpoint_age := 0.0

func store_line() -> void:
	if mode not in ["cook","briefing","paused_line","window","slip"] or line.is_empty(): return
	line.status = mode
	line.kitchen = kitchen.snapshot()
	c.s.rail = line
	checkpoint_age = 0
	save()

func pause_line() -> void:
	if mode!="cook": return
	mode="paused_line"
	store_line()
	render()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]: run_focused=false
	if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		run_focused=true
		run_idle=0.0
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and mode=="walk" and c.s.has("pickup"):
		pause_pickup()
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and mode=="cook" and is_instance_valid(rows):
		pause_line()

func recover_line() -> bool:
	var r: Dictionary = c.s.get("rail",{})
	if r.is_empty() or r.get("day",-1)!=c.s.day or r.get("slot",-1)!=c.s.slot: return false
	if not r.has_all(["quest","option","index","rounds","served","total","mistakes","status","kitchen"]): return false
	if r.index<0 or r.index>=r.rounds or r.rounds not in [1,3]: return false
	if r.quest!="" and not c.quests.any(func(q): return q.id==r.quest and c.quest_available(q) and c.quest_stage(q).objective=="cook"): return false
	if not kitchen.restore(r.kitchen): return false
	quest={}
	for q in c.quests:
		if q.id==r.quest: quest=q
	choice=r.option
	line=r
	mode="briefing" if r.status=="briefing" else "paused_line"
	if kitchen.local.has("slip"): mode="slip"
	if r.status=="window" and r.quest=="gentrified" and r.get("guest",-1) in [0,1,2]: mode="window"
	arena.build_line(kitchen.local.get("block",kitchen.contract.get("block","")))
	render()
	return true

func start_seating(option: int) -> void:
	if mode!="briefing": return
	var key := c.day_key(41+line.index+option*11)
	var count := 7+c.age()+mini(2,int(c.s.plus))
	if option==2:
		if line.quest!="" or line.index!=2 or Rounds.offer(c.s).is_empty() or not Regulars.tonight(c.s).is_empty(): return
		Rounds.setup(c.s,line,kitchen,key,count)
		if line.has("booking"): Neighborhood.dinner(line.booking,kitchen)
	elif line.quest=="rival":
		var person: int=c.s.get("crew_week",[0,1,2])[line.index]
		var menu: String="grandmas_recipe" if line.index==1 else "rival"
		kitchen.service(key,count,menu,option)
		kitchen.service_name="Round %d · %s" % [line.index+1,crew_name(person)]
		kitchen.shared_board=person==2
		if person==1: kitchen.ticket_delay=4.5
	elif line.index==1:
		line.batch=Meal.start(option)
		if option==0:
			kitchen.weekday(key,count+2,1)
			kitchen.service_name = "Lunch · Basket rush"
		else:
			kitchen.weekday(key,count+1,2)
			kitchen.service_name = "Lunch · Market table"
		kitchen.message="Pair plates for "+Meal.FOOD[option]+". Use at dinner or bring home."
	else:
		if option==0:
			kitchen.weekday(key,count+2,4)
			kitchen.service_name = "Dinner · Double shift"
		elif c.quest_done("grandmas_recipe"):
			kitchen.service(key,count,"family_special",c.s.choices.get("grandmas_recipe:2",0))
			kitchen.service_name = "Dinner · Grandma’s tin"
		else:
			kitchen.weekday(key,count,6)
			kitchen.service_name = "Dinner · Sunday supper"
		Regulars.book(c.s,line,kitchen,option)
		if line.has("booking"): Neighborhood.dinner(line.booking,kitchen)
	if line.index==2 and line.get("batch",{}).get("pans",0)>0:
		kitchen.message+=" Side replaces the last station before Plate."
	mode="cook"
	arena.build_line(kitchen.contract.get("block",""))
	store_line()
	render()

func abandon_service() -> void:
	c.s.note = ("Brittany’s stall" if kitchen.portable else "Service") + " abandoned. No pay, no progress. You still have this time slot."
	c.s.erase("rail")
	line={}
	notice=""
	save()
	to_city()

func line_controls() -> void:
	if mode=="paused_line":
		stage_title.text = "Rail paused"
		hud.text = "SEATING %d/%d  ·  %d served" % [line.index+1,line.rounds,line.served+kitchen.served]
		text.text = "Tickets and station timers are saved. Nothing cooks until you’re back."
		if line.quest=="":
			work.text="Tips for the whole shift · All $14 / 75% $10 / 50% $6 / below half $0."
		btn(rows,"return_line","Back on the line",func(): mode="cook"; render())
		btn(rows,"leave","Abandon service without pay",abandon_service)
		return
	if line.quest=="rival":
		var person: int=c.s.get("crew_week",[0,1,2])[line.index]
		stage_title.text="Cook-off · %d/3" % (line.index+1)
		hud.text="%d/%d served · One score across all rounds" % [line.served,line.total]
		text.text=("The tin is open. One judge knows Grandma. She’s not the one you’re worried about." if line.index==1 else "The other cook slides over a clean spoon. For a second you’re back on the same line.")
		work.text=crew_name(person)+[": runs a clean board.",": spaces the opening tickets.",": shares prep. Sanitize before cold prep."][person]
		btn(rows,"service_a","Lead with onions" if line.index==1 else "Lead with the melt",func(): start_seating(0))
		btn(rows,"service_b","Lead with relish" if line.index==1 else "Lead with peppers",func(): start_seating(1))
		btn(rows,"save_break","Save and title",func(): store_line(); mode="title"; render())
		return
	stage_title.text = "Lunch orders" if line.index==1 else "Last seating"
	hud.text = "SO FAR  ·  %d/%d served  ·  %d misses" % [line.served,line.total,line.mistakes]
	text.text = "Sonny: “Fryer’s got one basket. Market table shares a board. Which headache do you want?”" if line.index==1 else "The crew is down to two. A hungry bus is pulling in. Pick a menu before they sit."
	work.text = "Pay and tips are settled once, after dinner."
	if line.index==1:
		var j:=Neighborhood.booking(c.s)
		btn(rows,"local","Local booking · "+j.title,func(): mode="booking"; render())
		btn(rows,"service_a","Fish baskets · share the fryer",func(): start_seating(0))
		btn(rows,"service_b","Market table · sanitize for cold prep",func(): start_seating(1))
	else:
		var guest:=Regulars.tonight(c.s)
		var late:="Grandma’s tin" if c.quest_done("grandmas_recipe") else "Sunday supper"
		if guest.is_empty():
			var offer:=Rounds.offer(c.s)
			if not offer.is_empty():
				btn(rows,"contract","Reopened · "+offer.title+" · paired orders",func(): start_seating(2))
			btn(rows,"service_a","Double stacks · fast grill service",func(): start_seating(0))
			btn(rows,"service_b","Grandma’s tin · special menu" if c.quest_done("grandmas_recipe") else "Sunday supper · shared board",func(): start_seating(1))
		else:
			text.text=guest.who+" · "+guest.story
			work.text=("Usual" if guest.known else "Box")+" on stacks: 15s. Dine-in with "+late+": 32s. One paycheck."
			btn(rows,"service_a","Box · "+guest.menu[0][0]+" · 15s",func(): start_seating(0))
			btn(rows,"service_b","Dine in · "+guest.menu[1][0]+" · 32s",func(): start_seating(1))
	if line.index==2 and line.get("batch",{}).get("pans",0)>0:
		work.text+="\n%d sides · swap for a final station or share at home tonight." % line.batch.pans
	if line.index==2 and line.has("booking"):
		var j: Dictionary=line.booking
		work.text+="\n"+(Neighborhood.HELP[j.block] if j.score>=Neighborhood.target(j) else "Lunch crew left. Regular dinner rules.")
	btn(rows,"save_break","Save and title",func(): store_line(); mode="title"; render())

func booking_controls() -> void:
	var j:=Neighborhood.booking(c.s)
	stage_title.text=j.title
	hud.text=Campaign.DISTRICT_NAMES[j.block]+" · Lunch replaces the usual seating"
	text.text=("Back by request. " if j.returning else "")+j.story+"\n"+j.rule
	work.text="Get %d %s for help. " % [Neighborhood.target(j),{"home":"pairs","market":"first calls","river":"in order","uptown":"first finishes"}[j.block]]+Neighborhood.HELP[j.block]
	btn(rows,"accept","Take the booking",func():
		if mode!="booking" or line.index!=1: return
		Neighborhood.setup(kitchen,c.day_key(49),j)
		mode="cook"
		arena.build_line(j.block)
		store_line()
		render())
	btn(rows,"back","See other menus",func(): mode="briefing"; render())

func slip_controls() -> void:
	var j:=kitchen.local
	stage_title.text="The second copy"
	hud.text="Slip %d/3 · Rail held · %d clean calls" % [j.checks,j.score]
	text.text=j.slip.text
	work.text="Check the number and the opening time." if not j.slip.retry else ["New number. They were open.","Same number on both copies.","They hadn’t opened the doors."][j.slip.issue]
	for i in 3:
		btn(rows,"slip_"+str(i),["File as a new visit","Already paid","Before opening"][i],func():
			if mode!="slip": return
			if Neighborhood.answer(j,i):
				mode="cook"
				kitchen.message="Slip filed. Back to the board."
			store_line()
			render())

const AISLES := {"sites":["Dairy","Produce","Pantry","Till"],"points":[Vector2(-2.5,-1.7),Vector2(.4,-3),Vector2(2.6,.5),Vector2(-1.95,2.35)],"color":"#4b8486","shop":true}
var shelf := -1

func shop_floor() -> void:
	arena.open_case_room(AISLES)
	var cart: Dictionary = c.s.cart
	choice=cart.choice
	market.open(c.day_key(9),c.available_cents(),choice==1)
	for item in cart.goods: market.toggle(item)
	if cart.at>=0:
		var stop: Vector2 = AISLES.points[cart.at]
		arena.actor.position=Vector3(stop.x,0,stop.y+.48)
	mode="aisles"
	save()
	render()

func check_aisle() -> void:
	shelf=-1
	var here: Vector3=arena.actor.position
	for i in 4:
		if Vector2(here.x,here.z).distance_to(AISLES.points[i])<=1.1: shelf=i
	buttons.browse.disabled=shelf<0
	buttons.browse.text="Browse" if shelf<0 else ("Go to till" if shelf==3 else "Read shelf")

func aisle_controls() -> void:
	stage_title.text="Fine print"
	hud.text="Basket %s  /  $%.2f to the jar" % [market.dollars(market.total()),(market.shelf_total()-market.total())/100.0]
	var names:=PackedStringArray()
	for i in market.basket: names.append(market.products[i].name)
	text.text="Pick a dairy, produce and pantry item. Walk to the till to pay."
	work.text=", ".join(names) if not names.is_empty() else ("Store match: two offers max." if choice else "Choose the apple coupon to save $1.")
	var hand:=pair()
	stick=Stick.new()
	hand.add_child(stick)
	stick.moved.connect(func(v: Vector2): arena.walk_target=null; arena.move=v)
	var rack:=VBoxContainer.new()
	rack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hand.add_child(rack)
	for i in [0,2]:
		var row:=HBoxContainer.new()
		rack.add_child(row)
		for j in [i,i+1]:
			btn(row,"shelf_"+str(j),AISLES.sites[j],func(): arena.walk_to_site(AISLES.points[j]))
	var bottom:=pair()
	btn(bottom,"browse","Browse",func():
		check_aisle()
		if shelf<0: return
		c.s.cart.at=shelf
		mode="till" if shelf==3 else "shelf"
		save()
		render())
	btn(bottom,"cancel_cart","Leave basket",func(): c.s.erase("cart"); save(); to_city())
	check_aisle()

func look_at_shelf() -> void:
	stage_title.text=AISLES.sites[shelf]
	hud.text="Cash "+market.dollars(c.available_cents())
	text.text="One from each shelf. Tap a different item to replace your pick."
	for j in [shelf*2,shelf*2+1]:
		var item: Dictionary = market.products[j]
		var label: String = item.name+" "+market.dollars(item.cents)
		if item.saving>0: label+=" · Save "+market.dollars(item.saving)
		if j in market.basket: label="Remove "+label
		btn(rows,"pick_"+str(j),label,func():
			market.toggle(j)
			c.s.cart.goods=market.basket.duplicate()
			save()
			mode="aisles"
			render())
	btn(rows,"skip","Back to shopping",func(): mode="aisles"; render())

func till_controls() -> void:
	stage_title.text="Checkout"
	hud.text="Cash "+market.dollars(c.available_cents())
	var discount:=market.shelf_total()-market.total()
	text.text="Groceries %s + college jar %s = %s" % [market.dollars(market.total()),market.dollars(discount),market.dollars(market.shelf_total())]
	if market.basket.size()<3: work.text="Choose one item per aisle."
	elif discount==0: work.text="No discount yet. Check produce for the apple offer."
	elif market.shelf_total()>c.available_cents(): work.text="Not enough for groceries and savings. Swap an item or leave the basket."
	btn(rows,"checkout","Pay and bank the savings",checkout).disabled=not market.valid() or discount==0 or market.shelf_total()>c.available_cents()
	btn(rows,"keep_shopping","Keep shopping",func(): mode="aisles";render())

# Optional neighborhood cards continue the porch rankings without gating family milestones.
const LADDER := {
	"home":[
		["The folding-chair union","clear",2,"The night porters have claimed the sidewalk. Clear both challengers.",""],
		["Please mind the line","guard",3,"Hold the chalk mark for five seconds while the breakfast line clears.",""],
		["Clock-out bell","rounds",3,"Two crews are here. The night manager comes out with the second.","no_sleep"]],
	"market":[
		["The missing cart","relay",3,"Return the three carts before the coin slots jam. Follow the markers.",""],
		["Exact change","clear",4,"Four challengers. The inspector can drain your momentum.","inspector"],
		["Closing early","guard",5,"Keep the loading bay clear. Watch for the director’s second beat.","daycare"]],
	"river":[
		["Pier shift","rounds",2,"Two short rounds. The runner-up backs off after a swing.","rival"],
		["Van keys","relay",4,"Run the keys across three lit drop points on the mirrored route.",""],
		["Rent on the pier","guard",4,"Hold the pier gate while the tenants get off the ferry.","landlord"]],
	"uptown":[
		["The late elevator","clear",4,"The landlord has the whole elevator. Clear the room.","landlord"],
		["The judges’ exit","guard",5,"Escort the judges by holding the marked exit clear.","rival"],
		["Last bus home","rounds",5,"Two rounds. The CEO comes out late and speeds up under pressure.","gentrified"]]
}
var card_index := -1
const SCOUTS := [
	["home","Watch the shoulder","Brittany: His shoulder goes up twice. On the second one, move.","The champion’s first two tells last 0.30s longer.",2],
	["market","Room at the rail","Brittany: We learned this on the loading bay. Don’t stop at the rope.","Start the second round with three seconds of cover.",1],
	["river","Stay on your feet","Brittany: The ferry queue had worse footing. Go back in on both feet.","Recover another 12 HP between rounds, up to full.",1],
	["uptown","Take the room back","Brittany: Remember how you found the exit? The whole room saw it.","Start the second round with +42 momentum (max 100).",1]
]

func corner_ready(key:String) -> bool:
	for card in SCOUTS:
		if card[0]==key: return int(c.s.get("rankings",{}).get(key,0))>=card[4]
	return false

func show_scouts() -> void:
	stage_title.text="Brittany’s corner notes"
	hud.text="BIRTHDAY CARD · ONE NOTE · OPTIONAL"
	var current:String=c.s.get("title_corner","")
	text.text="You can box tonight without a note. The cards around the city teach us something useful."
	for row in SCOUTS:
		if current==row[0]:
			text.text=row[2]
			work.text=row[3]
	for row in SCOUTS:
		var key:String=row[0]
		var win:bool=corner_ready(key)
		btn(rows,"corner_"+key,("+ " if current==key else "")+row[1] if win else "%s · Win %d" % [Campaign.DISTRICT_NAMES[key],row[4]],func(): c.s.title_corner=key; save(); render()).disabled=not win
	btn(rows,"unpick","No note",func(): c.s.erase("title_corner"); save(); render()).disabled=current==""
	btn(rows,"title_round","Back to birthday card",func(): mode="story"; render())

func ladder_controls() -> void:
	var block: String = c.s.district
	var reached: int = c.s.get("rankings",{}).get(block,0)
	var all_wins: int = c.s.get("rankings",{}).values().reduce(func(a,b):return a+b,0)
	stage_title.text=Campaign.DISTRICT_NAMES[block]+" · League"
	hud.text="Rank %d/3   /   City %d/12" % [reached,all_wins]
	text.text="Brittany: ‘Win a card to move up here. Nobody’s touching the jar. I’ve seen your budget.’"
	work.text="3 cards: longer dodge cover. 8: extra momentum from jabs. District wins unlock Brittany’s birthday corner notes."
	for i in 3:
		var row: Array=LADDER[block][i]
		var title := ("Rematch · " if i<reached else "") + str(row[0])
		btn(rows,"match_"+str(i),title,func():
			card_index=i
			mode="fight"
			quest={}
			arena.start_world(block,true,row[2],c.s.plus+i,c.s.moves,c.s.relation>=2,"",{"mode":row[1],"cue":row[3],"boss":row[4],"alternate":block=="river"})
			render()).disabled=i>reached
	btn(rows,"back","Back to the block",to_city)

func finish_card() -> void:
	var key: String=c.s.district
	if not c.s.has("rankings"): c.s.rankings={}
	var tier: int=c.s.rankings.get(key,0)
	c.s.rankings[key]=maxi(tier,card_index+1)
	var total: int=c.s.rankings.values().reduce(func(a,b):return a+b,0)
	notice="Brittany marks card %d/12." % total if tier<=card_index else "Brittany: ‘You already beat them. Now they remember.’"
	if total>=3 and not "sidestep" in c.s.moves:
		c.s.moves.append("sidestep")
		notice+=" Sidestep: longer dodge cover."
	if total>=8 and not "rhythm" in c.s.moves:
		c.s.moves.append("rhythm")
		notice+=" Rhythm: extra momentum from jabs."

# The monitor only plays captions; no audio or memorized sound cues required.
const WATCH := [
	["1:14 · Somebody upstairs","The monitor crackles. A shoe drops. A long pause. Another shoe. Madison points at the ceiling. ‘Third floor’s still got feet.’",["Lift motor","Two footsteps","Kettle"],1,"guard","Keep the patch of quiet clear for five seconds.","upstairs"],
	["2:14 · No third floor","The stairwell sign says two floors. The carriage bell rings three times and the sound moves down the hall. Yesterday this was a closet.",["Kitchen timer","Footsteps","Elevator bell"],2,"relay","Follow the three lights before the hall folds back.","bell"],
	["3:14 · You’re on the clock","A strip of paper curls out of the monitor. Table six wants breakfast. The copy reads ‘TABLE SIX WANTS BREAKFAST.’ You quit that place in March.",["Ticket printer","Door chain","Rain"],0,"rounds","Clear two crews. The night manager clocks in late.","no_sleep"]
]

func leave_watch() -> void:
	if c.s.has("watch"): c.s.watch.active=false
	save()
	to_city()

func monitor_card() -> void:
	var scene: Array=WATCH[c.s.watch.stage]
	stage_title.text=scene[0]
	hud.text="NO SLEEP · Listen %d/3" % (c.s.watch.stage+1)
	text.text=scene[1]
	work.text=("Brittany: ‘I hear it too.’ " if choice==0 else "Seventh tile. Still here. ")+scene[5]
	if c.s.watch.retry:
		btn(rows,"dream_retry","Try this dream again",func(): enter_dream(scene[3]))
	else:
		for i in 3: btn(rows,"sound_"+str(i),scene[2][i],func(): enter_dream(i))
	btn(rows,"street","Step outside · keep this watch",leave_watch)

func enter_dream(sound: int) -> void:
	if mode!="monitor": return
	var n: int=c.s.watch.stage
	var scene: Array=WATCH[n]
	if sound!=scene[3]:
		work.text=["Listen for a pair, not a hum.","Whatever it is, it changes floors.","What at work spits out a second copy?"][n]
		return
	mode="fight"
	arena.start_world("home",true,2+n,int(c.s.plus),c.s.moves,c.s.relation>=2,"",{"mode":scene[4],"boss":scene[6],"alternate":choice==1,"location":scene[0]})
	render()

func finish_watch() -> void:
	if not arena.ended: return
	c.fight_result(arena.won,arena.hits)
	c.s.watch.retry=not arena.won
	if arena.won: c.s.watch.stage+=1
	if c.s.watch.stage==WATCH.size():
		c.resolve_quest(quest,choice,"fight",true)
		c.s.erase("watch")
		save()
		to_city()
		return
	mode="monitor"
	save()
	render()

func leave_scheme() -> void:
	c.s[mode].active=false
	save()
	to_city()

func brittany_card() -> void:
	if mode=="brunch":
		stage_title.text="Proof of Brunch"
		var plates: Array=c.s.brunch.pieces
		var left: int=3-plates[0]-plates[1]-plates[2]
		hud.text="One pancake · %d thirds left" % left
		text.text="Cashier: ‘Only the first slip cleared.’ "+("Give all three pieces to 8:01. Refund the others from the till." if choice==0 else "All three agreed to share. One piece per buyer.")
		work.text="Brittany: ‘The coin was supposed to be stable. Nobody mentioned the pancake.’"
		for i in 3:
			btn(rows,"piece_"+str(i),"8:0%d   ·   %d/3 of a pancake" % [1+i*2,plates[i]],func(): plate_piece(i)).disabled=left==0 or (choice==1 and plates[i]>0)
		btn(rows,"serve_coin","Deliver slips · relay",func(): c.s.brunch.active=false; save(); open_fight(true)).disabled=left!=0
	else:
		stage_title.text="Permission to Leave"
		var refund: bool=int(c.s.choices.get("big_idea:1",0))==0
		var cards: Array=[
			["The recruiter says the starter kit is free. Page one lists a $42 setup fee. What do you underline?",["The free pen","The setup fee","The logo"],1],
			["Brittany wants to show how to deal with an oversold promise. Which record do you still have?",["Two refund slips","Three shared plates","A second pancake"],0 if refund else 1],
			["Two people want deposits back. Refunds close at noon in person. It’s 11:56. The recruiter’s crew is lining up for a fight.",["Wait for questions","Send an email","Walk to the desk"],2]]
		var step: int=c.s.meeting.step
		var card: Array=cards[step]
		hud.text=("Whisper to Brittany" if choice==0 else "Address the room")+" · %d/3" % (step+1)
		text.text=card[0]
		work.text="Your napkin: "+("first buyer fed, two refunds." if refund else "shared one pancake three ways.")
		for i in 3: btn(rows,"audit_"+str(i),card[1][i],func(): challenge_pitch(i,card[2]))
	btn(rows,"street","Step out · keep paperwork",leave_scheme)

func plate_piece(i: int) -> void:
	if mode!="brunch" or i not in [0,1,2]: return
	var plates: Array=c.s.brunch.pieces
	if plates[0]+plates[1]+plates[2]>=3 or (choice==1 and plates[i]>0): return
	if choice==0 and i!=0:
		work.text="The first slip is 8:01. The others get their money back."
		return
	plates[i]+=1
	save()
	render()

func challenge_pitch(answer: int, correct: int) -> void:
	if mode!="meeting": return
	if answer!=correct:
		work.text=["Read the charge on page one.","Check the napkin, not the pitch.","They need a person before noon."][c.s.meeting.step]
		return
	if c.s.meeting.step<2:
		c.s.meeting.step+=1
		save()
		render()
		return
	if c.resolve_quest(quest,choice,"errand",true):
		c.s.erase("meeting")
		# The signed refund and the stall money are final before any fight.
		save()
		quest={}
		mode="fight"
		arena.start_world(c.s.district,true,2 if choice==0 else 3,c.s.plus,c.s.moves,c.s.relation>=2,"",{
			"location":"Refund desk · noon","mode":"guard","alternate":choice==1,
			"cue":"Brittany: ‘Money’s in the jar. They’re blocking the exit.’ Hold the marked lane or leave. The refunds stand."})
		render()

const PICKUP_PLAN := [
	[[0,"Pick up the spare shirt at the grocer’s lost and found."],[2,"Collect the allergy card from the baker."],[1,"Bring the shirt and card to the daycare cubby."]],
	[[3,"Meet Madison off the bus for the pickup slip."],[0,"Pick up the spare shirt at the grocer’s lost and found."],[1,"Sign the slip at daycare. Octavia has already drawn your signature."]]
]

func pickup_card() -> void:
	var route: Dictionary=c.s.pickup
	stage_title.text="The Spare Shirt"
	hud.text="DAYCARE · Stop %d of 3 · One slot on completion" % (route.step+1)
	text.text=("Madison took the morning. You take pickup." if choice==1 else "Madison: ‘Can you find her shirt? It has one yellow duck. Not three.’")
	work.text="The center will hold her place. Retry free." if route.time<=0 else PICKUP_PLAN[choice][route.step][1]
	btn(rows,"collect","Restart · 40s" if route.time<=0 else ("Continue · no timer" if route.untimed else "Start / resume · %ds" % ceili(route.time)),func(): begin_pickup(route.untimed))
	if not route.untimed: btn(rows,"untimed","Walk without a timer · same outcome",func(): begin_pickup(true))
	btn(rows,"cancel","Cancel route · no cost",func(): c.s.erase("pickup"); save(); to_city())

func begin_pickup(untimed: bool) -> void:
	var route: Dictionary=c.s.pickup
	if route.time<=0:
		route.step=0
		route.time=40.0
	route.untimed=untimed
	save()
	visit_block()
	if route.step>0:
		var mat: Vector2=Street.BLOCKS.market[PICKUP_PLAN[choice][route.step-1][0]][2]
		arena.actor.position=Vector3(mat.x,0,mat.y)
		nearby_door()

func pause_pickup() -> void:
	mode="pickup"
	arena.walk_target=null
	arena.move=Vector2.ZERO
	save()
	render()

func tick_pickup(dt: float) -> void:
	if mode!="walk" or not c.s.has("pickup"): return
	var route: Dictionary=c.s.pickup
	if not route.untimed:
		route.time=maxf(0.0,route.time-dt)
		if route.time<=0:
			pause_pickup()
			return
	hud.text="PICKUP · %d/3 · " % (route.step+1)+("No timer" if route.untimed else "%ds left" % ceili(route.time))
	text.text=PICKUP_PLAN[choice][route.step][1]

func pickup_visit(at: int) -> void:
	var route: Dictionary=c.s.pickup
	if at!=PICKUP_PLAN[choice][route.step][0]:
		work.text="Wrong stop. Check the note above."
		return
	if route.step<2:
		route.step+=1
		save()
		render()
		return
	if c.resolve_quest(quest,choice,"family",true):
		c.s.erase("pickup")
		save()
		to_city()

func crew_name(index: int) -> String:
	if index==0: return "Sonny" if c.s.choices.get("rival:0",c.s.get("rota",{}).get("option",0))==0 else "Nell"
	return "Pip" if index==1 else "Lou"

func roster_card() -> void:
	var jobs: Array=c.s.rota.jobs
	stage_title.text="Crew call"
	hud.text="COOK-OFF · "+["Open","Lunch","Close","Ready to post"][jobs.size()]
	text.text=("Nell takes the other job. Sonny ties on an apron. ‘I remember how to do this. Probably.’" if choice==0 else "Nell can stay for an opening shift if she’s out before school pickup. Sonny hands you the pencil.")
	work.text="One shift each. "
	for index in jobs: work.text+=crew_name(index)+"  /  "
	if jobs.size()==3:
		btn(rows,"post_rota","Post schedule · one slot",post_schedule)
	else:
		for i in 3:
			var hours: String=["open or lunch" if choice==0 else "open only","any shift","lunch or close"][i]
			btn(rows,"crew_"+str(i),crew_name(i)+" · "+hours,func(): slot_cook(i)).disabled=i in jobs
	if not jobs.is_empty(): btn(rows,"undo_rota","Undo last assignment",func(): jobs.pop_back(); save(); render())
	btn(rows,"cancel","Cancel · no cost",func(): c.s.erase("rota"); save(); to_city())

func slot_cook(i: int) -> void:
	if mode!="rota" or i not in [0,1,2]: return
	var jobs: Array=c.s.rota.jobs
	if i in jobs or jobs.size()>=3: return
	if (jobs.size()==0 and i==2) or (jobs.size()==2 and i==0) or (choice==1 and jobs.size()>0 and i==0):
		work.text="Outside their hours. Undo a shift if needed."
		return
	jobs.append(i)
	save()
	render()

func post_schedule() -> void:
	if mode!="rota" or c.s.rota.jobs.size()!=3: return
	if not c.resolve_quest(quest,choice,"errand",true): return
	c.s.crew_week=c.s.rota.jobs.duplicate()
	c.s.erase("rota")
	save()
	to_city()

func notebook() -> void:
	if mode=="journal":
		stage_title.text="Story journal"
		hud.text="Day %d · %s · $%d in the jar" % [c.s.day+1,Campaign.SLOTS[c.s.slot],c.s.fund]
		text.text="Choose a lead. You can check bus routes and openings without spending a slot."
		work.text="College: day %d and $1,000 in the jar. City stories stay open after credits." % (Campaign.DAYS.back()+1)
		btn(rows,"back","Back to the city",to_city)
		for q in c.quests:
			var status: String="Done" if c.quest_done(q.id) else ("Ready" if c.story_gate(q).is_empty() else "Later")
			btn(rows,"log_"+q.id,"%s · %s · %d/%d" % [q.title,status,c.s.progress.get(q.id,0),q.stages.size()],func(): quest=q; mode="story_page"; render())
		return
	var block: String=Campaign.DISTRICT_NAMES[quest.district]
	var step:=int(c.s.progress.get(quest.id,0))
	stage_title.text=quest.title
	hud.text="%s · %d/%d complete" % [block,step,quest.stages.size()]
	if step>0:
		var prior: Dictionary=quest.stages[step-1]
		text.text="Last time: "+(prior.after_a if c.s.choices.get(quest.id+":"+str(step-1),0)==0 else prior.after_b)
	var reason:=c.story_gate(quest)
	if not c.quest_done(quest.id):
		var stage:=c.quest_stage(quest)
		text.text+=("\n" if step>0 else "")+"Next: "+stage.title+" · "+stage.objective.capitalize()
	work.text=reason if reason!="" else ("You’re here." if quest.district==c.s.district else "The bus won’t cost you a slot.")
	btn(rows,"follow","Open story" if quest.district==c.s.district else "Ride to "+block,func():
		if not c.story_gate(quest).is_empty() or not c.bus(quest.district): return
		save()
		mode="story"
		render()).disabled=not reason.is_empty()
	btn(rows,"list","All stories",func(): mode="journal"; render())
	btn(rows,"back","City menu",to_city)

func phone_messages() -> void:
	if mode=="archive":
		stage_title.text="Saved messages"
		hud.text="Tap one to read it again"
		for message in c.s.messages:
			var msg: Array=calls.DECK[message.id]
			btn(rows,"read_"+str(message.id),msg[0],func(): text.text=msg[4+message.reply])
	elif mode=="callback":
		var v: Dictionary=c.s.voicemail
		var msg: Array=calls.DECK[v.id]
		stage_title.text=msg[0]
		hud.text="VOICEMAIL · "+msg[2+v.reply]
		text.text=msg[4+v.reply]
		arena.stage_story(msg[6],msg[7])
		btn(rows,"archive","Save message · no time cost",func(): calls.archive(c.s); save(); to_city())
	else:
		var idx:=calls.today(c)
		if idx<0: to_city(); return
		var msg: Array=calls.DECK[idx]
		stage_title.text=msg[0]
		hud.text="One slot · call back tomorrow"
		text.text=msg[1]
		arena.stage_story(msg[6],msg[7])
		for i in 2:
			btn(rows,"reply_"+str(i),msg[2+i],func():
				if calls.answer(c,idx,i):
					save()
					to_city())
	btn(rows,"back","Back",to_city)

var selected_print:=0
const NOTES := [
	["First hundred. Second roll of tape.","One day we’ll laugh at this budget."],
	["We both blinked. Keep this one.","The timer works. We don’t."],
	["Three transfers to a paper crown.","Our first thousand rode the bus."],
	["We opened it together.","Nobody tell her I cried first."],
	["One key is hers. One stays here.","Leave the porch light on."]]

func album_controls() -> void:
	if mode=="fridge":
		stage_title.text="The fridge"
		hud.text="Family photos · choose one"
		text.text="Madison keeps a pen by the magnets. You can leave one note on each picture for Octavia."
		for i in 5:
			if Campaign.FUND[i] in c.s.photos:
				btn(rows,"picture_"+str(i),"$%d · %s" % [Campaign.FUND[i],"Signed" if i in c.s.get("inscriptions",{}) else "Write a note"],func(): selected_print=i; mode="snapshot"; render())
		if c.s.has("pageant_photo"): btn(rows,"fair_print","Contestant number six",func(): mode="fair_print"; render())
		btn(rows,"back","Back to the jar",func(): mode="bank"; render())
		return
	var i:=selected_print
	var age: int=c.s.get("photo_ages",{}).get(i,i)
	arena.family_print(i,age)
	stage_title.text="A photograph · $%d" % Campaign.FUND[i]
	hud.text="Octavia · "+Campaign.AGES[age] if i in c.s.get("photo_ages",{}) else "Earlier album · age not recorded"
	text.text=c.photo_caption(i)+"."
	if i in c.s.get("tables",{}):
		var record: Dictionary=c.s.tables[i]
		text.text+="\n"+Table.TABLES[i].reply[Table.side(i,record.order)]
		if record.served: text.text+=" The crew kept "+Table.dish(i,record.order)+"."
	if i in c.s.get("inscriptions",{}):
		work.text="On the back: ‘"+c.s.inscriptions[i]+"’"
	else:
		work.text="Choose one permanent note. No slot or money required."
		for j in 2:
			btn(rows,"caption_"+str(j),NOTES[i][j],func():
				if not c.s.has("inscriptions"): c.s.inscriptions={}
				if not c.s.inscriptions.has(i): c.s.inscriptions[i]=NOTES[i][j]
				save()
				render())
	btn(rows,"pictures","Back to the photos",func(): mode="fridge"; render())

# A signed rider protects two things. The third stays at the bargaining table.
const TERMS := [
	["Independent stalls","The grocer has been told her loading space belongs to a regional office. What proves the space was promised to local stalls?",1,"One more manager at the hearing.","The grocer sells peaches at the curb until her stall comes back."],
	["Paid prep hours","Nell gets paid from six. The chain wants everything sliced by six. Which record shows who works for free?",2,"One shared board on opening night.","Nell leaves six onions whole. The chef peels them himself."],
	["Morning bus","A hotel van has taken the first stop. The driver needs proof this was a public route before the chain moved in.",0,"One more guard in the walk-in.","The driver stops at the old corner anyway. Three people get on."]]
const PROOFS := ["Transit map · dated last spring","Lease · vendor loading clause","Clock slips · first knife at 5:15"]

func terms_card() -> void:
	var h: Dictionary=c.s.hearing
	stage_title.text="The block meeting"
	hud.text="EVIDENCE  %d/3  ·  TWO TERMS LEFT" % h.proven.size()
	if h.witness>=0:
		var row: Array=TERMS[h.witness]
		text.text=row[1]
		work.text="That doesn't establish it. Try another record." if h.mistake else "Pick a document that backs the request."
		for j in 3: btn(rows,"proof_"+str(j),PROOFS[j],func(): file_proof(j))
		return
	if h.proven.size()<3:
		text.text="The notices say LOCAL. Check who can still work here." if choice==0 else "Three neighbors bring three requests. The chain will put two in writing."
		work.text="Hear all three before choosing which two to protect."
		for j in 3:
			btn(rows,"proposal_"+str(j),TERMS[j][0],func(): h.witness=j; save(); render()).disabled=j in h.proven
	elif h.omit==-1:
		text.text="The chain will sign two. Which request do you leave for later?"
		work.text="The other two protections take effect immediately."
		for j in 3: btn(rows,"table_"+str(j),"Defer: "+TERMS[j][0],func(): h.omit=j; save(); render())
	else:
		text.text="Kept: "+TERMS[(h.omit+1)%3][0]+" and "+TERMS[(h.omit+2)%3][0]+"."
		work.text="Deferred: "+TERMS[h.omit][0]+". "+TERMS[h.omit][3]
		btn(rows,"sign","Sign the rider · one slot",sign_terms)
		btn(rows,"reconsider","Reconsider",func(): h.omit=-1; save(); render())
	btn(rows,"stop_meeting","Leave without signing · reset",func(): c.s.erase("hearing"); save(); to_city())

func file_proof(index: int) -> void:
	if mode!="bargain": return
	var h: Dictionary=c.s.hearing
	if h.witness not in [0,1,2]: return
	h.mistake=index!=TERMS[h.witness][2]
	if not h.mistake:
		h.proven.append(h.witness)
		h.witness=-1
	save()
	render()

func sign_terms() -> void:
	if mode!="bargain": return
	var h: Dictionary=c.s.hearing
	if h.proven.size()!=3 or h.omit not in [0,1,2]: return
	if not c.resolve_quest(quest,choice,"errand",true): return
	c.s.tabled=h.omit
	c.s.erase("hearing")
	save()
	to_city()

# The runner's clues refer to the room, not to a particular recipe. Stop the
# rail while the player is reading so the other two tables don't lose tickets.
const GUESTS := [
	["Counter · ticket roll","A bus driver counts out exact change. She needs this boxed by the till.","Nobody sits down. Look for the paper roll beside the register."],
	["Window · bus stop","A kid is tracing route numbers through the steam on the glass.","The last passenger is watching for the number twelve."],
	["Back booth · mural","An old woman wants to see her own face on the wall while she eats.","She’s under the painting, fixing the color of her hat with a marker."]]

func window_card() -> void:
	stage_title.text="Call the pass"
	hud.text="OPENING NIGHT   /   %d of 3   /   Rail held" % (line.get("handoffs",0)+1)
	text.text=line.callout.trim_suffix(" served.")+" up. "+GUESTS[line.guest][2 if line.correction else 1]
	work.text="Nell: “Try again. We’ve got time.”" if line.correction else "Nell has the tray. Where’s it going?"
	for i in 3: btn(rows,"seat_"+str(i),GUESTS[i][0],func(): call_table(i))

func call_table(index: int) -> void:
	if mode!="window": return
	if index!=line.guest:
		line.recalls+=1
		line.correction=true
	else:
		line.handoffs=line.get("handoffs",0)+1
		mode="cook"
		kitchen.message="Delivered to "+GUESTS[index][0]+"."
	store_line()
	render()
