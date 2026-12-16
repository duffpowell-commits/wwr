class_name FightRules
extends RefCounted
## The street fight as pure rules (no nodes). Positions are on the ground plane: x along the
## street, y = depth (3D z). Duff: light combo, heavy, dodge roll, grab a street weapon, finisher.
## Foes telegraph every swing (windup), and only MAX_ATTACKERS swing at once.
## A fight never touches money, the job or the fund (pillar: fights don't change the life side).

var duff := {}
var foes: Array = []
var weapons: Array = []
var events: Array = []
var time := 0.0
var strength := 0
var rng := RandomNumberGenerator.new()
var result := ""  ## "", "win" or "lose"

func _init(foe_list: Array, weapon_list: Array, strength_value := 0, seed_value := 1) -> void:
	rng.seed = seed_value
	strength = strength_value
	duff = {"pos": Vector2(-4.5, 0), "face": Vector2(1, 0), "hp": Tune.DUFF_HP, "state": "idle",
		"t": 0.0, "hit_done": false, "combo": 0, "combo_t": 0.0, "iframe": 0.0, "heat": 0.0,
		"weapon": {}, "target": -1}
	for f in foe_list:
		foes.append({"name": f.name, "model": f.model, "pos": f.pos, "hp": f.hp, "max": f.hp,
			"state": "approach", "t": 0.0, "cool": rng.randf_range(0.3, 1.5), "strafe": 1.0 if rng.randf() < .5 else -1.0,
			"face": Vector2(-1, 0)})
	for w in weapon_list:
		weapons.append({"kind": w.kind, "name": w.name, "pos": w.pos, "uses": Tune.WEAPON_USES, "held": false})

# ---------------------------------------------------------------- Duff's buttons
func busy() -> bool:
	return duff.state in ["light", "heavy", "dodge", "finisher", "hurt", "down"]

func light() -> bool:
	if result != "" or busy():
		return false
	if duff.combo_t <= 0:
		duff.combo = 0
	duff.combo = duff.combo % 3 + 1
	_start("light", Tune.LIGHT_TIME)
	_aim()
	return true

func heavy() -> bool:
	if result != "" or busy():
		return false
	duff.combo = 0
	_start("heavy", Tune.HEAVY_TIME)
	_aim()
	return true

func dodge(dir: Vector2) -> bool:
	if result != "" or duff.state in ["dodge", "finisher", "down"]:
		return false
	if dir.length() < .1:
		dir = -duff.face
	duff.face = dir.normalized() if duff.state != "dodge" else duff.face
	duff["roll"] = dir.normalized()
	_start("dodge", Tune.DODGE_TIME)
	duff.iframe = Tune.DODGE_IFRAME
	events.append("dodge")
	return true

## Pick up the nearest street weapon in reach (or nothing).
func grab() -> bool:
	if result != "" or busy() or not duff.weapon.is_empty():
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

## Index of the foe the finisher would hit, or -1 (needs a full heat meter).
func finisher_target() -> int:
	if duff.heat < 100.0 or busy() or result != "":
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

func finisher() -> bool:
	var i := finisher_target()
	if i < 0:
		return false
	duff.heat = 0.0
	duff.target = i
	duff.face = (foes[i].pos - duff.pos).normalized()
	_start("finisher", Tune.FINISH_TIME)
	duff.iframe = Tune.FINISH_TIME
	foes[i].state = "held"
	foes[i].t = Tune.FINISH_TIME
	events.append("finisher:%d" % i)
	return true

func _start(state: String, t: float) -> void:
	duff.state = state
	duff.t = t
	duff.hit_done = false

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
	if result != "":
		return
	time += dt
	duff.iframe = maxf(0.0, duff.iframe - dt)
	duff.combo_t = maxf(0.0, duff.combo_t - dt)
	_tick_duff(dt, move)
	var attackers := 0
	for f in foes:
		if f.state in ["windup", "strike"]:
			attackers += 1
	for i in foes.size():
		attackers = _tick_foe(i, dt, attackers)
	_separate()
	if foes.all(func(f): return f.state == "ko"):
		result = "win"
		events.append("win")
	elif duff.hp <= 0:
		result = "lose"
		events.append("lose")

func _tick_duff(dt: float, move: Vector2) -> void:
	match duff.state:
		"idle", "walk":
			if move.length() > .05:
				var m := move.limit_length(1.0)
				duff.pos += m * Tune.DUFF_SPEED * dt
				duff.face = m.normalized()
				duff.state = "walk"
			else:
				duff.state = "idle"
		"light", "heavy":
			var total: float = Tune.LIGHT_TIME if duff.state == "light" else Tune.HEAVY_TIME
			var at: float = Tune.LIGHT_HIT_AT if duff.state == "light" else Tune.HEAVY_HIT_AT
			duff.t -= dt
			if not duff.hit_done and total - duff.t >= at:
				duff.hit_done = true
				_swing()
			if duff.t <= 0:
				if duff.state == "light":
					duff.combo_t = Tune.COMBO_WINDOW
				duff.state = "idle"
		"dodge":
			duff.t -= dt
			duff.pos += duff.roll * Tune.DODGE_SPEED * dt * clampf(duff.t / Tune.DODGE_TIME + .3, 0, 1)
			if duff.t <= 0:
				duff.state = "idle"
		"finisher":
			duff.t -= dt
			var f: Dictionary = foes[duff.target]
			if not duff.hit_done and duff.t <= Tune.FINISH_TIME * .35:
				duff.hit_done = true
				_damage(duff.target, Tune.FINISH_DMG + strength * Tune.STRENGTH_DMG * 3, "fly")
				for j in foes.size():
					if j != duff.target and foes[j].state != "ko" and foes[j].pos.distance_to(duff.pos) < 3.5:
						_hurt_foe(j, "flinch")
				events.append("finisher_hit:%d" % duff.target)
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

func _swing() -> void:
	var heavy_hit: bool = duff.state == "heavy"
	var reach: float = Tune.HEAVY_RANGE if heavy_hit else Tune.LIGHT_RANGE
	var dmg: float = Tune.HEAVY_DMG if heavy_hit else (Tune.COMBO_FINAL_DMG if duff.combo == 3 else Tune.LIGHT_DMG)
	dmg += strength * Tune.STRENGTH_DMG
	var armed: bool = not duff.weapon.is_empty()
	if armed:
		dmg *= Tune.WEAPON_MULT
		reach += .25
	var landed := 0
	for i in foes.size():
		var f: Dictionary = foes[i]
		if f.state in ["ko", "held"]:
			continue
		var to: Vector2 = f.pos - duff.pos
		if to.length() <= reach and (to.length() < .4 or to.normalized().dot(duff.face) > .25):
			var kind := "knockdown" if heavy_hit or duff.combo == 3 else "hurt"
			_damage(i, dmg, kind)
			landed += 1
	if landed == 0:
		events.append("whiff")
		return
	duff.heat = minf(100.0, duff.heat + Tune.HEAT_PER_HIT * landed)
	if armed:
		duff.weapon.uses -= 1
		if duff.weapon.uses <= 0:
			events.append("weapon_break:" + duff.weapon.kind)
			duff.weapon = {}

func _damage(i: int, dmg: float, kind: String) -> void:
	var f: Dictionary = foes[i]
	f.hp = maxf(0.0, f.hp - dmg)
	events.append("hit:%d:%d" % [i, int(dmg)])
	if f.hp <= 0:
		f.state = "ko"
		f.t = 0.0
		events.append("ko:%d" % i)
		return
	_hurt_foe(i, kind)

func _hurt_foe(i: int, kind: String) -> void:
	var f: Dictionary = foes[i]
	if kind == "knockdown" or kind == "fly":
		f.state = "down"
		f.t = Tune.FOE_DOWN
	else:
		f.state = "hurt"
		f.t = Tune.FOE_HURT
	var away: Vector2 = (f.pos - duff.pos).normalized()
	f.pos += away * (.9 if f.state == "down" else .3)
	f.cool = maxf(f.cool, .6)

func _tick_foe(i: int, dt: float, attackers: int) -> int:
	var f: Dictionary = foes[i]
	var to: Vector2 = duff.pos - f.pos
	var d := to.length()
	if d > .01:
		f.face = to / d
	f.cool = maxf(0.0, f.cool - dt)
	match f.state:
		"ko", "held":
			pass
		"hurt", "down":
			f.t -= dt
			if f.t <= 0:
				f.state = "approach"
		"approach", "circle":
			var may_attack: bool = attackers < Tune.MAX_ATTACKERS and f.cool <= 0 and duff.state != "down"
			if may_attack:
				f.state = "approach"
				if d > Tune.FOE_RANGE:
					f.pos += f.face * Tune.FOE_SPEED * dt
				else:
					f.state = "windup"
					f.t = Tune.FOE_WINDUP
					attackers += 1
					events.append("windup:%d" % i)
			else:
				f.state = "circle"
				var want := 2.9
				var radial := clampf(d - want, -1.0, 1.0)
				var side: Vector2 = Vector2(-f.face.y, f.face.x) * float(f.strafe) * .45
				f.pos += (f.face * radial + side) * Tune.FOE_SPEED * .6 * dt
				if rng.randf() < dt * .3:
					f.strafe *= -1
		"windup":
			f.t -= dt
			if f.t <= 0:
				f.state = "strike"
				f.t = Tune.FOE_STRIKE_TIME
				if d <= Tune.FOE_RANGE * 1.3:
					_hurt_duff(i)
				else:
					events.append("foe_whiff:%d" % i)
		"strike":
			f.t -= dt
			if f.t <= 0:
				f.state = "approach"
				f.cool = rng.randf_range(Tune.FOE_COOL_MIN, Tune.FOE_COOL_MAX)
	f.pos.x = clampf(f.pos.x, Tune.ARENA.position.x, Tune.ARENA.end.x)
	f.pos.y = clampf(f.pos.y, Tune.ARENA.position.y, Tune.ARENA.end.y)
	return attackers

func _hurt_duff(i: int) -> void:
	if duff.iframe > 0 or duff.state in ["finisher", "down"]:
		events.append("dodged:%d" % i)
		return
	duff.hp = maxf(0.0, duff.hp - Tune.FOE_DMG)
	duff.heat = minf(100.0, duff.heat + Tune.HEAT_PER_HURT)
	events.append("duff_hurt:%d" % i)
	if duff.hp <= 0:
		duff.state = "down"
	else:
		_start("hurt", Tune.DUFF_HURT_TIME)
		duff.pos -= foes[i].face * -.25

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

func alive_foes() -> int:
	return foes.filter(func(f): return f.state != "ko").size()

func take_events() -> Array:
	var out := events
	events = []
	return out
