class_name Economy
## Pay, tips, bills and the college fund. Pure functions, no nodes.

const MILESTONE_REWARDS := {
	100: {
		"perk": "bus_pass",
		"perk_name": "Monthly bus pass",
		"perk_text": "The bus is free now. That's $5 a day back in the jar.",
		"quest": "brittanys_big_idea",
		"quest_name": "Brittany's Big Idea",
		"quest_text": "Brittany has a business plan. She says it's 'mostly legal'.",
		"caption": "First $100. Octavia slept through the whole photo.",
	},
}

static func pay(grade: String) -> Dictionary:
	var wage: float = Tune.WAGE * Tune.SHIFT_HOURS
	var tips: float = Tune.TIPS.get(grade, 0.0)
	return {"wage": wage, "tips": tips, "total": wage + tips}

static func bills_total() -> float:
	var t := 0.0
	for b in Tune.BILLS:
		t += b.amount
	return t

## Cash that can go in the jar and still cover tonight's bills (plus anything owed) and the next bus.
static func spare(cash: float, owed: float, perks: Array) -> float:
	return maxf(0.0, cash - bills_total() - owed - bus_fare(perks))

static func bus_fare(perks: Array) -> float:
	return 0.0 if perks.has("bus_pass") else Tune.BUS_FARE

## Milestones passed when the fund goes from `before` to `after` (lowest first).
static func milestones_crossed(before: float, after: float) -> Array:
	var out := []
	for m in Tune.MILESTONES:
		if before < m and after >= m:
			out.append(m)
	return out

static func reward(milestone: int) -> Dictionary:
	return MILESTONE_REWARDS.get(milestone, {
		"perk": "", "perk_name": "", "perk_text": "", "quest": "", "quest_name": "", "quest_text": "",
		"caption": "$%d in the fund." % milestone,
	})

static func money(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return "$%d" % int(roundf(v))
	return "$%.2f" % v
