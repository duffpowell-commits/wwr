extends RefCounted

const Meal = preload("res://scripts/staff_meal.gd")
const HomeLife = preload("res://scripts/home_life.gd")

const SLOT := "user://wash-rinse-regret-codex-v1.save"
const SLOTS := ["Morning","Shift","Evening","Night"]
const AGES := ["Baby","Toddler","Kid","Teen","College"]
const DAYS := [0, 12, 30, 54, 78]
const FUND := [100, 500, 1000, 2500, 5000]
const PERKS := ["counter","sweep","rush","uppercut","second_wind"]
const DISTRICT_NAMES := {"home":"Ninth Ward","market":"Market Rows","river":"Riverside","uptown":"Uptown"}
const TIP_BY_GRADE := {"A":14,"B":10,"C":6,"D":0}
# Introductions come from household actions only. A street result never buys a bus pass.
const INTRODUCTIONS := {
	"market":["big_idea",1,"Run Brittany’s stall","The market baker offers the crew a ride."],
	"river":["coupon_wars",1,"Check out in Coupon Wars","The grocer marks the Riverside wholesale stop."],
	"uptown":["grandmas_recipe",3,"Finish Grandma’s Recipe","Grandma’s old crew puts you on the Uptown bus list."]
}
const EVENTS := ["The bus driver knows your order now.", "Somebody stapled a complaint to the complaint box.", "The sidewalk smells like rain and fryer oil.", "Half-price day. Somehow the line is twice as long.", "The city repainted the crosswalk over a puddle.", "Brittany has a plan. She has not included a budget.", "Octavia is collecting things smaller than a dime."]
var s: Dictionary = {}
var quests: Array = []

func _init() -> void:
	var file := FileAccess.get_file_as_string("res://content/quests.txt")
	var current: Dictionary = {}
	for line in file.split("\n", false):
		var a := line.split("|")
		if a.size() == 3 and line.begins_with("@"):
			current = {"id":a[0].substr(1),"title":a[1],"district":a[2],"stages":[]}
			quests.append(current)
		elif a.size() == 7 and not current.is_empty():
			current.stages.append({"title":a[0],"objective":a[1],"dialogue":a[2],"a":a[3],"b":a[4],"after_a":a[5],"after_b":a[6]})

func new_game(seed: int, moves: Array = [], plus := 0) -> void:
	s = {"timecard":{},"version":1,"seed": seed, "day":0,"slot":0,"wallet":28,"fund":0,"bills":0,"debt":140,"relation":0,"xp":0,"wins":0,"moves":moves.duplicate(),"districts":["home"],"district":"home","photos":[],"choices":{},"progress":{},"plus":plus,"ending":"","credits":false,"bus_pass":false,"household_score":0,"community_score":0,"monthly":{},"events_seen":[],"wallet_change":0,"last_receipt":{},"daycare":{"notice":false,"contact":false,"admission":""},"home_episodes":{},"home_tasks":{},"note":"Madison leaves a jar on the fridge. COLLEGE, it says. Octavia is trying to eat the label."}

func day_key(salt: int) -> int:
	return int((int(s.seed) % 65521 + int(s.day)*3571 + salt*991) * 16933) % 65521

func age() -> int:
	for i in range(DAYS.size()-1,-1,-1):
		if s.day >= DAYS[i]: return i
	return 0

func advance() -> void:
	s.slot += 1
	if s.slot < 4: return
	s.slot = 0
	s.erase("boxed")
	s.day += 1
	if s.day % 7 == 0:
		var due := mini(90,int(s.wallet))
		s.wallet -= due
		s.bills += due
		s.note += "\nBills paid: $%d." % due
	if s.day in DAYS.slice(1):
		s.note += "\nOctavia: %s. New things to do together." % AGES[age()]

func rest() -> void:
	s.note = "You take the hours back. For once nobody calls it a productivity problem."
	advance()

func cook_result(served: int, total: int) -> bool:
	if s.slot!=1 or total<1 or served<0 or served>total: return false
	var grade := "A" if served == total else ("B" if served*4 >= total*3 else ("C" if served*2 >= total else "D"))
	var tips: int=TIP_BY_GRADE[grade]
	s.wallet += 72 + tips
	s.note = "Shift grade %s. Pay $72, tips $%d." % [grade,tips]
	advance()
	return true

func deposit(amount: int) -> bool:
	if amount <= 0 or amount > s.wallet: return false
	return deposit_cents(amount*100)

func saved_cents() -> int:
	return int(s.fund)*100+int(s.get("fund_change",0))

func deposit_cents(cents: int) -> bool:
	if cents <= 0 or cents > available_cents(): return false
	var total := saved_cents()+cents
	var cash := available_cents()-cents
	s.wallet = floori(cash/100.0)
	s.wallet_change = posmod(cash,100)
	s.fund = floori(total/100.0)
	s.fund_change = posmod(total,100)
	s.note = "Put $%.2f in Octavia’s college fund." % (cents/100.0)
	for i in range(FUND.size()):
		if s.fund >= FUND[i] and not FUND[i] in s.photos:
			s.photos.append(FUND[i])
			if not s.has("photo_ages"): s.photo_ages={}
			s.photo_ages[i]=age()
			if not PERKS[i] in s.moves:
				s.moves.append(PERKS[i])
			if i == 3: s.bus_pass = true
			if i < 3:
				var d: String = ["market","river","uptown"][i]
				if not d in s.districts: s.districts.append(d)
			s.note += "\nFridge photo: %s. New move or perk: %s. %s" % [photo_caption(i),PERKS[i].capitalize(),["Market Rows pass and a family table.","Riverside pass and a family table.","Uptown pass and a family table.","Sonny invites you to the late card.","College planning opens."][i]]
	return true

func photo_caption(i: int) -> String:
	return ["Octavia tries to pull the tape off the jar","Madison and Octavia both blink at the same time","A bus ticket folded into Octavia’s crown","An acceptance envelope under a tomato magnet","Octavia holds up her college key"][i]

func route_hint(block: String) -> String:
	if block in s.districts: return ""
	var fare: String={"market":"100","river":"500","uptown":"1,000"}[block]
	return INTRODUCTIONS[block][2]+" or save $"+fare+"."

func check_introductions(announce: bool) -> void:
	for block in INTRODUCTIONS:
		var route: Array=INTRODUCTIONS[block]
		if block not in s.districts and s.progress.get(route[0],0)>=route[1]:
			s.districts.append(block)
			if announce: s.note+="\n"+route[3]+" "+DISTRICT_NAMES[block]+" open."

func bus(district: String) -> bool:
	if district not in s.districts: return false
	s.district = district
	return true

func family() -> void:
	s.relation += 1
	s.note = ["You hold Octavia until her hand opens in her sleep.", "Octavia makes Madison a hat from a colander.", "Octavia helps you reread your own second-grade report card.", "Octavia checks bus times for her college visit.", "The fridge is quieter without Octavia checking what’s left."][age()]
	Meal.share(self)
	if s.relation in [3,8,16]: s.note += " Madison asks you to keep this night free next week. You write it down."
	advance()

func daycare_action(action: String, option: int) -> bool:
	var packet: Dictionary = s.daycare
	if not packet.admission.is_empty(): return false
	match action:
		"notice", "contact":
			if packet[action]: return false
			packet[action] = true
			return true
		"submit":
			if not packet.notice or not packet.contact or option not in [0,1]: return false
			packet.admission = "full-day" if option == 0 else "trial"
			return true
	return false

func home_episode() -> Dictionary:
	return HomeLife.for_age(age())

func can_start_home_episode() -> bool:
	return s.slot != 1 and not s.home_episodes.has(home_episode().id)

func home_task_done(task: String) -> bool:
	var key: String = str(home_episode().id) + ":" + task
	return s.home_tasks.get(key,false)

func remember_home_task(task: String) -> bool:
	var entry := home_episode()
	if not can_start_home_episode() or task not in entry.tasks or home_task_done(task): return false
	s.home_tasks[str(entry.id)+":"+task] = true
	return true

func home_episode_ready() -> bool:
	if not can_start_home_episode(): return false
	for task: String in home_episode().tasks:
		if not home_task_done(task): return false
	return true

func complete_home_episode(option: int) -> bool:
	if not home_episode_ready() or option not in [0,1]: return false
	var entry := home_episode()
	s.home_episodes[entry.id] = {"choice":option,"day":s.day}
	s.relation += 2 if option == 1 else 1
	if option == 0: s.household_score += 1
	s.note = entry.results[option]
	advance()
	return true

func train() -> void:
	s.xp += 8
	if not "counter" in s.moves: s.moves.append("counter")
	s.note = "Sonny Dutton: ‘A break between rounds is not a character flaw.’ Counter practice completed."
	advance()

func errand() -> void:
	var amount := 6+day_key(2)%11
	s.wallet += amount
	s.note = "You picked up a small delivery. The tip was $%d." % amount
	advance()

func available_cents() -> int:
	return int(s.wallet)*100+int(s.wallet_change)

func buy_groceries(cents: int, shelf: int, items: Array, story: bool) -> bool:
	if cents <= 0 or cents > available_cents() or shelf < cents or items.size() != 3: return false
	if story and (shelf == cents or shelf > available_cents()): return false
	var remaining := available_cents()-cents
	s.wallet = floori(remaining/100.0)
	s.wallet_change = posmod(remaining,100)
	if not s.has("receipts"): s.receipts = [] if s.last_receipt.is_empty() else [s.last_receipt.duplicate(true)]
	s.last_receipt = {"day":s.day,"total":cents,"savings":shelf-cents,"items":items.duplicate()}
	s.receipts.append(s.last_receipt.duplicate(true))
	if not s.has("pantry"): s.pantry=[]
	s.pantry.append(items.duplicate())
	while s.receipts[0].day < (int(s.day/7)-1)*7: s.receipts.pop_front()
	if story:
		deposit_cents(shelf-cents)
	else:
		s.relation += 1
		s.note = "Madison puts away the groceries. The receipt goes on the fridge."
		advance()
	return true

func fight_result(won: bool, hits: int) -> void:
	if not won:
		s.note = "You lost the round. The city doesn’t put that on your rent bill."
		return
	s.wins += 1
	s.xp += 25 + clampi(hits,0,15)
	if s.xp >= 85 and not "sweep" in s.moves: s.moves.append("sweep")
	if s.xp >= 180 and not "rush" in s.moves: s.moves.append("rush")
	s.note = "Round won. Experience and moves, not grocery money."

func story_gate(q: Dictionary) -> String:
	var step:=int(s.progress.get(q.id,0))
	if step>=q.stages.size(): return "Finished. Your last choice is recorded above."
	if q.district not in s.districts:
		return route_hint(q.district)
	if q.id=="rival" and step>=2 and not quest_done("grandmas_recipe"):
		return "Finish Grandma’s Recipe in Riverside before the cook-off."
	if q.id in ["gentrified","landlord"] and s.fund<500: return "Save $500 before taking on the block."
	if q.id=="league" and step==2 and age()==0: return "Birthday bout: come back on day %d." % (DAYS[1]+1)
	if quest_stage(q).objective=="family" and s.slot==1: return "This is family time. Come back after your shift."
	if q.id in ["big_idea","debt"] and not s.credits and step in [1,2]:
		var opens:=int(s.monthly.get(q.id,0))+3
		if s.day<opens: return "Next visit on day %d." % (opens+1)
	return ""

func quest_available(q: Dictionary) -> bool:
	return q.district==s.district and story_gate(q).is_empty()

func quest_done(id: String) -> bool:
	for q in quests:
		if q.id == id: return int(s.progress.get(id,0)) >= q.stages.size()
	return false

func quest_stage(q: Dictionary) -> Dictionary:
	var step := int(s.progress.get(q.id,0))
	return q.stages[step] if step < q.stages.size() else {}

func payment_limit() -> int:
	var due := mini(int(s.debt),int(s.wallet))
	return mini(due,30) if int(s.progress.get("debt",0)) == 0 else due

func resolve_quest(q: Dictionary, option: int, purpose: String, success: bool, payment := 0) -> bool:
	if not success or not quest_available(q): return false
	var stage := quest_stage(q)
	if stage.objective != purpose or option not in [0,1]: return false
	var i := int(s.progress.get(q.id,0))
	if q.id == "debt" and purpose == "errand":
		if payment <= 0 or payment > payment_limit(): return false
	s.choices[q.id + ":" + str(i)] = option
	s.progress[q.id] = i+1
	s.note = stage.after_a if option == 0 else stage.after_b
	if q.id in ["big_idea","debt"]: s.monthly[q.id] = s.day
	if q.id in ["landlord","gentrified","inspector","rival"] and option == 1: s.community_score += 1
	if q.id in ["no_sleep","league","daycare","grandmas_recipe"] and option == 0: s.household_score += 1
	if purpose == "errand" and q.id in ["gig_night","big_idea"]:
		var earnings := (12 if option == 0 else 8) + day_key(18)%8
		s.wallet += earnings
		if q.id=="big_idea":
			var outcome: String=s.note
			deposit(earnings)
			s.note=outcome+" Brittany splits the last stall profits. "+s.note
		else: s.note += " Cash +$%d." % earnings
	if purpose == "family" and i+1 == q.stages.size() and (q.id=="pageant" or (q.id=="garage_sale" and not s.has("sale"))):
		var last_note: String = s.note
		var reward := 30 if q.id == "pageant" else 14
		s.wallet += reward
		if q.id == "pageant" or option == 0:
			deposit(reward)
			s.note = last_note+" "+s.note
		else: s.note = last_note+" Cash +$%d." % reward
	if q.id == "debt" and purpose == "errand":
		s.wallet -= payment
		s.debt -= payment
		if not s.has("debt_book"): s.debt_book = []
		s.debt_book.append({"amount":payment,"day":s.day,"balance":s.debt})
		if i+1 == q.stages.size() and s.debt > 0:
			s.progress[q.id] = i
			s.note = "The collector folds your receipt into a swan. You unfold it to check the math."
		s.note += " Paid $%d. Balance: $%d." % [payment,s.debt]
	if purpose in ["family","errand","train","cook"]:
		check_introductions(true)
		if purpose == "family":
			s.relation += 1
			if q.id == "daycare":
				s.note += " " + ("The director penciled in one trial morning." if s.daycare.admission == "trial" else "Madison sticks the full-day pickup times to the fridge.")
		if purpose == "cook" and s.slot == 1:
			# The scene settles the shift and advances the same slot after noting the outcome.
			return true
		if purpose == "train":
			s.xp += 12
			if not "counter" in s.moves: s.moves.append("counter")
		advance()
	return true

func can_finish() -> bool:
	return not s.credits and age() == 4 and s.fund >= 1000

func college_day() -> bool:
	if not can_finish(): return false
	var paths := 0
	for c in s.choices.values(): paths += 1 if c == 0 else -1
	s.ending = "The block shows up" if s.community_score >= 4 else ("On your own terms" if paths <= -5 else "A table for everybody")
	var detail := ""
	match s.ending:
		"The block shows up": detail = "People you met on the late bus carry boxes upstairs. Brittany has already negotiated for the good parking spot."
		"On your own terms": detail = "You and Madison carry the last box yourselves. Sonny texted a photograph of a shift rota with your name crossed out for the day."
		_: detail = "Madison puts napkins under a cake that lists to one side. Octavia invites her new roommate to have the first piece."
	if s.household_score >= 3: detail += " Octavia gives you a duplicate key, just in case you want to learn the bus route too."
	s.credits = true
	s.note = "%s\n\n%s\n\nOctavia leans out of the dorm doorway. ‘I know where the bus stops, Dad.’ She steps inside." % [s.ending, detail]
	return true

func new_game_plus() -> bool:
	if not s.credits: return false
	new_game(int(s.seed)+10991,s.moves.duplicate(),int(s.plus)+1)
	return true

func save_game(path := SLOT) -> bool:
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file == null: return false
	file.store_var(s)
	file.flush()
	var err := file.get_error()
	file.close()
	return err == OK and DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path)) == OK

func load_game(path := SLOT) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null: return false
	var value: Variant = file.get_var(false)
	if not value is Dictionary or value.get("version") != 1: return false
	for field in ["seed","day","slot","wallet","fund","bills","debt","relation","xp","wins","moves","districts","district","photos","choices","progress","plus","ending","credits","note"]:
		if not value.has(field): return false
	if not value.day is int or value.day < 0 or not value.slot is int or value.slot < 0 or value.slot >= SLOTS.size(): return false
	if not value.districts is Array or not value.moves is Array or not value.progress is Dictionary or not value.choices is Dictionary: return false
	for key in {"bus_pass":false,"household_score":0,"community_score":0,"monthly":{},"events_seen":[],"wallet_change":0,"last_receipt":{},"daycare":{"notice":false,"contact":false,"admission":""},"home_episodes":{},"home_tasks":{}}:
		if not value.has(key): value[key] = {"bus_pass":false,"household_score":0,"community_score":0,"monthly":{},"events_seen":[],"wallet_change":0,"last_receipt":{},"daycare":{"notice":false,"contact":false,"admission":""},"home_episodes":{},"home_tasks":{}}[key]
	s = value
	check_introductions(false)
	return true
