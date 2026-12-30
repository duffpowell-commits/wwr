extends RefCounted
## COUNTER, after a dodge (Duff, Dec 30: "when you dodge you're too far away for counter attack to work"). Rules only.
## Slip a swing and the counter steps in and lands, whoever it was and whichever way he rolled. A roll nobody swung at earns no step.

const BACK := Vector2(-1, 0)
const WAYS := {"back": BACK, "sideways": Vector2(0, 1), "back and to the side": Vector2(-.7, -.7), "no stick": Vector2.ZERO, "past him": Vector2(1, 0)}

static func run(check: Callable) -> void:
	lands(check)
	earned(check)
	crowd(check)
	step_in(check)

## One man in front of him with his swing already on the way.
static func swinging(foe: Dictionary, day := 12, gap := 1.0, lead := .2, perks := []) -> FightRules:
	var one: Dictionary = foe.duplicate(true)
	var f := FightRules.new([one], [], 14, 3, ["counter"], false, 1.0, perks, {"day": day, "ramp": Tune.fight_ramp(day), "tough": Tune.tough(day)})
	f.duff.pos = Vector2.ZERO
	f.duff.face = Vector2(1, 0)
	wind_up(f, 0, Vector2(gap, 0), lead)
	return f

static func wind_up(f: FightRules, i: int, at: Vector2, lead: float) -> void:
	f.foes[i].merge({"pos": at, "face": Vector2(-1, 0), "state": "windup", "t": lead, "wind": Tune.FOE_WINDUP, "fakes": false, "again": false}, true)

## Rolls, waits for COUNTER to light (and `late` seconds more), presses LIGHT, and lets the punch finish.
static func dodge_and_counter(f: FightRules, way: Vector2, late := 0.0, fps := 60.0) -> Dictionary:
	var foe: Dictionary = f.foes[0]
	var had: float = foe.hp
	var mine: float = f.duff.hp
	f.dodge(way)
	var pressed := false
	var gap := 0.0
	for i in 120:
		f.step(1 / fps)
		if not pressed and f.light_name() == "COUNTER" and not f.busy():
			late -= 1 / fps
			if late < 0:
				gap = f.duff.pos.distance_to(foe.pos)
				pressed = f.light()
		elif pressed and f.duff.state != "light":
			break
	return {"landed": foe.hp < had, "safe": f.duff.hp == mine, "gap": gap, "end": f.duff.pos.distance_to(foe.pos)}

static func lands(check: Callable) -> void:
	for way in WAYS:
		var n := 0
		var missed := {}
		var hurt := 0
		var far := 0.0
		for id in Encounters.LIST.keys() + Encounters.M5.keys():
			for foe in Encounters.get_fight(id).foes:
				for day in [2, 30, 120]:
					for lead in [.08, .2, .3]:
						for gap in [.7, 1.25]:
							for late in [0.0, .3]:
								var r := dodge_and_counter(swinging(foe, day, gap, lead), WAYS[way], late)
								n += 1
								far = maxf(far, r.gap)
								hurt += int(not r.safe)
								if not r.landed and r.safe:
									missed[foe.name] = missed.get(foe.name, 0) + 1
		check.call(missed.is_empty(), "dodge %s, then COUNTER: it lands on everybody in the game, up to %.1f m away (%d of %d missed)" % [way, far, missed.values().reduce(func(a, b): return a + b, 0), n])
		check.call(hurt == 0, "dodge %s: and the swing he dodged never touched him (%d of %d did)" % [way, hurt, n])
	var worst := {}
	for x in [Tune.ARENA.position.x, Tune.ARENA.end.x]:
		for y in [Tune.ARENA.position.y, Tune.ARENA.end.y]:
			for way in WAYS:
				var f := swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0})
				f.duff.pos = Vector2(x, y)
				f.foes[0].pos = Vector2(x - signf(x), y)
				if not dodge_and_counter(f, WAYS[way]).landed:
					worst["%s %s %s" % [x, y, way]] = true
	for fps in [12.0, 20.0, 30.0, 120.0]:
		for way in WAYS:
			var r := dodge_and_counter(swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0}), WAYS[way], 0.0, fps)
			if not r.landed or not r.safe:
				worst["%s at %d fps" % [way, fps]] = true
	check.call(worst.is_empty(), "in every corner of the street, and on a phone that's struggling, too %s" % [worst.keys()])

static func earned(check: Callable) -> void:
	var f := swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0})
	f.foes[0].merge({"state": "circle", "cool": 99.0}, true)
	var r := dodge_and_counter(f, BACK)
	check.call(not r.landed and r.gap > Tune.LIGHT_RANGE, "a roll with nobody swinging earns no step: from %.1f m the counter still falls short" % r.gap)
	f = swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0})
	f.dodge(BACK)
	for i in 30:
		f.step(1 / 60.0)
	while f.light_name() == "COUNTER":
		f.step(1 / 60.0)
	var at: Vector2 = f.duff.pos
	f.light()
	for i in 20:
		f.step(1 / 60.0)
	check.call(f.duff.pos == at, "too late, and LIGHT is a plain jab again: he stays where he is")
	f = swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0})
	f.moves = []
	check.call(not dodge_and_counter(f, BACK).landed, "and none of it before Sonny has taught it")

static func crowd(check: Callable) -> void:
	var two := [{"name": "A", "model": "a", "pos": Vector2(1, 0), "hp": 300.0}, {"name": "B", "model": "a", "pos": Vector2(-3, 1.5), "hp": 300.0}]
	var f := FightRules.new(two, [], 14, 3, ["counter"])
	f.duff.pos = Vector2.ZERO
	wind_up(f, 0, Vector2(1, 0), .2)
	f.foes[1].cool = 99.0
	var a: float = f.foes[0].hp
	var b: float = f.foes[1].hp
	dodge_and_counter(f, BACK)
	check.call(f.foes[0].hp < a and f.foes[1].hp == b, "with another man standing closer, it goes to the one whose swing he slipped")
	f = FightRules.new([{"name": "A", "model": "a", "pos": Vector2(1, 0), "hp": 300.0}, {"name": "B", "model": "a", "pos": Vector2(1.2, .4), "hp": 300.0}], [], 14, 3, ["counter"])
	f.duff.pos = Vector2.ZERO
	f.duff.weapon = {"kind": "lid", "name": "LID", "uses": 9}
	wind_up(f, 0, Vector2(1, 0), .2)
	f.foes[1].merge({"state": "down", "t": 9.0}, true)
	dodge_and_counter(f, BACK)
	check.call(f.foes[0].hp < 300 and f.foes[1].hp < 300, "a weapon in his hand still catches everybody in reach")

static func step_in(check: Callable) -> void:
	var f := swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0})
	f.dodge(BACK)
	while f.light_name() != "COUNTER":
		f.step(1 / 60.0)
	f.light()
	var most := 0.0
	var gap := 99.0
	while f.duff.state == "light":
		var was: Vector2 = f.duff.pos
		f.step(1 / 60.0)
		most = maxf(most, was.distance_to(f.duff.pos) * 60)
		gap = minf(gap, f.duff.pos.distance_to(f.foes[0].pos))
	check.call(most > 1.0 and most <= Tune.COUNTER_STEP_SPEED + .01, "he steps in, he doesn't jump there (%.1f m a second at most)" % most)
	check.call(gap > .5 and gap <= Tune.LIGHT_RANGE, "and stops in front of him, not inside him (%.2f m)" % gap)
	f = swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0})
	f.dodge(BACK)
	while f.light_name() != "COUNTER":
		f.step(1 / 60.0)
	f.light()
	var safe := true
	while not f.duff.hit_done:
		var hp: float = f.duff.hp
		f._hurt_duff(0)
		safe = safe and f.duff.hp == hp and f.duff.state == "light"
		f.step(1 / 60.0)
	check.call(safe, "nobody knocks him out of it before it lands")
	f.step(1 / 60.0)
	f._hurt_duff(0)
	check.call(f.duff.state == "hurt", "and once it has, he can be hit like any other time")
	f = swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0})
	f.dodge(BACK)
	while f.light_name() != "COUNTER":
		f.step(1 / 60.0)
	f.light()
	f.step(1 / 60.0)
	f.duff.iframe = 0.0
	f._hurt_duff(0)
	while f.duff.state == "hurt":
		f.foes[0].cool = 99.0
		f.step(1 / 60.0)
	var at: Vector2 = f.duff.pos
	f.light()
	f.step(1 / 60.0)
	check.call(f.duff.pos == at, "a step cut short is over: his next jab stays put")
