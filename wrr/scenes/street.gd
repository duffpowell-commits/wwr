extends Node3D
## A street fight (any encounter in Encounters): draws FightRules and feeds it the stick and the
## LIGHT / HEAVY / DODGE / GRAB / FINISH (and TAG, where Madison is around) buttons.
## Winning or losing never touches money or the job.

const RigActor = preload("res://rig_actor.gd")
const Stick = preload("res://scripts/stick.gd")
const Pad = preload("res://scripts/pad_button.gd")
const POW := ["POW!", "WHAM!", "BAM!", "CRACK!", "THWACK!", "OOF!"]
## The marked approach to the existing street crosswalk, inside the stock arena.
const CROSSWALK_EXIT := Rect2(6.05, -2.85, 1.0, 1.95)
const TALK_POSE := .12  ## a moment in the jab clip with both hands up: he's making a point
const HOOK_LANDS := .33  ## how far into the hook his fist is out (seconds of the clip)
const JAB_LANDS := .65
const SWING_LANDS := .375  ## and what he's holding: how far into a swing or a smash it gets there (tools/held/held.json)
const SMASH_LANDS := .55
const SWING_COCKED := .18
const COCKED := .06  ## where in the hook his fist is back and not yet on its way
const MOVE_NAMES := {"counter": "COUNTER!", "haymaker": "HAYMAKER!", "sweep": "STREET SWEEPER!"}

var main: Node
var data := {}
var enc: Dictionary
var f: FightRules
var duff: Node3D
var madison: Node3D
var with_madison := false  ## she can tag in here
var foe_actors: Array = []
var weapon_nodes: Array = []
var corner: Corner  ## Brittany, at The Pit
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
var red_hand: RedRightHand  ## while he's throwing it
var held_weapon: Node3D
var held_kind := ""
var bot_move := Vector2.ZERO
var bot_driven := false
var _cam_focus := Vector3.ZERO
var stepping_in := false  ## COUNTER: on his way in, punch still to come
var reactions: FightReactions  ## what the hits do to them
var ward: Node3D  ## whoever he's walking home (Encounters.vary)
var crosswalk_marker: Node3D
var crosswalk_prompt: Label

func _ready() -> void:
	enc = Encounters.vary(Encounters.get_fight(data.get("enc", "bus_stop"), data.get("on_foot", false), Game.day), data.get("enc", "bus_stop"), data.get("kind", ""))
	with_madison = Buffs.joins(data.get("enc", "bus_stop"), enc.madison, Game.bond)
	var help := Buffs.total(Game.buffs, Game.day)
	help["day"] = Game.day
	help["mode"] = enc.get("mode", "")
	help["hearts"] = Game.hearts()
	help["ramp"] = Tune.fight_ramp(Game.day)
	help["tough"] = Tune.tough(Game.day)
	help["ease"] = Tune.ease(Game.losses)
	f = FightRules.new(enc.foes, enc.weapons, Game.strength, Game.day * 131 + 7 + Game.run_seed, Game.moves,
		with_madison, Game.fight_power(), Game.perks, help)
	_build_set(enc.set)
	if enc.set == "pit":
		corner = Corner.stand(self)
	duff = Art.actor(self, "duff", 3.0)
	for spec in enc.foes:
		var a := Art.actor(self, spec.model, 3.0)
		if spec.get("boss", false):
			a.scale = Vector3.ONE * Tune.BOSS_SCALE
		a.player.seek(fmod(foe_actors.size() * 1.37, 4.0), true)  # they don't all breathe in step
		if enc.set == "nightmare":
			Look.back_light(a, Color(.62, .58, 1.0))  # moonlight behind them: two of them are shadows on a dark rug
		foe_actors.append(a)
		var torus := TorusMesh.new()
		torus.inner_radius = .5
		torus.outer_radius = .62
		var r := Look.mesh(self, torus, Vector3.ZERO, Ui.RED, false, false)
		r.visible = false
		rings.append(r)
	if enc.has("ward"):
		ward = Art.actor(self, enc.ward, 3.0)
	if with_madison:
		madison = Art.actor(self, "madison", 3.0)
		madison.visible = false
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	reactions = FightReactions.new(self)
	_build_ui()
	if data.get("crosswalk_exit", false) and data.get("enc") == "bus_stop" \
			and not data.has("quest") and Game.can_leave_bus_stop():
		_mark_crosswalk_exit()
	_sync(0.0)
	var how := "RED ring: a swing's coming, so DODGE. If he misses his ring turns YELLOW: hit him then, it hurts more. BLUE ring: he's blocking, and HEAVY breaks it. Two HEAVYs running and he ducks. GRAB picks things up, and FINISH lights up when HEAT is full."
	if f.ramp > Tune.FAKE_FROM + .1:  # he knows the rings by now. What's new is what the town has learned
		how = "They've got new tricks. Some fake a swing and throw it when you've rolled, so wait for the ring to fill. Some swing twice, so dodge twice. Hit them when the ring turns YELLOW."
	if with_madison:
		how += " Fill TAG and Madison jumps in."
	var on := Buffs.summary(Game.buffs, Game.day, Buffs.FIGHT)
	if on != "":
		how += "\n" + on
	if not Game.moves.is_empty():
		how += "\nYour moves: " + ", ".join(Game.moves.map(func(m): return Moves.by_id(m).name))
	if enc.has("how"):
		how = enc.how + ("" if on == "" else "\n\n" + on)
	Ui.card(ui, enc.title, how if enc.has("how") else "%d of them. One of you.\n\n%s" % [enc.foes.size(), how],
		[[enc.get("button", "PUT 'EM UP"), func():
			started = true
			if crosswalk_prompt:
				crosswalk_prompt.show()
			Game.sfx("tele"), Ui.RED]], Ui.RED)

# ---------------------------------------------------------------- places
func _build_set(kind: String) -> void:
	match kind:
		"street_day":
			Look.world(self, Color(.55, .75, .95), Color(.85, .85, .9), .65)
			Look.sun(self, -50, 30, Color(1, .95, .85), 1.1)
			Places.dress(self, kind, Places.street_dressing(Game.day))
		"alley":
			Look.world(self, Color(.06, .05, .1), Color(.5, .42, .55), .65)
			Look.sun(self, -60, 20, Color(.6, .6, .95), .4)
			Places.dress(self, kind)
			Look.lamp(self, Vector3(-1.0, 2.9, -3.0), Color(1, .8, .5), 2.0, 8.0)
			Look.lamp(self, Vector3(5.0, 3.0, -2.5), Color(.6, .85, 1), 1.2, 8.0)
		"doorstep":
			Look.world(self, Color(.35, .2, .4), Color(.62, .55, .7), .6)
			Look.sun(self, -45, 40, Color(1, .7, .5), .6)
			Places.dress(self, kind)
			Look.lamp(self, Vector3(2.0, 3.0, -3.8), Color(1, .8, .55), 2.0, 8.0)
		"pit":
			Look.world(self, Color(.04, .04, .06), Color(.45, .42, .5), .6)
			Look.sun(self, -70, 10, Color(.9, .9, 1), .35)
			Places.dress(self, kind)
			Look.lamp(self, Vector3(0, 4.5, 0), Color(1, .95, .8), 3.0, 10.0)
		"grocery":
			Look.world(self, Color(.85, .9, .9), Color(.75, .78, .75), .42)
			Look.sun(self, -60, 20, Color(1, 1, .95), .55)
			Places.dress(self, kind)
		"daycare":
			Look.world(self, Color(.95, .85, .9), Color(.8, .75, .8), .42)
			Look.sun(self, -50, -20, Color(1, .95, .9), .55)
			Places.dress(self, kind)
		"nightmare":
			Look.world(self, Color(.1, .04, .18), Color(.45, .3, .7), .6)
			Look.sun(self, -50, 30, Color(.6, .4, 1.0), .5)
			Places.dress(self, kind)
			Look.lamp(self, Vector3(6, 4.0, -3.0), Color(1, .9, .6), 1.6, 10.0)
		"walkin":
			Look.world(self, Color(.75, .88, .95), Color(.6, .75, .9), .5)
			Look.sun(self, -70, 10, Color(.85, .95, 1), .6)
			Places.dress(self, kind)
		"office":
			Look.world(self, Color(.8, .82, .85), Color(.7, .72, .75), .45)
			Look.sun(self, -60, 20, Color(1, 1, .98), .6)
			Places.dress(self, kind)
		"stage":
			Look.world(self, Color(.12, .05, .15), Color(.55, .4, .6), .5)
			Look.sun(self, -45, 0, Color(1, .85, .7), .7)
			Places.dress(self, kind)
			Look.lamp(self, Vector3(-3, 4, 0), Color(1, .9, .7), 1.6, 9)
			Look.lamp(self, Vector3(3, 4, 0), Color(1, .7, .9), 1.6, 9)
		"roof":
			Look.world(self, Color(.95, .6, .4), Color(.75, .6, .6), .55)
			Look.sun(self, -25, 50, Color(1, .7, .45), .9)
			Places.dress(self, kind)
		"garage":
			Look.world(self, Color(.08, .06, .1), Color(.5, .45, .55), .65)
			Look.sun(self, -60, 30, Color(.7, .7, 1), .4)
			Places.dress(self, kind)
			Look.lamp(self, Vector3(-3, 3.4, -2.5), Color(1, .8, .55), 1.8, 9.0)
			Look.lamp(self, Vector3(5, 3.4, -1.5), Color(1, .86, .62), 1.6, 9.0)
		_ when Places.light(self, kind):
			Places.dress(self, kind)
		_:
			Look.world(self, Color(.05, .05, .12), Color(.35, .38, .62), .7)
			Look.sun(self, -55, 30, Color(.55, .62, 1.0), .45)
			var season := Places.street_dressing(Game.day) if kind == "street_night" else ""
			Places.dress(self, "street_night", season)
			for x in [-6.4, 0.0, 6.4]:
				Look.lamp(self, Vector3(x, 3.6, -2.6), Color(1, .82, .5), 2.0, 8.0)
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

func can_pause() -> bool:
	return started and not over

func quit_note() -> String:
	if data.has("quest"):
		return Quests.QUIT_NOTE
	return "Quit, and CONTINUE opens at home. This fight won't come back." if Game.slot == "evening" else "Quit, and CONTINUE starts this fight over."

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
	if with_madison:
		specs.append(["tag", "TAG", Color(.95, .45, .7), 44, Vector2(350, 268)])
	for s in specs:
		var b = Pad.new()
		b.setup(s[1], s[2], s[3])
		b.dock = s[4]
		ui.add_child(b)
		b.pressed.connect(press.bind(s[0]))
		btn[s[0]] = b
	if f.mode == "talk":
		for id in ["heavy", "grab", "finisher"]:
			btn[id].hide()

func _mark_crosswalk_exit() -> void:
	crosswalk_marker = Node3D.new()
	crosswalk_marker.name = "CrosswalkExit"
	add_child(crosswalk_marker)
	var center := CROSSWALK_EXIT.get_center()
	crosswalk_marker.position = Vector3(center.x, .02, center.y)
	for x in [-.34, 0.0, .34]:
		var stripe := PlaneMesh.new()
		stripe.size = Vector2(.17, CROSSWALK_EXIT.size.y)
		Look.mesh(crosswalk_marker, stripe, Vector3(x, 0, 0), Ui.TEAL, false, false)
	Look.label(crosswalk_marker, "EXIT", Vector3(0, .85, 0), 40, Color.WHITE)
	crosswalk_prompt = Ui.label(ui, "OPTIONAL: WALK TO EXIT AT UPPER RIGHT", 24, Color.WHITE)
	crosswalk_prompt.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	crosswalk_prompt.offset_top = 16
	crosswalk_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosswalk_prompt.hide()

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
		"light" when kind == "TALK":
			duff.hold("jab", TALK_POSE)
			Game.sfx("tele", 1.1)
		"light" when f.duff.step > 0:  # stepping in to counter: fist cocked now, the punch when he's there (_sync)
			if held_kind != "":
				duff.hold("swing", SWING_COCKED)
			else:
				duff.hold("hook", COCKED)
			stepping_in = true
			Game.sfx("swing", 1.2)
		"light":
			if held_kind != "":
				_swing_it("swing", Tune.LIGHT_TIME, SWING_LANDS / Tune.LIGHT_HIT_AT)
			else:
				duff.strike("hook" if f.duff.combo == 3 or kind == "COUNTER" else "jab", Tune.LIGHT_TIME)
			Game.sfx("swing", 1.2)
		"heavy":
			if held_kind != "":
				_swing_it("smash", Tune.HEAVY_TIME, SMASH_LANDS / Tune.HEAVY_HIT_AT)
			else:
				duff.strike("hook" if kind == "HAYMAKER" else "kick", Tune.HEAVY_TIME)
			if held_kind == "" and kind == "HAYMAKER":
				duff.player.speed_scale = HOOK_LANDS / Tune.HEAVY_HIT_AT  # his fist gets there when the punch does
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
				if held_kind != "":
					_swing_it("smash", Tune.FINISH_TIME, SMASH_LANDS / (Tune.FINISH_TIME * .65))
				else:
					duff.strike("kick", Tune.FINISH_TIME)
			Game.sfx("achievement")
			_shout(f.last_finisher + "!", Ui.PLUM.lightened(.4) if red_hand == null else Ui.RED.lightened(.25), 1.0)
			Engine.time_scale = .45
			get_tree().create_timer(.35, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
		"tag":
			Game.sfx("achievement", 1.2)
			_shout(Game.line("tag_in"), Color(1, .7, .85), 1.4)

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
		if Input.is_key_pressed(KEY_T) and f.can_tag():
			press("tag")
		var before_walk: Vector2 = f.duff.pos
		f.step(dt, move)
		var said := f.take_events()
		reactions.fresh(said)
		for e in said:
			_on_event(e)
		if f.result != "":
			_end()
		elif crosswalk_marker and _walked_to_crosswalk(before_walk, move) and Game.leave_bus_stop():
			_end_escape()
	_sync(dt)

func _walked_to_crosswalk(before_walk: Vector2, move: Vector2) -> bool:
	# From inside the stripes, only walking outward can confirm the exit.
	return f.walked_this_step and CROSSWALK_EXIT.has_point(f.walk_end) and CROSSWALK_EXIT.has_point(f.duff.pos) \
		and (not CROSSWALK_EXIT.has_point(before_walk) or move.x > .05)

func _on_event(e: String) -> void:
	var p := e.split(":")
	if corner:
		corner.react(e)
	reactions.on_event(p)
	match p[0]:
		"hit":
			var i := int(p[1])
			var a: Node3D = foe_actors[i]
			if p.size() > 3:
				return  # "blocked" says it
			var big := int(p[2]) >= 15
			Game.sfx("hit", randf_range(.9, 1.15))
			var back := reactions.countered()  # the one he earned: it lands like it
			_pow(a.position + Vector3(0, 1.6, 0), big or back, Ui.TEAL.lightened(.45) if back else Ui.YELLOW)
			if back:
				_ripple(a.position)
			hitstop = .07 if big else .035  # the fight stands still for this, so how it looks has no say in it
			shake = .25 if big or back else .12
		"ko":
			var i := int(p[1])
			Game.sfx("sting_ko")
			var foe: Dictionary = enc.foes[i]
			var display_name: String = enc.get("foe_display_names", {}).get(foe.model, foe.name)
			_shout("%s IS DOWN!" % display_name, Ui.YELLOW, 1.0)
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
			Game.sfx("hurt")
			shake = .2
		"windup":
			Game.sfx("tele", 1.3)
		"talked":
			var said := Game.draft("talk")
			_shout(said if said != "" else "THAT HELPED", Ui.TEAL.lightened(.4), .9)
			Game.sfx("pickup", .9)
			if duff.current.begins_with("hold:"):
				duff.play("idle", true)
		"too_far":
			_shout("THEY CAN'T HEAR YOU: GET CLOSER", Color.WHITE, 1.2)
		"floored":
			_shout("%s NEEDS A MINUTE" % enc.foes[int(p[1])].name, Ui.YELLOW, 1.0)
		"ward_hurt":
			Game.sfx("hurt", 1.2)
			_tell("ward", "THEY'RE ON THE INTERN: HIT THEM")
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
			if f.mode != "talk":
				_tell("open", "HE MISSED: HIT HIM NOW")
		"open_hit":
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
		"screech":
			Game.sfx("tele", 2.0)
			_shout("SCREEEECH!", Color(.6, .9, 1), .6)
		"tag_in":
			madison.visible = true
			madison.position = Vector3(f.ally.pos.x, 0, f.ally.pos.y)
			madison.strike("taunt", 1.0)
		"tag_out":
			madison.visible = false
			_shout("MADISON TAGS OUT", Color(1, .7, .85), .9)
		"ally_swing":
			if madison:
				madison.strike("throw" if p[1] == "bag" else "jab", .6)
				Game.sfx("swing", 1.4)
		"lose":
			if f.duff.hp <= 0:  # when it's The Intern who's out, he's still on his feet
				duff.play("ko", true)

## Whatever's in his hands, coming down: `rate` gets it there when the rules land the hit.
func _swing_it(clip: String, seconds: float, rate: float) -> void:
	duff.strike(clip, seconds)
	duff.player.speed_scale = rate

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
	for a in foe_actors + [duff] + ([madison] if is_instance_valid(madison) and madison.visible else []):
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

## The ring that jumps out from under a man when a counter lands.
func _ripple(at: Vector3) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = .9
	torus.outer_radius = 1.0
	var r := Look.mesh(self, torus, Vector3(at.x, .04, at.z), Ui.TEAL.lightened(.45), false, false)
	r.scale = Vector3(.3, .02, .3)
	var tw := r.create_tween()
	tw.tween_property(r, "scale", Vector3(1.6, .02, 1.6), .22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(r.queue_free)

## Puffs off the floor when somebody lands on it.
func dust(at: Vector3) -> void:
	for i in 7:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 7.0 + randf_range(-.3, .3))
		var p := Look.ball(self, randf_range(.05, .09), at + way * .4 + Vector3(0, .05, 0), Color(.5, .45, .55), false)
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "position", at + way * randf_range(.8, 1.15) + Vector3(0, randf_range(.08, .2), 0), .38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "scale", Vector3.ONE * .05, .38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_callback(p.queue_free)

func _sync(dt: float) -> void:
	var d: Dictionary = f.duff
	duff.position = Vector3(d.pos.x, 0, d.pos.y)
	var yaw := atan2(-d.face.x, -d.face.y)
	if stepping_in and (d.state != "light" or d.step <= 0):
		stepping_in = false
		if d.state == "light":
			if held_kind != "":
				_swing_it("swing", Tune.LIGHT_TIME, SWING_LANDS / Tune.LIGHT_HIT_AT)
			else:
				duff.strike("hook", Tune.LIGHT_TIME)
	if d.state in ["light", "heavy", "finisher"] and not stepping_in:  # stepping in to counter he swings round, he doesn't snap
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
		duff.move_at(m.limit_length(1.0).length() * Tune.DUFF_SPEED if d.state == "walk" else 0.0)
	for i in f.foes.size():
		var fo: Dictionary = f.foes[i]
		var a: Node3D = foe_actors[i]
		var target := Vector3(fo.pos.x, 0, fo.pos.y)
		var seen := reactions.place(i, dt)
		var speed := a.position.distance_to(seen) / maxf(dt, .001)
		a.position = seen
		if fo.state not in ["ko", "down"]:
			a.turn_to(atan2(-fo.face.x, -fo.face.y))
		match fo.state:
			"windup":
				if a.current != "jab" or fo.t >= float(fo.wind) - dt:  # or the second swing of a one-two
					a.strike("jab", float(fo.wind) + Tune.FOE_STRIKE_TIME)
					a.player.speed_scale = JAB_LANDS / float(fo.wind)  # his fist gets there when the ring fills
			"fake":
				if not a.current.begins_with("hold:"):
					a.hold("jab", GUARD_POSE)
			"guard":
				if not a.current.begins_with("hold:"):
					a.hold("jab", GUARD_POSE)
			"hurt":
				if a.current != "hit":
					FightReactions.reel(a, Tune.FOE_HURT)
			"down":
				reactions.floored(i)
			"ko", "held":
				pass
			_:
				if fo.get("ducked", 0.0) <= 0:
					a.move_at(speed if dt > 0 else 0.0)
		var sign: String = "open" if f.is_open(fo) else fo.state
		rings[i].visible = RING.has(sign) and not (sign == "open" and f.mode == "talk")  # yellow means hit him, and here nobody does
		if rings[i].visible:
			rings[i].position = target + Vector3(0, .04, 0)
			var size: float = {"guard": .85, "open": 1.25, "fake": 1.1 - .5 * (1.0 - fo.t / Tune.FAKE_PAUSE)}.get(sign, 0.0)
			rings[i].scale = Vector3.ONE * (size if size > 0 else 1.0 + (1.0 - fo.t / float(fo.wind)) * .4)
			(rings[i].material_override as ShaderMaterial).set_shader_parameter("albedo", RING[sign])
	reactions.step(dt)
	if madison and not f.ally.is_empty():
		var mp := Vector3(f.ally.pos.x, 0, f.ally.pos.y)
		var ms := madison.position.distance_to(mp) / maxf(dt, .001)
		madison.position = mp
		madison.turn_to(atan2(-f.ally.face.x, -f.ally.face.y))
		madison.move_at(ms)
	if ward:
		ward.position = Vector3(f.ward.pos.x, 0, f.ward.pos.y)
		ward.turn_to(-PI / 2)
		if ward.current != "hit" or not ward.player.is_playing():
			ward.move_at(Tune.WALK_SPEED if f.ward.going and started and not over else 0.0)
	for wi in f.weapons.size():
		weapon_nodes[wi].visible = not f.weapons[wi].held
	var kind: String = d.weapon.get("kind", "")
	if kind != held_kind:
		held_kind = kind
		if held_weapon:
			held_weapon.get_parent().queue_free()  # and the hand it hung from
			held_weapon = null
		if kind != "":
			held_weapon = Art.prop({"chair": "chair_folded"}.get(kind, kind))
		duff.arm(kind, held_weapon)
	if corner:
		corner.watch(duff.position)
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
	_bar(Vector2(16, 14), w, 26, d.hp / f.max_hp, Ui.GREEN, "DUFF")
	if f.mode == "talk":
		_bar(Vector2(16, 48), w * .8, 26, f.temper / 100.0, Ui.RED, "THEIR TEMPER")
	else:
		_bar(Vector2(16, 48), w * .8, 16, d.heat / 100.0, Ui.PLUM.lightened(.25) if d.heat >= 100 else Ui.YELLOW, "HEAT")
	if f.ally_ready:
		var tag_frac: float = 0.0 if f.ally_used and f.ally.is_empty() else (f.ally.t / Tune.ALLY_TIME if not f.ally.is_empty() else d.tag / 100.0)
		_bar(Vector2(16, 74), w * .8, 16, tag_frac, Color(.95, .45, .7), "TAG" if f.ally.is_empty() else "MADISON")
	if ward:
		_bar(Vector2(16, 74), w * .8, 20, f.ward.hp / f.ward.max, Ui.TEAL, "THE INTERN")
	var now := Game.real_time()
	bar_dt = now - _bars_at if _bars_at >= 0 else 0.0
	_bars_at = now
	foe_bars = lay_out_foe_bars(bar_dt) if f.mode != "talk" else {}  # nobody's health is the point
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
	for a in foe_actors + [duff, madison, ward]:
		if is_instance_valid(a):
			a.react.seen = a.react.moved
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
	for other in [duff, madison, ward]:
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
	out.append(PauseMenu.spot(s.x))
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
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + a.react.seen + Vector3(0, .11, 0) * a.scale.y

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

func _hide_crosswalk_exit() -> void:
	if crosswalk_marker:
		crosswalk_marker.hide()
		crosswalk_prompt.hide()

func _end_escape() -> void:
	over = true
	_hide_crosswalk_exit()
	f.duff.state = "idle"
	await Kept.wait(self)
	if not is_inside_tree():
		return
	Ui.card(ui, "ESCAPED", "You reached the crosswalk and left the encounter.",
		[["CONTINUE", func():
			if main.current == self:
				main.advance(), Ui.TEAL]], Ui.TEAL)

func _end() -> void:
	over = true
	_hide_crosswalk_exit()
	Engine.time_scale = 1.0
	var won := f.result == "win"
	Game.sfx("win" if won else "sting_ko")
	if won and red_hand == null:
		duff.strike("toss", 1.4)
	Game.fight_over(won, data.get("enc", "bus_stop"))
	if data.has("quest"):
		data.quest["lines"] = Quests.settle(Game, data.quest, won)  # the screen after this one reads it
	await get_tree().create_timer(1.6).timeout
	while red_hand:  # he finishes the punch first, however slow the frames
		await get_tree().process_frame
	await Kept.wait(self)  # the card says what he won, so it's really his first
	if not is_inside_tree():
		return
	var told_them: bool = f.mode != "" and won and f.foes.any(func(fo): return fo.state != "ko")
	var lost_ward: bool = f.mode == "walk" and not won and f.duff.hp > 0
	var body := FightWords.down(Game.line("fight_win"), f.foes.filter(func(fo): return fo.state == "ko").size()) if won else Game.line("fight_lose")
	if told_them or lost_ward:  # nobody was knocked down, or it wasn't him who was
		body = Game.draft("ends/" + ("talk" if f.mode == "talk" else "walk" if won else "walk_lost"))
		if body == "":
			body = {"talk": "They went home.", "walk": "The Intern made the bus."}[f.mode] if won else "The Intern ran back inside. Nobody's fired."
	body += "\n\nStrength %d. Cash %s (untouched). Jar %s." % [Game.strength, Economy.money(Game.cash), Economy.money(Game.fund)]
	var next := Moves.next_teachable(Game.moves, Game.strength)
	if won and not next.is_empty():
		body += "\nSonny could teach you %s now." % next.name
	Ui.card(ui, ("ALL CALM" if f.mode == "talk" else "HOME SAFE") if told_them else "K.O.!" if won else "THEY GOT THROUGH" if lost_ward else "LIGHTS OUT", body, [["CONTINUE", func(): main.advance(), Ui.TEAL]],
		Ui.GREEN.darkened(.2) if won else Ui.RED)
