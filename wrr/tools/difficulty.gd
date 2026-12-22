extends SceneTree
## How hard a day is, all through the calendar, for the made-up average and sloppy players, with and without a day of help
## from home. Compare rows and columns with each other, not with real people.
## godot --headless --path . --script tools/difficulty.gd [-- --seeds=10 --flat --only=fights|quests|shifts]   (--flat = as it was before the climb)
const Bots = preload("res://tools/bots.gd")
const DAYS := [[1, 0], [3, 7], [8, 26], [15, 50], [30, 110], [60, 228], [120, 410], [200, 650]]  ## day, Strength by then (whole_run)
const QUESTS := {15: ["league_3", "coupon_queen", "scheme_brawl"], 30: ["gent_managers", "inspector_boss", "landlord_lobby"], 60: ["landlord_boss", "league_title", "gent_ceo", "gig_boss"]}  ## about when they come up
const FIGHTS := ["bus_stop", "bus_seat", "dine_dash", "porch_pirate"]

func _init() -> void:
	var seeds := 10
	var flat := false
	var only := ""
	var ease_by := 0.0
	var bare := false
	var kinds := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="): seeds = int(a.get_slice("=", 1))
		if a.begins_with("--kinds="): kinds = a.get_slice("=", 1).split(",")
		if a == "--flat": flat = true
		if a == "--bare": bare = true  # no help from home only
		if a.begins_with("--ease="): ease_by = float(a.get_slice("=", 1))
		if a.begins_with("--only="): only = a.get_slice("=", 1)
	for kind in (kinds if not kinds.is_empty() else ["masher", "kicker", "sloppy", "average", "good"] if only != "shifts" else ["average", "sloppy"]):
		for help in ([[], ["bag"], ["madison"], ["octavia"], ["madison", "octavia"]] if only == "" else ([[]] if bare else [[], ["madison", "octavia"]])):
			var fights := []
			var shifts := []
			for at in DAYS:
				var on := {}
				for id in help: on[id] = [1]
				var h := Buffs.total(on, 1)
				h["ease"] = ease_by
				h["tough"] = 1.0 if flat else Tune.tough(at[0])
				h["ramp"] = 0.0 if flat else (Tune.fight_ramp(at[0]) if only != "shifts" else Tune.ramp(at[0]))
				h["hearts"] = Buffs.hearts(at[0] / 2 if help.has("madison") else 0)
				var won := 0
				var left := 0.0
				var secs := 0.0
				for id in ([] if only == "shifts" else (QUESTS.get(at[0], []) if only == "quests" else FIGHTS)):
					var e := Encounters.get_fight(id)
					for sd in seeds:
						var f := FightRules.new(e.foes, e.weapons, at[1], sd * 31 + at[0], ["counter", "haymaker", "sweep"] if at[0] > 10 else (["counter"] if at[0] > 1 else []),
							e.madison, 1.0 + at[0] / Tune.CALENDAR_HARDER, ["hand_wraps", "good_shoes", "champ_belt"] if at[0] >= 30 else [], h)
						var who := Bots.Person.new(kind, sd)
						while f.result == "" and f.time < 200:
							var i: Dictionary = who.fight(f)
							match i.action:
								"light": f.light()
								"heavy": f.heavy()
								"dodge": f.dodge(i.move)
								"grab": f.grab()
								"finisher": f.finisher()
								"tag": f.tag_in()
							f.step(1 / 60.0, i.move)
							f.take_events()
						won += int(f.result == "win")
						left += maxf(0, f.duff.hp) / f.max_hp
						secs += f.time
				var n := maxi(1, (QUESTS.get(at[0], []) if only == "quests" else FIGHTS).size() * seeds)
				fights.append("%3d%% %2d%% %2ds" % [won * 100 / n, left * 100 / n, secs / n])
				var served := 0.0
				var tips := 0.0
				for sd in (seeds * 2 if only in ["", "shifts"] else 0):
					var k := KitchenRules.new(sd * 7919 + at[0])
					k.ramp = h.ramp
					k.patience_mult = h.patience
					var who := Bots.Person.new(kind, sd)
					var cool := 0.0
					while not k.done():
						var i: Dictionary = who.kitchen(k)
						k.step(1 / 60.0, i.move)
						cool -= 1 / 60.0
						if i.use and cool <= 0:
							k.interact()
							cool = .12
					served += float(k.served) / maxi(1, k.served + k.missed)
					tips += Tune.TIPS[k.grade()] * h.tips
				shifts.append("%3d%% $%2d   " % [served * 100 / (seeds * 2), tips / (seeds * 2)])
			var name := "+".join(help) if not help.is_empty() else "no help"
			if only != "shifts": print("DIFF %-8s %-16s fights won, health left, length | %s" % [kind, name, " | ".join(fights)])
			if only in ["", "shifts"]: print("DIFF %-8s %-16s customers served, tips         | %s" % [kind, name, " | ".join(shifts)])
	print("DIFF days %s" % [DAYS.map(func(d): return d[0])])
	print("DIFF bills %s" % [DAYS.map(func(d): return Economy.bills_total(d[0]))])
	quit()
