extends RefCounted
## Evenings become available in sequence. No disappearing events as Octavia ages.
const NIGHTS := [
	{"at":3, "title":"Dinner for two, standing up",
	"prompt":"Madison has two clean forks. Every chair is covered in laundry. ‘What do you want to do with our glamorous evening?’",
	"plans":["Fold enough for two seats","Put a towel on the fire escape"],
	"reply":["Under the pile is a little paper chef’s hat. ‘You came home wearing this on our first date.’","She sits with her feet through the bars. ‘Can you hear that? Somebody else is doing dishes.’"],
	"answers":["Make up a fancy menu","Split the last dumpling"],
	"result":["She orders the chef’s selection. The chef selects the container with a lid.","Madison gives you the bigger half. You switch forks when she looks away."],
	"memory":"two clean forks"},
	{"at":8, "title":"A quarter in the jukebox",
	"prompt":"The laundromat jukebox takes the same coins as the dryer. Madison turns one over. ‘It’s the last one.’",
	"plans":["Play the song","Get nine minutes of heat"],
	"reply":["It plays the B-side. ‘That is absolutely not the one I remember.’","Madison taps a beat on the dryer. ‘All right, you’re the expensive entertainment.’"],
	"answers":["Sing along badly","Dance between the carts"],
	"result":["A man folding towels supplies the harmony. He knows the words. Neither of you does.","The wheel on the nearest cart squeaks in time. Madison dips you on the spin cycle."],
	"memory":"the laundromat song"},
	{"at":16, "title":"Open late",
	"prompt":"The diner’s sign blinks OPEN, then PEN. Madison has a napkin and one of Sonny’s pens. ‘What would you do with a whole free Tuesday?’",
	"plans":["Draw a map out of town","Write a breakfast menu"],
	"reply":["‘You drew a bus stop before you drew the ocean.’ She adds a little umbrella.","‘You’re off the clock and you’ve put yourself on eggs.’ She crosses out your name."],
	"answers":["Ask for her Tuesday","Leave the page blank together"],
	"result":["She draws a park bench and two terrible pigeons. You add a third.","You leave space for a day you don’t have to plan. Madison pockets the napkin."],
	"memory":"a diner napkin"}
]

const BOX := ["Pan with a crooked handle","Two clean forks","Bus map with coffee ring"]
const FOLLOW := ["Octavia has already claimed the pan for Sunday eggs.","One fork is for someone she hasn’t met yet.","She folds the map so home is on the outside."]
const STOPS := ["Bakery","Stadium","Campus library"]

static func ready(s: Dictionary) -> bool:
	var i: int = s.get("evenings",[]).size()
	return s.slot == 2 and s.district == "home" and i < NIGHTS.size() and s.relation >= NIGHTS[i].at

static func answer(c: RefCounted, pick: int) -> bool:
	if pick not in [0,1] or not ready(c.s) or not c.s.has("evening_plan"): return false
	if not c.s.has("evenings"): c.s.evenings = []
	var n: Dictionary = NIGHTS[c.s.evenings.size()]
	c.s.evenings.append([c.s.evening_plan,pick])
	c.s.erase("evening_plan")
	c.s.note = n.result[pick]
	c.s.relation += 2
	c.s.household_score += 1
	c.advance()
	return true
