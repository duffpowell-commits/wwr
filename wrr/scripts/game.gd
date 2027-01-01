extends Node
## Autoload "Game": the run's state (calendar, money, fund, stats, perks, quests), save/load,
## and the play log. Scenes read and change this; it never touches nodes in a scene.

const SAVE_VERSION := 7
const REGULAR_HISTORY_LIMIT := 6

var save_path := "user://wrr_save.json"
var day := 1
var slot := "morning"
var activity_done := false   ## the current slot's one activity is spent
var cash: float = Tune.START_CASH
var fund: float = Tune.START_FUND
var owed := 0.0              ## bills you couldn't cover carry over
var strength := 0
var family := 0
var bond := 0
var perks: Array = []
var quests: Array = []
var milestones: Array = []
var photos := {}             ## "100" -> user:// png path
var fights_won := 0
var fights_lost := 0
var last_grade := ""
var regular_history: Array[Dictionary] = []
var career_progress := 0  ## shifts that counted toward his next step (Career)
var cook_trained := 0     ## shifts the new cook has worked beside him
var last_tips := 0.0
var last_pay := -1.0          ## the cash the last shift put in his pocket. -1 = a save from before it was kept
var play_log: Array = []
var moves: Array = []         ## learned moves (Sonny teaches them)
var run_seed := 1             ## random days: each run draws its own days from this
var events_seen: Array = []   ## family events already lived through (M3)
var twist_day := 0            ## last day whose twist cash was paid out
var losses := 0               ## street fights lost in a row (Tune.ease)
var bad_shifts := 0           ## shifts graded D or F in a row
var texts := {}               ## text id -> {"day", "reply"}: what he texted back, and when
var buffs := {}               ## buff id -> the days it helps (Buffs)

func new_game() -> void:
	day = 1
	slot = "morning"
	activity_done = false
	cash = Tune.START_CASH
	fund = Tune.START_FUND
	owed = 0.0
	strength = 0
	family = 0
	bond = 0
	buffs = {}
	texts = {}
	losses = 0
	bad_shifts = 0
	perks = []
	quests = []
	milestones = []
	photos = {}
	fights_won = 0
	fights_lost = 0
	last_grade = ""
	career_progress = 0
	cook_trained = 0
	regular_history.clear()
	last_tips = 0.0
	last_pay = -1.0
	moves = []
	events_seen = []
	twist_day = 0
	event_day = 0
	quest_state = {}
	flags = []
	districts = ["downtown"]
	wage_bonus = 0.0
	credits_seen = false
	ng_level = 0
	done_today = []
	pending_moments = []
	photo_failed = []  # a new run retries every keepsake
	run_seed = randi() % 1000000 + 1
	note("New game. Day 1, %s. Cash %s, fund %s." % [Cal.label(day), Economy.money(cash), Economy.money(fund)])

func note(text: String) -> void:
	var line := "[Day %d %s] %s" % [day, slot, text]
	play_log.append(line)
	print("LOG: " + line)

# ---------------------------------------------------------------- the day
## The game stands still while anybody holds it: the pause menu, a phone held upright. Each lets go of its own hold only.
var _holds := {}
func hold(who: String, on: bool) -> void:
	if on:
		_holds[who] = true
	else:
		_holds.erase(who)
	get_tree().paused = not _holds.is_empty()

func held() -> bool:
	return not _holds.is_empty()

func set_slot(s: String) -> void:
	slot = s
	activity_done = false
	save_game()

## A pick's day of help: this morning's is for today, tonight's is for tomorrow. Old days are dropped.
func add_buff(id: String) -> void:
	if Buffs.day(id).is_empty():
		return
	var on: Array = Array(buffs.get(id, [])).filter(func(d): return d >= day)
	var when := buff_day()
	if not on.has(when):
		on.append(when)
	buffs[id] = on
	note("%s for day %d: %s." % [Buffs.NAMES[id], when, Buffs.short(Buffs.day(id))])

## The day a pick made now would help.
func buff_day() -> int:
	return day if slot in ["morning", "shift"] else day + 1

func hearts() -> int:
	return Buffs.hearts(bond)

## One slot's activity. `next_slot` moves the day on in the same save (evening -> night), so a
## reload can never hand out the same slot twice.
func do_activity(stat: String, next_slot := "", buff := "") -> void:
	if buff == "":
		buff = {"strength": "bag", "family": "octavia", "bond": "madison"}.get(stat, "")
	add_buff(buff)
	match stat:
		"strength": strength += Tune.ACTIVITY_GAIN
		"family": family += Tune.ACTIVITY_GAIN
		"bond": bond += Tune.ACTIVITY_GAIN
	activity_done = true
	note("Activity: +1 %s." % stat)
	if next_slot != "":
		slot = next_slot
		activity_done = false
	save_game()

var done_today: Array = []    ## saved markers: "paid", "fight:<id>", "walked_to_work", "to_gym", "trained", "rotation:<previous after_shift id>"

## Where a loaded save picks up: the kitchen, the walk home after payroll, or home.
func resume_target() -> String:
	if slot == "shift":
		return "after_shift" if done_today.has("paid") else "kitchen"
	return "home"

## The unused day between the eligible incident window and station duty. Work stays available.
func can_take_day_off() -> bool:
	if slot != "morning" or activity_done or twist_day != day:
		return false
	if day < 3 or day >= Cal.college_day() or (day - 3) % 7 != 5:
		return false
	if moment_to_show() > 0:  # a milestone comes first. One whose photo wouldn't save doesn't: it could be waiting for good
		return false
	# Rest raises Bond. Keep the evening free for events that would open.
	if event_day != day and not Family.event_for(day, bond + Tune.DAY_OFF_GAIN, events_seen).is_empty():
		return false
	return not day_plan().has("evening")  # that one comes to the door. A fight on the bus only happens if he gets on it

## What tonight's bills would be short if he stays home. Money doesn't hide the choice: most mornings he has the bus fare and
## the rest is in the jar. What he can't cover carries over (end_day), and a shift clears it.
func day_off_short() -> float:
	return maxf(0.0, bills_total() + owed - cash)

## Run the normal evening routine once, with the night transition in the same save.
func take_day_off(choice: String) -> bool:
	var stat: String = {"rest": "bond", "family": "family"}.get(choice, "")
	if stat == "" or not can_take_day_off():
		return false
	var before := to_dict().duplicate(true)
	slot = "evening"
	if stat == "bond":  # a whole day counts for more than an evening
		bond += Tune.DAY_OFF_GAIN - Tune.ACTIVITY_GAIN
	else:
		family += Tune.DAY_OFF_GAIN - Tune.ACTIVITY_GAIN
	do_activity(stat, "night")
	if save_failed:
		from_dict(before)
		return false
	return true

## Leave for work: the fare and the slot change land in one save. With no money for the bus,
## Duff walks (cash never goes below zero). Returns the fare paid, or -1 for walking.
## `train` = by way of Sonny's gym: saved, so closing the game on the way doesn't lose the training.
func start_shift(train := false) -> float:
	var fare := Economy.bus_fare(perks)
	var paid := fare
	if cash < fare:
		paid = -1.0
		if not done_today.has("walked_to_work"):
			done_today.append("walked_to_work")
		note("No bus fare. Walked to work.")
	else:
		cash = Economy.round_money(cash - fare)
		if fare > 0:
			note("Bus fare %s." % Economy.money(fare))
	slot = "shift"
	activity_done = false
	if train and not done_today.has("to_gym"):
		done_today.append("to_gym")
	save_game()
	return paid

## He left for Sonny's this morning and hasn't done the pads yet.
func owes_training() -> bool:
	return done_today.has("to_gym") and not done_today.has("trained")

## Sonny teaches the next move Strength allows. Returns the move ({} if nothing to teach yet).
func learn_next() -> Dictionary:
	var m := Moves.next_teachable(moves, strength)
	if not m.is_empty():
		moves.append(m.id)
		note("Learned %s." % m.name)
		save_game()
	return m

## How hard the town hits back: tougher as the calendar runs, and again in each New Game+.
func fight_power() -> float:
	return (1.0 + minf(day, Tune.CALENDAR_HARDER) / Tune.CALENDAR_HARDER) * (1.0 + Tune.NG_PLUS_POWER * ng_level)

## This run's prices (each run shuffles them a little).
func price_mult() -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed * 2654435761
	return 1.0 + rng.randf_range(-Tune.PRICE_SWING, Tune.PRICE_SWING)

# ---------------------------------------------------------------- New Game+ and settings (M6)
var meta_path := "user://wrr_meta.json"
var photo_path := "user://photo_"  ## fridge photos, then the milestone and .png
var ng_level := 0
var meta := {"finished": 0, "best_fund": 0.0, "endings": [], "lite": false, "music": true, "sfx": true}

func load_meta() -> void:
	if FileAccess.file_exists(meta_path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				meta[k] = d[k]
	Look.lite = bool(meta.lite)
	muted = not bool(meta.music)

func save_meta() -> void:
	if trying:
		return
	var f := FileAccess.open(meta_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta, "\t"))

## The credits rolled: remember it for New Game+.
func record_finish(ending: String) -> void:
	meta.finished = int(meta.finished) + 1
	meta.best_fund = maxf(float(meta.best_fund), fund)
	if not Array(meta.endings).has(ending):
		meta.endings.append(ending)
	meta["ng_moves"] = moves
	meta["ng_strength"] = strength
	meta["ng_level"] = ng_level + 1
	save_meta()

func can_new_game_plus() -> bool:
	return int(meta.finished) > 0

## New Game+: a fresh calendar and jar, but Duff keeps his moves and Strength; fights hit harder.
func new_game_plus() -> void:
	new_game()
	ng_level = int(meta.get("ng_level", 1))
	moves = Array(meta.get("ng_moves", []))
	strength = int(meta.get("ng_strength", 0))
	note("New Game+ %d: kept %d moves and Strength %d." % [ng_level, moves.size(), strength])

func day_plan() -> Dictionary:
	var p := Encounters.plan(day, run_seed)
	if day > 2:
		# The v7 marker array already persists across Continue. Unlike today's settlement
		# markers, this one records yesterday's walk-home fight, so a migrated rotation
		# keeps its phase even after today's settled fights are cleared.
		var previous := ""
		for id in ["bus_stop", "dine_dash"]:
			if done_today.has("rotation:" + id):
				previous = id
				break
		if previous == "":
			# A pre-rotation v7 save at morning has no marker: recover yesterday's
			# original seeded fight. Day 2 was always Dine and Dash.
			previous = Encounters.legacy_after_shift(day - 1, run_seed)
		p["after_shift"] = "dine_dash" if previous == "bus_stop" else "bus_stop"
	# Old v7 saves can have already settled the other walk-home fight. Honor that marker
	# rather than putting them into a second fight on Continue. No new saved fields.
	for id in ["bus_stop", "dine_dash"]:
		if done_today.has("fight:" + id):
			p["after_shift"] = id
			break
	if Family.mod(today(), "fight", 0.0) > 0 and not p.has("evening"):
		p["evening"] = "porch_pirate"
	return p

## A bus ride outside the shift (quests across town). Never takes cash below zero.
func pay_bus() -> float:
	var fare := Economy.bus_fare(perks)
	if cash < fare:
		note("No bus fare. Walked.")
		return -1.0
	cash = Economy.round_money(cash - fare)
	if fare > 0:
		note("Bus fare %s." % Economy.money(fare))
	return fare

func today() -> Dictionary:
	var t := Family.today(day, run_seed)
	if t.id == "rent_hike" and int(quest_state.get("the_landlord", {}).get("step", 0)) >= LANDLORD_BEATEN:
		return Family.day_types()[0]  # nobody's left to push a note under the door
	return t

const LANDLORD_BEATEN := 3  ## the_landlord's step once the fight on his roof is won

## Tonight's bills as lines (name, amount): this run's prices, Octavia's age, today's twist, perks.
func bill_lines() -> Array:
	var pm := price_mult()
	var out := []
	for b in Economy.bills(day, today()):
		var amt: float = b.amount
		if b.name == Tune.BILLS[0].name:
			if perks.has("no_rent"):
				out.append({"name": "Building upkeep", "amount": roundf(Tune.UPKEEP * pm)})
				continue
			if perks.has("tenant_union"):
				amt -= Tune.TENANT_UNION_RENT
		out.append({"name": b.name, "amount": roundf(amt * pm)})
	if perks.has("daycare"):
		out.append({"name": "Little Lambs daycare", "amount": Tune.DAYCARE_BILL})
	if perks.has("coupon_binder"):
		out.append({"name": "The Queen's coupons", "amount": -Tune.COUPON_SAVINGS})
	return out

func bills_total() -> float:
	var t := 0.0
	for b in bill_lines():
		t += b.amount
	return Economy.round_money(t)

## The jar and nightly settlement use the same actual bill lines, not the unscaled estimate.
func spare() -> float:
	return Economy.spare_after_bills(cash, bills_total(), owed, perks)

# ---------------------------------------------------------------- quests (M4)
func quest_step(id: String) -> Dictionary:
	var q := Quests.get_quest(id)
	var i := int(quest_state.get(id, {"step": 0}).step)
	return q.steps[i] if i < q.steps.size() else {}

## Applies a reward dict (cash, fund, strength, family, bond, perk, flag, district, wage, quest).
func give(r: Dictionary) -> Array:
	var lines := []
	for k in r:
		var v = r[k]
		match k:
			"cash":
				cash = Economy.round_money(cash + float(v))
				lines.append("+%s cash" % Economy.money(float(v)))
			"fund":
				deposit_gift(float(v))
				lines.append("+%s in the jar" % Economy.money(float(v)))
			"strength":
				strength += int(v)
				lines.append("+%d Strength" % int(v))
			"family":
				family += int(v)
			"bond":
				bond += int(v)
			"perk":
				if not perks.has(v):
					perks.append(v)
					lines.append("PERK: " + Tune.PERK_NAMES.get(v, v))
			"flag":
				if not flags.has(v):
					flags.append(v)
			"district":
				if not districts.has(v):
					districts.append(v)
					lines.append("NEW DISTRICT: " + Quests.district(v).name)
			"wage":
				wage_bonus += float(v)
				lines.append("+%s an hour" % Economy.money(float(v)))
			"clear_owed":
				if owed > 0:
					lines.append("Debt cleared: %s" % Economy.money(owed))
				owed = 0.0
			"quest":
				if not quests.has(v):
					quests.append(v)
					lines.append("NEW QUEST: " + Quests.get_quest(v).get("name", v))
	return lines

## Milestone moments (family photo + perk + unlock) not yet shown. Saved, so a quit before the
## photo is taken shows the moment again on the next load.
var pending_moments: Array = []

## Money that goes straight into the jar (quest payouts, family gifts). Milestones still count.
func deposit_gift(amount: float) -> Array:
	fund = Economy.round_money(fund + amount)
	return catch_up_milestones()

## Every milestone the jar has reached that hasn't been given yet (lowest first), applied now.
func catch_up_milestones() -> Array:
	var due := []
	for m in Tune.MILESTONES:
		if fund >= m and not milestones.has(m):
			due.append(m)
	for m in due:
		_apply_milestone(m)
	return due

## Milestones whose photo failed this session (not saved): they wait for the next load instead
## of replaying straight away.
var photo_failed: Array = []

## A photo moment finished. `path` is the saved PNG, or "" if capture or writing failed. On success
## the photo is recorded and a milestone's moment cleared in one save; on failure nothing is
## cleared, so the moment comes back on a later load. `m` is 0 for family-event photos.
func photo_taken(m: int, key: String, path: String) -> bool:
	if path == "" or not FileAccess.file_exists(path):
		if m > 0 and not photo_failed.has(m):
			photo_failed.append(m)
		note("Photo for %s didn't save; it'll be retried." % key)
		return false
	photos[key] = path
	if m > 0:
		pending_moments.erase(m)
		photo_failed.erase(m)
	save_game()
	return true

## The milestone moment to show now (lowest waiting one that hasn't failed this session), or 0.
func moment_to_show() -> int:
	for m in pending_moments:
		if not photo_failed.has(m):
			return m
	return 0

## Finish the current step of a quest: rewards, then the next step's wait.
func finish_step(id: String, r: Dictionary) -> Array:
	var st: Dictionary = quest_state.get(id, {"step": 0, "next_day": 0})
	var step := quest_step(id)
	st.step = int(st.step) + 1
	st.next_day = day + int(step.get("gap", 1))
	quest_state[id] = st
	var lines := give(r)
	note("Quest %s step %d done. %s" % [id, int(st.step), ", ".join(lines)])
	if Quests.done(self, id):
		note("Quest %s complete." % id)
	save_game()
	return lines

## Quests that open on a date (No Sleep, The Debt) or once a perk is held (Bus Pass Math).
func refresh_unlocks() -> void:
	for q in Quests.data().quests:
		var u: Dictionary = q.get("unlock", {})
		var due: bool = (u.has("day") and day >= int(u.day)) or (u.has("perk") and perks.has(u.perk))
		if due and not quests.has(q.id):
			if q.id == "no_sleep" and Cal.octavia_months(day) >= 30:
				continue
			quests.append(q.id)
			note("New quest: %s." % q.name)

## Morning: today's twist. Pays any cash twist once. Returns the twist.
func start_day() -> Dictionary:
	refresh_unlocks()
	var t := today()
	if twist_day != day:
		twist_day = day
		var c := Family.mod(t, "cash", 0.0)
		if c != 0:
			cash = Economy.round_money(cash + c)
		if perks.has("daycare"):
			cash = Economy.round_money(cash + Tune.DAYCARE_INCOME)
			note("Madison's shift pay: %s." % Economy.money(Tune.DAYCARE_INCOME))
		if t.id != "normal" or day > 2:
			note("Today: %s." % t.title)
		save_game()
	return t

var event_day := 0            ## one family event a day at most
var quest_state := {}         ## quest id -> {"step", "next_day"} (M4)
var flags: Array = []         ## story choices that steer the endings
var districts: Array = ["downtown"]
var wage_bonus := 0.0
var last_fight_won := false
var last_cook_grade := ""
var credits_seen := false

func family_event() -> Dictionary:
	if event_day == day:
		return {}
	return Family.event_for(day, bond, events_seen)

## Live through a family event with one of its choices. Returns the choice.
func choose_family(e: Dictionary, i: int) -> Dictionary:
	var c: Dictionary = e.choices[i]
	events_seen.append(Family.event_key(e, day))
	event_day = day
	for k in c.get("effects", {}):
		var v = c.effects[k]
		match k:
			"family": family += int(v)
			"bond": bond += int(v)
			"strength": strength += int(v)
			"cash": cash = maxf(0.0, Economy.round_money(cash + float(v)))
			"fund": deposit_gift(float(v))
	note("Family event %s: %s." % [e.id, c.label])
	save_game()
	return c

func career_summary() -> String:
	if career_progress == 0:
		return "Career: Serve one correct dish to earn First Service."
	if career_progress < Career.TRUSTED:
		return "Career: First service earned. Trust %d/%d (grade D or better)." % [career_progress - 1, Career.TRUSTED - 1]
	if career_progress < Career.TRAINER:
		return "Career: Trusted kitchen hand. Trainer in %d (grade C or better)." % (Career.TRAINER - career_progress)
	if career_progress < Career.LEAD:
		return "Career: Trainer. Shift lead in %d (grade C or better)." % (Career.LEAD - career_progress)
	return "Career: Shift lead."

## Only a settled kitchen shift supplies its correct-service count. `lead` is what he decided before it: {"tips", "helper"}.
func get_paid(grade: String, time_bonus := 0.0, served := -1, regular_result := "", lead := {}) -> Dictionary:
	if served >= 0 and done_today.has("paid"):
		return {}
	var tips: float = Family.mod(today(), "tips", 1.0) * (1.15 if perks.has("champ_belt") else 1.0) \
		* (Tune.A_STICKER_TIPS if perks.has("a_sticker") else 1.0) * Buffs.total(buffs, day).tips * float(lead.get("tips", 1.0))
	var p := Economy.pay(grade, tips, wage_bonus, time_bonus)
	cash = Economy.round_money(cash + p.wage + p.tips)  # the time bonus still goes straight into Octavia's jar
	p["crossed"] = deposit_gift(p.bonus) if p.bonus > 0 else []
	last_grade = grade
	bad_shifts = bad_shifts + 1 if grade in ["D", "F"] else 0
	last_tips = p.tips
	last_pay = Economy.round_money(p.wage + p.tips)
	if not done_today.has("paid"):
		done_today.append("paid")
	if str(lead.get("helper", "")) != "" and not trying:
		cook_trained = mini(cook_trained + 1, Tune.HELPER_TRAINED)
	if served > 0 and slot == "shift" and day > 2 and not trying and Career.counts(career_progress, grade):
		career_progress += 1
		note(career_summary())
	if served >= 0 and slot == "shift" and not trying and KitchenRules.scheduled_regular(day, run_seed) \
			and regular_result in ["visited", "served"]:
		regular_history.append({"day": day, "favorite_served": served > 0 and regular_result == "served"})
		if regular_history.size() > REGULAR_HISTORY_LIMIT:
			regular_history.pop_front()
	note("Shift grade %s: wage %s + tips %s + time bonus %s (to the jar, fund %s)." % [grade,
		Economy.money(p.wage), Economy.money(p.tips), Economy.money(p.bonus), Economy.money(fund)])
	save_game()
	return p

## Returns the cash a lost fight took off him (0 for a win). It goes in the same save as the result, so closing the game on the
## card after it can't charge him twice or give it back. The jar is at home: nobody gets at that.
func fight_over(won: bool, key := "") -> float:
	last_fight_won = won
	if key != "" and not done_today.has("fight:" + key):
		done_today.append("fight:" + key)
	losses = 0 if won else losses + 1
	var took := 0.0
	if won:
		fights_won += 1
		strength += 1
	else:
		fights_lost += 1
		if owed <= 0:  # behind on the bills, he keeps what he has (Duff, Jan 1: "Skip it when behind"), so losing can't bury him
			took = Economy.round_money(maxf(cash, 0.0) * Tune.LOSS_TAKES)
		cash = Economy.round_money(cash - took)
	note("Street fight %s. Strength %d. Took %s, cash %s." % [
		"won" if won else "lost", strength, Economy.money(took), Economy.money(cash)])
	save_game()
	return took

## Optional exit from the repeat walk-home encounter. The stock marker is also read on Continue.
func can_leave_bus_stop() -> bool:
	return day > 2 and resume_target() == "after_shift" and day_plan().get("after_shift") == "bus_stop" \
		and not done_today.has("fight:bus_stop")

func leave_bus_stop() -> bool:
	if not can_leave_bus_stop():
		return false
	done_today.append("fight:bus_stop")
	note("Bus Stop Brawl escaped.")
	save_game()
	return true

## Move cash into Octavia's jar. Returns the milestones crossed (rewards already applied).
func deposit(amount: float) -> Array:
	amount = clampf(Economy.round_money(amount), 0.0, cash)
	if amount <= 0:
		return []
	cash = Economy.round_money(cash - amount)
	fund = Economy.round_money(fund + amount)
	note("Deposit %s. Fund %s." % [Economy.money(amount), Economy.money(fund)])
	var crossed := catch_up_milestones()
	save_game()
	return crossed

func _apply_milestone(m: int) -> void:
	milestones.append(m)
	if not pending_moments.has(m):
		pending_moments.append(m)
	var r := Economy.reward(m)
	if r.perk != "" and not perks.has(r.perk):
		perks.append(r.perk)
	if r.quest != "":
		for qid in r.quest.split(","):
			if not quests.has(qid):
				quests.append(qid)
	if r.get("district", "") != "" and not districts.has(r.district):
		districts.append(r.district)
	note("MILESTONE %s: perk %s, quest %s." % [Economy.money(m), r.perk, r.quest])

## Night: pay the bills, move the calendar on a day. Returns the summary for the card.
func end_day() -> Dictionary:
	# Resolve before advancing the day or clearing the settled markers.
	var previous: String = day_plan().after_shift
	var due := Economy.round_money(bills_total() + owed)
	var paid := minf(due, Economy.round_money(maxf(cash, 0.0)))
	cash = Economy.round_money(cash - paid)
	owed = Economy.round_money(due - paid)
	var summary := {"day": day, "due": due, "paid": paid, "owed": owed, "cash": cash, "fund": fund}
	note("Bills %s paid of %s. Owed %s." % [Economy.money(paid), Economy.money(due), Economy.money(owed)])
	day += 1
	slot = "morning"
	activity_done = false
	done_today = ["rotation:" + previous]
	note("Day %d begins: %s." % [day, Cal.label(day)])
	save_game()
	return summary

# ---------------------------------------------------------------- save
func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "day": day, "slot": slot, "activity_done": activity_done,
		"cash": cash, "fund": fund, "owed": owed, "strength": strength, "family": family, "bond": bond,
		"perks": perks, "quests": quests, "milestones": milestones, "photos": photos,
		"career_progress": career_progress, "cook_trained": cook_trained, "regular_history": regular_history.duplicate(true),
		"fights_won": fights_won, "fights_lost": fights_lost, "last_grade": last_grade, "last_tips": last_tips, "last_pay": last_pay,
		"moves": moves, "run_seed": run_seed, "events_seen": events_seen, "twist_day": twist_day, "buffs": buffs, "texts": texts, "losses": losses, "bad_shifts": bad_shifts, "event_day": event_day,
		"quest_state": quest_state, "flags": flags, "districts": districts, "wage_bonus": wage_bonus,
		"credits_seen": credits_seen, "ng_level": ng_level, "done_today": done_today, "pending_moments": pending_moments}

func from_dict(d: Dictionary) -> void:
	day = int(d.get("day", 1))
	slot = str(d.get("slot", "morning"))
	activity_done = bool(d.get("activity_done", false))
	cash = float(d.get("cash", Tune.START_CASH))
	fund = float(d.get("fund", Tune.START_FUND))
	owed = float(d.get("owed", 0.0))
	strength = int(d.get("strength", 0))
	family = int(d.get("family", 0))
	bond = int(d.get("bond", 0))
	perks = Array(d.get("perks", []))
	quests = Array(d.get("quests", []))
	milestones = []
	for m in d.get("milestones", []):
		milestones.append(int(m))
	photos = Dictionary(d.get("photos", {}))
	fights_won = int(d.get("fights_won", 0))
	fights_lost = int(d.get("fights_lost", 0))
	last_grade = str(d.get("last_grade", ""))
	career_progress = clampi(int(d.get("career_progress", 0)), 0, Career.LEAD)
	cook_trained = clampi(int(d.get("cook_trained", 0)), 0, Tune.HELPER_TRAINED)
	var visits: Variant = d.get("regular_history", [])
	regular_history = []
	if visits is Array:
		for visit in visits.slice(maxi(0, visits.size() - REGULAR_HISTORY_LIMIT)):
			if visit is Dictionary and int(visit.get("day", 0)) > 2:
				regular_history.append({"day": int(visit.day), "favorite_served": bool(visit.get("favorite_served", false))})
	last_tips = float(d.get("last_tips", 0.0))
	last_pay = float(d.get("last_pay", -1.0))
	moves = Array(d.get("moves", []))
	run_seed = int(d.get("run_seed", 1))
	events_seen = Array(d.get("events_seen", []))
	twist_day = int(d.get("twist_day", 0))
	losses = int(d.get("losses", 0))
	texts = Dictionary(d.get("texts", {}))
	bad_shifts = int(d.get("bad_shifts", 0))
	buffs = {}
	for id in d.get("buffs", {}):  # none in saves from before Dec 22
		buffs[id] = Array(d.buffs[id]).map(func(x): return int(x))
	event_day = int(d.get("event_day", 0))
	quest_state = {}
	var qs: Dictionary = d.get("quest_state", {})
	for k in qs:
		quest_state[k] = {"step": int(qs[k].get("step", 0)), "next_day": int(qs[k].get("next_day", 0))}
	flags = Array(d.get("flags", []))
	districts = Array(d.get("districts", ["downtown"]))
	wage_bonus = float(d.get("wage_bonus", 0.0))
	credits_seen = bool(d.get("credits_seen", false))
	ng_level = int(d.get("ng_level", 0))
	done_today = Array(d.get("done_today", []))
	pending_moments = []
	for m in d.get("pending_moments", []):
		pending_moments.append(int(m))

var saved_text := ""  ## the last save that really went to disk, as written, and where. Kept waits until the browser has exactly this
var saved_path := ""
var save_no := 0  ## counts every try, so a choice about one save can't pass for a choice about the next
var save_failed := false  ## the newest try didn't make it to disk, so what's on screen is ahead of what's kept

## Written beside the old save and swapped in whole, so a full phone or a crash halfway leaves the last good one alone.
## True once the new one is in place.
func save_game() -> bool:
	save_no += 1
	var text := JSON.stringify(to_dict(), "\t")
	save_failed = not _swap_in(text)
	if save_failed:
		note("The save didn't go through.")
	else:
		saved_text = text
		saved_path = save_path
	return not save_failed

## The last good save, written once more as it was, so a browser that lost its copy makes another (scripts/kept.gd).
func save_again() -> void:
	if saved_text != "" and FileAccess.file_exists(saved_path):
		_swap_in(saved_text, saved_path)

func _swap_in(text: String, to := save_path) -> bool:
	var part := to + ".part"
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return false
	var whole := f.store_string(text)
	f.close()
	return whole and FileAccess.get_file_as_string(part) == text and DirAccess.rename_absolute(ProjectSettings.globalize_path(part), ProjectSettings.globalize_path(to)) == OK

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func load_game() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data) != TYPE_DICTIONARY:
		return false
	from_dict(data)
	photo_failed = []  # a load (CONTINUE) retries any keepsake whose photo failed earlier
	note("Loaded save: day %d, %s." % [day, slot])
	if not catch_up_milestones().is_empty():  # a jar that passed a milestone in an older save
		save_game()
	return true

# ---------------------------------------------------------------- the test build's TRY DAY 30
var show_try := OS.has_feature("test_build")  ## only app files made for trying things out, never a CI build
var trying := false  ## playing a made-up later day. It has its own save file, so the real one is never touched
var real_save := "user://wrr_save.json"  ## where the player's own game is. Tests point it somewhere else, so they can never touch it
var try_path := "user://wrr_try.json"  ## and where the made-up one is, for the same reason

func start_try(to_day := 30) -> void:
	trying = true
	save_path = try_path
	new_game()
	strength = 60  # about half of what a full run of fights and training has by then
	moves = ["counter", "haymaker", "sweep"]
	perks = ["hand_wraps", "good_shoes"]
	bond = 8
	cash = 300.0
	fund = 99.0
	debug_jump(to_day)

func stop_try() -> void:
	if trying:
		trying = false  # its file stays, and the next one writes over it: a browser may still be storing it, and logs an error if it's gone
		save_path = real_save

## Autoplay and tests only: jump the calendar to a day's morning (keeps money and progress).
func debug_jump(to_day: int) -> void:
	day = to_day
	slot = "morning"
	activity_done = false
	done_today = ["rotation:" + str(Encounters.plan(day - 1, run_seed).after_shift)] if day > 1 else []
	note("Jumped to day %d (%s, Octavia %s)." % [day, Cal.label(day), Cal.age_text(day)])
	save_game()

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

## Seconds since the first call, by the engine's own frame clock: slow motion and pauses don't touch it.
## (Dividing a delta by Engine.time_scale can't do this: when slow motion starts or stops between frames, that delta may or
## may not have been scaled already.)
var _clock: SceneTreeTimer
const CLOCK := 1e7
func real_time() -> float:
	if _clock == null:
		_clock = get_tree().create_timer(CLOCK, true, false, true)
	return CLOCK - _clock.time_left

# ---------------------------------------------------------------- sound, lines, input
var lines := {}
var _music: AudioStreamPlayer
var _music_name := ""
var _sfx: Array = []
var muted := false

func _ready() -> void:
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	_music = AudioStreamPlayer.new()
	_music.volume_db = -12
	add_child(_music)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4
		add_child(p)
		_sfx.append(p)
	setup_inputs()
	load_meta()

func line(key: String) -> String:
	var v = lines
	for part in key.split("/"):
		if typeof(v) != TYPE_DICTIONARY or not v.has(part):
			return ""
		v = v[part]
	if typeof(v) == TYPE_ARRAY:
		return v[randi() % v.size()]
	return str(v)

## The walk-home words, under "drafts" in lines.json. They show while "ok" there is true, or in a test build; without them the
## screen uses plain words. New ones that Duff hasn't read go in with ok off.
var show_drafts := OS.has_feature("test_build")
func draft(key: String) -> String:
	return line("drafts/" + key) if bool(lines.get("drafts", {}).get("ok", false)) or show_drafts else ""

## Two sets of home-evening copy, selected by the saved day; all other lines stay as written.
func home_line(key: String) -> String:
	if day % 2 == 0:
		var alternate := line("evening_alt/" + key)
		if alternate != "":
			return alternate
	return line(key)

func sfx(name: String, pitch := 1.0) -> void:
	if not bool(meta.get("sfx", true)) or not ResourceLoader.exists("res://audio/%s.wav" % name):
		return
	for p in _sfx:
		if not p.playing:
			p.stream = load("res://audio/%s.wav" % name)
			p.pitch_scale = pitch
			p.play()
			return

func music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	if name == "" or muted:
		_music.stop()
		return
	var s = load("res://audio/%s.ogg" % name)
	if s is AudioStreamOggVorbis:
		s.loop = true
	_music.stream = s
	_music.play()

func setup_inputs() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"use": [KEY_E, KEY_ENTER], "light": [KEY_J], "heavy": [KEY_K], "dodge": [KEY_SPACE, KEY_L],
		"grab": [KEY_E], "finisher": [KEY_F],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
