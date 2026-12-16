extends RefCounted
## Weighted routes. Minutes describe the trip, not a countdown in real time.
const NAMES := ["Dispatch","Fish sheds","Clinic","Red steps","Pier 6","Ferry gate"]
const LINKS := [{1:3,2:3},{0:3,2:2,3:3},{0:3,1:2,4:2},{1:3,4:4,5:2},{2:2,3:4,5:2},{3:2,4:2}]
const TRIPS := [
	{"stops":[3,5],"limit":10,"tasks":["Collect the fries","Deliver without ringing"],"beats":["The cook puts the fries in a cup. ‘So you can tell her they're upright.’","A porch light flashes twice. The doorbell has a tiny sleeping bag taped over it."]},
	{"stops":[4,3],"limit":10,"tasks":["Pick up the fare","Pull over by the steps"],"beats":["Four adults, one car seat, zero children. ‘It's for the trophy,’ says the fare.","The fare gives your parallel parking two stars. He wants to rate your footwork next."]},
	{"stops":[1,5,4],"limit":12,"tasks":["Load the soup","Drop off two bowls","Return the empty jars"],"beats":["The cook tied each lid down with twine. ‘The last guy drove like a blender.’","The night crew shares one table. They insist you take the clean jars back.","Five singles under the last jar. The memo reads: FOR YOUR KID. NOT THE APP."]}
]

static func start(index: int, option: int) -> Dictionary:
	return {"index":index,"option":option,"at":0,"minutes":0,"step":0,"active":true,"log":"The meter is running. Only travel spends minutes."}

static func route(job: Dictionary) -> Array:
	return TRIPS[job.index].stops

static func finished(job: Dictionary) -> bool:
	return job.step >= route(job).size()

static func cost(job: Dictionary, destination: int) -> int:
	var normal := int(LINKS[job.at].get(destination,0))
	if normal == 0: return 0
	if job.option == 1 and 1 in [job.at,destination]: return normal+1
	return normal

static func travel(job: Dictionary, destination: int) -> bool:
	var minutes := cost(job,destination)
	if minutes == 0 or finished(job): return false
	job.minutes += minutes
	job.at = destination
	job.log = "Arrived at "+NAMES[destination]+"."
	return true

static func close_stop(job: Dictionary) -> bool:
	if finished(job) or job.at != route(job)[job.step]: return false
	job.log = TRIPS[job.index].beats[job.step]
	job.step += 1
	return true

static func bonus(job: Dictionary) -> int:
	return 5 if finished(job) and job.minutes <= TRIPS[job.index].limit else 0

# Repeatable local work is separate from the Riverside story and its parked fare.
const Street=preload("res://scripts/street.gd")
const LOCAL := {
	"home":[0,["Onion rings","Somebody ordered rings. He says he isn't ready for commitment.","He wears one home."],["Tomato soup","One bowl. Please tape the lid. My last driver wore it.","A spoon pokes out through the mail slot."],["Stack of toast","Dry. Eight slices. We're rebuilding a gingerbread house.","The foreman calls it load-bearing."]],
	"market":[2,["Butter rolls","Six, all stuck together if you can.","A kid tears them apart like a concert ticket."],["Apple pie","Birthday emergency. Already own a candle.","She gets a wish and a very small fire drill."],["Rye loaf","Keep it whole. My husband just bought a bread knife.","He was waiting in the window."]],
	"river":[0,["Bean stew","It's a fundraiser. Please keep the ladle this time.","A woman counts your change into a collection plate."],["Deviled eggs","There's an egg-shaped gap at our potluck.","Twelve places open up around you."],["Coffee urn","We have a meeting. Everybody is asleep.","Someone starts taking minutes."]],
	"uptown":[1,["Sample plate","I judge the cook-off from home. One of everything.","She scores the packaging first."],["Burnt ends","Save me the edges. Don't let them trim it pretty.","He counts the crispy corners."],["Lemon ice","Something cold and sour. The boss is already here.","They set it in front of an empty chair."]]
}

static func collect_job(ui:Node) -> void:
	var c=ui.c
	var kitchen:int=LOCAL[c.s.district][0]
	var doors:Array=[0,1,2,3]
	doors.erase(kitchen)
	var key:int=c.day_key(12)+c.s.slot
	var first:int=key%3
	var other:int=(first+1+(key/3)%2)%3
	var orders:Array=[1+(key/6)%3,1+(key/6+1+(key/18)%2)%3]
	c.s.bags={"pickup":kitchen,"packed":false,"delivered":[],"at":-1,"dest":[doors[first],doors[other]],"orders":orders,"log":"Two orders, one pickup. Drop them in either order."}

static func docket(ui:Node) -> void:
	var c=ui.c
	var job:Dictionary=c.s.bags
	var block:Array=Street.BLOCKS[c.s.district]
	ui.hud.text="DELIVERY   /   $%d tip   /   %s" % [6+c.day_key(2)%11,"Replaces shift" if c.s.slot==1 else "One slot"]
	ui.text.text=job.log
	if not job.packed:
		ui.work.text="Collect both orders at "+block[job.pickup][0]+". Tap a stop, then open its door."
	else:
		var stops:PackedStringArray=[]
		for i in 2:
			if i not in job.delivered: stops.append(block[job.dest[i]][0])
		ui.work.text="Deliver to: "+" and ".join(stops)+". Open the door to check the order."

static func at_door(ui:Node,at:int) -> void:
	var job:Dictionary=ui.c.s.bags
	if not job.packed:
		if at!=job.pickup:
			ui.text.text="Empty hands. Pick up both bags first."
			return
		job.packed=true
		job.log="Both bags are ready. Ask at each door which one is theirs."
	elif at not in job.dest or job.dest.find(at) in job.delivered:
		ui.text.text="No more orders here."
		return
	else:
		job.at=at
		ui.mode="handoff"
	ui.save()
	ui.render()

static func handoff(ui:Node) -> void:
	var c=ui.c
	var job:Dictionary=c.s.bags
	var menu:Array=LOCAL[c.s.district]
	var customer:int=job.dest.find(job.at)
	ui.stage_title.text=Street.BLOCKS[c.s.district][job.at][0]
	ui.text.text=menu[job.orders[customer]][1]
	ui.work.text="Which bag belongs here?"
	for i in 2:
		if i in job.delivered: continue
		ui.btn(ui.rows,"bag_"+str(i),menu[job.orders[i]][0],func():
			if ui.mode!="handoff" or i in job.delivered: return
			if i!=customer:
				ui.work.text="“That’s for the other stop.” Try the other bag."
				return
			job.delivered.append(i)
			job.log=menu[job.orders[i]][2]
			job.at=-1
			if job.delivered.size()==2:
				c.s.erase("bags")
				c.errand()
				c.s.note=job.log+" "+c.s.note
				ui.save()
				ui.to_city()
			else:
				ui.mode="walk"
				ui.save()
				ui.render())
