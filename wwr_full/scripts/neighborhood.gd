extends RefCounted
## A visiting lunch replaces one seating. Results belong to the open rail until payday.
const BOOKINGS := {
	"home":[
		["Two on the stoop","The twins trade half of everything. Don’t leave one eating alone.",["Yard eggs","G","Porch roll","CG"]],
		["Split break","Nell and the baker get ten minutes together. Both want the end piece.",["Heel melt","GG","Heel chips","FC"]],
		["Club doubles","Sonny promised the visiting club hot food. He forgot the club had partners.",["Corner hash","FG","Bell toast","GC"]]],
	"market":[
		["The extra copy","The lunch counter is paying twice. Put each carbon beside the till roll.",["Till toast","GC","Jam buns","CG"]],
		["Early opening","The baker can’t work the oven and check the clock. Read the service log.",["Proof rolls","GG","Snow cakes","CC"]],
		["Dry run","The pass is clean. Someone has already filled out the closing report.",["Pass salad","CC","Root chips","FC"]]],
	"river":[
		["Last ferry","A little skiff can only carry one box per crossing. Read the pier order.",["Quay fish","FC","Jetty pie","G"]],
		["High water","The steps are wet. The captain is loading from the other end.",["Dock hash","FG","Pilot bun","CG"]],
		["Night launch","The clinic wants separate bags for each watch. Follow the deck numbers.",["Watch fries","FF","Night roll","GC"]]],
	"uptown":[
		["Blind tasting","Nell calls texture orders instead of dish names. Pick the finish yourself.",["Corn","G","Pear","C"]],
		["Garden benefit","The roof crew want the same squash three ways. Read each finish.",["Squash","CG","Mint cake","GC"]],
		["Staff table","The critics have gone. Now feed the people who carried the plates.",["Grits","GG","Onions","FG"]]]
}
const RULES := {
	"home":"Serve 1+2, 3+4, etc. within 6s of each other.",
	"market":"Check three slips. Reading stops the clock.",
	"river":"Plate in sailing order. Prep any bag first.",
	"uptown":"Finish crisp at Fryer, seared at Grill, chilled at Cold."
}
const HELP := {
	"home":"The twins take the dinner board. No shared prep.",
	"market":"The baker sends a second grill and basket.",
	"river":"The pilot lends a hot box. No dinner burns.",
	"uptown":"Nell preps dinner tickets after the first."
}
const FINISH := {"crisp":"Fryer","seared":"Grill","chilled":"Cold"}

static func booking(s: Dictionary) -> Dictionary:
	var block: String = s.district
	var old: Dictionary = s.get("bookings",{}).get(block,{})
	var index := int(old.get("visits",0)) % 3
	var row: Array = BOOKINGS[block][index]
	var rule: String = RULES[block]
	var bonus := ""
	if block == "market":
		var stage := int(s.progress.get("inspector",0))
		if stage >= 3:
			bonus = "counter" if s.choices.get("inspector:2",0)==0 else "witness"
			rule += " Counter copies flag repeats." if bonus=="counter" else " Cooks flag false times."
		elif stage > 0:
			bonus = "copies" if s.choices.get("inspector:0",0)==0 else "bakery"
			rule += " Compare payroll." if bonus=="copies" else " Bakery sent its copies."
	if block=="river" and s.progress.get("gig_night",0)>=3:
		bonus="dispatch"
		rule+=" Dispatch preps the first bag."
	return {"block":block,"chapter":index,"title":row[0],"story":row[1],"menu":row[2],
		"rule":rule,"bonus":bonus,"score":0,"checks":0,"pairs":{},"queue":[],"wrong":0,
		"crew":s.choices.get("inspector:1",-1),"returning":old.get("won",false)}

static func setup(k: RefCounted, key: int, job: Dictionary) -> void:
	k.setup(key, 8 if job.block=="home" else 9)
	k.orders.clear()
	k.next_order=0
	k.active=-1
	k.ticket_delay=0
	k.local=job
	k.service_name=job.title
	k.shared_board=job.block=="market" and job.bonus!="witness"
	if job.block=="market" and job.crew==0: k.shared_board=false
	k.message=job.rule
	k.tick(0)

static func dish(job: Dictionary, id: int, seed: int) -> Dictionary:
	var index := posmod(seed+id,2)*2
	var steps := ["Prep"]
	for ch in job.menu[index+1]: steps.append({"G":"Grill","F":"Fryer","C":"Cold"}[ch])
	var name: String = job.menu[index]
	if job.block=="uptown":
		var cue: String = FINISH.keys()[posmod(seed+2*id+int(id/3.0),3)]
		name+=" · "+cue
		steps.append(FINISH[cue])
	steps.append("Plate")
	return {"name":name,"steps":steps,"wait":1.7 if index==0 else 2.4}

static func arrival(k: RefCounted, t: Dictionary) -> float:
	var job: Dictionary=k.local
	match job.block:
		"home": return 0.4 if t.id%2==0 else 3.8
		"river":
			if t.id==0 and job.bonus=="dispatch": t.step=1
			if t.id%3==0:
				var order: Array=[[1,0,2],[2,1,0],[2,0,1]][posmod(job.chapter+int(t.id/3.0)+k.seed,3)]
				for offset in order: job.queue.append(t.id+offset)
			return 0.45 if t.id%3!=2 else 4.2
	return 2.65

static func cue(k: RefCounted, t: Dictionary) -> bool:
	return k.local.get("block","")=="uptown" and t.step==t.recipe.steps.size()-2

static func status(k: RefCounted) -> String:
	var j: Dictionary=k.local
	match j.block:
		"home":
			var msg: String="%d pairs" % j.score
			for id in j.pairs:
				msg+=" · #%d %.1fs" % [id+1,maxf(0,j.pairs[id]+6-k.clock)]
			return msg
		"river":
			var ids: PackedStringArray=[]
			for id in j.queue: ids.append(str(id+1))
			return "Sail: "+" > ".join(ids)+"  ·  %d in order" % j.score
		"market": return "%d/3 clean slips" % j.score
	return "Crisp F / seared G / chilled C · %d first try" % j.score

static func lost(j: Dictionary, id: int) -> void:
	if j.block=="river": j.queue.erase(id)
	if j.block=="home": j.pairs.erase(id)

static func plated(k: RefCounted, t: Dictionary) -> void:
	var j: Dictionary=k.local
	match j.block:
		"home":
			if j.pairs.has(t.id):
				if k.clock-j.pairs[t.id]<=6: j.score+=1
				j.pairs.erase(t.id)
			elif (t.id ^ 1)>=k.next_order or k.orders.any(func(other): return other.id==(t.id ^ 1)):
				j.pairs[t.id ^ 1]=k.clock
		"river":
			if j.queue.front()==t.id: j.score+=1
			j.queue.erase(t.id)
		"uptown":
			if not t.get("miscall",false): j.score+=1
		"market":
			if k.served in [1,4,7]:
				j.slip=slip(j,k.seed,t.id)
				j.checks+=1

static func slip(j: Dictionary, seed: int, id: int) -> Dictionary:
	var n := 200+posmod(seed+id*37,600)
	var issue := posmod(seed+j.checks+j.chapter,3)
	var paid := n if issue==1 else n-1
	var minute := 10+posmod(seed+id,30)
	var cited := minute-5 if issue==2 else minute+3
	var evidence := "Till · paid #%d. Door opened 6:%02d.\nVisit #%d at 6:%02d · payment due." % [paid,minute,n,cited]
	if j.crew==1: evidence+=" Other kitchens confirm the paid number is #%d." % paid
	match j.bonus:
		"copies": evidence+=" Payroll filed #%d." % paid
		"bakery": evidence+=" Baker unlocked at 6:%02d." % minute
		"counter": evidence+=" Duplicate stamp." if issue==1 else " Number clear."
		"witness": evidence+=" Staff dispute the time." if issue==2 else " Staff saw the visit."
	return {"text":evidence,"issue":issue,"retry":false}

static func answer(j: Dictionary, pick: int) -> bool:
	if not j.has("slip"): return false
	if pick!=j.slip.issue:
		j.slip.retry=true
		return false
	if not j.slip.retry: j.score+=1
	j.erase("slip")
	return true

static func target(j: Dictionary) -> int:
	return {"home":3,"market":2,"river":7,"uptown":7}[j.block]

static func dinner(job: Dictionary, k: RefCounted) -> void:
	if job.score<target(job): return
	k.aid=job.block
	if k.aid=="home": k.shared_board=false
	k.message=HELP[job.block]+" "+k.message

static func record(s: Dictionary, j: Dictionary) -> void:
	if not s.has("bookings"): s.bookings={}
	var old: Dictionary=s.bookings.get(j.block,{})
	var won: bool=j.score>=target(j)
	s.bookings[j.block]={"visits":old.get("visits",0)+1,"won":won,"best":maxi(j.score,old.get("best",0)),"title":j.title}
	s.note+="\n%s · %d/%d for dinner help. " % [j.title,j.score,target(j)]+("Crew stayed." if won else "Crew went home.")
