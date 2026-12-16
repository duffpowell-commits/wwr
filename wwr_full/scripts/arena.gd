extends Node3D

const Art = preload("res://scripts/art_slots.gd")
const Encounter = preload("res://scripts/encounter.gd")
const PALETTE := [Color("#924e5d"),Color("#477882"),Color("#98693d"),Color("#795b87")]
var objective := Encounter.new()
var goal_marker: Node3D
var goal_color := Color("#e8c065")
var enemy_rank := 0
var wave_count := 0
var break_time := 0.0
var actor: Node3D
var camera: Camera3D
var backdrop: Node3D
var enemies: Array = []
var items: Array = []
var walk_target: Variant = null
var move := Vector2.ZERO
var face := Vector3.BACK
var combat := false
var ended := false
var won := false
var second_wind := false
var hp := 100
var hits := 0
var flow := 0
var cooldown := 0.0
var protection := 0.0
var dash := 0.0
var assist := true
var weapon := ""
var weapon_uses := 0
var message := ""
var moves: Array = []
var phase_time := 0.0
var district := "home"
var showcase := false
var indoors := false
var home_room := false
## Lead profile: role, tint, stamina, warning seconds, recovery, reach, damage.
const LESSON := {
	"seal":"The seal clerk takes a long windup but recovers fast.",
	"scale":"The scale clerk reaches farther. Watch the second step.",
	"area":"The area manager backs off after every miss.",
	"district":"The district manager pauses after every second swing."
}
var leaders:Array=[]
const LEADS := {
	"seal":["Seal clerk","#c18254",78,.93,.49,1.64,14],
	"scale":["Scale clerk","#529697",83,.76,.86,2.05,12],
	"area":["Area manager","#8775bb",82,.68,.84,1.64,12],
	"district":["District manager","#bc565a",90,.71,.72,1.86,15],
	"gentrified":["CEO","#d5b255",115,.83,.79,2.0,18],
	"landlord":["Landlord","#bc8eae",105,.84,1.0,1.8,21],
	"inspector":["Inspector","#58aa99",93,.62,.95,1.7,13],
	"rival":["Runner-up","#dd805c",95,.48,.77,1.45,15],
	"upstairs":["Third-floor neighbor","#998888",76,.88,1.1,1.66,13],
	"bell":["Lift operator","#6075a8",81,.68,.84,1.6,13],
	"no_sleep":["Night manager","#795397",88,.94,.87,1.7,16],
	"daycare":["Director","#747ac4",102,.72,.69,1.65,16]
}
const CHALLENGERS := {
	"home":[["The night baker","#b47743","My shift starts in six minutes."],["The downstairs DJ","#8b68ad","Keep it down. People live here."],["The crossing guard","#eb955c","Not till the light changes."]],
	"market":[["The coupon queen","#c05186","Two for one. Read the sign."],["The cart wrangler","#438995","I’m on my break."],["The bag checker","#aa6177","Mind the eggs."]],
	"river":[["The ferry cook","#6c789e","It’s either this or another safety meeting."],["The window cleaner","#5e968a","Careful. I just did those."],["The busker","#b07238","Leave the hat where it is."]],
	"uptown":[["The doorman","#556f9a","This is dress code compliant."],["The copy clerk","#397f8e","You’ll want a duplicate."],["The parking judge","#9b5980","Let’s hear your appeal."]]
}
var caller:Array=[]

static func street_card(block:String, key:int) -> Dictionary:
	var row:Array=CHALLENGERS[block][key%3]
	return {"caller":[row[0],row[1],key%3],"cue":row[0]+": “"+row[2]+"” Dodge the warning, then answer."}

var lead := ""
var birthday_card := false
var birthday_alt := false
var birthday_corner := ""
var scout_tells := 0
var ally_visual: Node3D
var ally_timer := 0.0
var cue_burst := 0.0
var dash_read := false
var counter_window := 0.0
var finish_sign: Label3D
var finish_age := 0.0

func _ready() -> void:
	backdrop = Node3D.new()
	add_child(backdrop)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 56.0

func start_world(key: String, battle: bool, count: int, rank: int, unlocked: Array, madison: bool, prop_set := "", setup: Dictionary = {}) -> void:
	speaker=null
	speaker_id=""
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.fov=56
	showcase = setup.get("showcase",false)
	walk_target = null
	district = key
	objective.configure(setup.get("mode","clear"),setup.get("alternate",false))
	enemy_rank = rank
	caller=setup.get("caller",[])
	leaders=setup.get("leaders",[])
	lead = setup.get("boss","")
	birthday_card = setup.get("birthday",false)
	birthday_alt = setup.get("alternate",false)
	birthday_corner = setup.get("corner","") if birthday_card else ""
	scout_tells=0
	wave_count = clampi(count,2,5)
	break_time = 0.0
	goal_marker = null
	indoors = false
	home_room = false
	ally_visual = null
	cue_burst = 0.0
	dash_read=false
	counter_window=0
	finish_sign=null
	combat = battle
	ended = false
	won = false
	hp = 100
	hits = 0
	flow = 0
	protection = 0
	dash = 0
	cooldown = 0
	moves = unlocked
	second_wind = moves.has("second_wind")
	weapon = ""
	weapon_uses = 0
	phase_time = 0
	assist = madison
	tag_used=false
	face = Vector3.BACK
	move = Vector2.ZERO
	for child in backdrop.get_children():
		backdrop.remove_child(child)
		child.queue_free()
	enemies.clear()
	items.clear()
	var theme: Color = PALETTE[["home","market","river","uptown"].find(key)]
	if lead in ["upstairs","bell","no_sleep"]: theme=Color({"upstairs":"#856b68","bell":"#465c9b","no_sleep":"#67268c"}[lead])
	Art.box(backdrop,Vector3(0,-.14,0),Vector3(20,.24,21),theme.darkened(.66))
	for i in range(-5,6):
		Art.box(backdrop,Vector3(i*1.8,-.011,0),Vector3(.035,.015,19),theme.darkened(.26))
	for i in range(-5,6):
		Art.box(backdrop,Vector3(0,-.011,i*1.8),Vector3(19,.015,.035),theme.darkened(.26))
	for i in range(7):
		var x := -8.5 + i*2.8
		var building := Art.model(key + "_facade",theme.lightened(float(i%3)*.12),Vector3(2.4,4.3+float(i%3),1))
		backdrop.add_child(building)
		building.position = Vector3(x,0,-8.4)
		for pane in [-.59,.12,.82]:
			Art.box(backdrop,Vector3(x+pane,2.65,-7.85),Vector3(.42,.71,.045),Color("#f1b679"))
		Art.box(backdrop,Vector3(x,.06,-7.65),Vector3(2.55,.12,.54),theme.darkened(.4))
	var name_plate := Label3D.new()
	name_plate.text = "THE NINTH ROUND" if key == "home" else str({"market":"MARKET ROWS","river":"RIVERSIDE","uptown":"UPTOWN"}[key])
	if setup.has("location"):
		name_plate.text = setup.location
		var cooler: bool = setup.location.begins_with("Walk-in")
		var roof: bool = setup.location.begins_with("Roof")
		var panel := Color("#5f97ac") if cooler else (Color("#42624c") if roof else Color("#855848"))
		Art.box(backdrop,Vector3(0,1.5,-7.53),Vector3(18,3.2,.24),panel)
		for j in range(-2,3):
			var unit := Art.model("mint_planter" if roof else ("cooler_rack" if cooler else "landing_cabinet"),panel.lightened(.18),Vector3(2.1,1,.85))
			backdrop.add_child(unit)
			unit.position = Vector3(j*3.2,0,-6.7)
			for n in range(3):
				Art.box(unit,Vector3((n-1)*.58,1.18,0),Vector3(.42,.34,.48),Color("#73b379") if roof else (Color("#c7d6d9") if cooler else Color("#e2bd89")))
	name_plate.modulate = Color("#ffe2ab")
	name_plate.font_size = 52
	name_plate.outline_size = 10
	backdrop.add_child(name_plate)
	name_plate.position = Vector3(0,2.3,-7.1)
	actor = Art.model("duff",Color("#365377"),Vector3(.58,1.55,.45),true)
	backdrop.add_child(actor)
	actor.position = Vector3(0,0,3.0)
	if battle:
		Art.bake(backdrop)
		var props := ["Pan","Chair","Baby monitor"]
		if birthday_card: props = []
		if prop_set == "kitchen": props = ["Pan","Chair","Prep tray"]
		for index in range(props.size()):
			var name_text: String = props[index]
			var prop := Art.model(name_text.to_snake_case(),Color("#e6af64"),Vector3(.42,.46,.36))
			backdrop.add_child(prop)
			prop.position = Vector3((index-1)*2.2,0,2.2)
			items.append({"node":prop,"name":name_text})
		spawn_wave(1 if birthday_card else wave_count)
		if objective.kind in ["guard","relay"]:
			goal_marker = Art.model("objective_marker",goal_color,Vector3(1.8,.035,1.8))
			backdrop.add_child(goal_marker)
			move_marker()
		message = str(setup.get("cue","Move with the stick. Dodge when a fighter winds up."))
	update_camera()

# Fan out around the player. Keep each warning anchored once a windup starts.
const APPROACH := [[],[0],[-70,70],[-84,0,84],[-129,-43,43,129],[-144,-72,0,72,144]]

func spawn_wave(count: int) -> void:
	if not leaders.is_empty(): lead=leaders[mini(int(objective.progress),leaders.size()-1)]
	for defeated: Dictionary in enemies:
		defeated.node.queue_free()
	enemies.clear()
	for i in range(count):
		var boss: bool = i==0 and LEADS.has(lead) and (objective.kind!="rounds" or objective.progress>0 or not leaders.is_empty())
		var tint := Color(LEADS[lead][1]) if boss else Color("#bf6264").darkened(float(i%3)*.14)
		var instigator:bool=i==0 and not caller.is_empty() and not boss
		var identity:String=caller[0] if instigator else ""
		var role:int=caller[2] if instigator else i%3
		if instigator: tint=Color(caller[1])
		var slot: String="street_opponent_"+lead if boss else "street_opponent_%d" % i
		if instigator: slot="street_opponent_"+identity.to_lower().replace(" ","_")
		var foe := Art.model(slot,tint,Vector3(.55,1.45,.46),true)
		backdrop.add_child(foe)
		foe.position = Vector3(float(i-(count-1)/2.0)*2.05,0,-3.0-float(i%2) if objective.progress > 0 else -1.8-float(i%2))
		var rival := birthday_card and objective.progress == 0
		var life := (88 if rival else 45+8*role)+10*enemy_rank
		if boss:
			life = int(LEADS[lead][2])+10*enemy_rank
			var sign := Label3D.new()
			sign.text = LEADS[lead][0]
			sign.name = "Nameplate"
			sign.position.y = 1.91
			sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sign.font_size = 48
			sign.outline_size = 12
			sign.modulate = Color("#ffe0ac")
			foe.add_child(sign)
		var angle := deg_to_rad(float(APPROACH[count][i]))
		enemies.append({"lane":Vector3(sin(angle),0,-cos(angle)),"boss":boss,"beat":0,"node":foe,"hp":life,"timer":0.0,"state":"seek","role":role,"rival":rival,"caller":identity,"watch":""})
		if rival: foe.scale.x = 1.16

func move_marker() -> void:
	if is_instance_valid(goal_marker):
		var next := objective.target()
		goal_marker.position = Vector3(next.x,.04,next.y)

func check_objective(dt: float) -> void:
	var active: Array = []
	for e in enemies:
		if e.hp > 0:
			var at: Vector3 = e.node.position
			active.append(Vector2(at.x,at.z))
	objective.tick(dt,Vector2(actor.position.x,actor.position.z),active)
	move_marker()
	if objective.won() or objective.failed():
		ended = true
		won = objective.won()

func build_apartment(locations: Array, labels: Array, photos: int) -> void:
	start_world("home",false,0,0,[],false)
	home_room = true
	for child in backdrop.get_children():
		backdrop.remove_child(child)
		child.queue_free()
	Art.box(backdrop,Vector3(0,-.12,0),Vector3(10,.24,10),Color("#76524a"))
	for plank in range(-10,11):
		Art.box(backdrop,Vector3(plank*.45,.01,0),Vector3(.025,.01,9.8),Color("#623e3c"))
	Art.box(backdrop,Vector3(0,1.2,-4.96),Vector3(10,2.4,.16),Color("#b89a83"))
	Art.box(backdrop,Vector3(-4.9,1.2,0),Vector3(.16,2.4,10),Color("#a57f76"))
	var fridge := Art.model("apartment_fridge",Color("#8ca5ae"),Vector3(.96,1.85,.82))
	backdrop.add_child(fridge)
	fridge.position = Vector3(-3.6,0,-4.17)
	for i in range(photos):
		Art.box(fridge,Vector3(-.28+.16*float(i%4),1.36-.21*float(i/4.0),.425),Vector3(.13,.16,.03),Color("#f4d58a"))
	var furniture := ["apartment_counter","apartment_shelf","apartment_table"]
	var colors := [Color("#c49e69"),Color("#7a7da8"),Color("#794d45")]
	for i in range(locations.size()):
		var at: Vector2 = locations[i]
		var piece := Art.model(furniture[i],colors[i],Vector3(.92,.74,.58))
		backdrop.add_child(piece)
		piece.position = Vector3(at.x,0,at.y)
		var pin := Label3D.new()
		pin.text = labels[i]
		pin.font_size = 40
		pin.outline_size = 8
		pin.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		backdrop.add_child(pin)
		pin.position = Vector3(at.x,1.22,at.y)
	var rug := Art.model("apartment_rug",Color("#42635e"),Vector3(2.6,.035,2.35))
	backdrop.add_child(rug)
	rug.position = Vector3(0,0,1.52)
	var madison := Art.model("madison",Color("#a85f86"),Vector3(.55,1.5,.43),true)
	backdrop.add_child(madison)
	madison.position = Vector3(-1.1,0,-3.4)
	actor = Art.model("duff",Color("#365377"),Vector3(.58,1.55,.45),true)
	backdrop.add_child(actor)
	actor.position = Vector3(0,0,3)
	face = Vector3.FORWARD
	update_camera()

func build_sonny_corner() -> Node3D:
	build_line()
	for child in backdrop.get_children():
		if child == actor: continue
		backdrop.remove_child(child)
		child.queue_free()
	Art.box(backdrop,Vector3(0,-.12,0),Vector3(11,.22,11),Color("#584948"))
	Art.box(backdrop,Vector3(0,-.02,0),Vector3(6.5,.12,6.5),Color("#647e81"))
	for side in [-1.0,1.0]:
		Art.box(backdrop,Vector3(side*3.1,.005,0),Vector3(.10,.025,6.2),Color("#e6be8b"))
		Art.box(backdrop,Vector3(0,.005,side*3.1),Vector3(6.2,.025,.10),Color("#e6be8b"))
	var sonny := Art.model("sonny_dutton",Color("#78424e"),Vector3(.63,1.56,.5),true)
	backdrop.add_child(sonny)
	sonny.position = Vector3(0,0,-.35)
	sonny.rotation.y = 0
	actor.position = Vector3(0,0,1.9)
	camera.position = Vector3(0,4.2,6.4)
	camera.look_at(Vector3(0,1,-.55))
	return sonny

var line_spots := {}
var trays := {}
var station_target := Vector3.ZERO

func work_at(station: String) -> void:
	if not indoors or not line_spots.has(station): return
	station_target = line_spots[station]

func rail_state(tickets: Array, now: float) -> void:
	if not indoors: return
	for tray in trays.values(): tray.visible = false
	for t in tickets:
		if t.step == 0: continue
		var step: String = t.recipe.steps[t.step-1]
		if not trays.has(step): continue
		var dish: Node3D = trays[step]
		dish.visible = true
		dish.position.y = 1.1 if t.ready>now else 1.23
		dish.rotation.y = sin(now*7.0)*.09 if t.ready<=now else 0.0

func build_line(block := "") -> void:
	line_spots.clear()
	trays.clear()
	start_world("home",false,0,0,[],false)
	indoors = true
	for child in backdrop.get_children():
		backdrop.remove_child(child)
		child.queue_free()
	var floor_color := Color({"home":"#674443","market":"#315654","river":"#254465","uptown":"#513d60"}.get(block,"#34485c"))
	Art.box(backdrop,Vector3(0,-.1,0),Vector3(11,.2,12),floor_color)
	for y in range(-5,6):
		Art.box(backdrop,Vector3(0,.02,y),Vector3(11,.02,.025),floor_color.lightened(.18))
	for x in range(-5,6):
		Art.box(backdrop,Vector3(x,.03,0),Vector3(.025,.02,12),floor_color.lightened(.18))
	Art.bake(backdrop)
	var wall := Art.galley("kitchen_wall" if block=="" else "kitchen_wall_"+block,Color("#c2ae90") if block=="" else floor_color.lightened(.42),Vector3(15,5,.28))
	backdrop.add_child(wall)
	wall.position = Vector3(0,0,-5.6)
	var labels := ["Prep","Grill","Fryer","Cold","Plate"]
	var colors := ["#e8b079","#b77262","#c9a158","#6fadb4","#9db997"]
	for i in range(5):
		var counter := Art.galley("kitchen_"+labels[i].to_lower(), Color(colors[i]),Vector3(1.5,.9,1.35))
		backdrop.add_child(counter)
		counter.position = Vector3((i-2)*1.75,0,-2.6 if i%2==0 else -3.6)
		line_spots[labels[i]] = counter.position+Vector3(0,0,1.32)
		var tray := Art.galley("dish_"+labels[i].to_lower(),Color("#f1a357"),Vector3(.65,.16,.5))
		counter.add_child(tray)
		tray.visible = false
		trays[labels[i]] = tray
		var card := Label3D.new()
		card.text = labels[i]
		card.font_size = 68
		card.outline_size = 16
		card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		backdrop.add_child(card)
		card.position = counter.position+Vector3(0,1.84,0)
	actor = Art.model("duff",Color("#365377"),Vector3(.58,1.55,.45),true)
	backdrop.add_child(actor)
	actor.position = Vector3(0,0,-.6)
	station_target = actor.position
	actor.rotation.y = PI
	# Hold horizontal framing across tall phones without moving the HUD.
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.fov=33.5
	camera.position = Vector3(0,9.4,11.6)
	camera.look_at(Vector3(0,-.52,1.28))

func _physics_process(dt: float) -> void:
	step(dt)

# A tell gives one opportunity to answer. A dodge out of range still counts
# when it began inside the warning. Never award another read on the same dash.
func watch_hint() -> String:
	if ended or not combat: return ""
	if counter_window>0: return "Counter"
	var nearest:=INF
	var watch: String=""
	for e in enemies:
		if e.hp<=0: continue
		var distance:=actor.position.distance_to(e.node.position)
		if distance<nearest and distance<=1.65:
			nearest=distance
			watch=e.watch
	return "Jab" if watch=="heavy" else ("Heavy" if watch=="jab" else "")

func closing_panel() -> void:
	if is_instance_valid(finish_sign): finish_sign.queue_free()
	finish_sign=Label3D.new()
	finish_sign.text="CLOSING TIME!" if not "uppercut" in moves else "LAST CALL!"
	finish_sign.font_size=72
	finish_sign.outline_size=18
	finish_sign.modulate=Color("#ffcf57")
	finish_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	finish_sign.no_depth_test=true
	backdrop.add_child(finish_sign)
	finish_sign.position=actor.position+Vector3(0,2,-.6)
	finish_age=0

func step(dt: float) -> void:
	if is_instance_valid(finish_sign):
		finish_age+=dt
		finish_sign.scale=Vector3.ONE*lerpf(.52,1.12,smoothstep(0,.16,finish_age))
		finish_sign.modulate.a=1.0-smoothstep(.45,.8,finish_age)
		if finish_age>=.8:
			finish_sign.queue_free()
			finish_sign=null
	if is_instance_valid(ally_visual):
		ally_timer = maxf(0,ally_timer-dt)
		var advance:=smoothstep(.0,.24,.72-ally_timer)
		var retreat:=smoothstep(.36,.72,.72-ally_timer)
		ally_visual.position=ally_start.lerp(ally_contact,advance*(1.0-retreat))
		Art.pose(ally_visual,.13*sin(ally_timer*18),.72*advance*(1.0-retreat))
		if ally_timer <= 0:
			ally_visual.queue_free()
			ally_visual = null
	if not is_instance_valid(actor) or ended or not visible: return
	if is_instance_valid(speaker):
		phase_time+=dt
		var first:=smoothstep(.0,.56,phase_time)*(1.0-smoothstep(.8,1.55,phase_time))
		var answer:=smoothstep(1.12,1.48,phase_time)*(1.0-smoothstep(1.6,2.1,phase_time))
		speaker.rotation.z=-.034*first
		actor.rotation.z=.031*answer
		Art.pose(speaker,.02*sin(phase_time*1.5),.54*first)
		Art.pose(actor,.02*cos(phase_time*1.5),.22*answer)
		return
	if indoors:
		if not line_spots.is_empty():
			actor.position = actor.position.move_toward(station_target,dt*10)
		return
	cooldown = maxf(0,cooldown-dt)
	protection = maxf(0,protection-dt)
	dash = maxf(0,dash-dt)
	counter_window=maxf(0,counter_window-dt)
	phase_time += dt
	cue_burst = maxf(0,cue_burst-dt)
	camera.fov = 56.0-11.0*cue_burst
	if walk_target != null:
		var route: Vector2 = walk_target-Vector2(actor.position.x,actor.position.z)
		if route.length() < .12:
			walk_target = null
			move = Vector2.ZERO
		else: move = route.normalized()*minf(1.0,route.length()/maxf(.001,dt*3.4))
	var input := Vector3(move.x,0,move.y)
	if input.length_squared() > .03: face = input.normalized()
	var vel := face * (11.5 if "rush" in moves else 9.0) if dash > 0 else input * (4.6 if combat else 3.4)
	actor.position += vel*dt
	actor.position.x = clampf(actor.position.x,-8.6,8.6)
	actor.position.z = clampf(actor.position.z,-7.2,8.6)
	if home_room:
		actor.position.x = clampf(actor.position.x,-4.35,4.35)
		actor.position.z = clampf(actor.position.z,-4.35,4.35)
	actor.rotation.y = atan2(face.x,face.z)
	Art.pose(actor,sin(phase_time*12)*.52*input.length(),minf(1.52,cooldown*6.0))
	update_camera()
	if not combat: return
	if break_time > 0:
		break_time = maxf(0,break_time-dt)
		if break_time == 0:
			spawn_wave((3 if birthday_alt else 2) if birthday_card else maxi(2,wave_count-1))
			if birthday_corner=="market": protection=maxf(protection,3.0)
			if birthday_corner=="uptown": flow=mini(100,flow+42)
			message = "The seconds step in. Clear the card and go home for cake." if birthday_card else LESSON.get(lead,"Second round. Keep your space.")
		return
	if objective.kind in ["guard","relay"]:
		check_objective(dt)
		if ended: return
	for e: Dictionary in enemies:
		if e.hp <= 0: continue
		e.timer = maxf(0,e.timer-dt)
		var delta: Vector3 = actor.position - e.node.position
		var distance := delta.length()
		e.node.rotation.y = atan2(delta.x,delta.z)
		if e.node.has_node("Warning"): e.node.get_node("Warning").visible = e.state == "tell" or (e.state == "seek" and distance <= (float(LEADS[lead][5])-.34 if e.boss else 1.12))
		Art.pose(e.node,.42*sin(phase_time*9) if e.state=="seek" else .0,1.08 if e.state=="tell" else .0)
		if e.boss:
			e.node.get_node("Nameplate").visible = e.state != "tell"
			if lead=="bell": e.node.scale=Vector3(1.0,1.2+.20*cos(phase_time*3),1.0)
			if lead=="no_sleep":
				e.node.scale = Vector3(1.0+.25*sin(phase_time*4),1.09+.26*cos(phase_time*4),1.0)
		if e.state == "tell":
			e.node.scale = Vector3(1.12,0.89,1.12)
			if e.timer <= 0:
				var reach: float = LEADS[lead][5] if e.boss else 1.55
				var connected := distance < reach and protection <= 0
				if dash_read and protection>0 and e.get("read",false):
					dash_read=false
					counter_window=.95
					cooldown=0
					message="Sonny’s opening! Tap Counter."
				e.erase("read")
				e.watch=""
				if connected:
					hp -= int(LEADS[lead][6]) if e.boss else 10+int(e.role)*3
					protection = .5
					flow = maxi(0,flow-9)
					message = "Caught in the windup. Dodge and answer."
				e.state = "recover"
				e.timer = LEADS[lead][4] if e.boss else .65+float(e.role)*.17
				if e.boss:
					e.beat += 1
					match lead:
						"area":
							if not connected: e.node.position-=delta.normalized()*.62
						"district":
							if e.beat%2==0: e.timer=1.45
						"scale":
							if e.beat%2==1: e.node.position+=delta.normalized()*.26
						"inspector": flow = maxi(0,flow-4) if connected else flow
						"rival": e.node.position -= delta.normalized()*.54
						"landlord":
							if distance<reach: e.node.position -= delta.normalized()*.33
						"daycare":
							if e.beat%2==1: e.timer = .6
		elif e.state == "recover":
			e.node.scale = Vector3.ONE
			if e.timer <= 0: e.state = "seek"
		else:
			if distance <= (float(LEADS[lead][5])-.34 if e.boss else 1.12):
				e.state = "tell"
				e.timer = (.9 if e.rival and birthday_alt else .74) if e.rival else .62-float(e.role)*.08
				if e.rival and birthday_corner=="home" and scout_tells<2:
					e.timer+=.30
					scout_tells+=1
				if e.boss:
					e.timer = LEADS[lead][3]
					if lead == "gentrified" and e.hp < 55: e.timer = .54
					if lead == "daycare" and e.beat%2==1: e.timer = .51
			else:
				var lane: Vector3 = e.lane
				# Round the flank instead of cutting through the cook to get behind him.
				var inbound := -delta.normalized()
				var turn := clampf(inbound.signed_angle_to(lane,Vector3.UP),-.72,.72)
				var radius := 1.48 if absf(turn)>.32 else 1.06
				var target := actor.position+inbound.rotated(Vector3.UP,turn)*radius
				target.x=clampf(target.x,-9.4,9.4)
				target.z=clampf(target.z,-8.2,9.6)
				e.node.position=e.node.position.move_toward(target,(1.47+float(e.role)*.23)*dt)
	if hp <= 0 and second_wind:
		second_wind = false
		hp = 27
		protection = 1.3
		message = "Second wind! One recovery per bout."
	elif hp <= 0:
		hp = 0
		ended = true
		won = false

func update_camera() -> void:
	if showcase:
		camera.position = Vector3(1.55,1.52,5.73)
		camera.look_at(Vector3(0,.445,3.0))
		return
	camera.position = actor.position + (Vector3(0,8.1,6.35) if combat else Vector3(0,5.8,8.0))
	# Reserve the lower phone panel for actions; keep feet and nearby props visible.
	camera.look_at(actor.position + (Vector3(0,-1.16,.35) if combat else Vector3(0,-.95,0)))

func strike(kind: String) -> bool:
	if not combat or ended: return false
	if kind == "dodge":
		if dash > 0 or protection > .25: return false
		dash = .24
		protection = .48 if "sidestep" in moves else .34
		dash_read=false
		for e in enemies:
			e.erase("read")
			if e.hp>0 and e.state=="tell" and e.timer<=protection and actor.position.distance_to(e.node.position)<2.1:
				e.read=true
				dash_read=true
		return true
	if kind == "grab":
		for i in range(items.size()-1,-1,-1):
			var prop: Dictionary = items[i]
			if actor.position.distance_to(prop.node.position) <= 1.65:
				weapon = prop.name
				weapon_uses = 3
				prop.node.queue_free()
				items.remove_at(i)
				message = "Grabbed " + weapon + "."
				return true
		message = "Move close to a prop to grab it."
		return false
	if cooldown > 0: return false
	if kind == "finish" and flow < 75:
		message = "Build 75 momentum before a finisher."
		return false
	if kind == "tag" and not assist: return false
	var counter:=kind=="jab" and counter_window>0
	var reach := 2.55 if kind == "finish" or kind == "tag" or counter else (1.95 if weapon_uses > 0 else 1.65)
	var targets: Array = []
	for e in enemies:
		if e.hp > 0 and actor.position.distance_to(e.node.position) <= reach: targets.append(e)
	if targets.is_empty(): return false
	targets.sort_custom(func(a,b): return actor.position.distance_squared_to(a.node.position) < actor.position.distance_squared_to(b.node.position))
	var direction: Vector3 = targets[0].node.position - actor.position
	if direction.length_squared()>.001:
		face = direction.normalized()
		actor.rotation.y = atan2(face.x,face.z)
	var damage := 17 if kind == "jab" else 29
	if counter:
		damage=44 if "counter" in moves else 33
		counter_window=0
		flow=mini(100,flow+15)
		message="Clean read! +15 momentum."
	if kind == "heavy" and "sweep" in moves: damage += 7
	if not counter and kind == "jab" and "counter" in moves and targets[0].state == "recover": damage += 8
	if weapon_uses > 0 and kind in ["jab","heavy"]:
		damage += 12
		weapon_uses -= 1
		if weapon_uses == 0: weapon = ""
	var cover: bool=kind=="tag" and hp<=35
	if kind == "tag":
		damage = 16 if cover else 35
		assist = false
		tag_used=true
		if cover:
			protection=maxf(protection,1.35)
			message="Madison covers the exit. Take a breath."
		else: message = "Madison tags in with a body-check and takes the outside lane."
		ally_visual = Art.model("madison",Color("#a85f86"),Vector3(.55,1.5,.43),true)
		backdrop.add_child(ally_visual)
		var toward:=face if direction.length_squared()<.001 else direction.normalized()
		var across:=Vector3(-toward.z,0,toward.x)
		ally_start=actor.position+toward*.25+across*1.33
		ally_contact=(actor.position+toward*.5 if cover else targets[0].node.position-toward*.45)+across*.26
		ally_visual.position=ally_start
		ally_visual.rotation.y=atan2(toward.x,toward.z)
		ally_timer = .72
	if kind == "finish":
		damage = 70 if not "uppercut" in moves else 86
		flow = 0
		closing_panel()
		message = finish_sign.text
		cue_burst = .75
		protection = .8
	for e in (targets if kind in ["tag","finish"] or (kind == "heavy" and "sweep" in moves) else targets.slice(0,1)):
		# Named challengers recognize a repeated input. The opening resets on
		# their next turn. Madison and the finisher always break the read.
		if not counter and e.watch==kind:
			message="They read that one. Try "+("Jab." if kind=="heavy" else "Heavy.")
			continue
		e.watch=""
		if not counter and kind in ["jab","heavy"] and (e.boss or e.rival or e.caller!=""):
			e.watch=kind
		e.erase("read")
		e.hp -= damage
		e.state = "recover"
		e.timer = 1.15 if cover else (.35 if kind == "jab" else .62)
		if e.hp <= 0: e.node.hide()
		hits += 1
		if kind != "finish": flow = mini(100,flow+(24 if kind=="jab" and "rhythm" in moves else 18))
	cooldown = .28 if kind == "jab" else .47
	if remaining() == 0:
		if objective.on_wave_clear():
			ended = true
			won = true
		elif objective.kind == "rounds":
			break_time = 1.2
			var returned := (36 if not birthday_alt else 18) if birthday_card else 24
			if birthday_corner=="river": returned+=12
			hp = mini(100,hp+returned)
			message = "Brittany checks the time. +%d HP for the last round." % returned if birthday_card else "Corner break. Twenty-four HP back for the next round."
	return true

func remaining() -> int:
	var left := 0
	for e in enemies:
		if e.hp > 0: left += 1
	return left

func open_case_room(entry: Dictionary) -> void:
	start_world("market",false,0,0,[],false)
	home_room = true
	for child in backdrop.get_children():
		if child == actor: continue
		backdrop.remove_child(child)
		child.queue_free()
	var paint := Color(entry.color)
	Art.box(backdrop,Vector3(0,-.13,0),Vector3(10,.25,10),paint.darkened(.51))
	Art.box(backdrop,Vector3(0,1.5,-4.92),Vector3(10,3,.14),paint)
	for tile in range(-4,5):
		Art.box(backdrop,Vector3(tile,0,0),Vector3(.023,.01,10),paint)
		Art.box(backdrop,Vector3(0,0,tile),Vector3(10,.01,.023),paint)
	for i in range(entry.points.size()):
		var at: Vector2 = entry.points[i]
		var counter := Art.model("case_"+entry.sites[i].to_snake_case(),paint.lightened(.28),Vector3(1.55,.92,.84))
		backdrop.add_child(counter)
		counter.position = Vector3(at.x,0,at.y-.58)
		Art.box(counter,Vector3(0,.95,0),Vector3(1.62,.09,.92),Color("#f1cc93"))
		if entry.get("shop",false):
			for n in 4:
				var goods := Art.model("shelf_"+entry.sites[i].to_lower(),Color(["#d8edef","#ea8c5c","#eac77d","#29364b"][i]),Vector3(.28,.28+.06*(n%2),.3))
				counter.add_child(goods)
				goods.position=Vector3(n*.33-.51,1,0)
		else: Art.box(counter,Vector3(.17,1.02,0),Vector3(.37,.04,.52),Color("#fcf3d3"))
		var tag := Label3D.new()
		tag.text = str(i+1)+"  "+entry.sites[i]
		tag.font_size = 54
		tag.outline_size = 12
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0,1.54,0)
		counter.add_child(tag)

func walk_to_site(point: Vector2) -> void:
	walk_target = point+Vector2(0,.48)

var speaker: Node3D
var speaker_id: String=""
const STORY_CAST := {
	"league":["brittany","sonny_dutton","brittany","madison"],
	"big_idea":["brittany"],"coupon_wars":["brittany","couponer","madison"],
	"daycare":["registrar","director","madison"],"gentrified":["sonny_dutton","manager","sonny_dutton","executive"],
	"inspector":["sonny_dutton","baker","inspector"],"debt":["madison","magician","collector","clerk"],
	"rival":["nell","sonny_dutton","rival"],"no_sleep":["madison","neighbor","madison"],
	"landlord":["tenant","superintendent","landlord"],"garage_sale":["madison","buyer","brittany"],
	"gig_night":["dispatcher","driver","passenger"],"pageant":["madison","parent","madison"],
	"grandmas_recipe":["relative","sonny_dutton","madison"]
}

func stage_story(id: String, index: int) -> void:
	var cast_list: Array=STORY_CAST[id]
	start_world(district,false,0,0,[],false)
	speaker_id=cast_list[mini(index,cast_list.size()-1)]
	var colors: Dictionary={"madison":"#a85f86","brittany":"#257e78","sonny_dutton":"#78424e","inspector":"#58aa99","rival":"#dd805c","executive":"#d5b255","director":"#747ac4"}
	var ink:=Color(colors.get(speaker_id,["#94644f","#8662a1","#466e88","#89404a"][posmod(speaker_id.hash(),4)]))
	speaker=Art.model(speaker_id,ink,Vector3(.57,1.55,.45),true)
	backdrop.add_child(speaker)
	speaker.position=Vector3(.56,0,2.96)
	speaker.rotation.y=-.65
	actor.position=Vector3(-.56,0,3)
	actor.rotation.y=.66
	var wall:=Art.model("story_wall_"+id,ink.darkened(.57),Vector3(6,3.8,.12))
	backdrop.add_child(wall)
	wall.position=Vector3(0,0,.4)
	var light:=Art.model("story_window_"+id,ink.lightened(.18),Vector3(3.75,1.6,.08))
	backdrop.add_child(light)
	light.position=Vector3(0,.89,.51)
	for i in [-1.25,0.0,1.25]:
		Art.box(backdrop,Vector3(i,1.68,.6),Vector3(.055,1.6,.09),ink.darkened(.38))
	Art.box(backdrop,Vector3(0,.86,.64),Vector3(4,.085,.28),Color("#d29a63"))
	camera.fov=52
	camera.position=Vector3(0,1.31,7.36)
	camera.look_at(Vector3(0,.46,3))

var tag_used:=false
var ally_start:=Vector3.ZERO
var ally_contact:=Vector3.ZERO

func tag_move() -> String:
	if tag_used: return "Used"
	if not assist: return "Locked"
	for e in enemies:
		if e.hp>0 and actor.position.distance_to(e.node.position)<=2.55:
			return "Cover" if hp<=35 else "Check"
	return "Wait"

func family_print(index: int, age: int, fair := false) -> void:
	stage_story("no_sleep",0)
	actor.position.x=-.88
	speaker.position.x=.88
	actor.rotation.y=.2
	speaker.rotation.y=-.2
	var colors:=["#ecae5e","#f08269","#9d81c7","#327f83","#b0577c"]
	var person:=Art.model("octavia_"+str(age),Color(colors[age]),Vector3(.55,1.55,.42),true)
	person.name="Octavia"
	backdrop.add_child(person)
	var size: float=[.4,.52,.69,.88,.96][age]
	person.scale=Vector3.ONE*size
	person.position=Vector3(0,.0,3.27)
	if age<3:
		var stool:=Art.model("fridge_bench",Color("#af7259"),Vector3(.72,1-size,.62))
		backdrop.add_child(stool)
		stool.position=person.position
		person.position.y=1-size
	person.rotation.z=.04 if index%2==0 else -.04
	if fair: return
	var prop:=Art.model(["memory_tape","memory_camera","memory_ticket","memory_envelope","memory_key"][index],Color(["#d5a343","#445578","#ee8875","#fde2ae","#f9d76c"][index]),Vector3(.19,.11,.04))
	backdrop.add_child(prop)
	prop.position=Vector3(.055,person.position.y+.79*size,3.27+.24*size)
	if index==1: Art.box(prop,Vector3(.024,.05,.025),Vector3(.066,.066,.015),Color("#d5e6ed"))
	if index==4:
		Art.box(prop,Vector3(-.05,.055,.03),Vector3(.045,.05,.022),Color("#b0577c"))
		Art.box(prop,Vector3(.076,.0,.0),Vector3(.035,.08,.04),Color("#f9d76c"))
	camera.position=Vector3(0,1.34,8.65)
	camera.look_at(Vector3(0,.35,3))
	# A photo stays still, including the idle poses.
	ended=true

func arrival(ending:String) -> void:
	# Always stage Octavia at college age, independent of the photo packed.
	family_print(4,4)
	var prop:Node3D
	match ending:
		"The block shows up":
			prop=Art.model("college_trolley",Color("#57769e"),Vector3(1.2,.15,.55))
			for i in 2:
				Art.box(prop,Vector3(.04,.325+i*.45,0),Vector3(.88,.42,.5),Color("#ce905d"))
				Art.box(prop,Vector3(.04,.325+i*.45,.26),Vector3(.16,.42,.02),Color("#e9c38a"))
		"On your own terms":
			prop=Art.model("college_rota",Color("#fbe2ac"),Vector3(.68,.66,.08))
			for i in 4:
				Art.box(prop,Vector3(0,.14+i*.12,.05),Vector3(.5,.045,.02),Color("#5c5874"))
			Art.box(prop,Vector3(0,.38,.075),Vector3(.59,.052,.015),Color("#be3d29")).rotation.z=.12
		_:
			prop=Art.model("college_cake",Color("#d77a6a"),Vector3(.83,.36,.56))
			for y in [.12,.33]: Art.box(prop,Vector3(0,y,0),Vector3(.86,.07,.57),Color("#fff1c9"))
			for i in 3: Art.box(prop,Vector3((i-1)*.22,.41,.15),Vector3(.12,.08,.12),Color("#ad3959"))
	prop.name="Arrival"
	backdrop.add_child(prop)
	prop.position=Vector3(-1.60,.07,3.65)
	if ending!="The block shows up":
		Art.box(backdrop,Vector3(-1.6,.39,3.65),Vector3(1,.78,.68),Color("#ac7855"))
		prop.position.y=.79
	camera.position=Vector3(-.45,1.46,10.9)
	camera.look_at(Vector3(-.45,.05,3.22))
