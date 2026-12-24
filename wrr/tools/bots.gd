extends RefCounted
const Bots = preload("res://tools/bots.gd")
## Play bots used by the rule tests and the autoplay run. They only read the rules' public state
## and press the same buttons a player has (stick + USE in the kitchen; stick + LIGHT/HEAVY/DODGE/
## GRAB/FINISH in the street).

const BUILD_PLATE := "plate_a"

## Kitchen: returns {"move": Vector2, "use": bool}.
static func kitchen(k: KitchenRules) -> Dictionary:
	var goal := _kitchen_goal(k)
	if goal == "":
		return {"move": Vector2.ZERO, "use": false}
	var wait := goal.begins_with("wait:")
	var id := goal.trim_prefix("wait:")
	var p: Vector2 = k._reach_point(k.stations[id].pos)
	var gap := p - k.chef
	if gap.length() > .25:
		return {"move": gap.normalized(), "use": false}
	return {"move": Vector2.ZERO, "use": not wait and k.nearest_station() == id}

static func _target(k: KitchenRules):
	var plate: Array = k.stations[BUILD_PLATE].plate
	var best = null
	for tk in k.tickets:
		var needs: Array = KitchenRules.MENU[tk.dish].needs
		if plate.all(func(i): return needs.has(i)) and (best == null or tk.age > best.age):
			best = tk
	return best

static func _kitchen_goal(k: KitchenRules) -> String:
	var plate: Array = k.stations[BUILD_PLATE].plate
	var tk = _target(k)
	if k.held == "plate":
		var mine := k.held_plate.duplicate()
		mine.sort()
		for t in k.tickets:
			if KitchenRules.MENU[t.dish].needs == mine:
				return "pass"
		if k.stations[BUILD_PLATE].plate.is_empty() and tk != null:
			return BUILD_PLATE
		return "trash"
	if k.held.ends_with("_burnt"):
		return "trash"
	if k.held == "patty_raw":
		return "grill" if k.stations.grill.item == "" else "wait:grill"
	if k.held == "fries_raw":
		return "fryer" if k.stations.fryer.item == "" else "wait:fryer"
	if k.held == "lettuce_raw":
		return "board" if k.stations.board.item == "" else "trash"
	if k.held in KitchenRules.PLATEABLE:
		if tk != null and KitchenRules.MENU[tk.dish].needs.has(k.held) and not plate.has(k.held):
			return BUILD_PLATE
		return "trash"
	# empty hands
	if tk == null:
		if not plate.is_empty():
			return BUILD_PLATE  # pick the stray plate up, then it goes in the trash
		for id in ["grill", "fryer"]:
			if k.stations[id].item.ends_with("_burnt"):
				return id
		return ""
	var needs: Array = KitchenRules.MENU[tk.dish].needs
	if needs == plate:
		return BUILD_PLATE
	for id in ["grill", "fryer"]:
		if k.stations[id].item.ends_with("_burnt"):
			return id
	var missing := needs.filter(func(i): return not plate.has(i))
	for item in missing:
		match item:
			"patty":
				if k.stations.grill.item == "patty":
					return "grill"
			"fries":
				if k.stations.fryer.item == "fries":
					return "fryer"
			"lettuce":
				if k.stations.board.item == "lettuce" or k.stations.board.item == "lettuce_raw":
					return "board"
	for item in missing:
		match item:
			"bun":
				return "crate_bun"
			"patty":
				if k.stations.grill.item == "":
					return "crate_patty"
			"fries":
				if k.stations.fryer.item == "":
					return "crate_fries"
			"lettuce":
				if k.stations.board.item == "":
					return "crate_lettuce"
	for item in missing:
		if item == "patty":
			return "wait:grill"
		if item == "fries":
			return "wait:fryer"
	return ""

## Street: returns {"move": Vector2, "action": ""|"light"|"heavy"|"dodge"|"grab"|"finisher"}.
## `skill` < 1 plays like a person: it misses some dodges (seeded by the foe and the swing).
static func fight(f: FightRules, skill := 1.0) -> Dictionary:
	var d: Dictionary = f.duff
	if f is ExpoRules and f.guarding():
		return _expo(f, skill)
	if f.light_name() == "COUNTER":
		return {"move": Vector2.ZERO, "action": "light"}
	if f.finisher_target() >= 0:
		return {"move": Vector2.ZERO, "action": "finisher"}
	for i in f.foes.size():
		var foe: Dictionary = f.foes[i]
		if foe.state == "windup" and foe.t < .3 and not foe.get("fakes", false) and foe.pos.distance_to(d.pos) < Tune.FOE_RANGE * 1.4:
			var roll := float(hash([i, int(f.time * 2)]) % 1000) / 1000.0
			if roll < skill:
				return {"move": (d.pos - foe.pos).normalized(), "action": "dodge"}
	if d.weapon.is_empty():
		for w in f.weapons:
			if not w.held and w.uses > 0 and w.pos.distance_to(d.pos) < 3.0:
				if w.pos.distance_to(d.pos) <= Tune.GRAB_RANGE * .8:
					return {"move": Vector2.ZERO, "action": "grab"}
				return {"move": (w.pos - d.pos).normalized(), "action": ""}
	var near = null
	for foe in f.foes:  # a man who's just missed is the one to hit
		if f.is_open(foe) and foe.pos.distance_to(d.pos) < Tune.LIGHT_RANGE * 1.3 and (near == null or foe.hp < near.hp):
			near = foe
	if near != null:
		var off: Vector2 = near.pos - d.pos
		return {"move": off.normalized(), "action": ""} if off.length() > Tune.LIGHT_RANGE * .85 else {"move": Vector2.ZERO, "action": "light" if d.combo in [1, 2] and d.combo_t > 0 else "heavy"}
	for foe in f.foes:
		if foe.state != "ko" and (near == null or foe.pos.distance_to(d.pos) < near.pos.distance_to(d.pos)):
			near = foe
	if near == null:
		return {"move": Vector2.ZERO, "action": ""}
	var gap: Vector2 = near.pos - d.pos
	if gap.length() > Tune.LIGHT_RANGE * .85:
		return {"move": gap.normalized(), "action": ""}
	if near.state == "down":
		return {"move": Vector2.ZERO, "action": ""}
	if near.state == "guard":  # jabs bounce off: break it
		return {"move": Vector2.ZERO, "action": "heavy"}
	if f.heavy_name() != "HEAVY" and d.same_t <= 0:  # not the same big swing twice running: they duck it
		return {"move": Vector2.ZERO, "action": "heavy"}
	return {"move": Vector2.ZERO, "action": "heavy" if d.combo == 3 else "light"}

## Sonny's drill: the right button for the call ("" while waiting).
static func drill(dr: DrillRules) -> String:
	return dr.current()

## A person instead of a machine: thinks between presses, misses some dodges, sometimes does nothing.
## Made-up numbers, not measured from players: compare runs with each other, don't read them as forecasts.
class Person:
	const KINDS := {
		"average": {"react": .25, "dodge": .6, "fumble": .10, "think": .6},
		"sloppy": {"react": .45, "dodge": .25, "fumble": .25, "think": 1.4},
		"good": {"react": .20, "dodge": .75, "fumble": .05, "think": .45, "jumpy": .25},
		"masher": {"react": .22, "dodge": 0.0, "fumble": .05, "think": .8, "mash": ["light", "light", "light", "heavy"]},  # never dodges, never looks
		"kicker": {"react": .30, "dodge": 0.0, "fumble": .05, "think": .8, "mash": ["heavy"]},  # HEAVY, over and over
	}
	var how: Dictionary
	var rng := RandomNumberGenerator.new()
	var _next := 0.0
	var _seen: Object
	var _held := {"move": Vector2.ZERO, "action": ""}

	func _init(kind: String, seed_value := 1) -> void:
		how = KINDS[kind]
		rng.seed = seed_value

	func _new(rules: Object) -> void:
		if rules != _seen:
			_seen = rules
			_next = 0.0

	## Looks up every `react` seconds; in between, the thumb keeps going the way it was.
	func fight(f: FightRules) -> Dictionary:
		_new(f)
		if f.time < _next:
			return {"move": _held.move, "action": ""}
		_next = f.time + how.react * rng.randf_range(.7, 1.4)
		_held = mash(f) if how.has("mash") else Bots.fight(f, how.dodge)
		for foe in f.foes:  # rolls at the first twitch now and then, so a pulled swing catches him
			if foe.state == "windup" and foe.get("fakes", false) and foe.pos.distance_to(f.duff.pos) < Tune.FOE_RANGE * 1.4 and rng.randf() < how.get("jumpy", .4):
				_held = {"move": (f.duff.pos - foe.pos).normalized(), "action": "dodge"}
		if _held.action != "" and rng.randf() < how.fumble:
			_held = {"move": Vector2.ZERO, "action": ""}
		return _held

	## Walks at whoever's nearest and hammers the buttons.
	func mash(f: FightRules) -> Dictionary:
		if f.finisher_target() >= 0:
			return {"move": Vector2.ZERO, "action": "finisher"}
		var near = null
		for foe in f.foes:
			if foe.state != "ko" and (near == null or foe.pos.distance_to(f.duff.pos) < near.pos.distance_to(f.duff.pos)):
				near = foe
		if near == null:
			return {"move": Vector2.ZERO, "action": ""}
		var gap: Vector2 = near.pos - f.duff.pos
		return {"move": gap.normalized() if gap.length() > 1.0 else Vector2.ZERO, "action": how.mash[rng.randi() % how.mash.size()] if gap.length() < 1.8 else ""}

	## Walks as well as the machine does, but stops to think after every press.
	func kitchen(k: KitchenRules) -> Dictionary:
		_new(k)
		if k.time < _next:
			return {"move": Vector2.ZERO, "use": false}
		var i := Bots.kitchen(k)
		if i.use:
			_next = k.time + how.think * rng.randf_range(.4, 1.6)
		return i

## The last man: roll his swings, and otherwise stand in front of him and hit what he called.
static func _expo(f: ExpoRules, skill: float) -> Dictionary:
	var d: Dictionary = f.duff
	var foe := f.expo()
	var gap: Vector2 = foe.pos - d.pos
	if foe.state == "windup" and foe.t < .3 and not foe.get("fakes", false) and gap.length() < Tune.FOE_RANGE * 1.6:
		if float(hash([0, int(f.time * 2)]) % 1000) / 1000.0 < skill:
			return {"move": -gap.normalized(), "action": "dodge"}
	if gap.length() > Tune.LIGHT_RANGE * .85:
		return {"move": gap.normalized(), "action": ""}
	if f.order.is_empty():
		return {"move": Vector2.ZERO, "action": ""}
	if float(hash([1, int(f.time * 3)]) % 1000) / 1000.0 > lerpf(.6, 1.0, skill):
		return {"move": Vector2.ZERO, "action": "light" if f.order[f.at] == "heavy" else "heavy"}  # a wrong one, now and then
	return {"move": Vector2.ZERO, "action": f.order[f.at]}
