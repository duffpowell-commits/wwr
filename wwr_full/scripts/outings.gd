extends RefCounted
## Door index, first clue, door index, second clue, saved album line.
const TRAILS := {
	"home":[
		[0,"The cook saved a stack of soft napkins for the stroller.",2,"Brittany is selling bibs beside a truck that doesn't exist.","Sonny’s napkin bib. First stain: sweet potato."],
		[1,"She left a red sock upstairs.",3,"Its twin was turned in to the driver on the morning route.","Two red socks. Neither is on a foot."],
		[2,"A folding business has started trading stickers.",0,"Find the person with a spatula and the matching chef sticker.","A sticker on a sticker on Sonny’s sleeve."],
		[3,"The earliest route has scholarship forms in a rack.",1,"Bring a pen upstairs and let her fill them in.","Her first signature without asking where the line is."],
		[0,"The old boss has her first order slip.",1,"She knows exactly where the fridge magnets are.","A ticket dated the week she was born. No charge."]],
	"market":[
		[1,"Find the small chairs with names on the backs.",2,"A neighbor is baking bread shaped like a chair.","A roll clutched by both ends."],
		[2,"The window with the flour handprints needs a new one.",0,"Find a piece of fruit the same size as her print.","One apple. Three tiny bites."],
		[0,"Buy nothing. Find a clean cardboard box by the produce.",1,"Drop off a cardboard castle with the smallest class.","A crooked tower, defended by a roomful of kings."],
		[1,"She offered to read a story to the morning class.",3,"Catch the driver before the last school run.","A bus full of kids yelling the ending."],
		[3,"Meet her at the stop the night she comes back.",2,"She left her overnight bag where the cinnamon rolls cool.","She bought an extra roll for the ride back."]],
	"river":[
		[2,"A courier found a spare wheel for the stroller.",0,"The secondhand table has a wrench in a cookie tin.","The first smooth ride all month."],
		[0,"A volunteer is giving away picture books after service.",3,"Take the book to the bench by the timetable.","A bus held for the end of a story."],
		[3,"Photograph the route number beside the stop.",2,"Find the desk where drivers draw shortcuts.","Her first map. The river is purple."],
		[1,"Ask the clerk for a blank loan worksheet.",0,"The volunteers have a used calculator.","Interest calculated in shifts. She checks twice."],
		[2,"A meal delivery came back with a thank-you note.",1,"Hand it to the clerk who paid for the delivery.","The receipt says paid. She keeps it."]],
	"uptown":[
		[2,"Take the long stairs to the rooftop garden.",3,"Find the bench where the late bus idles.","Mint on the blanket. She slept the whole ride."],
		[1,"She wants a paper hat from the judges.",0,"Make a hat for the person behind the biggest desk.","The youngest executive refuses lunch."],
		[0,"Pick up the junior contest rules in the lobby.",1,"Read the rules aloud to the tasting panel.","A judge solemnly eats a cracker with jam."],
		[2,"The empty apartment has the view she wanted to draw.",1,"Find the chef whose menu needs a cover.","She signs her drawing. They pay her in cash."],
		[3,"Wait for her to get off the campus shuttle.",2,"Carry one bag upstairs. She gets the heavy one.","You take the stairs. She waits on every landing."]]
}

static func id_for(block: String, age: int) -> String:
	return block+":"+str(age)

static func available(s: Dictionary, age: int) -> bool:
	return s.slot!=1 and not s.get("album",{}).has(id_for(s.district,age))

static func begin(s: Dictionary, age: int) -> void:
	if not available(s,age): return
	if not s.has("album"): s.album={}
	s.outing={"block":s.district,"age":age,"step":0}

static func stop(c: RefCounted, at: int) -> bool:
	if not c.s.has("outing"): return false
	var p: Dictionary = c.s.outing
	if p.block!=c.s.district or p.age!=c.age() or not available(c.s,p.age): return false
	var data: Array = TRAILS[p.block][p.age]
	if data[2*p.step]!=at: return false
	if p.step==0:
		p.step=1
		return true
	c.s.album[id_for(p.block,p.age)]=data[4]
	c.s.note=data[4]
	c.s.relation+=1
	c.s.erase("outing")
	c.advance()
	return true
