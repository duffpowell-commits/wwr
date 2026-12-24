extends SceneTree
## How each kind of player does in the kitchen and in the everyday fights as the calendar gets harder. Rules only, no
## screens. godot --headless --path . --script tools/late_game.gd
const Bots = preload("res://tools/bots.gd")
const FIGHTS := ["bus_stop", "bus_seat", "dine_dash", "porch_pirate"]
const PERKS := ["hand_wraps", "good_shoes", "champ_belt", "full_night"]

func _init() -> void:
	for kind in ["machine", "average", "sloppy"]:
		var grades := {}
		for sd in 24:
			var k := KitchenRules.new(sd * 7919 + 3)
			var who = null if kind == "machine" else Bots.Person.new(kind, sd)
			var cool := 0.0
			while not k.done():
				var i: Dictionary = Bots.kitchen(k) if who == null else who.kitchen(k)
				k.step(1.0 / 60, i.move)
				cool -= 1.0 / 60
				if i.use and cool <= 0:
					k.interact()
					cool = .12
			grades[k.grade()] = int(grades.get(k.grade(), 0)) + 1
		print("KITCHEN %-8s %s" % [kind, grades])
	for day in [3, 10, 30, 60, 120, 200]:
		for kind in ["machine", "average", "sloppy"]:
			var wins := 0
			var n := 0
			var hp := 0.0
			var secs := 0.0
			for id in FIGHTS:
				var e := Encounters.get_fight(id)
				for sd in 8:
					var f := FightRules.new(e.foes, e.weapons, day * 2, sd * 31 + day, ["counter", "haymaker", "sweep"] if day > 5 else ["counter"],
						id == "porch_pirate", 1.0 + minf(day, Tune.CALENDAR_HARDER) / Tune.CALENDAR_HARDER, PERKS if day >= 30 else [])
					var who = null if kind == "machine" else Bots.Person.new(kind, sd)
					while f.result == "" and f.time < 240:
						var i: Dictionary = Bots.fight(f) if who == null else who.fight(f)
						match i.action:
							"light": f.light()
							"heavy": f.heavy()
							"dodge": f.dodge(i.move)
							"grab": f.grab()
							"finisher": f.finisher()
							"tag": f.tag_in()
						f.step(1.0 / 60, i.move)
						f.take_events()
					n += 1
					wins += int(f.result == "win")
					hp += f.duff.hp
					secs += f.time
			print("FIGHT day %3d %-8s wins %3d%%  health left %3.0f  %4.0f s each" % [day, kind, 100 * wins / n, hp / n, secs / n])
	quit()
