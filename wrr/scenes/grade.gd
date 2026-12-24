extends Node3D
## Closing time: Sonny's grade for the night.

var main: Node
var data := {}
var ui: Control

func _ready() -> void:
	GymSet.build(self)
	var duff := Art.duff(self, Game.level(), 3.0)
	duff.position = Vector3(-2.15, GymSet.FLOOR, .3)
	duff.face(PI + .35)
	var sonny := Art.actor(self, "sonny", 3.0)
	sonny.position = Vector3(-3.35, GymSet.FLOOR, -.6)
	sonny.face(PI + .6)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0, 1.8, 5.6)
	add_child(cam)
	cam.look_at(Vector3(0, 1.4, 0))
	ui = Ui.layer(self)
	ui.set_meta("dim", .12)
	Game.music("mus_edm_home")
	await Kept.wait(self)  # calling it a night is saved on the way here
	if not is_inside_tree():
		return
	var s := Night.score(Game.night)
	var g := Night.grade(s)
	Game.sfx("win" if g in ["A+", "A", "B"] else "sting_ko")
	if g.begins_with("A"):
		duff.strike("toss", 1.4)
	var won: int = Game.night.rounds.filter(func(r): return r.won).size()
	var body := "%s\n\nRushes %s · Pads %d of %d\nFights won: %d of %d\n%s" % [Game.line("grade/" + g),
		" ".join(Game.night.rounds.map(func(r): return r.rush)), Game.night.rounds.reduce(func(n, r): return n + r.pads, 0), Night.PADS * Night.ROUNDS,
		won, Night.ROUNDS, "The Expo: down" + ("" if int(Game.night.boss_tries) <= 1 else " on go %d" % int(Game.night.boss_tries)) if Game.night.boss_won else "The Expo: still calling tickets"]
	if s >= int(Game.night.best.score) and int(Game.night.best.score) > 0:
		body += "\nBest night yet."
	var card := Ui.card(ui, "THE NIGHT: " + g, body, [["ANOTHER NIGHT", func():
		Game.new_night()
		main.night_goes_on(), Ui.RED], ["LOCK UP", func():
		Game.clock_out()
		main.goto("title"), Ui.TEAL]], Ui.GREEN.darkened(.2) if g.begins_with("A") else Ui.RED, "none")
	card.position.x += ui.size.x * .16
