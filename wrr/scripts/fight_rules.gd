class_name FightRules
extends RefCounted
## The street fight as pure rules (no nodes). Positions are on the ground plane: x along the
## street, y = depth (3D z). Duff: light combo, heavy, dodge roll, grab a street weapon, finisher,
## plus learned moves (counter, haymaker, sweep) and Madison tagging in where she's around.
## Foes telegraph every swing (windup), and only MAX_ATTACKERS swing at once.
## A fight never touches money, the job or the fund (pillar: fights don't change the life side).

var duff := {}
var foes: Array = []
var weapons: Array = []
var ally := {}            ## Madison while she's tagged in ({} = not on the street)
var ally_ready := false   ## Madison is around for this fight (at home)
var ally_used := false
var events: Array = []
var time := 0.0
var strength := 0
var buff_dmg := 0.0   ## today's buffs (Buffs)
var max_hp := Tune.DUFF_HP
var soft := 0.0       ## after losses in a row (Tune.ease): softer hits, less health, fewer at once, longer breaks
var ramp := 0.0       ## how far the town has got harder (Tune.ramp): quicker swings, a second one behind it, three at once
var on_ramp := 1.0    ## yellow-ring hit window only, days 1–2
var hearts := 0       ## Madison's: her TAG starts fuller and she hits harder
var moves: Array = []
var foe_power := 1.0      ## New Game+ and harder days scale foe damage and health
var rng := RandomNumberGenerator.new()
var result := ""  ## "", "win" or "lose"
## Player walking for this step, sampled before opponents can move Duff.
var walked_this_step := false
var walk_end := Vector2.ZERO
var gate := 0.0   ## nobody starts a swing before this time: a crowd takes turns, one hit after another, never two at once
var last_finisher := ""
var perks: Array = []
## Not every fight is won by knocking everybody down (Encounters.vary):
## "talk": no punches. TALK while nobody's swinging, dodge when they are, until their TEMPER is gone.
## "walk": somebody's walking to the bus. Keep the crowd off them until they're there. Nobody stays down for long.
var mode := ""
var temper := 100.0
var ward := {}

func _init(foe_list: Array, weapon_list: Array, strength_value := 0, seed_value := 1, known_moves: Array = [],
		madison := false, power := 1.0, perk_list: Array = [], help := {}) -> void:
	on_ramp = Tune.on_ramp_window(int(help.get("day", 3)))
	buff_dmg = help.get("dmg", 0.0)
	hearts = int(help.get("hearts", 0))
	ramp = help.get("ramp", 0.0) * (1.0 - 2.0 * float(help.get("ease", 0.0)))
	soft = help.get("ease", 0.0)
	perks = perk_list.duplicate()
	rng.seed = seed_value
	strength = strength_value
	moves = known_moves.duplicate()
	ally_ready = madison
	foe_power = power
	duff = {"pos": Vector2(-4.5, 0), "face": Vector2(1, 0), "hp": Tune.DUFF_HP, "state": "idle",
		"t": 0.0, "hit_done": false, "combo": 0, "combo_t": 0.0, "iframe": 0.0, "heat": 0.0,
		"weapon": {}, "target": -1, "counter_t": 0.0, "rolled": false, "slipped": -1, "step": 0.0, "step_v": 0.0, "swing": "", "tag": 0.0, "same": 0, "same_t": 0.0}
	if madison:
		duff.tag = minf(100.0, Tune.TAG_START + Tune.HEART_TAG * hearts)
	if perks.has("full_night"):
		duff.hp += Tune.FULL_NIGHT_HP
	duff.hp += help.get("hp", 0.0)
	max_hp = duff.hp
	for f in foe_list:
		var hp: float = f.hp * float(help.get("tough", 1.0)) * (1.0 + (power - 1.0) * Tune.FOE_HP_GROWS) * (1.0 - soft * Tune.EASE_HP)
		foes.append({"name": f.name, "model": f.model, "pos": f.pos, "hp": hp, "max": hp,
			"state": "approach", "t": 0.0, "cool": rng.randf_range(0.3, 1.5), "strafe": 1.0 if rng.randf() < .5 else -1.0,
			"face": Vector2(-1, 0), "dmg": f.get("dmg", Tune.FOE_DMG) * Tune.FOE_HITS * (1.0 - soft), "speed": f.get("speed", Tune.FOE_SPEED),
			"boss": f.get("boss", false)})
	mode = help.get("mode", "")
	if mode == "walk":
		ward = {"pos": Tune.WALK_FROM, "hp": Tune.WALK_HP, "max": Tune.WALK_HP, "going": false}
	for w in weapon_list:
		var spec: Dictionary = Tune.WEAPONS.get(w.kind, Tune.WEAPONS.lid)
		weapons.append({"kind": w.kind, "name": spec.name, "pos": w.pos, "uses": spec.uses, "held": false})

func knows(move: String) -> bool:
	return moves.has(move)

# ---------------------------------------------------------------- Duff's buttons
func busy() -> bool:
	return duff.state in ["light", "heavy", "dodge", "finisher", "hurt", "down", "talk"]

## What LIGHT / HEAVY would do right now (for the button labels).
func light_name() -> String:
	if mode == "talk":
		return "TALK"
	if knows("counter") and duff.counter_t > 0 and _counter_lands():
		return "COUNTER"
	return "LIGHT"

## It only says COUNTER when it'll land: on the man whose swing he slipped, wherever he is, or on somebody within arm's length.
func _counter_lands() -> bool:
	if duff.slipped >= 0 and foes[duff.slipped].state not in ["ko", "held"]:
		return true
	var reach: float = Tune.LIGHT_RANGE + Tune.WEAPONS.get(duff.weapon.get("kind", ""), {}).get("reach", 0.0)
	return foes.any(func(f): return f.state not in ["ko", "held"] and f.pos.distance_to(duff.pos) <= reach - Tune.COUNTER_NEAR)

func heavy_name() -> String:
	if knows("haymaker") and duff.combo == 2 and duff.combo_t > 0:
		return "HAYMAKER"
	if knows("sweep") and foes_near(Tune.SWEEP_RANGE) >= Tune.SWEEP_MIN_FOES:
		return "SWEEP"
	return "HEAVY"

func foes_near(r: float) -> int:
	return foes.filter(func(f): return f.state != "ko" and f.pos.distance_to(duff.pos) <= r).size()

func light() -> bool:
	if result != "" or busy():
		return false
	if mode == "talk":
		return talk()
	if light_name() == "COUNTER":
		_throw_counter()
		events.append("move:counter")
		return true
	if duff.combo_t <= 0:
		duff.combo = 0
	duff.combo = duff.combo % 3 + 1
	duff.swing = "combo3" if duff.combo == 3 else "jab"
	_start("light", Tune.LIGHT_TIME)
	_aim()
	return true

## Hands down, say something. It only counts if somebody's near enough to hear and nobody hits him before he's done.
func talk() -> bool:
	if foes_near(Tune.TALK_RANGE) == 0:
		events.append("too_far")
		return false
	_start("talk", Tune.TALK_TIME)
	_aim()
	return true

func heavy() -> bool:
	if result != "" or busy() or mode == "talk":
		return false
	var n := heavy_name()
	duff.swing = {"HAYMAKER": "haymaker", "SWEEP": "sweep"}.get(n, "heavy")
	if duff.swing != "heavy":
		events.append("move:" + duff.swing)
	duff.combo = 0
	duff.same = int(duff.same) + 1 if duff.same_t > 0 else 1  # how many big swings running
	duff.same_t = Tune.HEAVY_TIME + Tune.READ_WINDOW
	_start("heavy", Tune.HEAVY_TIME)
	_aim()
	return true

func dodge(dir: Vector2) -> bool:
	if result != "" or duff.state in ["dodge", "finisher", "down"]:
		return false
	if dir.length() < .1:
		dir = -duff.face
	duff["roll"] = dir.normalized()
	duff.rolled = true
	duff.slipped = -1
	_start("dodge", Tune.DODGE_TIME)
	duff.iframe = Tune.DODGE_IFRAME + (Tune.GOOD_SHOES_IFRAME if perks.has("good_shoes") else 0.0)
	events.append("dodge")
	return true

## Pick up the nearest street weapon in reach (or nothing).
func grab() -> bool:
	if result != "" or busy() or mode == "talk" or not duff.weapon.is_empty():
		return false
	var w = nearest_weapon()
	if w == null:
		return false
	w.held = true
	duff.weapon = w
	events.append("grab:" + w.kind)
	return true

func nearest_weapon():
	for w in weapons:
		if not w.held and w.uses > 0 and w.pos.distance_to(duff.pos) <= Tune.GRAB_RANGE:
			return w
	return null

## Madison tags in (only where she's around, once a fight, when the TAG meter is full).
func can_tag() -> bool:
	return ally_ready and mode != "talk" and not ally_used and ally.is_empty() and duff.tag >= 100.0 and result == ""

func tag_in() -> bool:
	if not can_tag():
		return false
	ally_used = true
	duff.tag = 0.0
	ally = {"pos": duff.pos + Vector2(-1.2, .9), "t": Tune.ALLY_TIME, "cool": .5, "swing": 0, "face": Vector2(1, 0)}
	events.append("tag_in")
	for i in foes.size():
		var f: Dictionary = foes[i]
		if f.state not in ["ko", "held", "down"] and f.pos.distance_to(ally.pos) <= Tune.ALLY_GLARE_RANGE:
			f.state = "hurt"
			f.t = Tune.ALLY_GLARE_STUN
	events.append("glare")
	return true

## Index of the foe the finisher would hit, or -1 (needs a full heat meter, and a night when he's using his fists).
func finisher_target() -> int:
	if duff.heat < 100.0 or busy() or result != "" or mode == "talk":
		return -1
	var best := -1
	var best_d := Tune.FINISH_RANGE
	for i in foes.size():
		var f: Dictionary = foes[i]
		if f.state == "ko":
			continue
		var d: float = f.pos.distance_to(duff.pos)
		if d <= best_d:
			best_d = d
			best = i
	return best

## The finisher you'd get right now: weapon finishers, Madison's TAG TEAM, or the Red Right Hand.
func finisher_name() -> String:
	if not duff.weapon.is_empty():
		return Tune.WEAPONS[duff.weapon.kind].finisher
	if not ally.is_empty():
		return "TAG TEAM"
	return "RED RIGHT HAND"

func finisher() -> bool:
	var i := finisher_target()
	if i < 0:
		return false
	duff.heat = 0.0
	duff.target = i
	duff.face = (foes[i].pos - duff.pos).normalized()
	last_finisher = finisher_name()
	_start("finisher", Tune.FINISH_TIME)
	duff.iframe = Tune.FINISH_TIME
	foes[i].state = "held"
	foes[i].t = Tune.FINISH_TIME
	events.append("finisher:%d:%s" % [i, last_finisher])
	return true

func _start(state: String, t: float) -> void:
	duff.state = state
	duff.t = t
	duff.step = 0.0
	duff.hit_done = false

## A roll ends two or three metres off and a punch reaches 1.4, so a counter closes the gap first. Only on the man whose swing he
## slipped with this roll: rolling around on his own earns no step, and neither does a swing at somebody else.
func _slip(i: int) -> void:
	if duff.rolled and (duff.state == "dodge" or duff.counter_t > 0):
		duff.slipped = i

func _throw_counter() -> void:
	duff.swing = "counter"
	duff.combo = 0
	duff.counter_t = 0.0
	_start("light", Tune.LIGHT_TIME)
	_aim()
	_step_in()

func _step_in() -> void:
	if duff.slipped < 0 or foes[duff.slipped].state in ["ko", "held"]:
		duff.slipped = -1
		return
	var to: Vector2 = foes[duff.slipped].pos - duff.pos
	duff.face = to.normalized() if to.length() > .01 else duff.face
	var far := clampf(to.length() - Tune.COUNTER_GAP + Tune.COUNTER_LEAD, 0.0, Tune.COUNTER_STEP)  # it stops at COUNTER_GAP if he stays put (_tick_step)
	duff.step = minf(far / Tune.COUNTER_STEP_SPEED, Tune.COUNTER_STEP_TIME)
	duff.step_v = far / duff.step if duff.step > 0 else 0.0

## Comes in as far as this much time allows, and says what's left of it: a slow frame can hold the end of the step and the punch.
func _tick_step(dt: float) -> float:
	if duff.step <= 0:
		if covered():  # there, and his arm's on its way: he stays on his man till it lands
			var off: Vector2 = foes[duff.slipped].pos - duff.pos
			duff.pos += off.normalized() * minf(maxf(0.0, off.length() - Tune.COUNTER_GAP), Tune.COUNTER_STEP_SPEED * dt)
		return dt
	var f: Dictionary = foes[duff.slipped]
	if f.state in ["ko", "held"]:  # somebody else got to him first: no man, no step, no cover
		duff.slipped = -1
		duff.step = 0.0
		return dt
	var use := minf(dt, duff.step)
	var to: Vector2 = f.pos - duff.pos
	var gap := maxf(0.0, to.length() - Tune.COUNTER_GAP)
	duff.face = to.normalized() if to.length() > .01 else duff.face
	if gap <= duff.step_v * use:  # there already
		duff.pos += duff.face * gap
		use = gap / duff.step_v
		duff.step = 0.0
	else:
		duff.pos += duff.face * duff.step_v * use
		duff.step = duff.step - use if duff.step - use > .0001 else 0.0
	return dt - use

## Nobody stops a counter he's earned before it lands. The moment it has, or the man's gone, he's as open as ever.
func covered() -> bool:
	return duff.state == "light" and duff.swing == "counter" and duff.slipped >= 0 and not duff.hit_done \
		and foes[duff.slipped].state not in ["ko", "held"]  # asked every time: Madison can drop him between Duff's turn and the next man's

## Soft lock: swing at the nearest foe in reach (phone-friendly).
func _aim() -> void:
	var best := -1
	var best_d := Tune.AIM_ASSIST
	for i in foes.size():
		if foes[i].state == "ko":
			continue
		var d: float = foes[i].pos.distance_to(duff.pos)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		duff.face = (foes[best].pos - duff.pos).normalized()

# ---------------------------------------------------------------- tick
func step(dt: float, move := Vector2.ZERO) -> void:
	walked_this_step = false
	if result != "":
		return
	time += dt
	duff.iframe = maxf(0.0, duff.iframe - dt)
	duff.combo_t = maxf(0.0, duff.combo_t - dt)
	duff.counter_t = maxf(0.0, duff.counter_t - dt)
	duff.same_t = maxf(0.0, duff.same_t - dt)
	if ally_ready and not ally_used:
		duff.tag = minf(100.0, duff.tag + Tune.TAG_PER_SEC * dt)
	_tick_duff(dt, move)
	walk_end = duff.pos
	_tick_ally(dt)
	var attackers := 0
	for f in foes:
		if f.state in ["windup", "fake", "strike"] and not is_open(f):
			attackers += 1
	for i in foes.size():
		attackers = _tick_foe(i, dt, attackers)
	_tick_ward(dt)
	_separate()
	# Talking them down or getting there only counts if whoever it's about is still standing: the last hit comes first.
	var fell: bool = mode != "" and (duff.hp <= 0 or (mode == "walk" and ward.hp <= 0))
	if not fell and (foes.all(func(f): return f.state == "ko") or (mode == "talk" and temper <= 0) or (mode == "walk" and ward.pos.x >= Tune.WALK_TO)):
		result = "win"
		events.append("win")
	elif fell or duff.hp <= 0:
		result = "lose"
		events.append("lose")

## They walk while the way ahead is clear, and stop when somebody's in it, or when they've been hit once too often.
func _tick_ward(dt: float) -> void:
	if mode != "walk":
		return
	if ward.hp <= 0:
		ward.going = false
		return
	ward.going = not foes.any(func(f): return f.state not in ["ko", "down"] and f.pos.x > ward.pos.x - .3 and f.pos.distance_to(ward.pos) < Tune.WALK_STOPS)
	if ward.going:
		ward.pos.x += Tune.WALK_SPEED * dt

## Who this one is after: the one walking home, unless Duff has just hit him or is standing in his way.
func _after_ward(f: Dictionary) -> bool:
	return mode == "walk" and f.get("cross", 0.0) <= 0 and f.pos.distance_to(duff.pos) > Tune.WALK_BLOCKS

func _calm(by: float) -> void:
	if mode == "talk":
		temper = maxf(0.0, temper - by)

func _tick_duff(dt: float, move: Vector2) -> void:
	match duff.state:
		"talk":
			duff.t -= dt
			if duff.t <= 0:
				duff.state = "idle"
				_calm(Tune.TALK_CALMS)
				events.append("talked")
		"idle", "walk":
			if move.length() > .05:
				var m := move.limit_length(1.0)
				duff.pos += m * Tune.DUFF_SPEED * dt
				walked_this_step = true
				duff.face = m.normalized()
				duff.state = "walk"
			else:
				duff.state = "idle"
		"light", "heavy":
			var total: float = Tune.LIGHT_TIME if duff.state == "light" else Tune.HEAVY_TIME
			var at: float = Tune.LIGHT_HIT_AT if duff.state == "light" else Tune.HEAVY_HIT_AT
			duff.t -= _tick_step(dt)
			if not duff.hit_done and total - duff.t >= at:
				duff.hit_done = true
				_swing()
			if duff.t <= 0:
				if duff.state == "light" and duff.swing != "counter":
					duff.combo_t = Tune.COMBO_WINDOW
				duff.state = "idle"
		"dodge":
			duff.t -= dt
			duff.pos += duff.roll * Tune.DODGE_SPEED * dt * clampf(duff.t / Tune.DODGE_TIME + .3, 0, 1)
			if duff.t <= 0:
				duff.state = "idle"
				duff.counter_t = Tune.COUNTER_WINDOW
		"finisher":
			duff.t -= dt
			var f: Dictionary = foes[duff.target]
			if not duff.hit_done and duff.t <= Tune.FINISH_TIME * .35:
				duff.hit_done = true
				_finisher_hit()
			if duff.t <= 0:
				duff.state = "idle"
				if f.state == "held":
					f.state = "down"
					f.t = Tune.FOE_DOWN
		"hurt":
			duff.t -= dt
			if duff.t <= 0:
				duff.state = "idle"
		"down":
			pass
	duff.pos.x = clampf(duff.pos.x, Tune.ARENA.position.x, Tune.ARENA.end.x)
	duff.pos.y = clampf(duff.pos.y, Tune.ARENA.position.y, Tune.ARENA.end.y)

func _finisher_hit() -> void:
	var dmg: float = Tune.FINISH_DMG + _strength_dmg() * 3
	if last_finisher == "TAG TEAM":
		dmg *= 1.2
	elif not duff.weapon.is_empty():
		dmg *= 1.3
	_damage(duff.target, dmg, "fly")
	for j in foes.size():
		if j == duff.target or foes[j].state == "ko" or foes[j].pos.distance_to(duff.pos) >= 3.5:
			continue
		if last_finisher == "TAG TEAM":
			_damage(j, Tune.TAG_FINISH_SPLASH, "knockdown")
		else:
			_hurt_foe(j, "flinch")
	if not duff.weapon.is_empty():
		events.append("weapon_break:" + duff.weapon.kind)
		duff.weapon.uses = 0
		duff.weapon = {}
	events.append("finisher_hit:%d" % duff.target)

func _swing() -> void:
	var kind: String = duff.swing
	if kind == "counter" and duff.slipped >= 0:  # wherever he's lunged to since
		var to: Vector2 = foes[duff.slipped].pos - duff.pos
		duff.face = to.normalized() if to.length() > .01 else duff.face
	var reach: float = Tune.LIGHT_RANGE
	var dmg: float = Tune.LIGHT_DMG
	var hit_kind := "hurt"
	var all_round := false
	match kind:
		"combo3":
			dmg = Tune.COMBO_FINAL_DMG
			hit_kind = "knockdown"
		"counter":
			dmg = Tune.COUNTER_DMG
			hit_kind = "knockdown"
		"heavy":
			reach = Tune.HEAVY_RANGE
			dmg = Tune.HEAVY_DMG
			hit_kind = "knockdown"
		"haymaker":
			reach = Tune.HAYMAKER_RANGE
			dmg = Tune.HAYMAKER_DMG
			hit_kind = "fly"
		"sweep":
			reach = Tune.SWEEP_RANGE
			dmg = Tune.SWEEP_DMG
			hit_kind = "knockdown"
			all_round = true
	var armed: bool = not duff.weapon.is_empty()
	var spec: Dictionary = Tune.WEAPONS.get(duff.weapon.get("kind", ""), {})
	if armed:
		dmg *= spec.mult  # the swing, not the arm behind it: Strength and perks are added once, below
		reach += spec.reach
		if spec.get("knockdown", false):
			hit_kind = "knockdown"
	dmg += _strength_dmg() + _perk_dmg()
	# punches hit one target (the nearest in front); HEAVY, SWEEP and weapons hit everyone in reach
	var single: bool = kind in ["jab", "combo3", "counter", "haymaker"] and not armed
	var targets := []
	for i in foes.size():
		var f: Dictionary = foes[i]
		if f.state in ["ko", "held"]:
			continue
		var to: Vector2 = f.pos - duff.pos
		if to.length() <= reach and (all_round or to.length() < .4 or to.normalized().dot(duff.face) > .25):
			targets.append([to.length(), i])
	targets.sort()
	if single and targets.size() > 1:
		var his := targets.filter(func(t): return kind == "counter" and t[1] == duff.slipped)
		targets = [targets[0]] if his.is_empty() else his
	var landed := 0
	var ducked := 0
	for t in targets:
		var it: Dictionary = foes[t[1]]
		if it.state == "guard" and kind in ["jab", "combo3"] and not armed:
			_damage(t[1], dmg * Tune.GUARD_LEAK, "blocked")
			events.append("blocked:%d" % t[1])
			duff.combo = 0
			continue
		if _reads(it, kind, armed):  # the same big swing again, at a man who's standing there watching: he ducks it
			it.cool = 0.0
			it["ducked"] = Tune.DUCK_TIME
			events.append("ducked:%d" % t[1])
			ducked += 1
			continue
		var stops := hit_kind
		if it.state in ["windup", "fake"] and kind in ["heavy", "sweep"] and not armed and duff.same >= 2:
			stops = "hurt"  # the first one floors him mid-swing. After that he sees it coming and swings through it
		if it.state == "guard":
			events.append("guard_broken:%d" % t[1])
		var hit: float = dmg * (1.0 if landed == 0 else lerpf(1.0, Tune.RAMP_SPREAD, ramp))
		if is_open(it):
			hit *= Tune.OPEN_DMG
			events.append("open_hit:%d" % t[1])
		elif it.state == "down":
			hit *= Tune.FLOOR_DMG
		_damage(t[1], hit, stops)
		landed += 1
		if kind == "jab" and not armed and it.state == "hurt" and rng.randf() < Tune.RAMP_GUARD * ramp:
			it.state = "guard"  # he's had enough of jabs: up go the hands
			it.t = Tune.GUARD_TIME
			events.append("guard:%d" % t[1])
	if landed == 0 and (ducked > 0 or events.any(func(e): return e.begins_with("blocked"))):
		return
	if landed == 0:
		events.append("whiff")
		return
	var heat: float = Tune.HEAT_PER_HIT * landed * (1.5 if kind == "counter" else 1.0)
	duff.heat = minf(100.0, duff.heat + heat)
	if ally_ready and not ally_used:
		duff.tag = minf(100.0, duff.tag + Tune.TAG_PER_HIT * landed)
	if armed:
		if spec.has("screech"):
			events.append("screech")
			for j in foes.size():
				var g: Dictionary = foes[j]
				if g.state in ["approach", "circle", "windup", "fake"] and g.pos.distance_to(duff.pos) <= spec.screech:
					g.state = "hurt"
					g.t = Tune.SCREECH_STUN
		duff.weapon.uses -= maxi(1, landed)  # every head it hits wears it out
		if duff.weapon.uses <= 0:
			events.append("weapon_break:" + duff.weapon.kind)
			duff.weapon = {}

## Would he see this one coming? Only a second big bare-handed swing running, and only if he's on his feet and free to move.
func _reads(it: Dictionary, kind: String, armed: bool) -> bool:
	return kind in ["heavy", "sweep"] and not armed and duff.same >= 2 and it.state in ["approach", "circle"] and rng.randf() < lerpf(Tune.READ_EARLY, 1.0, ramp)

## Swung, missed and off balance: hit him now, it hurts more.
func is_open(it: Dictionary) -> bool:
	return it.state == "strike" and it.get("missed", false)

func _strength_dmg() -> float:
	return Tune.strength_dmg(strength)

func _perk_dmg() -> float:
	return (Tune.HAND_WRAPS_DMG if perks.has("hand_wraps") else 0.0) + (Tune.CHAMP_BELT_DMG if perks.has("champ_belt") else 0.0) + buff_dmg

func _damage(i: int, dmg: float, kind: String) -> void:
	var f: Dictionary = foes[i]
	if f.state == "ko":
		return
	f.hp = maxf(0.0, f.hp - dmg)
	f["cross"] = Tune.WALK_CROSS
	events.append("hit:%d:%d%s" % [i, int(dmg), ":blocked" if kind == "blocked" else ""])
	if f.hp <= 0 and mode == "walk":  # out of it for a while, not for good: getting there is what wins
		f.hp = f.max * Tune.WALK_COMEBACK
		f.state = "down"
		f.t = Tune.WALK_FLOORED
		events.append("floored:%d" % i)
		return
	if f.hp <= 0:
		f.state = "ko"
		f.t = 0.0
		events.append("ko:%d" % i)
		return
	_hurt_foe(i, kind)

func _hurt_foe(i: int, kind: String) -> void:
	var f: Dictionary = foes[i]
	if kind == "blocked":
		return  # he feels it, but his hands stay up
	if f.state == "down":
		return  # it hurts, but he gets up when he gets up: no keeping a man on the floor
	if kind == "hurt" and f.state in ["windup", "fake"]:
		return  # a jab won't stop a swing that's already coming: dodge it
	if f.get("boss", false) and kind == "knockdown":
		kind = "hurt"  # bosses only go down to launches and finishers
	if kind == "knockdown" and f.get("steady", 0.0) > 0:
		kind = "hurt"
		events.append("steady:%d" % i)
		if f.state in ["windup", "fake"]:
			return
	if kind == "knockdown" or kind == "fly":
		f.state = "down"
		f.t = Tune.FOE_DOWN * (1.4 if kind == "fly" else 1.0) * lerpf(1.0, Tune.RAMP_UP_AGAIN, ramp)
	else:
		f.state = "hurt"
		f.t = Tune.FOE_HURT * lerpf(1.0, Tune.RAMP_UP_AGAIN, ramp)
	var away: Vector2 = (f.pos - duff.pos).normalized()
	f.pos += away * (1.6 if kind == "fly" else (.9 if f.state == "down" else .3))
	f.cool = maxf(f.cool, lerpf(.6, Tune.RAMP_SHAKEN, ramp))

func _tick_ally(dt: float) -> void:
	if ally.is_empty():
		return
	ally.t -= dt
	if ally.t <= 0:
		ally = {}
		events.append("tag_out")
		return
	ally.cool -= dt
	var best := -1
	var best_d := INF
	for i in foes.size():
		if foes[i].state in ["ko", "held"]:
			continue
		var d: float = foes[i].pos.distance_to(ally.pos)
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return
	var to: Vector2 = foes[best].pos - ally.pos
	ally.face = to.normalized()
	if best_d > 1.1:
		ally.pos += ally.face * Tune.ALLY_SPEED * dt
	elif ally.cool <= 0:
		ally.cool = Tune.ALLY_COOL
		ally.swing += 1
		if ally.swing % 2 == 0:
			events.append("ally_swing:bag")
			for i in foes.size():
				if foes[i].state not in ["ko", "held"] and foes[i].pos.distance_to(ally.pos) <= Tune.ALLY_BAG_RANGE:
					_damage(i, Tune.ALLY_BAG + Tune.HEART_ALLY_DMG * hearts, "knockdown")
		else:
			events.append("ally_swing:jab")
			_damage(best, Tune.ALLY_JAB + Tune.HEART_ALLY_DMG * hearts, "hurt")

func _tick_foe(i: int, dt: float, attackers: int) -> int:
	var f: Dictionary = foes[i]
	f["cross"] = maxf(0.0, f.get("cross", 0.0) - dt)
	if f.state not in ["windup", "strike", "fake"]:
		f["on_ward"] = _after_ward(f)  # once he's swinging, he's swinging at who he picked
	var to: Vector2 = (ward.pos if f.get("on_ward", false) else duff.pos) - f.pos
	var d := to.length()
	if d > .01 and f.state != "ko":
		f.face = to / d
	f.cool = maxf(0.0, f.cool - dt)
	f["steady"] = maxf(0.0, f.get("steady", 0.0) - dt)
	f["ducked"] = maxf(0.0, f.get("ducked", 0.0) - dt)
	match f.state:
		"ko", "held":
			pass
		"hurt", "down":
			f.t -= dt
			if f.t <= 0:
				if f.state == "down":
					f["steady"] = Tune.RAMP_STEADY * ramp
				f.state = "approach"
		"guard":
			f.t -= dt
			if d > 1.0:
				f.pos += f.face * float(f.speed) * .7 * dt  # hands up, walking you down
			if f.t <= 0:
				f.state = "approach"
				f.cool = 0.0  # straight into a swing
		"approach", "circle":
			var may_attack: bool = attackers < max_attackers() and f.cool <= 0 and duff.state != "down"
			if may_attack:
				f.state = "approach"
				if d > Tune.FOE_RANGE:
					f.pos += f.face * float(f.speed) * lerpf(1.0, Tune.RAMP_CLOSE, ramp) * dt
				elif time >= gate:
					_wind_up(i, lerpf(Tune.FOE_WINDUP, Tune.RAMP_WINDUP, ramp))
					f["again"] = rng.randf() < Tune.RAMP_ONE_TWO * ramp
					f["fakes"] = rng.randf() < Tune.RAMP_FAKE * maxf(0.0, ramp - Tune.FAKE_FROM)
					attackers += 1
			else:
				f.state = "circle"
				var want := 2.9
				var radial := clampf(d - want, -1.0, 1.0)
				var side: Vector2 = Vector2(-f.face.y, f.face.x) * float(f.strafe) * .45
				f.pos += (f.face * radial + side) * float(f.speed) * .6 * dt
				if rng.randf() < dt * .3:
					f.strafe *= -1
		"fake":  # pulled it. Whoever rolled at the first twitch is on his feet again just as the real one comes
			f.t -= dt
			if f.t <= 0:
				_wind_up(i, Tune.ONE_TWO_WINDUP)
		"windup":
			f.t -= dt
			if f.get("fakes", false) and f.t <= float(f.wind) * (1.0 - Tune.FAKE_AT):
				f["fakes"] = false
				f.state = "fake"
				f.t = Tune.FAKE_PAUSE
				gate = maxf(gate, time + f.t + Tune.ONE_TWO_WINDUP + gap())
				events.append("fake:%d" % i)
				return attackers
			if d > .9 and ramp > 0:
				f.pos += f.face * Tune.RAMP_LUNGE * ramp * dt
			if f.t <= 0:
				f.state = "strike"
				f.t = Tune.FOE_STRIKE_TIME
				var hit_him := false
				if d <= Tune.FOE_RANGE * 1.3:
					hit_him = _hurt_ward(i) if f.get("on_ward", false) else _hurt_duff(i)
				else:
					events.append("foe_whiff:%d" % i)
					_calm(Tune.MISS_CALMS)
				if not hit_him and not f.get("on_ward", false):
					_slip(i)
				f["missed"] = not hit_him and not f.get("again", false)
				if f.missed:
					f.t = (f.t + lerpf(Tune.OPEN_TIME, Tune.RAMP_OPEN, ramp)) * on_ramp
					events.append("open:%d" % i)
		"strike":
			f.t -= dt
			if f.t <= 0 and f.get("again", false) and d <= Tune.FOE_RANGE * 1.6:  # the one-two: dodge both, or counter in between
				f["again"] = false
				_wind_up(i, Tune.ONE_TWO_WINDUP)
			elif f.t <= 0:
				f.state = "approach"
				f.cool = rng.randf_range(Tune.FOE_COOL_MIN, Tune.FOE_COOL_MAX) * lerpf(1.0, Tune.RAMP_COOL, ramp) * (1.0 + soft * 2.0)
	f.pos.x = clampf(f.pos.x, Tune.ARENA.position.x, Tune.ARENA.end.x)
	f.pos.y = clampf(f.pos.y, Tune.ARENA.position.y, Tune.ARENA.end.y)
	return attackers

## The ring comes up. Whoever's next has to wait until this one has landed, plus a beat.
func _wind_up(i: int, t: float) -> void:
	foes[i].state = "windup"
	foes[i].t = t
	foes[i]["wind"] = t
	gate = maxf(gate, time + gap())
	events.append("windup:%d" % i)

## Seconds between one man starting his swing and the next man starting his.
func gap() -> float:
	return lerpf(Tune.TURN_GAP, Tune.RAMP_GAP, ramp) * (1.0 + soft * 2.0)

func _hurt_ward(i: int) -> bool:
	ward.hp = maxf(0.0, ward.hp - float(foes[i].dmg))
	events.append("ward_hurt:%d" % i)
	return true

## True if it landed.
func _hurt_duff(i: int) -> bool:
	if covered():
		events.append("dodged:%d" % i)
		return false
	if duff.state in ["finisher", "down"] or (duff.iframe > 0 and duff.state != "hurt"):
		events.append("dodged:%d" % i)
		_calm(Tune.MISS_CALMS)
		return false
	if duff.iframe > 0:
		return false  # he's still reeling from the last one: nobody gets hit twice in the same breath
	duff.hp = maxf(0.0, duff.hp - float(foes[i].dmg))
	duff.rolled = false
	duff.slipped = -1
	duff.heat = minf(100.0, duff.heat + Tune.HEAT_PER_HURT)
	if ally_ready and not ally_used:
		duff.tag = minf(100.0, duff.tag + Tune.TAG_PER_HURT)
	events.append("duff_hurt:%d" % i)
	if duff.hp <= 0:
		duff.state = "down"
	else:
		_start("hurt", Tune.DUFF_HURT_TIME)
		duff.iframe = Tune.HURT_SAFE
		duff.combo = 0
		duff.pos -= foes[i].face * -.25
	return true

func _separate() -> void:
	var bodies: Array = [duff]
	for f in foes:
		if f.state != "ko":
			bodies.append(f)
	for a in bodies.size():
		for b in range(a + 1, bodies.size()):
			var pa: Vector2 = bodies[a].pos
			var pb: Vector2 = bodies[b].pos
			var gap := pb - pa
			var d := gap.length()
			if d < .85 and d > .001:
				var push := gap / d * (.85 - d) * .5
				if a != 0:
					bodies[a].pos -= push
				else:
					push *= 2.0
				bodies[b].pos += push

## Two come at him at once. Later on, three, if enough of them are still up.
func max_attackers() -> int:
	if soft > 0:
		return 1 if soft >= Tune.EASE_ONE_AT_A_TIME else Tune.MAX_ATTACKERS
	return Tune.MAX_ATTACKERS + int(ramp >= Tune.RAMP_THIRD and alive_foes() >= Tune.THIRD_NEEDS)

func alive_foes() -> int:
	return foes.filter(func(f): return f.state != "ko").size()

func take_events() -> Array:
	var out := events
	events = []
	return out
