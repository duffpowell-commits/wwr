class_name Glitch
## The helper in Duffphone, as rules (no nodes). Works offline and says only what the save shows: every number in a line is
## worked out here from the game, never made up. No line twice running, and no quest given away.
## The words are in data/lines.json "glitch" (Duff, Dec 22: "Keep Glitch's lines").

## Every line that's true right now: [[id, text]], the most pressing first.
static func true_lines(g) -> Array:
	var out := []
	var due: float = g.bills_total() + g.owed
	var paid: bool = g.done_today.has("paid")
	if Texts.waiting(g):
		out.append(_line(g, "text"))
	if g.cash < due:
		out.append(_line(g, "short", [Economy.money(due), Economy.money(g.cash)]))
	if g.losses > 0:
		out.append(_line(g, "loss"))
	if paid and g.last_grade == "A+":
		out.append(_line(g, "a_plus"))
	if paid and g.last_pay >= 0 and not g.perks.has("no_rent"):  # what he was paid, whatever a raise has done to his wage since
		out.append(_line(g, "paid", [Economy.money(g.last_pay)]))
	if Texts.today(g):
		if not Texts.waiting(g):  # answered, but she did text
			out.append(_line(g, "text"))
	elif g.cash >= due and not Texts.waiting(g):
		out.append(_line(g, "quiet"))
	return out

static func _line(g, id: String, facts := []) -> Array:
	var words: String = g.line("glitch/" + id)
	return [id, words % facts if not facts.is_empty() else words]

## The next thing to say after `last` (an id, "" at first): the following true line, round and round.
static func next(g, last := "") -> Array:
	var lines := true_lines(g)
	for i in lines.size():
		if lines[i][0] == last:
			return lines[(i + 1) % lines.size()]
	return lines[0]
