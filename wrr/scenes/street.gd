extends Node3D
## A street fight (any encounter in Encounters): draws FightRules and feeds it the stick and the
## LIGHT / HEAVY / DODGE / GRAB / FINISH (and TAG, where Madison is around) buttons.
## Winning or losing never touches money or the job.

const RigActor = preload("res://rig_actor.gd")
const Stick = preload("res://scripts/stick.gd")
const Pad = preload("res://scripts/pad_button.gd")
const PROPS := "res://models/props/"
const KIT := "res://models/props/kenney/furniture/"
const POW := ["POW!", "WHAM!", "BAM!", "CRACK!", "THWACK!", "OOF!"]
const MOVE_NAMES := {"counter": "COUNTER!", "haymaker": "HAYMAKER!", "sweep": "STREET SWEEPER!"}

var main: Node
var data := {}
var enc: Dictionary
var f: FightRules
var duff: Node3D
var madison: Node3D
var foe_actors: Array = []
var weapon_nodes: Array = []
var cam: Camera3D
var ui: Control
var bars: Control
var stick
var btn := {}
var started := false
var over := false
var shake := 0.0
var hitstop := 0.0
var rings: Array = []
var held_weapon: Node3D
var held_kind := ""
var bot_move := Vector2.ZERO
var bot_driven := false
var _cam_focus := Vector3.ZERO

func _ready() -> void:
	enc = Encounters.get_fight(data.get("enc", "bus_stop"))
	f = FightRules.new(enc.foes, enc.weapons, Game.strength, Game.day * 131 + 7 + Game.run_seed, Game.moves,
		enc.madison, Game.fight_power(), Game.perks)
	_build_set(enc.set)
	duff = Art.actor(self, "duff", 3.0)
	for spec in enc.foes:
		var a := Art.actor(self, spec.model, 3.0)
		if spec.get("boss", false):
			a.scale = Vector3.ONE * Tune.BOSS_SCALE
		foe_actors.append(a)
		var torus := TorusMesh.new()
		torus.inner_radius = .5
		torus.outer_radius = .62
		var r := Look.mesh(self, torus, Vector3.ZERO, Ui.RED, false, false)
		r.visible = false
		rings.append(r)
	if enc.madison:
		madison = Art.actor(self, "madison", 3.0)
		madison.visible = false
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	_build_ui()
	_sync(0.0)
	var how := "LIGHT for combos, HEAVY knocks down, DODGE rolls through a swing (watch the red ring), GRAB picks up what's lying around. Fill HEAT and FINISH lights up."
	if enc.madison:
		how += " Fill TAG and Madison jumps in."
	if not Game.moves.is_empty():
		how += "\nYour moves: " + ", ".join(Game.moves.map(func(m): return Moves.by_id(m).name))
	Ui.card(ui, enc.title, "%d of them. One of you.\n\n%s" % [enc.foes.size(), how],
		[["PUT 'EM UP", func():
			started = true
			Game.sfx("tele"), Ui.RED]], Ui.RED)

# ---------------------------------------------------------------- places
func _build_set(kind: String) -> void:
	match kind:
		"street_day":
			Look.world(self, Color(.55, .75, .95), Color(.85, .85, .9), .65)
			Look.sun(self, -50, 30, Color(1, .95, .85), 1.1)
			_street(false)
		"alley":
			Look.world(self, Color(.06, .05, .1), Color(.5, .42, .55), .65)
			Look.sun(self, -60, 20, Color(.6, .6, .95), .4)
			_alley()
		"doorstep":
			Look.world(self, Color(.35, .2, .4), Color(.62, .55, .7), .6)
			Look.sun(self, -45, 40, Color(1, .7, .5), .6)
			_doorstep()
		"pit":
			Look.world(self, Color(.04, .04, .06), Color(.45, .42, .5), .6)
			Look.sun(self, -70, 10, Color(.9, .9, 1), .35)
			_pit()
		"grocery":
			Look.world(self, Color(.85, .9, .9), Color(.75, .78, .75), .42)
			Look.sun(self, -60, 20, Color(1, 1, .95), .55)
			_grocery()
		"daycare":
			Look.world(self, Color(.95, .85, .9), Color(.8, .75, .8), .42)
			Look.sun(self, -50, -20, Color(1, .95, .9), .55)
			_daycare()
		"nightmare":
			Look.world(self, Color(.1, .04, .18), Color(.45, .3, .7), .6)
			Look.sun(self, -50, 30, Color(.6, .4, 1.0), .5)
			_nightmare()
		"walkin":
			Look.world(self, Color(.75, .88, .95), Color(.6, .75, .9), .5)
			Look.sun(self, -70, 10, Color(.85, .95, 1), .6)
			_walkin()
		"office":
			Look.world(self, Color(.8, .82, .85), Color(.7, .72, .75), .45)
			Look.sun(self, -60, 20, Color(1, 1, .98), .6)
			_office()
		"stage":
			Look.world(self, Color(.12, .05, .15), Color(.55, .4, .6), .5)
			Look.sun(self, -45, 0, Color(1, .85, .7), .7)
			_stage()
		"roof":
			Look.world(self, Color(.95, .6, .4), Color(.75, .6, .6), .55)
			Look.sun(self, -25, 50, Color(1, .7, .45), .9)
			_roof()
		"garage":
			Look.world(self, Color(.08, .06, .1), Color(.5, .45, .55), .65)
			Look.sun(self, -60, 30, Color(.7, .7, 1), .4)
			_garage()
		_:
			Look.world(self, Color(.05, .05, .12), Color(.35, .38, .62), .7)
			Look.sun(self, -55, 30, Color(.55, .62, 1.0), .45)
			_street(true)
	for w in f.weapons:
		var node := Art.prop(w.kind)
		node.position = Vector3(w.pos.x, .04, w.pos.y)
		if w.kind == "chair":
			node.rotation_degrees.y = 30
		add_child(node)
		weapon_nodes.append(node)

func _ground(col: Color) -> void:
	Look.box(self, Vector3(22, .2, 9), Vector3(0, -.1, .5), col, false)

func _street(night: bool) -> void:
	_ground(Color(.2, .2, .25) if night else Color(.38, .38, .42))
	for x in range(-9, 10, 3):
		Look.box(self, Vector3(1.4, .01, .14), Vector3(x, .005, 2.2), Color(.95, .82, .3), false)
	Look.box(self, Vector3(22, .2, 1.6), Vector3(0, .05, -4.2), Color(.55, .55, .6))
	Look.box(self, Vector3(22, .22, .18), Vector3(0, .06, -3.38), Color(.75, .75, .78))
	var colors := [Color(.55, .25, .3), Color(.3, .35, .55), Color(.45, .4, .3), Color(.3, .45, .4), Color(.5, .3, .5)]
	for i in 5:
		var x := -9.0 + i * 4.5
		Look.box(self, Vector3(4.4, 5.5, .4), Vector3(x, 2.75, -5.3), colors[i])
		var w := Look.box(self, Vector3(2.6, 1.4, .1), Vector3(x, 1.6, -5.05), Color(1, .85, .45) if night else Color(.6, .8, .95))
		(w.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0 if night else 1.0)
		Look.box(self, Vector3(4.4, .3, .5), Vector3(x, 3.0, -5.0), Color(.15, .15, .18))
	var sign_lbl := Look.label(self, "FIGHT NIGHT EVERY NIGHT", Vector3(0, 4.05, -5.0), 70, Ui.RED.lightened(.2))
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	for x in [-6.0, 0.0, 6.0]:
		Look.cyl(self, .07, 4.0, Vector3(x, 2.0, -3.7), Color(.2, .22, .25))
		Look.box(self, Vector3(.6, .15, .35), Vector3(x, 4.0, -3.5), Color(.2, .22, .25))
		if night:
			Look.lamp(self, Vector3(x, 3.6, -2.8), Color(1, .82, .5), 2.2, 7.5)
	Look.box(self, Vector3(2.8, .08, 1.0), Vector3(7.2, 2.4, -4.0), Color(.3, .5, .55))
	Look.box(self, Vector3(2.8, 2.3, .06), Vector3(7.2, 1.2, -4.5), Color(.6, .8, .85))
	Look.box(self, Vector3(2.0, .1, .45), Vector3(7.2, .5, -4.2), Color(.4, .3, .2))
	var bus := Look.label(self, "BUS", Vector3(5.6, 2.8, -3.5), 50, Ui.TEAL.lightened(.4))
	bus.name = "BusSign"
	Look.box(self, Vector3(1.8, 1.2, 1.0), Vector3(-7.2, .6, -3.0), Color(.2, .45, .3))
	Look.box(self, Vector3(1.9, .12, 1.1), Vector3(-7.2, 1.25, -3.0), Color(.15, .35, .22))
	Look.cyl(self, .3, .75, Vector3(-2.7, .37, -1.95), Color(.6, .62, .65))

## Behind The Ninth Round: the kitchen door, dumpsters, crates and a string of bulbs.
func _alley() -> void:
	_ground(Color(.22, .2, .22))
	Look.box(self, Vector3(22, 6, .4), Vector3(0, 3, -4.6), Color(.6, .24, .2))
	for y in 7:
		Look.box(self, Vector3(22, .04, .05), Vector3(0, .4 + y * .8, -4.38), Color(.45, .17, .14), false)
	Look.box(self, Vector3(1.6, 2.4, .2), Vector3(-1.0, 1.2, -4.35), Color(.35, .35, .4))
	var lit := Look.box(self, Vector3(1.2, .6, .06), Vector3(-1.0, 1.9, -4.24), Color(1, .85, .5))
	(lit.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)
	var sign_lbl := Look.label(self, "THE NINTH ROUND · DELIVERIES", Vector3(-1.0, 3.1, -4.3), 54, Ui.YELLOW)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	Look.lamp(self, Vector3(-1.0, 2.8, -3.2), Color(1, .8, .5), 2.0, 7.0)
	Look.lamp(self, Vector3(5.0, 3.0, -2.5), Color(.6, .9, 1), 1.2, 7.0)
	for x in [-6.8, 4.6]:
		Look.box(self, Vector3(1.8, 1.2, 1.0), Vector3(x, .6, -3.7), Color(.2, .45, .3))
		Look.box(self, Vector3(1.9, .12, 1.1), Vector3(x, 1.25, -3.7), Color(.15, .35, .22))
	for i in 3:
		Look.box(self, Vector3(.7, .5, .6), Vector3(2.2 + (i % 2) * .4, .25 + (i / 2) * .5, -3.9), Color(.55, .38, .22))
	Look.cyl(self, .32, .9, Vector3(7.4, .45, -3.6), Color(.3, .32, .4))
	for i in 12:  # string lights
		var b := Look.ball(self, .07, Vector3(-8 + i * 1.45, 3.9 - sin(i * .9) * .15, -4.0), Color(1, .9, .5), false)
		(b.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)

## In front of the apartment building at dusk: steps, the door, the stolen diaper box.
func _doorstep() -> void:
	_ground(Color(.42, .4, .42))
	Look.box(self, Vector3(22, .1, 2.6), Vector3(0, .0, -3.6), Color(.3, .55, .28))  # lawn strip
	Look.box(self, Vector3(22, .12, 1.2), Vector3(0, .0, -1.8), Color(.6, .6, .62))   # sidewalk
	Look.box(self, Vector3(22, 7, .4), Vector3(0, 3.5, -5.2), Color(.55, .35, .3))
	for x in [-6.0, -2.0, 6.0]:
		var w := Look.box(self, Vector3(1.4, 1.2, .08), Vector3(x, 2.6, -4.96), Color(1, .8, .5))
		(w.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)
	Look.box(self, Vector3(1.4, 2.3, .15), Vector3(2.0, 1.75, -4.95), Color(.3, .18, .12))
	for i in 3:
		Look.box(self, Vector3(2.4, .2, .5), Vector3(2.0, .1 + i * .2, -4.0 - i * .35), Color(.7, .68, .65))
	Look.lamp(self, Vector3(2.0, 3.2, -4.2), Color(1, .8, .55), 2.0, 7.5)
	Look.box(self, Vector3(.5, .4, .5), Vector3(5.2, .2, 0.8), Color(.75, .6, .4))  # the diaper box
	Look.label(self, "DIAPERS", Vector3(5.2, .7, 0.8), 36, Color.WHITE)
	Look.box(self, Vector3(.35, 1.0, .35), Vector3(-5.5, .5, -3.3), Color(.25, .4, .7))  # mailbox
	# the stroller the baby monitor fell out of
	Look.box(self, Vector3(.7, .45, .5), Vector3(-3.4, .7, -2.6), Color(.85, .4, .6))
	for x in [-3.65, -3.15]:
		var wheel := Look.cyl(self, .12, .05, Vector3(x, .14, -2.35), Color(.15, .15, .15))
		wheel.rotation_degrees.x = 90

## The Pit: a parking garage with a ring in it, under one hard light, crowd in the dark.
func _pit() -> void:
	_ground(Color(.32, .32, .34))
	for x in range(-9, 10, 3):
		Look.box(self, Vector3(.12, .01, 2.6), Vector3(x, .005, -2.2), Color(.85, .8, .3), false)
	Look.box(self, Vector3(22, 6, .4), Vector3(0, 3, -5.0), Color(.35, .35, .38))
	for x in [-6.0, 0.0, 6.0]:
		Look.box(self, Vector3(.8, 6, .8), Vector3(x, 3, -4.4), Color(.45, .45, .48))
	var sign_lbl := Look.label(self, "THE PIT · LEVEL B2", Vector3(0, 4.2, -4.75), 70, Ui.RED.lightened(.2))
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	Look.lamp(self, Vector3(0, 4.5, 0), Color(1, .95, .8), 3.0, 9.0)
	for i in 14:  # the crowd: shapes in the dark at the back
		var x := -8.5 + i * 1.3
		var p := Look.cyl(self, .3, 1.6, Vector3(x, .8, -3.9 + (i % 2) * .4), Color(.12, .1, .14), false)
		p.scale = Vector3(1, .9 + (i % 3) * .1, 1)
		Look.ball(self, .2, Vector3(x, 1.75 + (i % 3) * .1, -3.9 + (i % 2) * .4), Color(.15, .12, .17), false)
	for x in [-7.5, 7.5]:  # corner posts and rope
		Look.cyl(self, .08, 1.4, Vector3(x, .7, -3.2), Color(.9, .9, .92))
	var rope := Look.cyl(self, .03, 15, Vector3(0, 1.0, -3.2), Ui.RED, false)
	rope.rotation_degrees.z = 90

## Price Pharaoh grocery: aisles of colourful boxes, a sale banner, shopping carts.
func _grocery() -> void:
	_ground(Color(.62, .64, .6))
	for x in range(-10, 11, 2):
		for z in range(-1, 5, 2):
			Look.box(self, Vector3(1, .01, 1), Vector3(x, .005, z - 1), Color(.5, .54, .5), false)
	Look.box(self, Vector3(22, 5, .4), Vector3(0, 2.5, -5.0), Color(.85, .8, .62))
	var shelf_cols := [Ui.RED, Ui.YELLOW, Ui.TEAL, Ui.GREEN, Ui.PLUM, Color(.95, .6, .2)]
	for x in [-6.5, -2.0, 2.5, 7.0]:
		Look.box(self, Vector3(3.6, 2.0, .8), Vector3(x, 1.0, -4.2), Color(.7, .72, .76))
		for row in 3:
			for i in 6:
				Look.box(self, Vector3(.45, .35, .3), Vector3(x - 1.4 + i * .56, .45 + row * .6, -3.8), shelf_cols[(i + row + int(x)) % 6], false)
	var banner := Look.label(self, "PRICE PHARAOH · DOUBLE COUPONS", Vector3(0, 3.6, -4.75), 70, Ui.RED)
	banner.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	for x in [6.2, 6.9]:  # carts
		Look.box(self, Vector3(.6, .45, .9), Vector3(x, .6, 1.8), Color(.75, .78, .82))

## Little Lambs Academy: a bright playroom with blocks, a rug and tiny chairs.
func _daycare() -> void:
	_ground(Color(.78, .6, .45))
	Look.box(self, Vector3(22, 5, .4), Vector3(0, 2.5, -5.0), Color(.55, .72, .9))
	Look.box(self, Vector3(6, .02, 3), Vector3(0, .02, -1.0), Color(.98, .7, .8), false)
	var letters := ["A", "B", "C", "1", "2", "3"]
	for i in 6:
		Look.box(self, Vector3(.45, .45, .45), Vector3(-7.5 + i * .55, .22, -3.6), [Ui.RED, Ui.YELLOW, Ui.TEAL][i % 3])
		Look.label(self, letters[i], Vector3(-7.5 + i * .55, .3, -3.35), 40, Color.WHITE)
	for x in [4.5, 5.3, 6.1]:
		Look.box(self, Vector3(.4, .35, .4), Vector3(x, .18, -3.6), [Ui.GREEN, Ui.PLUM, Color(.95, .6, .2)][int(x) % 3])
	# W21 (CC0): a teddy bear, book stacks, two kid-size chairs along the back
	Look.model(self, KIT + "bear.glb", Vector3(-3.6, 0, -3.9), 15, 1.4, {}, 2.0, true)
	for i in 3:
		Look.model(self, KIT + "books.glb", Vector3(-2.6 + i * .5, 0, -3.95), i * 25, 2.5, {}, 1.6, true)
	for x in [2.4, 3.2]:
		Look.model(self, KIT + "chairRounded.glb", Vector3(x, 0, -3.9), 160, 1.3, {}, 2.0, true)
	var banner := Look.label(self, "LITTLE LAMBS ACADEMY · WAITLIST: 2 YEARS", Vector3(0, 3.5, -4.75), 64, Ui.PLUM)
	banner.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	for i in 5:
		var art := Look.box(self, Vector3(.8, .6, .05), Vector3(-6 + i * 3, 2.2, -4.78), [Ui.RED, Ui.YELLOW, Ui.TEAL, Ui.GREEN, Ui.PLUM][i])
		art.rotation_degrees.z = -5 + i * 3

## No Sleep: Octavia's room at 3 AM, as Duff sees it after four days awake.
func _nightmare() -> void:
	_ground(Color(.25, .2, .35))
	Look.box(self, Vector3(22, 6, .4), Vector3(0, 3, -5.0), Color(.3, .2, .45))
	for i in 7:
		var star := Look.ball(self, .12 + (i % 3) * .05, Vector3(-8 + i * 2.6, 3.2 + sin(i) * .8, -4.6), Color(1, .95, .6), false)
		(star.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)
	var moon := Look.ball(self, .7, Vector3(6, 4, -4.6), Color(1, .95, .75), false)
	(moon.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)
	Look.box(self, Vector3(1.6, 1.0, .9), Vector3(-6.5, .5, -3.8), Color(.97, .95, .9))  # the crib, giant
	for i in 5:  # mobile sheep, floating
		Look.ball(self, .25, Vector3(-6.5 + (i - 2) * .4, 2.4 + (i % 2) * .2, -3.8), Color(.95, .95, .95))
	var sign_lbl := Look.label(self, "3:07 AM", Vector3(0, 4.3, -4.7), 90, Color(1, .3, .3))
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED

## The walk-in freezer: ice-blue shelves, hanging meat, frost.
func _walkin() -> void:
	_ground(Color(.65, .75, .82))
	Look.box(self, Vector3(22, 5, .4), Vector3(0, 2.5, -5.0), Color(.75, .85, .92))
	for x in [-6.5, -2.0, 2.5, 7.0]:
		for j in 4:  # W27 walk-in shelves (CC0), four to a run, in the freezer's ice blue
			Look.model(self, PROPS + "quaternius/Shelf_2.glb", Vector3(x - 1.17 + j * .78, 0, -4.4), 0, .7, {"White": Color(.6, .65, .7)}, 2.0, true)
		for i in 4:
			Look.box(self, Vector3(.6, .35, .5), Vector3(x - 1.1 + i * .7, .6 + (i % 2) * .9, -4.0), Color(.95, .95, .98))
	for x in [-4.0, 0.0, 4.0]:
		Look.cyl(self, .2, .8, Vector3(x, 3.3, -3.0), Color(.8, .35, .35))
	var sign_lbl := Look.label(self, "WALK-IN · KEEP DOOR CLOSED", Vector3(0, 4.0, -4.75), 60, Ui.TEAL.darkened(.3))
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED

## Glass-and-carpet offices: Flambé Nation HQ, the Landlord's lobby.
func _office() -> void:
	_ground(Color(.45, .5, .6))
	Look.box(self, Vector3(22, 6, .4), Vector3(0, 3, -5.0), Color(.85, .87, .9))
	for x in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		var w := Look.box(self, Vector3(2.8, 2.6, .08), Vector3(x, 2.8, -4.76), Color(.6, .8, .95))
		(w.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)
	for x in [-6.0, 5.5]:  # W30 desk + W8 screen + W7 chair (CC0)
		Look.model(self, KIT + "desk.glb", Vector3(x, 0, -3.75), 0, 2.0, {}, 2.0, true)
		Look.model(self, KIT + "computerScreen.glb", Vector3(x - .2, .76, -3.85), 0, 1.6, {}, 2.0, true)
		Look.model(self, KIT + "chair.glb", Vector3(x, 0, -4.45), 180, 2.0, {}, 2.0, true)
		Look.cyl(self, .15, .3, Vector3(x + .5, .9, -3.6), Color(.3, .7, .3))
	for x in [-1.75, 1.75]:  # W30 open bookcases under the windows, with books on them
		Look.model(self, KIT + "bookcaseOpen.glb", Vector3(x, 0, -4.6), 0, 2.0, {"wood": Color(.55, .4, .3)}, 2.0, true)
		for y in [.62, 1.2]:
			Look.model(self, KIT + "books.glb", Vector3(x, y, -4.6), 90, 2.6, {}, 1.6, true)
	var sign_lbl := Look.label(self, "WE ARE A FAMILY™", Vector3(0, 4.6, -4.7), 70, Ui.PLUM)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED

## The civic center stage: curtains, spotlights, a banner.
func _stage() -> void:
	_ground(Color(.5, .32, .22))
	Look.box(self, Vector3(22, 6, .4), Vector3(0, 3, -5.0), Color(.6, .1, .15))
	for x in range(-10, 11, 2):
		Look.box(self, Vector3(.6, 6, .3), Vector3(x, 3, -4.75), Color(.72, .14, .18))
	var sign_lbl := Look.label(self, "CUTEST BABY PAGEANT", Vector3(0, 4.3, -4.5), 90, Ui.YELLOW)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# W22 (CC0): the platform stage as a raised strip behind the fight area (arena ends at z -3.4),
	# the winners' podium on it. A plain platform, so stretching it reads fine.
	var stage := Look.model(self, PROPS + "dojo/platform-stage.glb", Vector3(0, 0, -4.2), 0, 1.0,
		{"vinyl": Color(.25, .2, .35), "ironDark": Color(.18, .14, .2)})
	stage.scale = Vector3(20.0 / 8.06, .55 / .95, 1.6 / 8.06)
	Look.model(self, PROPS + "dojo/podium.glb", Vector3(0, .55, -4.25), 0, .9, {"blue": Ui.TEAL, "white": Color(.98, .95, .9)})
	Look.lamp(self, Vector3(-3, 4, 0), Color(1, .9, .7), 2.0, 8)
	Look.lamp(self, Vector3(3, 4, 0), Color(1, .7, .9), 2.0, 8)

## The Landlord's roof at sunset: water tower, HVAC units, the whole town below.
func _roof() -> void:
	_ground(Color(.4, .38, .4))
	Look.box(self, Vector3(22, .8, .4), Vector3(0, .4, -4.2), Color(.55, .5, .5))
	for i in 8:
		Look.box(self, Vector3(1.4, 2 + (i % 4) * 1.3, 1.4), Vector3(-9 + i * 2.6, 1 + (i % 4) * .65, -9), Color(.35, .3, .4))
	Look.cyl(self, 1.0, 2.0, Vector3(6.5, 2.6, -3.4), Color(.55, .35, .2))
	for x in [-6.0, -3.5]:
		Look.box(self, Vector3(1.6, 1.2, 1.2), Vector3(x, .6, -3.4), Color(.7, .7, .72))

## Brittany's garage: the door rolled up, a food truck, string lights.
func _garage() -> void:
	_ground(Color(.3, .3, .32))
	Look.box(self, Vector3(22, 5, .4), Vector3(0, 2.5, -5.0), Color(.5, .42, .38))
	Look.box(self, Vector3(4.5, 3.0, .2), Vector3(-3.0, 1.5, -4.75), Color(.15, .15, .18))
	Look.box(self, Vector3(4.6, .5, .25), Vector3(-3.0, 3.2, -4.7), Color(.75, .75, .78))
	var truck := Node3D.new()
	truck.position = Vector3(4.0, 0, -3.6)
	add_child(truck)
	Look.box(truck, Vector3(3.4, 1.9, 1.6), Vector3(0, 1.25, 0), Color(.98, .8, .25))
	Look.box(truck, Vector3(1.6, .8, .05), Vector3(-.3, 1.5, .82), Color(.15, .15, .18))
	for x in [-1.1, 1.1]:
		var wheel := Look.cyl(truck, .35, .25, Vector3(x, .35, .8), Color(.1, .1, .1))
		wheel.rotation_degrees.x = 90
	var name_lbl := Look.label(truck, "BRITT'S BITES", Vector3(0, 2.4, .85), 56, Ui.RED)
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	Look.lamp(self, Vector3(-3, 3.2, -3.5), Color(1, .8, .55), 2.0, 7.0)
	for i in 12:
		var b := Look.ball(self, .07, Vector3(-8 + i * 1.45, 3.9 - sin(i * .9) * .15, -4.2), Color(1, .9, .5), false)
		(b.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)

# ---------------------------------------------------------------- HUD
func _build_ui() -> void:
	ui = Ui.layer(self)
	bars = Control.new()
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(_draw_bars)
	ui.add_child(bars)
	stick = Stick.new()
	ui.add_child(stick)
	var specs := [
		["light", "LIGHT", Ui.YELLOW, 70, Vector2(118, 118)],
		["heavy", "HEAVY", Ui.RED, 54, Vector2(258, 82)],
		["dodge", "DODGE", Ui.TEAL, 52, Vector2(96, 262)],
		["grab", "GRAB", Ui.GREEN, 44, Vector2(230, 222)],
		["finisher", "FINISH", Ui.PLUM, 50, Vector2(360, 140)],
	]
	if enc.madison:
		specs.append(["tag", "TAG", Color(.95, .45, .7), 44, Vector2(350, 268)])
	for s in specs:
		var b = Pad.new()
		b.setup(s[1], s[2], s[3])
		b.dock = s[4]
		ui.add_child(b)
		b.pressed.connect(press.bind(s[0]))
		btn[s[0]] = b

func press(action: String) -> void:
	if not started or over:
		return
	var heavy_kind := f.heavy_name()
	var light_kind := f.light_name()
	var ok := false
	match action:
		"light": ok = f.light()
		"heavy": ok = f.heavy()
		"dodge": ok = f.dodge(stick.value if not bot_driven else bot_move)
		"grab": ok = f.grab()
		"finisher": ok = f.finisher()
		"tag": ok = f.tag_in()
	if ok:
		_animate_duff(action, light_kind if action == "light" else heavy_kind)

func _animate_duff(action: String, kind: String) -> void:
	match action:
		"light":
			duff.strike("hook" if f.duff.combo == 3 or kind == "COUNTER" else "jab", Tune.LIGHT_TIME)
			Game.sfx("swing", 1.2)
		"heavy":
			duff.strike("hook" if kind == "HAYMAKER" else "kick", Tune.HEAVY_TIME)
			Game.sfx("swing", .8)
		"dodge":
			duff.strike("dodge", Tune.DODGE_TIME)
			Game.sfx("roll")
		"grab":
			Game.sfx("pickup")
			Ui.toast(ui, "GOT THE %s!" % f.duff.weapon.name, Ui.GREEN.lightened(.3), .8, .3)
		"finisher":
			duff.strike("kick", Tune.FINISH_TIME)
			Game.sfx("achievement")
			Ui.toast(ui, f.last_finisher + "!", Ui.PLUM.lightened(.4), 1.0, .2)
			Engine.time_scale = .45
			get_tree().create_timer(.35, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
		"tag":
			Game.sfx("achievement", 1.2)
			Ui.toast(ui, Game.line("tag_in").replace(" [needs Duff's OK]", ""), Color(1, .7, .85), 1.4, .2)

func _process(dt: float) -> void:
	if not is_instance_valid(duff):
		return
	if hitstop > 0:
		hitstop -= dt
		return
	var move: Vector2 = bot_move if bot_driven else stick.value
	if started and not over:
		for a in ["light", "heavy", "dodge", "grab", "finisher"]:
			if Input.is_action_just_pressed(a):
				press(a)
		if Input.is_key_pressed(KEY_T) and f.can_tag():
			press("tag")
		f.step(dt, move)
		for e in f.take_events():
			_on_event(e)
		if f.result != "":
			_end()
	_sync(dt)

func _on_event(e: String) -> void:
	var p := e.split(":")
	match p[0]:
		"hit":
			var i := int(p[1])
			var a: Node3D = foe_actors[i]
			var big := int(p[2]) >= 15
			Game.sfx("hit", randf_range(.9, 1.15))
			_pow(a.position + Vector3(0, 1.6, 0), big)
			hitstop = .07 if big else .035
			shake = .25 if big else .12
		"ko":
			var i := int(p[1])
			foe_actors[i].strike("ko")
			Game.sfx("sting_ko")
			Ui.toast(ui, "%s IS DOWN!" % enc.foes[i].name, Ui.YELLOW, 1.0, .3)
		"finisher_hit":
			var i := int(p[1])
			foe_actors[i].strike("flyup")
			shake = .5
			hitstop = .12
			_pow(foe_actors[i].position + Vector3(0, 1.8, 0), true)
		"move":
			Ui.toast(ui, MOVE_NAMES.get(p[1], ""), Ui.YELLOW, .7, .36)
		"duff_hurt":
			duff.strike("hit", Tune.DUFF_HURT_TIME)
			Game.sfx("hurt")
			shake = .2
		"windup":
			Game.sfx("tele", 1.3)
		"dodged":
			Ui.toast(ui, "SLIPPED IT!", Ui.TEAL.lightened(.4), .7, .34)
		"weapon_break":
			Game.sfx("bonk")
			Ui.toast(ui, "IT BROKE", Color.WHITE, .9, .3)
		"screech":
			Game.sfx("tele", 2.0)
			Ui.toast(ui, "SCREEEECH!", Color(.6, .9, 1), .6, .4)
		"tag_in":
			madison.visible = true
			madison.position = Vector3(f.ally.pos.x, 0, f.ally.pos.y)
			madison.strike("taunt", 1.0)
		"tag_out":
			madison.visible = false
			Ui.toast(ui, "MADISON TAGS OUT", Color(1, .7, .85), .9, .3)
		"ally_swing":
			if madison:
				madison.strike("throw" if p[1] == "bag" else "jab", .6)
				Game.sfx("swing", 1.4)
		"lose":
			duff.play("ko", true)

func _pow(at: Vector3, big: bool) -> void:
	var l := Look.label(self, POW[randi() % POW.size()], at + Vector3(randf_range(-.3, .3), 0, .3), 90 if big else 64,
		Ui.YELLOW if big else Color.WHITE)
	l.rotation_degrees.z = randf_range(-14, 14)
	l.no_depth_test = true
	var tw := l.create_tween()
	l.scale = Vector3.ONE * .4
	tw.tween_property(l, "scale", Vector3.ONE * 1.15, .08)
	tw.tween_property(l, "scale", Vector3.ONE, .06)
	tw.tween_interval(.25)
	tw.tween_property(l, "modulate:a", 0.0, .2)
	tw.tween_callback(l.queue_free)

func _sync(dt: float) -> void:
	var d: Dictionary = f.duff
	duff.position = Vector3(d.pos.x, 0, d.pos.y)
	var yaw := atan2(-d.face.x, -d.face.y)
	if d.state in ["light", "heavy", "finisher"]:
		duff.face(yaw)
	else:
		duff.turn_to(yaw)
	if d.state == "idle" or d.state == "walk":
		var m: Vector2 = bot_move if bot_driven else stick.value
		duff.move_at(m.limit_length(1.0).length() * Tune.DUFF_SPEED if d.state == "walk" else 0.0)
	for i in f.foes.size():
		var fo: Dictionary = f.foes[i]
		var a: Node3D = foe_actors[i]
		var target := Vector3(fo.pos.x, 0, fo.pos.y)
		var speed := a.position.distance_to(target) / maxf(dt, .001)
		a.position = target
		if fo.state != "ko":
			a.turn_to(atan2(-fo.face.x, -fo.face.y))
		match fo.state:
			"windup":
				if a.current != "jab":
					a.strike("jab", Tune.FOE_WINDUP + Tune.FOE_STRIKE_TIME)
			"hurt":
				if a.current != "hit":
					a.strike("hit", Tune.FOE_HURT)
			"down":
				if a.current not in ["flail", "flyup", "hit"]:
					a.strike("flail", Tune.FOE_DOWN)
			"ko", "held":
				pass
			_:
				a.move_at(speed if dt > 0 else 0.0)
		rings[i].visible = fo.state == "windup"
		if rings[i].visible:
			rings[i].position = target + Vector3(0, .04, 0)
			rings[i].scale = Vector3.ONE * (1.0 + (1.0 - fo.t / Tune.FOE_WINDUP) * .4)
	if madison and not f.ally.is_empty():
		var mp := Vector3(f.ally.pos.x, 0, f.ally.pos.y)
		var ms := madison.position.distance_to(mp) / maxf(dt, .001)
		madison.position = mp
		madison.turn_to(atan2(-f.ally.face.x, -f.ally.face.y))
		madison.move_at(ms)
	for wi in f.weapons.size():
		weapon_nodes[wi].visible = not f.weapons[wi].held
	var kind: String = d.weapon.get("kind", "")
	if kind != held_kind:
		held_kind = kind
		if held_weapon:
			held_weapon.queue_free()
			held_weapon = null
		if kind != "":
			held_weapon = Art.prop(kind)
			held_weapon.scale = Vector3.ONE * (.6 if kind == "chair" else 1.0)
			add_child(held_weapon)
	if held_weapon:
		var side := Vector3(d.face.y, 0, -d.face.x) * -.35
		held_weapon.position = duff.position + side + Vector3(d.face.x, 0, d.face.y) * .35 + Vector3(0, .95, 0)
		held_weapon.rotation = Vector3(deg_to_rad(80 if held_kind == "lid" else 20), yaw, 0)
	# buttons
	var fin := f.finisher_target() >= 0
	btn.finisher.glow = fin
	btn.finisher.set_enabled(fin)
	btn.finisher.set_label(f.finisher_name().replace(" ", "\n") if fin else "FINISH")
	btn.grab.set_enabled(d.weapon.is_empty() and f.nearest_weapon() != null)
	btn.grab.set_label("GRAB" if d.weapon.is_empty() else "x%d" % d.weapon.uses)
	btn.light.set_label(f.light_name())
	btn.heavy.set_label(f.heavy_name().replace("HAYMAKER", "HAY-\nMAKER"))
	btn.light.glow = f.light_name() != "LIGHT"
	btn.heavy.glow = f.heavy_name() != "HEAVY"
	if btn.has("tag"):
		btn.tag.set_enabled(f.can_tag())
		btn.tag.glow = f.can_tag()
		btn.tag.set_label("TAG\nMADISON" if f.can_tag() else ("TAG" if not f.ally_used else "USED"))
	# camera: 3/4 view along the street, framing Duff and the fight
	var c := Vector3(d.pos.x, 0, d.pos.y)
	var n := 1
	for fo in f.foes:
		if fo.state != "ko":
			c += Vector3(fo.pos.x, 0, fo.pos.y)
			n += 1
	c /= n
	c = c.lerp(Vector3(d.pos.x, 0, d.pos.y), .4)
	_cam_focus = c if _cam_focus == Vector3.ZERO else _cam_focus.lerp(c, minf(1, dt * 3))
	shake = maxf(0, shake - dt)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * .25
	cam.position = _cam_focus + Vector3(0, 4.6, 8.2) + jitter
	cam.look_at(_cam_focus + Vector3(0, .9, 0))
	bars.queue_redraw()

func _draw_bars() -> void:
	var d: Dictionary = f.duff
	var w := 300.0
	_bar(Vector2(16, 14), w, 26, d.hp / Tune.DUFF_HP, Ui.GREEN, "DUFF")
	_bar(Vector2(16, 48), w * .8, 16, d.heat / 100.0, Ui.PLUM.lightened(.25) if d.heat >= 100 else Ui.YELLOW, "HEAT")
	if f.ally_ready:
		var tag_frac: float = 0.0 if f.ally_used and f.ally.is_empty() else (f.ally.t / Tune.ALLY_TIME if not f.ally.is_empty() else d.tag / 100.0)
		_bar(Vector2(16, 74), w * .8, 16, tag_frac, Color(.95, .45, .7), "TAG" if f.ally.is_empty() else "MADISON")
	for i in f.foes.size():
		var fo: Dictionary = f.foes[i]
		if fo.state == "ko":
			continue
		var head: Vector3 = foe_actors[i].position + Vector3(0, 2.15, 0)
		if cam.is_position_behind(head):
			continue
		var sp := cam.unproject_position(head)
		_bar(sp - Vector2(50, 0), 100, 12, fo.hp / fo.max, Ui.RED, "")

func _bar(at: Vector2, w: float, h: float, frac: float, col: Color, text: String) -> void:
	bars.draw_rect(Rect2(at - Vector2(4, 4), Vector2(w + 8, h + 8)), Ui.INK)
	bars.draw_rect(Rect2(at, Vector2(w, h)), Color(.25, .2, .25))
	bars.draw_rect(Rect2(at, Vector2(w * clampf(frac, 0, 1), h)), col)
	if text != "":
		bars.draw_string_outline(Ui.FONT, at + Vector2(8, h - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .9), 5, Ui.INK)
		bars.draw_string(Ui.FONT, at + Vector2(8, h - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .9), Color.WHITE)

func _end() -> void:
	over = true
	Engine.time_scale = 1.0
	var won := f.result == "win"
	Game.sfx("win" if won else "sting_ko")
	if won:
		duff.strike("toss", 1.4)
	Game.fight_over(won, data.get("enc", "bus_stop"))
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	var body := Game.line("fight_win" if won else "fight_lose")
	body += "\n\nStrength %d. Cash %s (untouched). Jar %s." % [Game.strength, Economy.money(Game.cash), Economy.money(Game.fund)]
	var next := Moves.next_teachable(Game.moves, Game.strength)
	if won and not next.is_empty():
		body += "\nSonny could teach you %s now." % next.name
	Ui.card(ui, "K.O.!" if won else "LIGHTS OUT", body, [["CONTINUE", func(): main.advance(), Ui.TEAL]],
		Ui.GREEN.darkened(.2) if won else Ui.RED)
