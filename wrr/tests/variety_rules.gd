extends RefCounted
## The seven variety ideas (Duff, Dec 26), rules only: shift incidents and station duties, the regular and the day off,
## the street and fights that aren't brawls, and the cook's career. The screens are in tools/autoplay.gd, SEGMENTS=variety.

const Bots = preload("res://tools/bots.gd")
const DAYS := 210

static func run(check: Callable) -> void:
	schedule(check)
	shifts(check)
	equipment(check)
	helper(check)
	regular(check)
	day_off(check)
	street(check)
	other_fights(check)
	career(check)
	month(check)

static func game(name: String):
	var g = load("res://scripts/game.gd").new()
	g.save_path = "user://test_variety_%s.json" % name
	g.meta_path = "user://test_variety_meta.json"
	g.lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	g.new_game()
	g.run_seed = 7  # the same days every time
	return g

## PR #71 makes the walk home take turns between its two places. Until it's in, they are drawn from the seed.
static func takes_turns() -> bool:
	return (load("res://scripts/encounters.gd") as Script).get_script_method_list().any(func(m): return m.name == "legacy_after_shift")

## One thing a day at most, nothing on the first two days, and never the same incident or duty twice running.
static func schedule(check: Callable) -> void:
	var both := []
	var early := []
	var again := []
	var seen := {}
	for sd in range(1, 121):
		var last := {"incident": "", "duty": ""}
		for day in range(1, DAYS + 1):
			var now := {"incident": KitchenRules.scheduled_incident(day, sd), "duty": KitchenRules.scheduled_duty(day, sd)}
			var guest := KitchenRules.scheduled_regular(day, sd)
			if int(now.incident != "") + int(now.duty != "") + int(guest) > 1:
				both.append([sd, day])
			if day <= 2 and (now.incident != "" or now.duty != "" or guest):
				early.append([sd, day])
			for kind in now:
				if now[kind] != "":
					seen[now[kind]] = true
					if now[kind] == last[kind]:
						again.append([sd, day, now[kind]])
					last[kind] = now[kind]
	check.call(both.is_empty(), "a shift has one thing different about it at most, over 120 runs of %d days %s" % [DAYS, both.slice(0, 3)])
	check.call(early.is_empty(), "days 1 and 2 stay plain %s" % [early.slice(0, 3)])
	check.call(again.is_empty(), "the same incident or duty never comes twice running %s" % [again.slice(0, 3)])
	check.call(seen.has_all(["staff_callout", "catering_rush", "grill", "fryer", "prep", "expo", "closing"]), "every incident and duty turns up %s" % [seen.keys()])

static func shift(sd: int, set_up := Callable(), brain := Callable()) -> KitchenRules:
	var k := KitchenRules.new(sd)
	k.ramp = Tune.shift_ramp(10)
	if set_up.is_valid():
		set_up.call(k)
	var cool := 0.0
	while not k.done():
		var i: Dictionary = brain.call(k) if brain.is_valid() else Bots.kitchen(k)
		k.step(1 / 60.0, i.move)
		cool -= 1 / 60.0
		if i.use and cool <= 0:
			k.interact()
			cool = .12
	return k

## Every order in every kind of shift can still be served, and each goal can be met by playing normally.
static func shifts(check: Callable) -> void:
	for kind in [["incident", "staff_callout"], ["incident", "catering_rush"], ["duty", "prep"], ["duty", "grill"], ["duty", "expo"], ["duty", "closing"]]:
		var met := 0
		var lost := 0
		var asked := 0
		for sd in 12:
			var k := shift(sd * 7 + 1, func(k): k.set(kind[0], kind[1]))
			lost += k.missed
			asked += k.ticket_serial
			met += int(k.incident_goal_met if kind[0] == "incident" else k.duty_goal_met())
		check.call(lost * 10 <= asked, "%s: a steady cook serves nine in ten (%d of %d walked)" % [kind[1], lost, asked])
		check.call(met >= (6 if kind[1] in ["prep", "closing"] else 11), "%s: and meets its goal by playing the shift (%d of 12)" % [kind[1], met])
	var plain := shift(5)
	var rush := shift(5, func(k): k.incident = "catering_rush")
	check.call(rush.catering_issued == Tune.SQUEEZE and plain.catering_issued == 0, "catering fills places in the usual rush, it adds none")

static func equipment(check: Callable) -> void:
	for id in ["grill", "fryer"]:
		var k := KitchenRules.new(3)
		k.equipment_reset = id
		k.step(5.0)
		check.call(k.time == 0.0 and k.tickets.is_empty(), "%s: no customer is on the clock until it's reset" % id)
		k.chef = k._reach_point(k.stations[id].pos)
		check.call(k.hint() == "RESET " + id.to_upper() and k.interact() == "reset:" + id and k.reset_completed == id, "%s: one USE at the station resets it" % id)
		k.step(.1)
		check.call(k.time > 0 and k.tickets.size() == 1, "%s: then the shift starts" % id)

## The new cook does what the card says, on the board and on the pans, and no more.
static func helper(check: Callable) -> void:
	var k := KitchenRules.new(3)
	k.helper = "board"
	k.helper_chop = Career.chop_time(0)
	k.stations.board.item = "lettuce_raw"
	k.step(Career.chop_time(0) - .5)
	var before: String = k.stations.board.item
	k.step(.6)
	check.call(before == "lettuce_raw" and k.stations.board.item == "lettuce", "the new cook chops a head in %.0f s with nobody tapping" % Career.chop_time(0))
	check.call(Career.chop_time(Tune.HELPER_TRAINED) < Career.chop_time(0), "and faster once they're trained (%.0f s)" % Career.chop_time(Tune.HELPER_TRAINED))
	for id in ["grill", "fryer"]:
		k = KitchenRules.new(3)
		k.helper = "pans"
		k.stations[id].item = "patty_raw" if id == "grill" else "fries_raw"
		for i in 40:
			k.step(1.0)
		check.call(k.burnt == 0 and k.cook_state(id).phase == "ready", "%s: cooked on time and never burnt with them watching" % id)
		k = KitchenRules.new(3)
		k.stations[id].item = "patty_raw" if id == "grill" else "fries_raw"
		for i in 40:
			k.step(1.0)
		check.call(k.burnt == 1, "%s: without them it burns as it always did" % id)
	check.call(Career.help_cut("", 0) == 1.0 and Career.help_cut("pans", 0) < 1.0 and Career.help_cut("pans", Tune.HELPER_TRAINED) == 1.0, "they cost tips only while they're learning")

static func work(g, grade := "B", served := 8, guest := "", lead := {}) -> Dictionary:
	g.set_slot("shift")
	return g.get_paid(grade, 0.0, served, guest, lead)

static func regular(check: Callable) -> void:
	var g = game("regular")
	var day := 3
	while not KitchenRules.scheduled_regular(day, g.run_seed):
		day += 1
	g.debug_jump(day)
	var cash: float = g.cash
	var p := work(g, "B", 8, "served")
	check.call(is_equal_approx(g.cash - cash, p.wage + p.tips) and g.regular_history == [{"day": day, "favorite_served": true}], "a regular's visit is written down once, with that day's pay")
	var paid: float = g.cash
	check.call(work(g, "A+", 9, "served").is_empty() and g.cash == paid and g.regular_history.size() == 1, "settling the same shift twice pays nothing and writes nothing")
	check.call(g.load_game() and g.regular_history == [{"day": day, "favorite_served": true}] and g.resume_target() == "after_shift", "and it survives closing the game")
	g.delete_save()
	g.free()
	var k := shift(9, func(k): k.regular_scheduled = true)
	check.call(k.regular_result == "served", "the regular's burger is the first ticket, and a steady cook gets it out")
	k = shift(9, func(k): k.regular_scheduled = true, func(_k): return {"move": Vector2.ZERO, "use": false})
	check.call(k.regular_result == "visited", "ignored, he was only in")

## Work, rest or family: one choice, saved, and tonight's bills still come.
static func day_off(check: Callable) -> void:
	var g = game("day_off")
	var free := []
	for sd in range(1, 40):
		g.new_game()
		g.run_seed = sd
		for day in range(1, 60):
			g.day = day
			g.slot = "morning"
			g.cash = 200.0
			g.twist_day = day
			g.done_today = ["rotation:bus_stop"]
			if g.can_take_day_off():
				free.append([sd, day])
	check.call(free.size() > 40 and free.all(func(at): return at[1] > 2 and (at[1] - 3) % 7 == 5), "the day off is one set weekday, never in the first two days (%d of them in 39 runs)" % free.size())
	for choice in ["rest", "family"]:
		g.new_game()
		g.run_seed = free[0][0]
		g.debug_jump(free[0][1])
		g.cash = 200.0
		g.twist_day = g.day
		var had := [g.bond, g.family, g.cash, g.fund, g.career_progress]
		check.call(g.can_take_day_off() and g.take_day_off(choice), "%s: taken" % choice)
		check.call(g.slot == "night" and g.cash == had[2] and g.fund == had[3] and g.career_progress == had[4]
			and [g.bond - had[0], g.family - had[1]] == ([Tune.DAY_OFF_GAIN, 0] if choice == "rest" else [0, Tune.DAY_OFF_GAIN]), "%s: more than an evening gives, no pay, straight on to the night" % choice)
		check.call(not g.take_day_off(choice) and g.load_game() and g.slot == "night" and not g.can_take_day_off(), "%s: once, and closing the game doesn't give it back" % choice)
		var due: float = g.bills_total() + g.owed
		var before: float = g.cash
		var s: Dictionary = g.end_day()
		check.call(is_equal_approx(s.paid, due) and is_equal_approx(g.cash, before - due), "%s: the bills are paid once" % choice)
		var fight: String = g.day_plan().after_shift
		check.call(not takes_turns() or g.done_today.size() == 1 and g.done_today[0].begins_with("rotation:") and not g.done_today[0].ends_with(fight), "%s: and tomorrow's walk home still isn't the one that was due today" % choice)
	g.new_game()
	g.run_seed = free[0][0]
	g.debug_jump(free[0][1])
	g.twist_day = g.day
	g.pending_moments = [100]
	var waits: bool = not g.can_take_day_off()
	g.photo_failed = [100]
	check.call(waits and g.can_take_day_off(), "a milestone comes before the day off, but a photo that won't save doesn't hide it for good")
	g.pending_moments = []
	g.photo_failed = []
	g.cash = 1.0
	check.call(g.can_take_day_off() and g.day_off_short() > 0 and g.take_day_off("rest"), "somebody who put it all in the jar can still take the day, and is told what tonight will be short")
	var short: float = g.end_day().owed
	check.call(is_equal_approx(short, g.owed) and short > 0 and g.load_game() and is_equal_approx(g.owed, short), "what he couldn't cover carries over, as it always has")
	for i in 2:
		g.start_day()
		g.start_shift()
		g.get_paid("B", 0.0, 6)
		g.end_day()
	check.call(g.owed == 0.0, "and it's gone after two ordinary shifts at the latest")
	g.delete_save()
	g.free()

static func street(check: Callable) -> void:
	var seasons := {}
	for day in range(3, 15):
		seasons[Places.street_dressing(day)] = true
	check.call(Places.street_dressing(1) == "" and Places.street_dressing(2) == "" and seasons.has_all(["", "summer", "winter"]), "downtown changes with the season, after the opening days %s" % [seasons.keys()])

static func fight(kind: String, id: String, who: Bots.Person, sd: int, day := 12, losses := 0) -> FightRules:
	var e := Encounters.vary(Encounters.get_fight(id, false, day), id, kind)
	var f := FightRules.new(e.foes, e.weapons, 14, sd * 31 + day, ["counter"], false, 1.0 + day / Tune.CALENDAR_HARDER, [],
		{"day": day, "ramp": Tune.fight_ramp(day), "tough": Tune.tough(day), "mode": e.get("mode", ""), "ease": Tune.ease(losses)})
	while f.result == "" and f.time < 150:
		var i: Dictionary = who.fight(f) if who else {"move": Vector2.ZERO, "action": ""}
		match i.action:
			"light": f.light()
			"heavy": f.heavy()
			"dodge": f.dodge(i.move)
			"grab": f.grab()
			"finisher": f.finisher()
		f.step(1 / 60.0, i.move)
		f.events = []
	return f

## The walk home isn't always a brawl, and the other kinds are really won and lost their own way.
static func other_fights(check: Callable) -> void:
	var same := []
	var plain := true
	var kinds := {}
	for sd in range(1, 40):
		var last := []
		for day in range(1, 60):
			var id: String = Encounters.plan(day, sd).after_shift
			var now := [id, Encounters.variant(id, day, sd)]
			if day < 5 and now[1] != "":
				plain = false
			if day >= 6 and (now == last or now[1] == last[1]):
				same.append([sd, day])
			kinds["%s %s" % now] = true
			last = now
	check.call(plain and same.is_empty(), "the first four walks home are the brawls they were, then the kind changes every night %s" % [same.slice(0, 3)])
	check.call(kinds.size() == 6, "six different walks home %s" % [kinds.keys()])
	for id in ["bus_stop", "dine_dash"]:
		var stock: Dictionary = Encounters.get_fight(id, false, 12).duplicate(true)
		for kind in ["talk", "walk"]:
			var won := 0
			var brawl := 0
			var eased := 0
			var secs := 0.0
			var hurt := 0.0
			var made_it := 0
			for sd in 12:
				var f := fight(kind, id, Bots.Person.new("average", sd), sd)
				won += int(f.result == "win")
				secs += f.time / 12
				made_it += int(kind == "walk" and f.result == "win" and f.alive_foes() > 0)
				if kind == "talk":
					hurt += f.foes.reduce(func(t, fo): return t + fo.max - fo.hp, 0.0)
				brawl += int(fight("", id, Bots.Person.new("average", sd), sd).result == "win")
				eased += int(fight(kind, id, Bots.Person.new("sloppy", sd), sd, 12, 3).result == "win")
			check.call(won >= brawl - 2 and secs < 25, "%s, %s: an average player wins %d of 12 (the brawl: %d), in %.0f s" % [id, kind, won, brawl, secs])
			check.call(eased >= 6, "%s, %s: a sloppy one who keeps losing gets there too (%d of 12)" % [id, kind, eased])
			if kind == "walk":
				check.call(made_it >= 6, "%s, walk: making the bus is what won it (%d of 12)" % [id, made_it])
			if kind == "talk":
				check.call(hurt == 0.0, "%s, talk: nobody was hit to get there" % id)
			check.call(fight(kind, id, null, 4).result == "lose", "%s, %s: standing there loses it" % [id, kind])
		check.call(Encounters.get_fight(id, false, 12) == stock, "%s: the brawl itself is untouched" % id)
	var f := FightRules.new([{"name": "A", "model": "a", "pos": Vector2(1, 0), "hp": 50.0}], [], 0, 1, [], false, 1.0, [], {"mode": "talk"})
	check.call(not f.light() and f.light_name() == "TALK" and not f.heavy() and f.duff.state == "idle", "too far off to hear him, and HEAVY does nothing: this isn't that kind of fight")
	f.duff.pos = Vector2(-1.5, 0)
	f.foes[0].cool = 99.0
	check.call(f.light() and f.duff.state == "talk", "close up, he talks")
	f.step(.5)
	f._hurt_duff(0)
	f.step(Tune.TALK_TIME)
	check.call(f.temper == 100.0, "a hit before he's finished and it didn't count")
	f.duff.state = "idle"
	f.duff.iframe = 0.0
	f.light()
	for i in 70:
		f.step(1 / 60.0)
	check.call(f.temper == 100.0 - Tune.TALK_CALMS, "a whole sentence takes %.0f off their temper" % Tune.TALK_CALMS)
	hands_down(check)
	f = FightRules.new([{"name": "A", "model": "a", "pos": Vector2(6, 3), "hp": 50.0}], [], 0, 1, [], false, 1.0, [], {"mode": "walk"})
	f.foes[0].state = "down"
	f.foes[0].t = 99.0
	while f.result == "" and f.time < 30:
		f.step(1 / 60.0)
	check.call(f.result == "win" and f.ward.pos.x >= Tune.WALK_TO, "with the way clear they walk the whole street in %.0f s" % f.time)
	f = fight("walk", "bus_stop", null, 2)
	check.call(f.result == "lose", "standing still, he loses them")
	f = FightRules.new([{"name": "A", "model": "a", "pos": Vector2(1, 0), "hp": 5.0}], [], 0, 1, [], false, 1.0, [], {"mode": "walk"})
	f._damage(0, 99.0, "hurt")
	check.call(f.foes[0].state == "down" and f.foes[0].hp > 0, "a man who's had enough sits down")
	f.foes[0].t = .01
	f.step(.02)
	check.call(f.foes[0].state != "down" and f.result == "", "and gets back up: the crowd never just runs out")
	f = FightRules.new([{"name": "A", "model": "a", "pos": Tune.WALK_FROM + Vector2(1.0, 0), "hp": 50.0}, {"name": "C", "model": "a", "pos": Tune.WALK_FROM + Vector2(1.6, .2), "hp": 50.0}, {"name": "B", "model": "a", "pos": Tune.WALK_FROM + Vector2(1.0, .9), "hp": 50.0}], [], 0, 1, [], false, 1.0, [], {"mode": "walk"})
	f.duff.pos = Vector2(6, 3)
	while f.result == "" and f.time < 60:
		f.step(1 / 60.0)
	check.call(f.result == "lose" and f.duff.hp > 0, "left alone with three of them in the way, they don't make it")
	f = last_step(true)
	check.call(f.ward.hp == 0 and f.result == "lose" and f.events.has("lose") and not f.events.has("win") and f.ward.pos.x < Tune.WALK_TO, "WALK: the hit that finishes them on the last step is a loss, and they don't take that step (%s at %.3f)" % [f.result, f.ward.pos.x])
	f = last_step(false)
	check.call(f.result == "win" and f.ward.hp == 1.0, "WALK: the same last step with nobody swinging gets them home")
	f = last_step(false)
	f.result = ""
	f.duff.hp = 0.0
	f.duff.state = "down"
	f.step(1 / 60.0)
	check.call(f.result == "lose", "WALK: and if it's Duff who's down as they arrive, that's a loss too")
	var g = game("fights")
	g.debug_jump(7)
	g.set_slot("shift")
	g.get_paid("B", 0.0, 8)
	var id: String = g.day_plan().after_shift
	var cash: float = g.cash
	g.fight_over(true, id)
	check.call(g.load_game() and g.done_today.count("fight:" + id) == 1 and g.cash == cash and g.day_plan().after_shift == id, "whichever kind it was, it settles as that night's walk home: once, and a win costs nothing")
	g.end_day()
	check.call(not takes_turns() or g.day_plan().after_shift != id, "and tomorrow is the other place")
	g.debug_jump(5)
	g.set_slot("shift")
	g.get_paid("B", 0.0, 8)
	if g.can_leave_bus_stop():
		cash = g.cash
		check.call(g.leave_bus_stop() and not g.leave_bus_stop() and g.cash == cash and g.load_game() and not g.can_leave_bus_stop(), "leaving the bus stop brawl counts once and costs nothing")
	g.delete_save()
	g.free()

## TALK IT OUT: no button, shown or not, lays a hand on anybody, however long it goes and whatever he's picked up on the way.
static func hands_down(check: Callable) -> void:
	var f := FightRules.new([{"name": "A", "model": "a", "pos": Vector2(1, 0), "hp": 50.0}], [{"kind": "lid", "pos": Vector2.ZERO}], 14, 1, ["counter"], true, 1.0, [], {"mode": "talk"})
	f.duff.pos = Vector2.ZERO
	f.duff.heat = 100.0
	f.duff.tag = 100.0
	check.call(f.finisher_target() == -1 and not f.finisher() and f.foes[0].state != "held" and f.duff.heat == 100.0, "TALK: a full heat meter is no FINISH, from the button or the F key")
	check.call(not f.grab() and f.duff.weapon.is_empty() and not f.can_tag() and not f.tag_in(), "TALK: nothing to pick up and nobody to tag in")
	var touched := []
	var hot := 0
	for id in ["bus_stop", "dine_dash"]:
		for sd in 12:
			var e := Encounters.vary(Encounters.get_fight(id, false, 30), id, "talk")
			f = FightRules.new(e.foes, e.weapons, 14, sd, ["counter"], false, 1.0, ["thick_skin", "champ_belt", "hand_wraps"], {"day": 30, "ramp": Tune.fight_ramp(30), "mode": "talk", "ease": Tune.ease(3), "hp": 200.0})
			while f.result == "" and f.time < 60:  # he stands there and takes it, pressing everything but TALK
				hot += int(f.duff.heat >= 100.0 and f.duff.hp > 0)
				f.finisher()
				f.heavy()
				f.grab()
				f.tag_in()
				f.step(1 / 60.0)
			if f.foes.any(func(fo): return fo.hp < fo.max or fo.state in ["ko", "held", "down"]):
				touched.append([id, sd])
	check.call(hot > 0 and touched.is_empty(), "TALK: 24 fights of every other button at full heat, and nobody is touched (%d of 24 were)" % touched.size())
	f = FightRules.new([{"name": "A", "model": "a", "pos": Vector2(1, 0), "hp": 50.0}], [], 0, 1, [], false, 1.0, [], {"mode": "talk"})
	f.temper = 0.0
	f.duff.hp = 0.0
	f.duff.state = "down"
	f.step(1 / 60.0)
	check.call(f.result == "lose", "TALK: the last calm word and the last punch together is still a loss")
	for kind in ["", "walk"]:  # and where fists are allowed, so is this
		f = FightRules.new([{"name": "A", "model": "a", "pos": Vector2(1, 0), "hp": 50.0}], [], 0, 1, [], false, 1.0, [], {"mode": kind})
		f.duff.pos = Vector2.ZERO
		f.duff.heat = 100.0
		check.call(f.finisher() and f.foes[0].state == "held", "%s: FINISH works as it did" % ("brawl" if kind == "" else kind))

## Codex's case: The Intern a step from the bus with one hit left in them, and a man behind already swinging.
static func last_step(hit: bool) -> FightRules:
	var f := FightRules.new([{"name": "A", "model": "a", "pos": Vector2(Tune.WALK_TO - .6, Tune.WALK_FROM.y), "hp": 50.0}], [], 0, 1, [], false, 1.0, [], {"mode": "walk"})
	f.duff.pos = Vector2(-4, 3)
	f.ward.pos = Vector2(Tune.WALK_TO - .01, Tune.WALK_FROM.y)
	f.ward.hp = 1.0
	f.foes[0].state = "windup" if hit else "down"
	f.foes[0].t = .001 if hit else 9.0
	f.foes[0]["wind"] = .5
	f.foes[0]["on_ward"] = true
	f.step(1 / 60.0)
	return f

static func career(check: Callable) -> void:
	var g = game("career")
	var at := []
	for day in range(1, 40):
		g.day = day
		g.done_today = []
		work(g, "B")
		at.append(g.career_progress)
	check.call(at.slice(0, 5) == [0, 0, 1, 2, 3], "the opening days don't count, then one step a shift %s" % [at.slice(0, 6)])
	check.call(at.find(Career.TRAINER) + 1 == 8 and at.find(Career.LEAD) + 1 == 14 and at.max() == Career.LEAD, "a B cook trains someone from day 9 and runs shifts from day 15, and it stops there")
	var words := {}
	for i in Career.LEAD + 1:
		g.career_progress = i
		words[g.career_summary()] = true
	check.call(words.size() == Career.LEAD + 1, "the phone says something new at every step")
	g.new_game()
	g.debug_jump(3)
	work(g, "F")
	g.done_today = []
	work(g, "F")
	check.call(g.career_progress == 1, "an F after the first service moves nothing, and takes nothing away")
	while g.today().id != "normal":
		g.run_seed += 1  # nothing else touching the tips
	g.career_progress = Career.TRUSTED
	g.done_today = []
	work(g, "D")
	check.call(g.career_progress == Career.TRUSTED, "past Sonny's trust it takes a C")
	g.done_today = []
	var p := work(g, "A", 9, "", {"tips": .85, "helper": "board"})
	check.call(g.career_progress == Career.TRUSTED + 1 and g.cook_trained == 1 and p.tips == roundf(Tune.TIPS["A"] * .85) and is_equal_approx(p.wage, Economy.pay("A").wage), "the new cook costs tips, never wage, and learns from it")
	work(g, "A", 9, "", {"tips": 1.35, "helper": "board"})
	check.call(g.cook_trained == 1 and g.career_progress == Career.TRUSTED + 1, "asking again for the same shift teaches nobody and promotes nobody")
	check.call(g.load_game() and g.cook_trained == 1 and g.career_progress == Career.TRUSTED + 1, "closing the game keeps both")
	var d: Dictionary = g.to_dict()
	d.career_progress = 999
	d.cook_trained = -4
	g.from_dict(d)
	check.call(g.career_progress == Career.LEAD and g.cook_trained == 0, "nonsense in a save is brought back in range")
	check.call(g.lines.drafts.ok == true and ["talk", "fights/bus_stop_talk", "fights/bus_stop_walk", "fights/dine_dash_talk", "fights/dine_dash_walk", "ends/talk", "ends/walk", "ends/walk_lost"].all(func(key): return g.draft(key) != ""), "every walk home has its own words, the ones Duff said yes to")
	g.lines.drafts.ok = false
	check.call(g.draft("ends/talk") == "", "with ok off, the screens go back to plain words")
	g.delete_save()
	g.free()

## A month on a sloppy cook's pay, and on a good one's, taking every day off there is: the bills always get paid.
static func month(check: Callable) -> void:
	var short := []
	var off := 0
	for sd in range(1, 31):
		for grade in ["D", "B"]:
			var g = game("month")
			g.run_seed = sd
			var was_owed := 0.0
			for i in 30:
				g.start_day()
				if g.can_take_day_off():
					g.take_day_off("rest" if i % 2 else "family")
					off += 1
				else:
					g.start_shift()
					g.get_paid(grade, 0.0, 6, "visited" if KitchenRules.scheduled_regular(g.day, sd) else "", {"tips": .75 * .85, "helper": "pans"} if i > 14 else {})
				var s: Dictionary = g.end_day()
				if s.owed > 0 and was_owed > 0:
					short.append([sd, grade, g.day, s.owed])
				was_owed = s.owed
			g.delete_save()
			g.free()
	check.call(short.is_empty() and off > 30, "30 runs of 30 days, days off taken (%d) and the worst calls made: nobody owes two nights running %s" % [off, short.slice(0, 3)])
