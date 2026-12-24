extends SceneTree
## Plays the night's fights many times with people who aren't perfect, and says who wins and how long it takes.
## godot --headless --path . --script tools/balance.gd [-- games]
const Bots = preload("res://tools/bots.gd")

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var games := int(a[0]) if a.size() > 0 else 60
	for kind in Bots.Person.KINDS:
		var row := []
		for r in 4:
			var won := 0
			var secs := 0.0
			var hp := 0.0
			for g in games:
				var f := make(r, g, "B" if kind != "masher" else "C")
				play(f, Bots.Person.new(kind, g * 17 + r))
				won += int(f.result == "win")
				secs += f.time
				hp += f.duff.hp / f.max_hp
			row.append("%s %3d%% %3.0fs %2.0f%%hp" % [["R1", "R2", "R3", "EXPO"][r], 100 * won / games, secs / games, 100 * hp / games])
		for tries in [1, 2, 3]:  # and the last man, once he's already won that many
			var won := 0
			for g in games:
				won += int(play(make(3, g, "A", tries), Bots.Person.new(kind, g * 17 + 3)).result == "win")
			row.append("go %d %3d%%" % [tries + 1, 100 * won / games])
		print("%-10s %s" % [kind, "   ".join(row)])
	quit()

static func play(f: FightRules, h) -> FightRules:
	while f.result == "" and f.time < 300:
		var b: Dictionary = h.fight(f)
		match b.action:
			"light": f.light()
			"heavy": f.heavy()
			"dodge": f.dodge(b.move)
			"grab": f.grab()
			"finisher": f.finisher()
		f.step(1.0 / 60, b.move)
		f.take_events()
	return f

static func make(r: int, g: int, rush: String, tries := 0) -> FightRules:
	var enc := Encounters.get_fight(r)
	var s := Night.shape(r)
	var help := {"hp": Night.HP[rush if r < 3 else "A"], "heat": Night.PAD_HEAT * 5 if r < 3 else 0.0, "pace": s.pace, "ramp": Tune.FIGHT_RAMP[r], "ease": Tune.ease(tries)}
	var moves := Moves.LIST.slice(0, mini(r + 1, 3)).map(func(m): return m.id)
	return (ExpoRules if r == 3 else FightRules).new(enc.foes, enc.weapons, s.strength, g * 101 + 7, moves, help)
