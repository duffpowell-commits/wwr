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
	500: {
		"perk": "hand_wraps", "perk_name": "Sonny's old hand wraps",
		"perk_text": "Sonny hands you his old wraps. 'Don't wash them. They're load-bearing.' Every punch hits a little harder.",
		"quest": "the_league,coupon_wars,daycare_waitlist", "quest_name": "Eastside opens up",
		"quest_text": "The bus goes to Eastside now: The Pit (The League), Price Pharaoh (Coupon Wars) and Little Lambs (Daycare Waitlist).",
		"district": "eastside",
		"caption": "$500. Octavia has opinions about the photo now.",
	},
	1000: {
		"perk": "good_shoes", "perk_name": "Good shoes",
		"perk_text": "Real shoes. Not from the gas station. Your dodge rolls are a little safer.",
		"quest": "", "quest_name": "", "quest_text": "",
		"caption": "$1,000. Four digits. Madison framed the receipt.",
	},
}

static func pay(grade: String, tips_mult := 1.0, wage_bonus := 0.0) -> Dictionary:
	var wage: float = (Tune.WAGE + wage_bonus) * Tune.SHIFT_HOURS
	var tips: float = roundf(Tune.TIPS.get(grade, 0.0) * tips_mult)
	return {"wage": wage, "tips": tips, "total": wage + tips}

## Tonight's bills: rent and phone, the Octavia line for her age, and today's twist.
static func bills(day := 1, day_type := {}) -> Array:
	var out := [Tune.BILLS[0], Tune.STAGE_BILLS[Cal.stage(day)], Tune.BILLS[2]]
	var extra := float(day_type.get("mods", {}).get("bills", 0.0))
	if extra != 0:
		out.append({"name": day_type.get("title", "Today").capitalize(), "amount": extra})
	return out

static func bills_total(day := 1, day_type := {}) -> float:
	var t := 0.0
	for b in bills(day, day_type):
		t += b.amount
	return t

## Cash that can go in the jar and still cover tonight's bills (plus anything owed) and the next bus.
static func spare(cash: float, owed: float, perks: Array, day := 1, day_type := {}) -> float:
	return maxf(0.0, cash - bills_total(day, day_type) - owed - bus_fare(perks))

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
