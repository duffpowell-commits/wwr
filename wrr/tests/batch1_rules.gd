extends RefCounted
## WRR closed-test batch 1. Rule-only regressions; the normal-input screen checks live in autoplay.

static func run(check: Callable) -> void:
	var zone := Tune.GRILL_ZONE
	for x in [zone.position.x, zone.get_center().x, zone.end.x]:
		for y in [zone.position.y, zone.get_center().y, zone.end.y]:
			var k := KitchenRules.new()
			k.chef = Vector2(x, y)
			k.held = "patty_raw"
			check.call(k.nearest_station() == "grill" and k.hint() == "COOK PATTY" and k.interact() == "cook:grill",
				"grill marking is usable at %s" % k.chef)
	for id in ["grill", "fryer"]:
		var k := KitchenRules.new()
		var food := "patty" if id == "grill" else "fries"
		var cook := Tune.GRILL_COOK if id == "grill" else Tune.FRYER_COOK
		var burn := Tune.GRILL_BURN if id == "grill" else Tune.FRYER_BURN
		k.chef = k._reach_point(k.stations["crate_" + food].pos)
		check.call(k.interact() == "grab:" + food + "_raw", "%s: grab raw from crate" % id)
		k.chef = k._reach_point(k.stations[id].pos)
		check.call(k.interact() == "cook:" + id and k.use_label() == "COOKING" and k.hint() == "",
			"%s: cooking label is disabled" % id)
		check.call(k.interact() == "" and k.held == "", "%s: pressing USE during cooking cannot take raw food" % id)
		k.step(cook / 2)
		check.call(is_equal_approx(k.cook_state(id).frac, .5), "%s: halfway cook progress" % id)
		k.step(cook / 2 + .01)
		check.call(k.cook_state(id).phase == "ready" and k.hint() == "TAKE COOKED " + food.to_upper(),
			"%s: ready state and cooked pickup agree" % id)
		k.step(burn - cook - Tune.COOK_BURN_WARNING + .01)
		check.call(k.cook_state(id).phase == "warning" and k.cook_state(id).label.begins_with("BURNS IN") and k.burnt == 0,
			"%s: explicit warning before it burns" % id)
		check.call(k.interact() == "take:" + food and k.cook_state(id).phase == "empty",
			"%s: a warned pan can still be rescued" % id)
		k.held = food + "_raw"
		k.interact()
		k.step(cook + .01)
		k.step(burn - cook + .01)
		check.call(k.cook_state(id).phase == "burnt" and k.hint() == "TAKE BURNT " + food.to_upper() and k.burnt == 1,
			"%s: burnt state and pickup agree" % id)
		check.call(k.interact() == "take:" + food + "_burnt", "%s: burnt food can be removed" % id)
	# Fryer stays accessible immediately next to the grill marking.
	var fryer := KitchenRules.new()
	fryer.chef = fryer._reach_point(fryer.stations.fryer.pos)
	fryer.held = "fries_raw"
	check.call(fryer.interact() == "cook:fryer", "marked grill does not steal the fryer's working position")
	for day in [1, 2, 3, 4, 100]:
		var mult := 1.5 if day <= 2 else 1.0
		var d := DrillRules.new(5, 1, day)
		d.step(1.0)
		d.step(Tune.DRILL_WINDOW * 1.25)
		var alive := not d.done()
		check.call(is_equal_approx(d.window, Tune.DRILL_WINDOW * mult) and alive == (day <= 2),
			"day %d: drill is %.3fs, and prompt expiry follows the actual window" % [day, d.window])
		if alive:
			check.call(d.press(d.current()) == "hit", "day %d: a press beyond the old window succeeds" % day)
		var f := FightRules.new([{"name": "TEST", "model": "test", "pos": Vector2(4, 0), "hp": 40.0}], [], 0, 1, [], false, 1.0, [],
			{"day": day, "ramp": Tune.fight_ramp(day)})
		f._wind_up(0, .01)
		f.step(.02)  # real missed swing and transition into the yellow-ring state
		var base := Tune.FOE_STRIKE_TIME + lerpf(Tune.OPEN_TIME, Tune.RAMP_OPEN, f.ramp)
		check.call(f.is_open(f.foes[0]) and is_equal_approx(float(f.foes[0].t), base * mult),
			"day %d: missed strike exposes yellow ring for %.3fs (base %.3fs)" % [day, f.foes[0].t, base])
		f.step(base * 1.25)
		check.call(f.is_open(f.foes[0]) == (day <= 2), "day %d: actual yellow-ring expiry" % day)
	var early := Encounters.get_fight("dine_dash", false, 2)
	var later := Encounters.get_fight("dine_dash", false, 3)
	check.call(early.foes.size() == 3 and later.foes.size() == 5 and Encounters.get_fight("dine_dash").foes.size() == 5,
		"first day-2 Dine and Dash has three foes; later and default rosters stay five")
	check.call(early.foes == later.foes.slice(0, 3) and early.weapons == later.weapons,
		"first Dine and Dash preserves the first three foes and both weapons")
