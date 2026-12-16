extends RefCounted
## One booking on an ordinary dinner rail, never an extra activity or paycheck.
const BOOTHS := [
	["Inez", "The bus driver folds her timetable into a fan.", "She’s teaching a relief driver. Two forks, one break.", "The trainee is driving. Inez gets a window seat.", ["Cab melt","Grill","Cold"], ["Route hash","Fryer","Grill","Cold","Grill"]],
	["Mo", "A kid rules a bus map on a napkin.", "Mo has filled in the streets that don’t get a bus.", "Mo brings Nell a printed copy. Our corner is a star.", ["Stop fries","Fryer","Cold"], ["Map toast","Grill","Cold","Grill","Cold"]],
	["Alma", "She’s correcting her hat in the mural again.", "Alma’s painted a second chair into the scene.", "The chair now holds a cook. ‘You stand enough.’", ["Hat toast","Grill","Grill"], ["Booth cakes","Cold","Fryer","Grill","Cold"]]
]

static func tonight(state: Dictionary) -> Dictionary:
	if state.day<6 or (state.day-6)%5!=0: return {}
	var id:=int((state.day-6)/5.0)%BOOTHS.size()
	var row:Array=BOOTHS[id]
	var record:Dictionary=state.get("regulars",{}).get(row[0],{})
	var last:int=record.get("last",0)
	var visits:int=record.get("visits",0)
	return {"who":row[0],"story":row[1+mini(visits,2)],"known":visits>0,"last":last,"menu":[row[4+last],row[5-last]]}

static func book(state:Dictionary, line:Dictionary, kitchen:RefCounted, option:int) -> void:
	var guest:=tonight(state)
	if guest.is_empty(): return
	var meal:Array=guest.menu[option]
	var steps:=["Prep"]
	steps.append_array(meal.slice(1))
	steps.append("Plate")
	var ticket:Dictionary=kitchen.orders[0]
	ticket.recipe={"name":meal[0],"steps":steps,"wait":1.8}
	ticket.deadline=kitchen.clock+(15 if option==0 else 32)
	line.regular={"who":guest.who,"dish":meal[0],"pick":guest.last if option==0 else 1-guest.last,"served":false}
	kitchen.message="%s · %s. %s" % [guest.who,meal[0],"Box it before the bus leaves." if option==0 else "Eat in. Watch the other tickets."]

static func settle(state:Dictionary, line:Dictionary) -> void:
	if not line.has("regular"): return
	var visit:Dictionary=line.regular
	if not visit.served:
		state.note+=" "+visit.who+" missed dinner. No new usual."
		return
	if not state.has("regulars"): state.regulars={}
	var count:int=state.regulars.get(visit.who,{}).get("visits",0)
	state.regulars[visit.who]={"last":visit.pick,"visits":count+1}
	state.note+=" %s: “%s next time, too.”" % [visit.who,visit.dish]
