extends RefCounted

const LOCATIONS := [Vector2(-2.8,-.2),Vector2(2.8,-2.1)]
const TABLE := Vector2(0,-3.35)
const EPISODES := [
	{"id":"first_morning","title":"Before the first shift","tasks":["lunch","diaper_bag"],
	"labels":["Counter: pack lunch","Sofa: check the diaper bag"],
	"task_notes":["Madison put tomorrow’s leftovers in a deli tub. There is not a clean lid that fits it.","You find the blue pacifier in a pocket you didn’t know the bag had."],
	"decision":"Madison has her shoes on but hasn’t moved. There’s time to sit together or write out the morning handoff, not both.",
	"choices":["Write a handoff","Sit together"],"results":["You write: bottle, blue pacifier, call me anyway. Madison folds it before you leave.","Madison tells you one thing that happened yesterday that wasn't on the calendar. Neither of you checks the time."]},
	{"id":"toddler_day","title":"Two shoes and one sock","tasks":["shoe","song"],
	"labels":["Hall: find the missing shoe","Window: choose the goodbye song"],
	"task_notes":["The missing shoe is in the shopping bag. Octavia is still looking for it under her own foot.","Octavia picks the song she has heard every day for six months. It is still a surprise to her."],
	"decision":"She can put the shoe on herself if you wait. Madison can hold the door a little longer.",
	"choices":["Give her time","Carry her downstairs"],"results":["The shoe is on the wrong foot. Octavia’s look tells you this is not news.","She puts her arm around your neck. The song continues past the bottom stair."]},
	{"id":"kid_route","title":"Permission slip","tasks":["slip","bus_map"],
	"labels":["Counter: find the permission slip","Shelf: unfold the bus map"],
	"task_notes":["Octavia has drawn a box beside ‘parent signature’ in case you didn’t know where to write.","The bus map is a few years out of date. She circles the stop with the broken seat from memory."],
	"decision":"The field trip is across town. Octavia asks if you’ll ride that route with her before Friday.",
	"choices":["Mark the places she knows","Ride it with her"],"results":["She draws a landmark for every transfer, including the bakery that always looks closed.","You miss your first transfer on purpose. She works out the next one."]},
	{"id":"teen_answer","title":"Personal statement","tasks":["draft","shift_calendar"],
	"labels":["Shelf: read Octavia’s marked draft","Counter: check the shift calendar"],
	"task_notes":["She left a note on page two: ‘Circle what sounds like me, not what sounds correct.’","Madison found a night when you’re both off. Someone still needs to decide what to do with it."],
	"decision":"At the table she asks whether she sounds too much like home. You can answer, or you can ask her to read it aloud.",
	"choices":["Point to your favorite line","Listen to her read it"],"results":["You point to the line about the bus windows frosting up inside. She’d almost deleted it.","She stops halfway through, then finishes without looking down. You leave the spelling alone."]},
	{"id":"college_after","title":"A kitchen down the hall","tasks":["key","recipe"],
	"labels":["Shelf: find the duplicate key","Counter: copy the recipe card"],
	"task_notes":["The duplicate key is clipped to a bus pass. The tag has your name on it.","You write the part about the onions in larger letters. She has heard this story before."],
	"decision":"Octavia is texting about her first communal dinner. You could show up with food or let her make it and offer to do the dishes.",
	"choices":["Bring something to share","Offer to wash up"],"results":["Your container comes back empty. She texts a picture of four mismatched plates.","She leaves the best pan for you. It takes more than one soak."]}
]

static func for_age(age_index: int) -> Dictionary:
	return EPISODES[clampi(age_index,0,EPISODES.size()-1)]
