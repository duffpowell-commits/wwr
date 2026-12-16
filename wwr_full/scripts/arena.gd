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
var move := Vector2.ZERO
var face := Vector3.BACK
var combat := false
var ended := false
var won := false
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
var indoors := false
var ally_visual: Node3D
var ally_timer := 0.0
var cue_burst := 0.0

func _ready() -> void:
	backdrop = Node3D.new()
	add_child(backdrop)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 56.0

func start_world(key: String, battle: bool, count: int, rank: int, unlocked: Array, madison: bool, prop_set := "", setup: Dictionary = {}) -> void:
	district = key
	objective.configure(setup.get("mode","clear"),setup.get("alternate",false))
	enemy_rank = rank
	wave_count = clampi(count,2,5)
	break_time = 0.0
	goal_marker = null
	indoors = false
	ally_visual = null
	cue_burst = 0.0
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
	weapon = ""
	weapon_uses = 0
	phase_time = 0
	assist = madison
	face = Vector3.BACK
	move = Vector2.ZERO
	for child in backdrop.get_children():
		backdrop.remove_child(child)
		child.queue_free()
	enemies.clear()
	items.clear()
	var theme: Color = PALETTE[["home","market","river","uptown"].find(key)]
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
	name_plate.modulate = Color("#ffe2ab")
	name_plate.font_size = 52
	name_plate.outline_size = 10
	backdrop.add_child(name_plate)
	name_plate.position = Vector3(0,2.3,-7.1)
	actor = Art.model("duff",Color("#365377"),Vector3(.58,1.55,.45),true)
	backdrop.add_child(actor)
	actor.position = Vector3(0,0,3.0)
	for k in [-1.0,1.0]:
		Art.box(actor,Vector3(k*.36,.53,.087),Vector3(.162,.28,.025),Color("#463c69"))
		Art.box(actor,Vector3(k*.246,1.32,.06),Vector3(.055,.08,.058),Color("#e8b365"))
	Art.box(actor,Vector3(0,1.02,.13),Vector3(.13,.11,.015),Color("#5f4b7e"))
	if battle:
		var props := ["Pan","Chair","Baby monitor"]
		if prop_set == "kitchen": props = ["Pan","Chair","Prep tray"]
		for index in range(props.size()):
			var name_text: String = props[index]
			var prop := Art.model(name_text.to_snake_case(),Color("#e6af64"),Vector3(.42,.46,.36))
			backdrop.add_child(prop)
			prop.position = Vector3((index-1)*2.2,0,2.2)
			items.append({"node":prop,"name":name_text})
		spawn_wave(wave_count)
		if objective.kind in ["guard","relay"]:
			goal_marker = Art.model("objective_marker",goal_color,Vector3(1.8,.035,1.8))
			backdrop.add_child(goal_marker)
			move_marker()
		message = str(setup.get("cue","Move with the stick. Dodge when a fighter winds up."))
	update_camera()

func spawn_wave(count: int) -> void:
	for defeated: Dictionary in enemies:
		defeated.node.queue_free()
	enemies.clear()
	for i in range(count):
		var foe := Art.model("street_opponent_%d" % i,Color("#bf6264").darkened(float(i%3)*.14),Vector3(.55,1.45,.46),true)
		backdrop.add_child(foe)
		foe.position = Vector3(float(i-(count-1)/2.0)*2.05,0,-3.0-float(i%2) if objective.progress > 0 else -1.8-float(i%2))
		enemies.append({"node":foe,"hp":45+8*(i%3)+10*enemy_rank,"timer":0.0,"state":"seek","role":i%3})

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

func build_line() -> void:
	start_world("home",false,0,0,[],false)
	indoors = true
	for child in backdrop.get_children():
		backdrop.remove_child(child)
		child.queue_free()
	var floor_color := Color("#34485c")
	Art.box(backdrop,Vector3(0,-.1,0),Vector3(11,.2,12),floor_color)
	for y in range(-5,6):
		Art.box(backdrop,Vector3(0,.02,y),Vector3(11,.02,.025),floor_color.lightened(.18))
	for x in range(-5,6):
		Art.box(backdrop,Vector3(x,.03,0),Vector3(.025,.02,12),floor_color.lightened(.18))
	Art.box(backdrop,Vector3(0,1,-5.6),Vector3(11,2,.28),Color("#ccc0a1"))
	var labels := ["Prep","Grill","Fryer","Cold","Plate"]
	var colors := ["#e8b079","#b77262","#c9a158","#6fadb4","#9db997"]
	for i in range(5):
		var counter := Art.model("kitchen_"+labels[i].to_lower(), Color(colors[i]),Vector3(1.5,.9,1.35))
		backdrop.add_child(counter)
		counter.position = Vector3((i-2)*1.75,0,-2.6 if i%2==0 else -3.6)
		Art.box(counter,Vector3(0,.93,0),Vector3(1.62,.08,1.47),Color("#d7d1b6"))
		var card := Label3D.new()
		card.text = labels[i]
		card.font_size = 48
		card.outline_size = 9
		card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		backdrop.add_child(card)
		card.position = counter.position+Vector3(0,1.47,0)
	actor = Art.model("duff",Color("#365377"),Vector3(.58,1.55,.45),true)
	backdrop.add_child(actor)
	actor.position = Vector3(0,0,1.4)
	actor.rotation.y = PI
	camera.position = Vector3(0,7.9,8.8)
	camera.look_at(Vector3(0,.35,-1.2))

func _physics_process(dt: float) -> void:
	step(dt)

func step(dt: float) -> void:
	if is_instance_valid(ally_visual):
		ally_timer = maxf(0,ally_timer-dt)
		ally_visual.position += Vector3(0,0,-3.0)*dt
		if ally_timer <= 0:
			ally_visual.queue_free()
			ally_visual = null
	if not is_instance_valid(actor) or ended or not visible or indoors: return
	cooldown = maxf(0,cooldown-dt)
	protection = maxf(0,protection-dt)
	dash = maxf(0,dash-dt)
	phase_time += dt
	cue_burst = maxf(0,cue_burst-dt)
	camera.fov = 56.0-11.0*cue_burst
	var input := Vector3(move.x,0,move.y)
	if input.length_squared() > .03: face = input.normalized()
	var vel := face * 9 if dash > 0 else input * (4.6 if combat else 3.4)
	actor.position += vel*dt
	actor.position.x = clampf(actor.position.x,-8.6,8.6)
	actor.position.z = clampf(actor.position.z,-7.2,8.6)
	actor.rotation.y = atan2(face.x,face.z)
	update_camera()
	if not combat: return
	if break_time > 0:
		break_time = maxf(0,break_time-dt)
		if break_time == 0:
			spawn_wave(maxi(2,wave_count-1))
			message = "Second round. Keep your space."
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
		if e.state == "tell":
			e.node.scale = Vector3(1.12,0.89,1.12)
			if e.timer <= 0:
				if distance < 1.55 and protection <= 0:
					hp -= 10+int(e.role)*3
					protection = .5
					flow = maxi(0,flow-9)
					message = "Caught in the windup. Dodge and answer."
				e.state = "recover"
				e.timer = .65+float(e.role)*.17
		elif e.state == "recover":
			e.node.scale = Vector3.ONE
			if e.timer <= 0: e.state = "seek"
		else:
			if distance <= 1.12:
				e.state = "tell"
				e.timer = .62-float(e.role)*.08
			else:
				e.node.position += delta.normalized()*(1.47+float(e.role)*.23)*dt
	if hp <= 0:
		hp = 0
		ended = true
		won = false

func update_camera() -> void:
	camera.position = actor.position + Vector3(0,5.8,8.0)
	camera.look_at(actor.position+Vector3(0,.65,-2.2))

func strike(kind: String) -> bool:
	if not combat or ended: return false
	if kind == "dodge":
		if dash > 0 or protection > .25: return false
		dash = .24
		protection = .34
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
	var reach := 2.55 if kind == "finish" or kind == "tag" else (1.95 if weapon_uses > 0 else 1.65)
	var targets: Array = []
	for e in enemies:
		if e.hp > 0 and actor.position.distance_to(e.node.position) <= reach: targets.append(e)
	if targets.is_empty(): return false
	targets.sort_custom(func(a,b): return actor.position.distance_squared_to(a.node.position) < actor.position.distance_squared_to(b.node.position))
	var damage := 17 if kind == "jab" else 29
	if kind == "heavy" and "sweep" in moves: damage += 7
	if kind == "jab" and "counter" in moves and targets[0].state == "recover": damage += 8
	if weapon_uses > 0:
		damage += 12
		weapon_uses -= 1
		if weapon_uses == 0: weapon = ""
	if kind == "tag":
		damage = 35
		assist = false
		message = "Madison tags in with a body-check and takes the outside lane."
		ally_visual = Art.model("madison",Color("#a85f86"),Vector3(.55,1.5,.43),true)
		backdrop.add_child(ally_visual)
		ally_visual.position = actor.position+Vector3(1,0,0)
		ally_visual.rotation.y = PI
		ally_timer = .72
	if kind == "finish":
		damage = 70 if not "uppercut" in moves else 86
		flow = 0
		message = "Closing Time!"
		cue_burst = .75
		protection = .8
	for e in (targets if kind in ["tag","finish"] or (kind == "heavy" and "sweep" in moves) else targets.slice(0,1)):
		e.hp -= damage
		e.state = "recover"
		e.timer = .35 if kind == "jab" else .62
		if e.hp <= 0: e.node.hide()
		hits += 1
		if kind != "finish": flow = mini(100,flow+18)
	cooldown = .28 if kind == "jab" else .47
	if remaining() == 0:
		if objective.on_wave_clear():
			ended = true
			won = true
		elif objective.kind == "rounds":
			break_time = 1.2
			hp = mini(100,hp+24)
			message = "Corner break. Twenty-four HP back for the next round."
	return true

func remaining() -> int:
	var left := 0
	for e in enemies:
		if e.hp > 0: left += 1
	return left
