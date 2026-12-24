extends Control
## One step of a quest: its pages, a choice if it has one, a fight if it has one, then the reward.
## data: {id, phase: "start" (default) | "after_fight" | "after_cook", quest: the fight's own notes (Quests.settle)}

var main: Node
var data := {}
var root: Control
var back: Control  ## the picture behind the cards
var q: Dictionary
var step: Dictionary

func _ready() -> void:
	q = Quests.get_quest(data.id)
	step = Game.quest_step(data.id)
	back = Ui.layer(self, 0)
	var bg := ColorRect.new()
	var c: Array = Quests.district(q.district).color
	bg.color = Color(c[0], c[1], c[2]).darkened(.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(bg)  # shows only if the picture is missing
	_picture({"fight": data.enc} if data.has("enc") else {})
	root = Ui.layer(self)
	root.set_meta("dim", .20)
	Game.music("mus_edm_neighborhood")
	await get_tree().process_frame
	if data.get("phase", "start") == "after_fight":
		_after_fight()
	elif data.get("phase", "start") == "after_cook":
		_after_cook()
	else:
		_pages(_clean(step.get("pages", [])), _after_pages)

func _clean(pages: Array) -> Array:
	var out := []
	for p in pages:
		out.append({"title": p.get("title", ""), "body": str(p.get("body", ""))})
	return out

func _pages(pages: Array, then: Callable, i := 0) -> void:
	if i >= pages.size():
		then.call()
		return
	var p: Dictionary = pages[i]
	Ui.card(root, p.title, p.body, [["NEXT", func(): _pages(pages, then, i + 1)]], Ui.RED)

func _after_pages() -> void:
	if step.has("choice"):
		var buttons := []
		for o in step.choice.options:
			var cost := float(o.get("cost", 0.0))
			buttons.append([o.label, _choose.bind(o), Ui.GREEN if cost > 0 else Ui.YELLOW])
		var card := Ui.card(root, q.name, step.choice.prompt + "\n(Cash %s)" % Economy.money(Game.cash), buttons, Ui.PLUM)
		for b in card.find_children("*", "Button", true, false):
			for o in step.choice.options:
				if b.text == o.label and float(o.get("cost", 0.0)) > Game.cash:
					b.disabled = true
	elif step.has("cook"):
		main.run([
			{"scene": "kitchen", "data": {"mode": "cookoff"}},
			{"scene": "quest", "data": {"id": data.id, "phase": "after_cook"}},
		])
	elif step.has("fight"):
		_fight(step.fight, {})
	else:
		_finish(step.get("reward", {}), [])

func _choose(o: Dictionary) -> void:
	var cost := float(o.get("cost", 0.0))
	Game.cash -= cost
	if cost > 0:
		Game.note("Put in %s." % Economy.money(cost))
	var out := Quests.outcome(o, Game.run_seed * 31 + Game.day * 7 + hash(data.id))
	var reward: Dictionary = out.get("reward", {}).duplicate()
	if o.has("flag"):
		reward["flag"] = o.flag
	_outcome(out, reward)

## The picture behind the cards: this step's own, or the fight's that a choice turned into (`out` has it).
func _picture(out: Dictionary) -> void:
	Backdrops.show(back, Backdrops.for_outcome(data.id, int(Game.quest_state.get(data.id, {"step": 0}).step), step, out))

## What a choice led to: its pages in front of where it happens, then its fight or its reward.
func _outcome(out: Dictionary, reward: Dictionary) -> void:
	_picture(out)
	if out.has("fight"):  # a choice's fight ends the step win or lose
		_pages(_clean(out.get("pages", [])), func(): _fight(out.fight, reward, out))
	else:
		_finish(reward, _clean(out.get("pages", [])))

func _fight(enc_id: String, choice_reward: Dictionary, out := {}) -> void:
	var fight := {"id": data.id, "step": int(Game.quest_state.get(data.id, {"step": 0}).step), "from_choice": step.has("choice"), "reward": choice_reward, "out": out}
	main.run([
		{"scene": "street", "data": {"enc": enc_id, "quest": fight}},
		{"scene": "quest", "data": {"id": data.id, "phase": "after_fight", "enc": enc_id, "quest": fight}},
	])

func _after_cook() -> void:
	if Economy.grade_at_least(Game.last_cook_grade, step.cook.get("need", "B")):
		Ui.card(root, "THE JUDGES PICK YOU", "Grade %s. Vic would like a recount." % Game.last_cook_grade,
			[["FIGHT", func(): _fight(step.fight, {}), Ui.RED]], Ui.RED)
	else:
		Game.last_fight_won = false
		_after_fight()

## The fight's result is already saved (scenes/street.gd). A cook-off lost on the cooking has no fight to save it.
func _after_fight() -> void:
	var fight: Dictionary = data.get("quest", {"id": data.id, "step": int(Game.quest_state.get(data.id, {"step": 0}).step)})
	var lines: Array = fight.lines if fight.has("lines") else Quests.settle(Game, fight, Game.last_fight_won)
	await Kept.wait(self)  # before a word of it: a cook-off lost on the cooking has had no K.O. card to wait at
	if not is_inside_tree():
		return
	_pages(_clean(Quests.after_pages(fight, Game.last_fight_won)), _home.bind(lines))

## The step is saved first, then its last pages are shown.
func _finish(reward: Dictionary, pages: Array) -> void:
	var lines := Game.finish_step(data.id, reward)
	if Quests.done(Game, data.id):
		lines.append("QUEST COMPLETE: " + q.name)
	await Kept.wait(self)
	if is_inside_tree():
		_pages(pages, _home.bind(lines))

func _home(lines: Array) -> void:
	await Kept.wait(self)
	if not is_inside_tree():
		return
	Game.sfx("achievement" if not lines.is_empty() else "whoosh")
	var body := "\n".join(lines) if not lines.is_empty() else "Nothing for the jar tonight."
	Ui.card(root, "HEADING HOME", body, [["HOME", _go_home, Ui.TEAL]], Ui.TEAL)

func _go_home() -> void:
	Game.set_slot("night")
	main.goto("home")  # home shows any milestone moment still waiting
