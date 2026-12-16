extends RefCounted
## The fee was crooked. That doesn't make every kitchen complaint false.
## Join a delivery or repair record to its destination, then choose how to reopen.
const FILES := {
	"market":{
		"gate":1,"title":"The flour trail","host":"inspector","actor":1,
		"call":"The bakery has a bad sack. The inspector copied the complaint onto every invoice. Find the batch with a broken seal, then the cart that took it.",
		"log":["Miller · blue string, seal intact","Driver · green string, torn seam","Till · one sack refunded, color missing"],
		"floor":["Roll cart · green fibers","Bread van · blue string","Pie stall · empty bin"],"proof":[1,0],
		"correction":"The till has a total, no color. Trace the torn seam by the string.",
		"verdict":"The roll cart sends its flour back. The baker spends her refund on a different grain. Which supplier gets dinner?",
		"plans":[["Mill corn","Corn cakes","GCG","Pan crisp","GC"],["Orchard","Pear rings","FCF","Apple ice","CC"]],
		"result":["The baker gives the mill a key. The first delivery is still warm.","The orchard brings the bruised fruit, too. The baker makes a syrup."]},
	"home":{
		"gate":2,"title":"The long cord","host":"league","actor":1,
		"call":"A cook smelled hot plastic before the rush. The slip blames the mixer. Find what stopped when circuit B tripped, then trace it to the socket.",
		"log":["Mixer kept running on A","Lamp dark since last Friday","Toast press stopped with B"],
		"floor":["North plug · A","Island plug · C","South plug · B"],"proof":[2,2],
		"correction":"Only one machine stopped during the trip. Look for the same letter at the wall.",
		"verdict":"The electrician takes the south socket out of service. Sonny opens a temporary counter next door. Who runs it?",
		"plans":[["The porch crew","Step sliders","GC","Stoop eggs","GG"],["The night crew","Shift hash","FG","Wake fries","FF"]],
		"result":["The twins hang a bell on the neighbor’s door. It rings twice for every table.","People in aprons fill the booths. For once they eat while it’s hot."]},
	"river":{
		"gate":2,"title":"One missing lid","host":"gig_night","actor":0,
		"call":"A courier brought back an open box. Identify the load that came off the ferry after the latch broke at 8:12, then find its consignee.",
		"log":["Skiff 8:13 · lot D","Ferry 8:14 · lot C","Ferry 8:08 · lot A"],
		"floor":["Depot · lot D","Clinic · lot C","Chapel · lot A"],"proof":[1,1],
		"correction":"Check both the boat and the time before you match the letter.",
		"verdict":"The clinic gets a fresh order. The captain needs a replacement route while the ferry box is out. Who can carry the next service?",
		"plans":[["Bike relay","Pedal cakes","GCG","Bridge corn","CG"],["Cold launch","Lake slaw","CC","Dock curls","FC"]],
		"result":["A bicycle bell rings before every pickup. The clinic sends a light for the handlebars.","The pilot trades a seat for an ice chest. Nobody has to sit on it."]},
	"uptown":{
		"gate":3,"title":"The wrong card","host":"rival","actor":0,
		"call":"A menu card lost its ingredient list. Find the replacement printed between the noon edit and the 12:10 recall, then pull the matching stand.",
		"log":["12:06 · revision V","11:58 · revision T","12:12 · revision W"],
		"floor":["Terrace · W","Lobby · T","Roof · V"],"proof":[0,2],
		"correction":"The first print predates the edit. The last one already includes the correction.",
		"verdict":"Nell replaces the cards before service. Two groups offer to write the next menu with the cooks.",
		"plans":[["Rooftop tenants","Mint toast","CGC","Garden melt","GG"],["Hotel porters","Bell fries","FGF","Lobby stack","FG"]],
		"result":["The tenants print a menu on the back of the rent notice. The garden gets a credit.","The porters leave a copy on every night cart. The lobby stays open another hour."]}
}

static func available(s: Dictionary) -> bool:
	return s.slot!=1 and int(s.progress.get("inspector",0))>=FILES[s.district].gate and not s.get("repairs",{}).has(s.district)

static func open(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	if not available(s): return
	if not s.has("leads"): s.leads={}
	if not s.leads.has(s.district): s.leads[s.district]={"log":-1,"floor":-1,"proved":false,"retry":false}
	s.following=true
	var f: Dictionary=FILES[s.district]
	ui.arena.stage_story(f.host,f.actor)
	ui.mode="followup"
	ui.save()
	ui.render()

static func controls(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	var f: Dictionary=FILES[s.district]
	var lead: Dictionary=s.leads[s.district]
	ui.stage_title.text=f.title
	ui.hud.text="AFTER INSPECTION   /   "+ui.c.DISTRICT_NAMES[s.district]
	if lead.proved:
		ui.text.text=f.verdict
		ui.work.text="One slot. The new dinner menu stays here. No extra pay."
		for i in 2:
			var p: Array=f.plans[i]
			ui.btn(ui.rows,"plan_"+str(i),p[0]+" · "+p[1]+" + "+p[3],func(): reopen(ui,i))
	else:
		var field: String="log" if lead.log==-1 else "floor"
		ui.text.text=f.call
		ui.work.text=f.correction if lead.retry else ("Check the log." if field=="log" else f.log[lead.log]+" · Match the destination.")
		for i in 3:
			ui.btn(ui.rows,"trace_"+str(i),f[field][i],func():
				lead[field]=i
				if field=="floor":
					lead.proved=[lead.log,lead.floor]==f.proof
					if not lead.proved:
						lead.retry=true
						lead.log=-1
						lead.floor=-1
				ui.save()
				ui.render())
	var row: HBoxContainer=ui.pair()
	ui.btn(row,"park","Keep notes · free",func(): s.erase("following"); ui.save(); ui.to_city())
	if lead.log!=-1 and not lead.proved:
		ui.btn(row,"unpin","Change lead",func(): lead.log=-1; ui.save(); ui.render())

static func reopen(ui: Node, pick: int) -> void:
	var s: Dictionary=ui.c.s
	if ui.mode!="followup" or not available(s) or not s.leads[s.district].proved or pick not in [0,1]: return
	var f: Dictionary=FILES[s.district]
	if not s.has("repairs"): s.repairs={}
	s.repairs[s.district]={"plan":pick,"service":0,"day":s.day}
	s.note=f.result[pick]+" Try "+f.plans[pick][0]+" at dinner here."
	s.erase("following")
	s.leads.erase(s.district)
	ui.c.advance()
	ui.save()
	ui.to_city()

static func offer(s: Dictionary) -> Dictionary:
	if not s.get("repairs",{}).has(s.district): return {}
	var record: Dictionary=s.repairs[s.district]
	var p: Array=FILES[s.district].plans[record.plan]
	return {"title":p[0],"menu":p.slice(1),"block":s.district,"visits":record.service}

static func setup(s: Dictionary, rail: Dictionary, k: RefCounted, key: int, count: int) -> void:
	var job:=offer(s)
	k.setup(key,count)
	k.contract=job
	k.service_name=job.title
	k.shared_board="C" in job.menu[1] or "C" in job.menu[3]
	k.orders[0].recipe=dish(job,0,key)
	k.ticket_delay=2.8
	k.message="Two dishes. Watch the shared stations. "+("Returning crew swaps sides halfway." if job.visits>0 else "Opening dinner.")
	rail.contract=job

static func dish(job: Dictionary, id: int, key: int) -> Dictionary:
	var index:=posmod(key+id+(1 if job.visits>0 and id>=4 else 0),2)*2
	var steps:=["Prep"]
	var order: String=job.menu[index+1]
	if job.visits>0 and id>=4: order=order.reverse()
	for code in order: steps.append({"G":"Grill","C":"Cold","F":"Fryer"}[code])
	steps.append("Plate")
	return {"name":job.menu[index],"steps":steps,"wait":1.7 if index==0 else 2.4}

static func settle(s: Dictionary, rail: Dictionary, k: RefCounted) -> void:
	if not rail.has("contract"): return
	var job: Dictionary=rail.contract
	if k.served*2>=k.total:
		s.repairs[job.block].service+=1
		s.note+="\n"+job.title+" asks to trade sides next time."
	else: s.note+="\n"+job.title+" needs another trial dinner."
