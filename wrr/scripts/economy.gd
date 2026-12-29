class_name Economy
## Pay, tips, bills and the college fund. Pure functions, no nodes.

const MILESTONE_REWARDS := {
	100: {
		"perk": "bus_pass",
		"perk_name": "Monthly bus pass",
		"perk_text": "The bus is free now. You can have the window seat, if you can get to it.",
		"quest": "brittanys_big_idea",
		"quest_name": "Brittany's Big Idea",
		"quest_text": "Brittany has a business plan. She says it's \"mostly legal,\" and she already bought the truck.",
		"caption": "First $100. You count it twice.",
	},
	500: {
		"perk": "hand_wraps", "perk_name": "Sonny's old hand wraps",
		"perk_text": "Sonny gives you his old hand wraps. \"Don't wash those. There's a title fight in there.\" Every punch hits a bit harder.",
		"quest": "the_league,coupon_wars,daycare_waitlist", "quest_name": "Eastside opens up",
		"quest_text": "The bus goes to Eastside now. There's The Pit (The League), Price Pharaoh (Coupon Wars) and Little Lambs (Daycare Waitlist).",
		"district": "eastside",
		"caption": "$500. Octavia blinked. You kept it anyway.",
	},
	1000: {
		"perk": "good_shoes", "perk_name": "Good shoes",
		"perk_text": "You finally replace your non-slips. Your dodge rolls are a little safer, and so is the walk-in.",
		"quest": "gentrified,cutest_baby_pageant,the_rival", "quest_name": "Uptown opens up",
		"quest_text": "The bus goes Uptown now. Flambé Nation is buying up the block (Gentrified), and the civic center has a baby pageant. Across from work, Vic Vargas just opened his own place.",
		"district": "uptown",
		"caption": "$1,000. Four digits. Madison framed the receipt.",
	},
	2500: {
		"perk": "", "perk_name": "", "perk_text": "",
		"quest": "the_landlord,garage_sale_gauntlet,the_inspector", "quest_name": "Old Town opens up",
		"quest_text": "Old Town's open: the Landlord's tower, and garage sales every weekend. Also, there's a health inspector at work, and he's smiling.",
		"district": "oldtown",
		"caption": "$2,500. One of Octavia's nickels is in there somewhere.",
	},
	5000: {
		"perk": "", "perk_name": "", "perk_text": "",
		"quest": "gig_night", "quest_name": "The Strip opens up",
		"quest_text": "The bus goes to The Strip now. You can run food or drive people home, and they'll rate you in person.",
		"district": "strip",
		"caption": "$5,000. You looked up what college costs and closed the tab.",
	},
	10000: {
		"perk": "", "perk_name": "", "perk_text": "",
		"quest": "", "quest_name": "", "quest_text": "",
		"caption": "$10,000. Madison cried. You didn't. (You did.)",
	},
	25000: {
		"perk": "", "perk_name": "", "perk_text": "",
		"quest": "", "quest_name": "", "quest_text": "",
		"caption": "$25,000. A full ride's worth of regret, washed and rinsed.",
	},
}

## The NEW QUEST card's text for a milestone reward.
static func quest_card(r: Dictionary) -> String:
	var at := {}  # district name -> the quests there: a milestone can open one part of town and also start something back home
	for id in r.quest.split(","):
		var q := Quests.get_quest(id)
		var where: String = Quests.district(q.district).name
		at[where] = at.get(where, []) + [q.name]
	var find: String = "Find it in %s: take the GO OUT door any evening." % at.keys()[0]
	if at.size() > 1:
		find = "Take the GO OUT door any evening:\n" + "\n".join(at.keys().map(func(w): return "%s: %s" % [w, ", ".join(at[w])]))
	return "%s\n\n%s\n\n%s" % [r.quest_name, r.quest_text, find]

static func pay(grade: String, tips_mult := 1.0, wage_bonus := 0.0, time_bonus := 0.0) -> Dictionary:
	var wage := round_money((Tune.WAGE + wage_bonus + float(Tune.GRADE_WAGE_PREMIUM.get(grade, 0.0))) * Tune.SHIFT_HOURS)
	var tips := roundf(Tune.TIPS.get(grade, 0.0) * tips_mult)
	var bonus := round_money(time_bonus)
	return {"wage": wage, "tips": tips, "bonus": bonus, "total": round_money(wage + tips + bonus)}

## The grade card's pay row. The time bonus always shows, $0 included (Duff's ruling, Dec 18).
static func pay_line(p: Dictionary) -> String:
	return "Wage %s + tips %s + time bonus %s = %s" % [money(p.wage), money(p.tips), money(p.bonus), money(p.total)]

## Dollars for the whole seconds left when everyone was served early, capped at Tune.TIME_BONUS_CAP.
## It goes straight into Octavia's jar (Game.get_paid), not spendable cash.
static func time_bonus(seconds: int) -> float:
	return minf(maxf(0, seconds) * Tune.TIME_BONUS_PER_SECOND, Tune.TIME_BONUS_CAP)

## Tonight's bills: rent and phone, the Octavia line for her age, and today's twist.
static func bills(day := 1, day_type := {}) -> Array:
	var up := Tune.ramp(day)
	var supplies: Dictionary = Tune.STAGE_BILLS[Cal.stage(day)].duplicate()
	if day > 1:
		supplies.amount += Tune.NIGHT_SUPPLY_SWING[(day - 2) % Tune.NIGHT_SUPPLY_SWING.size()]
	var out := [{"name": Tune.BILLS[0].name, "amount": Tune.BILLS[0].amount + roundf(Tune.RAMP_RENT * up)}, supplies, Tune.BILLS[2]]
	if roundf(Tune.RAMP_GROCERIES * up) > 0:
		out.append({"name": "Groceries", "amount": roundf(Tune.RAMP_GROCERIES * up)})
	var extra := float(day_type.get("mods", {}).get("bills", 0.0))
	if extra != 0:
		out.append({"name": day_type.get("title", "Today").capitalize(), "amount": extra})
	return out

static func bills_total(day := 1, day_type := {}) -> float:
	var t := 0.0
	for b in bills(day, day_type):
		t += b.amount
	return round_money(t)

## Cash that can go in the jar and still cover tonight's bills (plus anything owed) and the next bus.
static func spare(cash: float, owed: float, perks: Array, day := 1, day_type := {}) -> float:
	return spare_after_bills(cash, bills_total(day, day_type), owed, perks)

## Also used by the live jar, where bills include this run's prices and perks.
static func spare_after_bills(cash: float, due: float, owed: float, perks: Array) -> float:
	return maxf(0.0, round_money(cash - due - owed - bus_fare(perks)))

static func bus_fare(perks: Array) -> float:
	return 0.0 if perks.has("bus_pass") else Tune.BUS_FARE

## Milestones passed when the fund goes from `before` to `after` (lowest first).
static func milestones_crossed(before: float, after: float) -> Array:
	var out := []
	for m in Tune.MILESTONES:
		if before < m and after >= m:
			out.append(m)
	return out

## What the jar says about the next goal. Once the last one is met there is no next one to name.
static func goal_line(fund: float) -> String:
	for m in Tune.MILESTONES:
		if fund < m:
			return "Next goal: %s (%s to go)" % [money(m), money(m - fund)]
	return "Every goal met!"

static func reward(milestone: int) -> Dictionary:
	return MILESTONE_REWARDS.get(milestone, {
		"perk": "", "perk_name": "", "perk_text": "", "quest": "", "quest_name": "", "quest_text": "",
		"caption": "%s in the fund." % money(milestone),
	})

const GRADES := ["F", "D", "C", "B", "A", "A+"]

static func grade_at_least(g: String, need: String) -> bool:
	return GRADES.find(g) >= GRADES.find(need)

## Grandma's recipe: the judges score you one grade higher.
static func bump_grade(g: String, bump: bool) -> String:
	return GRADES[mini(GRADES.find(g) + (1 if bump else 0), GRADES.size() - 1)]

## Round transaction values at cent precision while keeping the existing dollar-valued save fields.
static func round_money(v: float) -> float:
	return roundi(v * 100.0) / 100.0

## "$22.50", "$100", "$10,000". Compare cents, not approximate floats (large sums still show pennies).
static func money(v: float) -> String:
	var cents := roundi(v * 100.0)
	var whole := cents % 100 == 0
	var text := "%d" % int(cents / 100.0) if whole else "%.2f" % (cents / 100.0)
	var from := text.length() if whole else text.length() - 3
	for i in range(from - 3, 1 if text.begins_with("-") else 0, -3):
		text = text.insert(i, ",")
	return "$" + text
