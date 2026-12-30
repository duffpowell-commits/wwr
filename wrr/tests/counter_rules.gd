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
	stick_held(check)
	held_back_27(check)
	always_reaches(check)
	cover_ends(check)
	same_tick(check)
	whose_swing(check)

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
	var f := one()
	f.foes[0].merge({"state": "circle", "cool": 99.0}, true)
	f.dodge(BACK)
	rolled(f)
	var gap: float = f.duff.pos.distance_to(f.foes[0].pos)
	var had: float = f.foes[0].hp
	check.call(gap > Tune.LIGHT_RANGE and f.light_name() == "LIGHT", "a roll with nobody swinging earns no step, so from %.1f m the button's a plain LIGHT" % gap)
	var at: Vector2 = f.duff.pos
	f.light()
	check.call(f.duff.swing == "jab" and not f.covered(), "a jab, with no cover")
	while f.duff.state == "light":
		f.step(1 / 60.0)
	check.call(f.duff.pos == at and f.foes[0].hp == had, "and he stays where he is")
	for held in ["", "chair"]:
		for near in [.6, 1.1, 1.4]:  # an empty roll is an empty roll, even right in front of him
			f = one()
			f.foes[0].merge({"state": "circle", "cool": 99.0}, true)
			if held != "":
				f.duff.weapon = {"kind": held, "uses": 3}
			f.dodge(BACK)
			rolled(f)
			f.foes[0].pos = f.duff.pos + Vector2(near, 0)
			var named := f.light_name()
			f.light()
			check.call(named == "LIGHT" and f.duff.swing == "jab" and not f.covered(), "nobody swung, %.1f m off%s: LIGHT, a jab, no cover" % [near, " with a chair" if held != "" else ""])
	f = one()
	f.dodge(BACK)
	for i in 30:
		f.step(1 / 60.0)
	while f.light_name() == "COUNTER":
		f.step(1 / 60.0)
	at = f.duff.pos
	f.light()
	for i in 20:
		f.step(1 / 60.0)
	check.call(f.duff.pos == at, "too late, and LIGHT is a plain jab again: he stays where he is")
	f = one()
	f.moves = []
	check.call(not dodge_and_counter(f, BACK).landed, "and none of it before Sonny has taught it")

## Lets a roll finish.
static func rolled(f: FightRules) -> void:
	while f.duff.state == "dodge" or f.duff.counter_t <= 0:
		f.step(1 / 60.0)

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
	check.call(most > 1.0 and most <= Tune.COUNTER_STEP / Tune.COUNTER_STEP_TIME + .01, "he steps in, he doesn't jump there (%.1f m a second at most)" % most)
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
	f._start("hurt", Tune.DUFF_HURT_TIME)
	while f.duff.state == "hurt":
		f.foes[0].cool = 99.0
		f.step(1 / 60.0)
	var at: Vector2 = f.duff.pos
	f.light()
	f.step(1 / 60.0)
	check.call(f.duff.pos == at, "a step cut short is over: his next jab stays put")

static func one(gap := 1.25, lead := .2) -> FightRules:
	return swinging({"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0}, 12, gap, lead)

## Duff rolls and keeps the stick held, then presses LIGHT exactly `ticks` whole ticks after COUNTER lights. `ward` is how far past the man
## The Intern is on a WALK night (0 is an ordinary street fight). Empty once COUNTER has gone out.
## `speed` is the man's.
static func held(day: int, ward: float, fps: int, stick: Vector2, ticks: int, start := 1.25, lead := .2, speed := Tune.FOE_SPEED, item := "") -> Dictionary:
	var help := {"day": day, "ramp": Tune.fight_ramp(day), "tough": Tune.tough(day), "mode": "walk" if ward > 0 else ""}
	var f := FightRules.new([{"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0, "speed": speed}], [], 14, 3, ["counter"], false, 1.0, [], help)
	f.duff.pos = Vector2(-2 if ward > 0 else 1, 0)
	f.duff.face = Vector2(1, 0)
	if item != "":
		f.duff.weapon = {"kind": item, "name": item, "uses": 9}
	wind_up(f, 0, f.duff.pos + Vector2(start, 0), lead)
	if ward > 0:
		f.ward.pos = Vector2(-.75 + ward, 0)
	f.dodge(stick)
	for i in fps:
		if f.light_name() == "COUNTER":
			break
		f.step(1.0 / fps, stick)
	for i in ticks:
		f.step(1.0 / fps, stick)
	if f.light_name() != "COUNTER" or f.result != "":
		return {}
	var had: float = f.foes[0].hp
	var from: Vector2 = f.duff.pos
	var gap := from.distance_to(f.foes[0].pos)
	var slipped: bool = f.duff.slipped == 0
	f.events.clear()
	var took: bool = f.light() and f.events.has("move:counter") and f.duff.swing == "counter"
	for i in fps:
		if f.duff.hit_done or f.duff.state != "light":
			break
		f.step(1.0 / fps, stick)
	var arm: float = Tune.COUNTER_DMG + f._strength_dmg() + f._perk_dmg()
	var lost: float = had - f.foes[0].hp
	return {"took": took and slipped, "lost": lost, "landed": lost >= arm - .001 and (item != "" or lost <= arm * Tune.OPEN_DMG + .001), "gap": gap, "walked": from.distance_to(f.duff.pos)}

## Codex and Vig on #73: a thumb that never leaves the stick. Counted in whole ticks, so no frame is skipped or pressed twice.
static func stick_held(check: Callable) -> void:
	for night in [["day 12", 12, 0.0], ["day 2", 2, 0.0], ["WALK, the man standing by The Intern", 12, .9]]:
		var presses := 0
		var refused := []
		var missed := []
		var far := 0.0
		var walked := 0.0
		for fps in [12, 30, 60]:
			for stick in [Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(-.7, .7), Vector2(1, 0)]:
				for tick in fps:
					var r := held(night[1], night[2], fps, stick, tick)
					if r.is_empty():
						break
					presses += 1
					far = maxf(far, r.gap)
					walked = maxf(walked, r.walked)
					if not r.took:
						refused.append([fps, stick, tick])
					if not r.landed:
						missed.append([fps, stick, tick, r.gap, r.lost])
		check.call(presses == 315 and refused.is_empty(), "%s: LIGHT is taken as a COUNTER on every tick it says so (%d presses) %s" % [night[0], presses, refused])
		check.call(missed.is_empty(), "%s: and every one takes COUNTER_DMG and his arm off the man %s" % [night[0], missed])
		check.call(far > 5.4 and far < 5.7, "%s: from up to %.3f m away" % [night[0], far])
		check.call(walked <= Tune.COUNTER_STEP + .001, "%s: never stepping further than COUNTER_STEP (%.3f m)" % [night[0], walked])
	var f := one()
	for fps in [12.0, 60.0]:
		f = one()
		f.dodge(BACK)
		while f.light_name() != "COUNTER":
			f.step(1 / fps)
		f.foes[0].merge({"pos": f.duff.pos + Vector2(9, 0), "state": "strike", "t": 9.0, "missed": true}, true)  # further than anybody can get
		var from: Vector2 = f.duff.pos
		f.light()
		while f.duff.step > 0:
			f.step(1 / fps)
		check.call(from.distance_to(f.duff.pos) < Tune.COUNTER_STEP + Tune.COUNTER_STEP_SPEED / fps, "it's a step, not a flight: %.3f m at %d frames a second" % [from.distance_to(f.duff.pos), fps])
	f = one()
	f.dodge(BACK)
	while f.light_name() != "COUNTER":
		f.step(1 / 60.0)
	var had: float = f.foes[0].hp
	f.foes[0].merge({"state": "circle", "missed": false, "cool": 99.0}, true)
	f.light()
	f.step(.4)
	check.call(f.duff.hit_done and had - f.foes[0].hp > 0, "one frame as long as the whole move: he arrives and hits in it")
	check.call(absf(had - f.foes[0].hp - Tune.COUNTER_DMG - f._strength_dmg() - f._perk_dmg()) < .001, "for COUNTER_DMG and his arm, no more (%.2f)" % (had - f.foes[0].hp))

## Codex's own case: 27 ticks of walking straight back at 60 a second, then COUNTER.
static func held_back_27(check: Callable) -> void:
	for night in [["street", 0.0], ["WALK", .9]]:
		var r := held(12, night[1], 60, BACK, 27)
		check.call(r.get("took", false) and r.landed, "%s, 27 ticks held back: COUNTER is taken and he loses %.2f" % [night[0], r.get("lost", 0.0)])
		check.call(r.gap > 4.8 and r.walked > 3.0 and r.walked <= Tune.COUNTER_STEP + .001, "%s, 27 ticks held back: from %.3f m, stepping in %.3f m" % [night[0], r.gap, r.walked])

## Duff, Dec 30: "Always for wrr". If it says COUNTER for a swing he slipped, it lands: wherever he starts, however late, and whoever's
## walking where. First every tick of the window, then 4,000 dodges with nothing tidy about them.
static func always_reaches(check: Callable) -> void:
	for night in [["street", 0.0, ""], ["WALK", 2.4, ""], ["WALK", 3.4, ""], ["street, a chair in his hand", 0.0, "chair"]]:
		var missed := []
		var presses := 0
		var walked := 0.0
		for day in [2, 12, 120]:
			for fps in [12, 30, 60]:
				for start in [1.0, 1.25, 1.5, 1.62]:  # 1.62: the furthest off a swing can still hit him (FOE_RANGE * 1.3)
					for lead in [.02, .1, .2]:
						for stick in [BACK, Vector2(-.7, .7)]:
							for tick in fps:
								var r := held(day, night[1], fps, stick, tick, start, lead, Tune.FOE_SPEED, night[2])
								if r.is_empty():
									break
								presses += 1
								walked = maxf(walked, r.walked)
								if not r.took or not r.landed:
									missed.append([day, fps, start, lead, stick, tick, r])
		check.call(presses == 4536 and missed.is_empty(), "%s %.1f: all %d presses are taken and land, %d missed %s" % [night[0], night[1], presses, missed.size(), missed.slice(0, 3)])
		check.call(walked < Tune.COUNTER_STEP, "%s %.1f: and there's step to spare (%.3f m at the longest)" % [night[0], night[1], walked])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lit := 0
	var empty := 0  # rolls nobody swung at that say COUNTER anyway
	var far := 0.0
	var short := []
	for n in 4000:  # two men, any corner of the street, any stick, frames of any length, and The Intern anywhere on a WALK night
		var day: int = [2, 12, 30, 120][n % 4]
		var walk: bool = rng.randf() < .5
		var help := {"day": day, "ramp": Tune.fight_ramp(day), "tough": Tune.tough(day), "mode": "walk" if walk else ""}
		var f := FightRules.new([{"name": "A", "model": "a", "pos": Vector2.ZERO, "hp": 300.0}, {"name": "B", "model": "a", "pos": Vector2.ZERO, "hp": 300.0}], [], 14, n, ["counter"], false, 1.0, [], help)
		var way := Vector2.from_angle(rng.randf_range(0, TAU))
		f.duff.pos = Vector2(rng.randf_range(-6, 6), rng.randf_range(-3, 3))
		wind_up(f, 0, f.duff.pos + way * rng.randf_range(.8, 1.62), rng.randf_range(.02, .3))
		f.foes[0].face = -way
		f.foes[0]["again"] = rng.randf() < .3  # a one-two
		if n % 5 < 2:
			f.foes[0].merge({"state": "circle", "cool": 99.0}, true)  # nobody swings
		f.foes[1].merge({"pos": Vector2(rng.randf_range(-6, 6), rng.randf_range(-3, 3)), "cool": 99.0}, true)
		if walk:
			f.ward.pos = Vector2(rng.randf_range(-6, 3), rng.randf_range(-3, 3))
		var stick := Vector2.from_angle(rng.randf_range(0, TAU)) if rng.randf() < .6 else -way
		var frame: float = 1.0 / [12, 30, 60][n % 3]
		f.dodge(stick)
		for i in 200:
			if f.duff.counter_t > 0:
				break
			f.step(frame * rng.randf_range(.6, 1.6), stick)
		var wait := rng.randf_range(0, Tune.COUNTER_WINDOW)
		while wait > 0:
			var dt := frame * rng.randf_range(.6, 1.6)
			wait -= dt
			f.step(dt, stick)
		if f.light_name() != "COUNTER" or f.busy() or f.result != "":
			continue
		lit += 1
		if f.duff.slipped < 0:
			empty += 1
			continue
		var his: Dictionary = f.foes[f.duff.slipped]
		var had: float = his.hp
		far = maxf(far, f.duff.pos.distance_to(f.foes[0].pos))
		f.light()
		for i in 200:
			if f.duff.state != "light" or f.result != "":
				break
			f.step(frame * rng.randf_range(.6, 1.6))
		if his.hp == had:
			short.append(n)
	check.call(lit > 2000 and empty == 0 and far > 5.5 and short.is_empty(), "%d scrappy ones that say COUNTER, up to %.2f m off: he slipped a swing every time (%d didn't) and they all land, %d short %s" % [lit, far, empty, short.size(), short.slice(0, 5)])

## He's covered till the counter lands and not a moment longer, whatever happened to the man he was after.
static func cover_ends(check: Callable) -> void:
	for fps in [12.0, 60.0]:
		for early in [false, true]:
			var two := [{"name": "A", "model": "a", "pos": Vector2(1.25, 0), "hp": 300.0}, {"name": "B", "model": "a", "pos": Vector2(-3, 0), "hp": 300.0}]
			var f := FightRules.new(two, [], 14, 3, ["counter"])
			f.duff.pos = Vector2.ZERO
			wind_up(f, 0, Vector2(1.25, 0), .2)
			f.foes[1].cool = 99.0
			f.dodge(BACK)
			while f.light_name() != "COUNTER":
				f.step(1 / fps)
			f.duff.iframe = 0.0
			f.light()
			if early:
				f._damage(0, 999.0, "hurt")  # Madison got to him first
				f.step(.0001)
				check.call(not f.covered() and f.duff.step == 0.0, "%d fps: his man goes down on the way in, and so does his cover" % fps)
			else:
				var hp: float = f.duff.hp
				while not f.duff.hit_done:
					f._hurt_duff(1)
					check.call(f.duff.hp == hp and f.duff.state == "light", "%d fps: covered on the way in" % fps) if f.duff.hp != hp else null
					f.step(1 / fps)
				check.call(f.duff.hp == hp, "%d fps: nobody stops him before it lands" % fps)
			check.call(f.duff.iframe == 0.0 and f._hurt_duff(1), "%d fps: and the next man's swing hurts, that same moment" % fps)

## Madison swings after Duff and before the rest of them. If she drops his man, the next man's swing in that same tick hurts, whether
## he was still on his way in or already there with his arm out. And until she does, he's covered.
static func same_tick(check: Callable) -> void:
	for fps in [12.0, 30.0, 60.0]:
		for arrived in [false, true]:
			for drops in [true, false]:
				var two := [{"name": "A", "model": "a", "pos": Vector2(1.25, 0), "hp": 300.0}, {"name": "B", "model": "a", "pos": Vector2(-1, 0), "hp": 300.0}]
				var f := FightRules.new(two, [], 14, 3, ["counter"], true)
				f.duff.pos = Vector2.ZERO
				wind_up(f, 0, Vector2(1.25, 0), .2)
				f.foes[1].cool = 99.0
				f.dodge(BACK)
				while f.light_name() != "COUNTER":
					f.step(1 / 60.0)
				f.duff.iframe = 0.0
				f.light()
				while arrived and f.duff.step > 0:
					f.step(1 / 240.0)
				var where := "%d fps, %s" % [fps, "there, arm out" if arrived else "on his way in"]
				check.call((f.duff.step <= 0) == arrived and not f.duff.hit_done and f.covered(), "%s: covered" % where)
				f.foes[0].hp = 1.0 if drops else 9999.0
				f.ally = {"pos": f.foes[0].pos + Vector2(.5, 0), "face": Vector2(-1, 0), "t": 5.0, "cool": 0.0, "swing": 0}
				wind_up(f, 1, f.duff.pos + Vector2(minf(f.duff.step, 1 / fps) * f.duff.step_v, .8), .0001)  # beside where this tick leaves him
				var hp: float = f.duff.hp
				f.step(1 / fps)
				if drops:
					check.call(f.foes[0].state == "ko" and f.duff.hp < hp and not f.duff.hit_done, "%s: Madison drops his man, and B's swing that same tick hurts, before any punch of his lands" % where)
					check.call(not f.covered(), "%s: no man, no cover" % where)
				else:
					check.call(f.foes[0].state != "ko" and f.duff.hp == hp, "%s: his man's still up, so B's swing doesn't" % where)

## The step is for the swing he slipped with this roll. Nothing else earns one.
static func whose_swing(check: Callable) -> void:
	var f := one()
	f.dodge(BACK)
	while f.duff.state == "dodge":
		f.step(1 / 60.0)
	f.dodge(BACK)
	rolled(f)
	check.call(f.duff.slipped == -1, "a second roll with nobody swinging loses the first one's step")
	f = one()
	f.foes[0].t = .9
	f.dodge(BACK)
	rolled(f)
	f.duff.iframe = 0.0
	f._hurt_duff(0)
	f.duff.counter_t = .5
	f.foes[0].merge({"pos": f.duff.pos + Vector2(3, 0), "state": "windup", "t": .01, "wind": .6, "fakes": false, "again": false}, true)
	f.step(.02)
	check.call(f.duff.slipped == -1, "hit after his roll: the next man missing him isn't his doing")
	f = FightRules.new([{"name": "A", "model": "a", "pos": Tune.WALK_FROM + Vector2(3.0, 0), "hp": 300.0}], [], 14, 3, ["counter"], false, 1.0, [], {"mode": "walk"})
	f.duff.pos = Tune.WALK_FROM + Vector2(3.5, 1.0)
	wind_up(f, 0, Tune.WALK_FROM + Vector2(3.0, 0), .1)
	f.foes[0]["on_ward"] = true
	f.dodge(BACK)
	while f.duff.state == "dodge":
		f.step(1 / 60.0)
	check.call(f.duff.slipped == -1 and f.ward.hp == Tune.WALK_HP, "a miss that was meant for The Intern earns nothing either")
