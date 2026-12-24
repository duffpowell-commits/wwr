extends Node3D
## A fight out back: draws FightRules (or ExpoRules, for the last man) and feeds it the stick and the
## LIGHT / HEAVY / DODGE / GRAB / FINISH buttons.

const RigActor = preload("res://rig_actor.gd")
const Stick = preload("res://scripts/stick.gd")
const Pad = preload("res://scripts/pad_button.gd")
const POW := ["POW!", "WHAM!", "BAM!", "CRACK!", "THWACK!", "OOF!"]
const MOVE_NAMES := {"counter": "COUNTER!", "haymaker": "HAYMAKER!", "sweep": "STREET SWEEPER!"}

var main: Node
var data := {}
var enc: Dictionary
var f: FightRules
var duff: Node3D
var boss := false
var slip: OrderSlip  ## the last man's order, up by the words
var foe_actors: Array = []
var weapon_nodes: Array = []
var cam: Camera3D
var ui: Control
var bars: Control
var foe_bars := {}  ## foe index -> where his bar was drawn this frame (FoeBars.step)
var bar_layout := FoeBars.new()
var bar_dt := 0.0    ## how long the last frame really took, slow motion taken out: bars keep an eye's time, not the fight's
var _bars_at := -1.0
var stick
var btn := {}
const BLOCK_BLUE := Color(.25, .6, 1.0)
const RING := {"windup": Ui.RED, "guard": BLOCK_BLUE, "fake": Color(.95, .9, .85), "open": Ui.YELLOW}  ## growing red = a swing's coming, still blue = blocking, shrinking white = he pulled it, wide yellow = he missed, hit him
const DASH := 6.0
const HAIR := .45  ## how far hair or a hat goes up past the face, in heads. Measured on every model: .1 to .36 (only the birthday crown goes further), and the ink round it
const GUARD_POSE := 1.4  ## seconds into the jab: both fists up by the face
var shouts: Array = [null, null]  ## the words up now, top row and under it
var said: Array = []  ## words up by one man's head: {"who", "word", "col", "age", "off", "rect" (this frame)}
var told := {}  ## the first time each trick turns up in a fight, it gets explained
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
	boss = Night.is_boss(Game.night)
	enc = Encounters.get_fight(int(Game.night.round))
	var shape := Night.shape(Game.level())
	var help := {"hp": Night.HP.get(Game.turn.get("grade", "B"), 100.0), "heat": Night.PAD_HEAT * int(Game.turn.get("pads", 0)),
		"pace": shape.pace, "ramp": Tune.FIGHT_RAMP[int(Game.night.round)]}
	if boss:
		help.hp = Night.HP["A"]
		help["ease"] = Tune.ease(int(Game.night.boss_tries))
	var moves: Array = Game.night.moves + ([Game.turn.move] if Game.turn.get("move", "") != "" else [])
	f = (ExpoRules if boss else FightRules).new(enc.foes, enc.weapons, shape.strength, Game.run_seed(), moves, help)
	_build_set()
	duff = Art.duff(self, Game.level(), 3.0)
	for spec in enc.foes:
		var a := Art.actor(self, spec.model, 3.0)
		if spec.get("boss", false):
			a.scale = Vector3.ONE * Tune.BOSS_SCALE
		a.player.seek(fmod(foe_actors.size() * 1.37, 4.0), true)  # they don't all breathe in step
		foe_actors.append(a)
		var torus := TorusMesh.new()
		torus.inner_radius = .5
		torus.outer_radius = .62
		var ring := Look.mesh(self, torus, Vector3.ZERO, Ui.RED, false, false)
		ring.visible = false
		rings.append(ring)
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	_build_ui()
	_sync(0.0)
	Game.music("mus_edm_night")
	var how: String = Game.line("how/" + ("boss" if boss else str(Game.night.round)))
	Ui.card(ui, enc.title, Game.line("fight/%s" % ("boss" if boss else str(Game.night.round))) + "\n\n" + how,
		[["PUT 'EM UP", func():
			started = true
			Game.sfx("tele"), Ui.RED]], Ui.RED)

func can_pause() -> bool:
	return started and not over

func quit_note() -> String:
	return "Quit, and CONTINUE starts this fight over." if boss else "Quit, and CONTINUE starts round %d over." % (int(Game.night.round) + 1)

# ---------------------------------------------------------------- out back
func _build_set() -> void:
	Look.world(self, Color(.06, .05, .1), Color(.62, .54, .66), .74)
	Look.sun(self, -52, 24, Color(.72, .70, 1.0), .55)
	Places.alley(self, int(Game.night.round))
	Look.lamp(self, Vector3(-1.0, 2.9, -3.0), Color(1, .8, .5), 2.0, 8.0)
	Look.lamp(self, Vector3(5.0, 3.0, -2.5), Color(.6, .85, 1), 1.2, 8.0)
	for w in f.weapons:
		var node := Art.prop(w.kind)
		node.position = Vector3(w.pos.x, .04, w.pos.y)
		if w.kind == "chair":
			node.rotation_degrees.y = 30
		_mark_pickup(node)
		add_child(node)
		weapon_nodes.append(node)

## A thin pale ring on the floor round anything Duff can grab. It hides with the weapon when he picks it up.
func _mark_pickup(node: Node3D) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = .40
	torus.outer_radius = .46
	var r := Look.mesh(node, torus, Vector3(0, -.02, 0), Color(1, .93, .62), false, false)
	r.name = "Pickup"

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
	for s in specs:
		var b = Pad.new()
		b.setup(s[1], s[2], s[3])
		b.dock = s[4]
		ui.add_child(b)
		b.pressed.connect(press.bind(s[0]))
		btn[s[0]] = b
	if boss:
		slip = OrderSlip.new()
		slip.rules = f
		ui.add_child(slip)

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
	if ok:
		_animate_duff(action, light_kind if action == "light" else heavy_kind)

func _animate_duff(action: String, kind: String) -> void:
	match action:
		"light":
			duff.strike("hook" if f.duff.combo == 3 or kind == "COUNTER" else "jab", Tune.LIGHT_TIME / f.pace)
			Game.sfx("swing", 1.2)
		"heavy":
			duff.strike("hook" if kind == "HAYMAKER" else "kick", Tune.HEAVY_TIME / f.pace)
			Game.sfx("swing", .8)
		"dodge":
			duff.strike("dodge", Tune.DODGE_TIME)
			Game.sfx("roll")
		"grab":
			Game.sfx("pickup")
			_shout("GOT THE %s!" % f.duff.weapon.name, Ui.GREEN.lightened(.3), .8)
		"finisher":
			if f.last_finisher == "RED RIGHT HAND":
				red_hand = RedRightHand.start(self, duff, f.duff.pos.distance_to(f.foes[f.duff.target].pos))
			else:
				duff.strike("kick", Tune.FINISH_TIME)
			Game.sfx("achievement")
			_shout(f.last_finisher + "!", Ui.PLUM.lightened(.4) if red_hand == null else Ui.RED.lightened(.25), 1.0)
			Engine.time_scale = .45
			get_tree().create_timer(.35, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func _process(dt: float) -> void:
	if not is_instance_valid(duff):
		return
	if hitstop > 0:
		hitstop -= dt
		bars.queue_redraw()  # heads still move while the punch lands
		return
	var move: Vector2 = bot_move if bot_driven else stick.value
	if started and not over:
		for a in ["light", "heavy", "dodge", "grab", "finisher"]:
			if Input.is_action_just_pressed(a):
				press(a)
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
			if p.size() > 3:
				return  # "blocked" says it
			var big := int(p[2]) >= 15
			Game.sfx("hit", randf_range(.9, 1.15))
			_pow(a.position + Vector3(0, 1.6, 0), big)
			hitstop = .07 if big else .035
			shake = .25 if big else .12
		"ko":
			var i := int(p[1])
			foe_actors[i].strike("ko")
			Game.sfx("sting_ko")
			var foe: Dictionary = enc.foes[i]
			_shout("%s IS DOWN!" % foe.name, Ui.YELLOW, 1.0)
		"finisher_hit":
			var i := int(p[1])
			foe_actors[i].strike("flyup")
			shake = .5
			hitstop = .12
			_pow(foe_actors[i].position + Vector3(0, 1.8, 0), true, Ui.RED if red_hand else Ui.YELLOW)
			if red_hand:
				red_hand.land()
		"move":
			_shout(MOVE_NAMES.get(p[1], ""), Ui.YELLOW, .7)
		"duff_hurt":
			duff.strike("hit", Tune.DUFF_HURT_TIME)
			Game.sfx("hurt")
			shake = .2
		"windup":
			Game.sfx("tele", 1.3)
		"dodged":
			_shout("SLIPPED IT!", Ui.TEAL.lightened(.4), .7)
		"blocked":
			_say(int(p[1]), "BLOCKED", BLOCK_BLUE.lightened(.45))
			Game.sfx("bonk", 1.3)
			_tell("block", "HIS HANDS ARE UP: HEAVY BREAKS IT")
		"ducked":
			foe_actors[int(p[1])].strike("dodge", Tune.DUCK_TIME)
			_say(int(p[1]), "DUCKED IT", Color.WHITE)
			_tell("duck", "HE SAW THAT COMING: MIX IT UP")
		"open":
			if not boss:
				_tell("open", "HE MISSED: HIT HIM NOW")
		"open_hit":
			if not boss or not f.guarding():
				_say(int(p[1]), "WIDE OPEN!", Ui.YELLOW)
		"fake":
			_tell("fake", "HE FAKED IT: WAIT FOR THE RING TO FILL")
		"guard_broken":
			_say(int(p[1]), "BROKEN!", Ui.YELLOW)
			hitstop = .07
		"steady":
			_say(int(p[1]), "BRACED", Color.WHITE)
		"weapon_break":
			Game.sfx("bonk")
			_shout("IT BROKE", Color.WHITE, .9)
		"order":
			Game.sfx("tele", .8)
			foe_actors[0].strike("taunt", .7)
			_shout(Game.line("expo/order"), Ui.PAPER, 1.1)
		"call_right":
			Game.sfx("pickup", 1.0 + .15 * int(p[1]))
			slip.pulse()
		"call_wrong":
			Game.sfx("bonk")
			_shout(Game.line("expo/wrong"), Ui.RED.lightened(.3), 1.1)
			slip.shake()
		"order_up":
			Game.sfx("cash")
			hitstop = .1
			shake = .3
			_shout("ORDER UP! HIT HIM!", Ui.YELLOW, 1.4)
			foe_actors[0].strike("flail", 1.2)
		"guard_up":
			_shout(Game.line("expo/back"), Ui.PAPER, 1.1)
		"lose":
			duff.play("ko", true)

func _tell(what: String, words: String) -> void:
	if not told.has(what):
		told[what] = true
		_shout(words, Ui.TEAL.lightened(.4), 1.8, 1)

## What just happened goes in the top row, a new trick explained in the one under it. One at a time in each, or they
## print over each other.
func _shout(words: String, col: Color, seconds: float, row := 0) -> void:
	if is_instance_valid(shouts[row]):
		shouts[row].queue_free()
	shouts[row] = Ui.toast_in(ui, words, col, seconds, FightWords.row(ui.size.x, row))

## What just happened to your punch, in a word up by his head: drawn with the health bars, so it can keep clear of them.
func _say(who: int, word: String, col: Color) -> void:
	said = said.filter(func(s): return s.who != who)  # one at a time
	said.append({"who": who, "word": word, "col": col, "age": 0.0, "off": Vector2.INF, "rect": Rect2()})

func _draw_said(dt: float) -> void:
	for s in said:
		s.age += dt if s.off != Vector2.INF else 0.0  # its first frame always shows
	said = said.filter(func(s): return s.age < FightWords.SAID_FOR)
	var taken := _keep_off() + foe_bars.values().map(func(b): return b.rect.grow(FightWords.SAID_INK))
	var heads := {}
	for a in foe_actors + [duff]:
		var face := face_on_screen(a)
		heads[a] = FoeBars._hair(face, body_on_screen(a, face))  # up to the top of his hair
	for s in said:
		var a: Node3D = foe_actors[s.who]
		var size := FightWords.said_size(s.word)
		var others: Array = heads.keys().filter(func(o): return o != a).map(func(o): return heads[o])
		s.off = FightWords.said_spot(size, heads[a], s.off, taken, others)
		s.rect = FightWords.said_rect(size, heads[a], s.off)
		taken.append(s.rect)
		var at: Vector2 = s.rect.position + Vector2(FightWords.SAID_INK, s.rect.size.y - FightWords.SAID_INK - 1)
		var alpha: float = clampf((FightWords.SAID_FOR - s.age) / .3, 0, 1)
		bars.draw_string_outline(FightWords.FONT, at, s.word, HORIZONTAL_ALIGNMENT_LEFT, -1, FightWords.SAID, int(FightWords.SAID_INK * 2), Color(Ui.INK, alpha))
		bars.draw_string(FightWords.FONT, at, s.word, HORIZONTAL_ALIGNMENT_LEFT, -1, FightWords.SAID, Color(s.col, alpha))

var red_hand: RedRightHand  ## while he's throwing it
var _splash: Label3D  ## the POW! that's up now
func _pow(at: Vector3, big: bool, col := Ui.YELLOW) -> void:
	if is_instance_valid(_splash):
		_splash.queue_free()  # one at a time, or a flurry piles them up on each other and on everybody's face
	var l := Look.label(self, POW[randi() % POW.size()], at + Vector3(randf_range(-.3, .3), 0, .3), 90 if big else 64,
		col if big else Color.WHITE)
	_splash = l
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
	if red_hand:
		var at: float = red_hand.at + dt if over else Tune.FINISH_TIME - float(d.t)  # the fight's clock stops when it's won: he still follows through
		at = red_hand.moment(at)
		if (d.state == "finisher" or at == RedRightHand.HIT) and at < Tune.FINISH_TIME:
			var seen: Vector2 = (d.pos + d.face * RedRightHand.travel(at, red_hand.far)).clamp(Tune.ARENA.position, Tune.ARENA.end)
			duff.position = Vector3(seen.x, 0, seen.y)
			red_hand.step(at, dt)
		else:
			red_hand.queue_free()
			red_hand = null
			if over and f.result == "win":
				duff.strike("toss", 1.4)
	if d.state == "idle" or d.state == "walk":
		var m: Vector2 = bot_move if bot_driven else stick.value
		duff.move_at(m.limit_length(1.0).length() * Tune.DUFF_SPEED * f.pace if d.state == "walk" else 0.0)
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
				if a.current != "jab" or fo.t >= float(fo.wind) - dt:  # or the second swing of a one-two
					a.strike("jab", float(fo.wind) + Tune.FOE_STRIKE_TIME)
			"fake":
				if not a.current.begins_with("hold:"):
					a.hold("jab", GUARD_POSE)
			"guard":
				if not a.current.begins_with("hold:"):
					a.hold("jab", GUARD_POSE)
			"hurt":
				if a.current != "hit":
					a.strike("hit", Tune.FOE_HURT)
			"down":
				if a.current not in ["flail", "flyup", "hit"]:
					a.strike("flail", Tune.FOE_DOWN)
			"ko", "held":
				pass
			_:
				if fo.get("ducked", 0.0) <= 0:
					a.move_at(speed if dt > 0 else 0.0)
		var sign: String = "open" if f.is_open(fo) else fo.state
		rings[i].visible = RING.has(sign)
		if rings[i].visible:
			rings[i].position = target + Vector3(0, .04, 0)
			var size: float = {"guard": .85, "open": 1.25, "fake": 1.1 - .5 * (1.0 - fo.t / Tune.FAKE_PAUSE)}.get(sign, 0.0)
			rings[i].scale = Vector3.ONE * (size if size > 0 else 1.0 + (1.0 - fo.t / float(fo.wind)) * .4)
			(rings[i].material_override as ShaderMaterial).set_shader_parameter("albedo", RING[sign])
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
	cam.position = _cam_focus + Vector3(0, 3.7, 6.7) + jitter
	cam.look_at(_cam_focus + Vector3(0, .9, 0))
	bars.queue_redraw()

func _draw_bars() -> void:
	var d: Dictionary = f.duff
	var w := 300.0
	_bar(Vector2(16, 14), w, 26, d.hp / f.max_hp, Ui.GREEN, "DUFF")
	_bar(Vector2(16, 48), w * .8, 16, d.heat / 100.0, Ui.PLUM.lightened(.25) if d.heat >= 100 else Ui.YELLOW, "HEAT")
	var now := Game.real_time()
	bar_dt = now - _bars_at if _bars_at >= 0 else 0.0
	_bars_at = now
	foe_bars = lay_out_foe_bars(bar_dt)
	for i in foe_bars:
		var b: Dictionary = foe_bars[i]
		if b.line.is_empty():
			continue
		for part in ([b.line] if not b.behind else _dashes(b.line)):
			bars.draw_line(part[0], part[1], Color(Ui.INK, b.alpha), FoeBars.LINE)
			bars.draw_line(part[0], part[1], Color(1, .9, .82, b.alpha), 3.0)
		if b.behind:  # the man behind this head, not the head itself: dashes and a hollow ring, where his own would be a line and a pin
			bars.draw_arc(b.line[1], FoeBars.LINE, 0, TAU, 20, Color(Ui.INK, b.alpha), FoeBars.LINE)
			bars.draw_arc(b.line[1], FoeBars.LINE, 0, TAU, 20, Color(1, .9, .82, b.alpha), 2.0)
		else:
			bars.draw_circle(b.line[1], FoeBars.PIN, Color(Ui.INK, b.alpha))  # and a pin where it meets his head
			bars.draw_circle(b.line[1], FoeBars.LINE * .45, Color(1, .9, .82, b.alpha))
	for i in foe_bars:
		var b: Dictionary = foe_bars[i]
		var r: Rect2 = b.rect.grow(-FoeBars.EDGE)
		_bar(r.position, r.size.x, r.size.y, f.foes[i].hp / f.foes[i].max, Ui.RED, "", FoeBars.EDGE, b.alpha)
	_draw_said(bar_dt)

static func _dashes(l: Array) -> Array:
	var out := []
	var long: float = l[0].distance_to(l[1])
	var at := 0.0
	while at < long:
		out.append([l[0].lerp(l[1], at / long), l[0].lerp(l[1], minf(long, at + DASH) / long)])
		at += DASH * 2
	return out

## Foe index -> his bar this frame, clear of everybody's face and plainly his.
func lay_out_foe_bars(dt: float) -> Dictionary:
	var foes := []
	var others := []
	var deep := []  # how far each of those is from the camera
	for i in f.foes.size():
		var a: Node3D = foe_actors[i]
		if f.foes[i].state == "ko" or cam.is_position_behind(a.position):
			others.append(face_on_screen(a))  # the ones on the floor have faces too
			deep.append(how_deep(a))
			continue
		# hangs from where his head is when he stands, so it doesn't bob with every step
		var top := cam.unproject_position(a.position + Vector3(0, _crown(a), 0)) - Vector2(0, FoeBars.GAP)
		var head := face_on_screen(a)
		foes.append({"id": i, "top": top, "face": head, "body": body_on_screen(a, head), "deep": how_deep(a), "size": FoeBars.BOSS_SIZE if f.foes[i].boss else FoeBars.SIZE})
	var ours := []
	for other in [duff]:
		if is_instance_valid(other) and other.visible:
			var head := face_on_screen(other)
			others.append(head)
			deep.append(how_deep(other))
			ours.append(body_on_screen(other, head))
	return bar_layout.step(foes, others, _keep_off(), dt, ours, deep)

var _crowns := {}
func _crown(a: Node3D) -> float:
	if not _crowns.has(a):
		var sk: Skeleton3D = a.skeleton
		var neck: Vector3 = a.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_rest(sk.find_bone("Head")).origin)
		_crowns[a] = (neck.y + .28) * a.scale.y
	return _crowns[a]

## Duff's own bars in the corner, the words beside them, the thumb controls, and everything past the edges of the screen.
func _keep_off() -> Array:
	var s := bars.size
	var out := [FightWords.DUFFS_BARS, FightWords.room(s.x), Rect2(-500, -500, s.x + 1000, 500), Rect2(-500, -500, 500, s.y + 1000), Rect2(s.x, -500, 500, s.y + 1000), Rect2(-500, s.y, s.x + 1000, 500)]
	out.append(stick.get_rect().grow(-30))
	for id in btn:
		out.append(btn[id].get_rect())
	return out

## Roughly what all of him covers: from the top of his hair, which sticks out of the square his face fills, to the floor he
## stands on, and a bit wider than his head.
func body_on_screen(a: Node3D, head: Rect2) -> Rect2:
	var floor_y := cam.unproject_position(a.position).y
	var hair := head.position.y - head.size.y * HAIR
	return Rect2(head.get_center().x - head.size.x * .8, hair, head.size.x * 1.6, maxf(0, floor_y - hair))

## How far into the picture his head is: of two in one place, the lower one is in front.
func how_deep(a: Node3D) -> float:
	return -(cam.global_transform.affine_inverse() * _head(a)).z

func _head(a: Node3D) -> Vector3:
	var sk: Skeleton3D = a.skeleton
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + Vector3(0, .11, 0) * a.scale.y

## The square on screen that someone's head fills, chin to crown, standing or lying down.
func face_on_screen(a: Node3D) -> Rect2:
	var at := _head(a)
	var mid := cam.unproject_position(at)
	var half: float = mid.distance_to(cam.unproject_position(at + cam.global_transform.basis.x * .17 * a.scale.y))
	return Rect2(mid - Vector2.ONE * half, Vector2.ONE * half * 2)

func _bar(at: Vector2, w: float, h: float, frac: float, col: Color, text: String, edge := 4.0, alpha := 1.0) -> void:
	bars.draw_rect(Rect2(at, Vector2(w, h)).grow(edge), Color(Ui.INK, alpha))
	bars.draw_rect(Rect2(at, Vector2(w, h)), Color(.25, .2, .25, alpha))
	bars.draw_rect(Rect2(at, Vector2(w * clampf(frac, 0, 1), h)), Color(col, alpha))
	if text != "":
		bars.draw_string_outline(Ui.FONT, at + Vector2(8, h - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .9), 5, Ui.INK)
		bars.draw_string(Ui.FONT, at + Vector2(8, h - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .9), Color.WHITE)

func _end() -> void:
	over = true
	Engine.time_scale = 1.0
	var won := f.result == "win"
	Game.sfx("win" if won else "sting_ko")
	if won and red_hand == null:
		duff.strike("toss", 1.4)
	Game.fight_over(won)
	await get_tree().create_timer(1.6).timeout
	while red_hand:  # he finishes the punch first, however slow the frames
		await get_tree().process_frame
	await Kept.wait(self)  # the card says what happened, so it's really saved first
	if not is_inside_tree():
		return
	var said: String = Game.line("boss_win" if won else "boss_lose") if boss else Game.line("fight_win/%d" % (int(Game.night.round) - 1)) if won else Game.line("fight_lose")
	if boss and not won:
		Ui.card(ui, "LIGHTS OUT", said, [["ONE MORE GO", func(): main.night_goes_on(), Ui.RED], ["CALL IT A NIGHT", func():
			Game.call_it()
			main.night_goes_on(), Ui.PLUM]], Ui.RED, "sonny")
		return
	Ui.card(ui, "K.O.!" if won else "LIGHTS OUT", said, [["CONTINUE", func(): main.after_fight(), Ui.TEAL]],
		Ui.GREEN.darkened(.2) if won else Ui.RED)
