class_name Texts
## What's in Duffphone's Messages, as rules. Game.texts remembers when a text came and which reply went back
## ({"day", "reply", "on" = the day he replied}); the words stay in data/lines.json. One conversation so far: Brittany's.

const IDEA := "brittany_idea"

## Her text comes on an evening before her quest is open, and again each evening until he answers.
static func due(g) -> bool:
	return g.slot == "evening" and not g.quests.has("brittanys_big_idea") and not answered(g)

static func arrive(g) -> void:
	if not g.texts.has(IDEA):
		g.texts[IDEA] = {"day": g.day}
		g.save_game()  # it's in Messages from now on, even if he quits this second

## Did she text today, the first time or back?
static func today(g) -> bool:
	var t: Dictionary = g.texts.get(IDEA, {})
	return int(t.get("day", 0)) == g.day or int(t.get("on", 0)) == g.day

static func answered(g) -> bool:
	return g.texts.get(IDEA, {}).has("reply")

## Still worth answering: her replies all point at a quest that isn't open yet.
static func waiting(g) -> bool:
	return g.texts.has(IDEA) and not answered(g) and not g.quests.has("brittanys_big_idea")

static func reply(g, i: int) -> void:
	arrive(g)
	g.texts[IDEA]["on"] = g.day
	g.texts[IDEA]["reply"] = i  # her quest still opens with the jar's first $100, not with this
	g.save_game()

## The conversation, oldest first: [{"me": bool, "text": String}].
static func thread(g) -> Array:
	if not g.texts.has(IDEA):
		return []
	var out := [{"me": false, "text": _bare(g.line("brittany_text"))}]
	if answered(g):
		var r: Dictionary = g.lines.brittany_replies[int(g.texts[IDEA].reply)]
		out.append({"me": true, "text": r.say})
		out.append({"me": false, "text": _bare(r.back)})
	return out

static func _bare(s: String) -> String:
	return s.trim_prefix("BRITTANY (text): ")
