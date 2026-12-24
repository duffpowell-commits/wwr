extends SceneTree
## What each time slot's day of help is worth on that day alone (not hearts, not Strength building up, not the gym's moves), played out by the average and sloppy test players: fights at three points in
## the calendar, and shifts. Made-up players: compare the rows with each other, don't read them as forecasts.
## godot --headless --path . --script tools/slot_value.gd [-- --seeds=40]
const Bots = preload("res://tools/bots.gd")

func _init() -> void:
	var seeds := 40
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="): seeds = int(a.get_slice("=", 1))
	for kind in ["average", "sloppy"]:
		print("VALUE %s" % kind)
		for id in ["nothing", "gym", "out", "bag", "madison", "octavia", "madison+octavia"]:
			var on := {}
			for part in id.split("+"):
				on[part] = [1]
			var h := Buffs.total(on, 1)
			var won := 0
			var n := 0
			var left := 0.0
			var secs := 0.0
			for at in [[4, 5, "bus_stop"], [4, 5, "dine_dash"], [30, 25, "dine_dash"], [30, 25, "coupon_queen"], [120, 30, "dine_dash"], [120, 30, "landlord_boss"]]:
				for sd in seeds:
					var e := Encounters.get_fight(at[2])
					var st: int = at[1] + (1 if id in ["gym", "bag"] else 0)
					var f := FightRules.new(e.foes, e.weapons, st, sd * 31 + at[0], ["counter", "haymaker", "sweep"] if at[0] > 5 else [], e.madison,
						1.0 + at[0] / Tune.CALENDAR_HARDER, ["hand_wraps"] if at[0] > 5 else [], h)
					var who := Bots.Person.new(kind, sd)
					while f.result == "" and f.time < 180:
						var i: Dictionary = who.fight(f)
						if i.action != "": f.call({"finisher": "finisher", "tag": "tag_in"}.get(i.action, i.action), i.move) if i.action == "dodge" else f.call({"tag": "tag_in"}.get(i.action, i.action))
						f.step(1 / 30.0, i.move)
						f.take_events()
					n += 1
					won += int(f.result == "win")
					left += maxf(0, f.duff.hp)
					secs += f.time
			var served := 0.0
			var tips := 0.0
			for sd in seeds:
				var k := KitchenRules.new(sd)
				k.patience_mult = h.patience
				var who := Bots.Person.new(kind, sd)
				var cool := 0.0
				while not k.done():
					var i: Dictionary = who.kitchen(k)
					cool -= 1 / 30.0
					if i.use and cool <= 0:
						k.interact()
						cool = .15
					k.step(1 / 30.0, i.move)
				served += float(k.served) / maxi(1, k.served + k.missed)
				tips += roundf(Tune.TIPS[k.grade()] * h.tips)
			print("VALUE   %-16s fights won %3d%%  health left %3d  %2.0f s | customers served %3d%%  tips $%.1f" % [id, won * 100 / n, left / n, secs / n, served * 100 / seeds, tips / seeds])
	quit()
