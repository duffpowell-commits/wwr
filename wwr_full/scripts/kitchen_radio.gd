extends RefCounted
## A family recording becomes an order. The opening and closing sounds set its route.
const SHOWS := [
	{"title":"The midnight station","intro":"Octavia bangs the tray. You answer with a spoon. She stops, waiting for the next sound. Madison reaches for the record button.",
	"clips":["Pan tap","Ice rattle","Fryer hiss"],"lines":["She hits the tray twice.","The cubes settle. One eye opens.","She yawns in the middle of the hiss."],
	"choice":["Send Sonny the whole thing","Keep her voice at home"],
	"result":["Sonny taps twice on the pass for another take.","You hum her part for the crew. Nobody gets the rhythm right."],
	"dish":"Midnight eggs","ending":"a fist trying to keep time"},
	{"title":"One more stop","intro":"Octavia has made a bus out of chairs. She wants a radio ad. You have two stops before the passenger in the laundry basket falls asleep.",
	"clips":["Brakes","Door bell","Seat squeak"],"lines":["‘Sssstop!’ She plants both feet.","She checks your ticket. It’s a sock.","The passenger turns out to be a very patient cat."],
	"choice":["Let her announce the stops","Trade places at the wheel"],
	"result":["She names every stop after somebody she knows.","Your first stop is the back of the sofa. She pulls the cord."],
	"dish":"Transfer toast","ending":"a cat getting off at the sofa"},
	{"title":"Reporter at large","intro":"A school assignment. ‘Find someone with a job you don’t want.’ Octavia sits down with you, a recorder and no visible doubts.",
	"clips":["Best sound?","Worst burn?","When do you quit?"],"lines":["‘The latch when I get home.’ She holds the mic closer.","You point at the little dot on your thumb. ‘The one you kissed better.’","‘Tonight? Ten.’ She doesn’t lower the mic."],
	"choice":["Ask her the same questions","Tell her about your first shift"],
	"result":["She wants to report from a city bus. ‘You can find everybody there.’","You tell her you cried in the cooler. She asks before she lets the class hear that part."],
	"dish":"Press melt","ending":"a long pause after a good question"},
	{"title":"Dead air","intro":"Her audition for campus radio runs long. ‘One cut, Dad. And don’t say it’s fine.’ Pick the two clips to keep, in order.",
	"clips":["Front door","Last check","First light"],"lines":["Madison: ‘Hold the door, my hands are full.’","Sonny reads a ticket for a cook who left years ago.","Brittany unfolds the table on a sidewalk still wet from the street sweeper."],
	"choice":["Leave a gap for her sign-off","Go out on the room sound"],
	"result":["‘This is Octavia. I’ll be back after the break.’ You believe her.","You hear your own laugh. ‘I thought you were cutting that.’ ‘Nope.’"],
	"dish":"Aircheck stack","ending":"her first serious edit"},
	{"title":"Room tone","intro":"Octavia calls from a hallway. ‘Everyone else brought music. I want thirty seconds of home.’ You point the phone around the kitchen.",
	"clips":["Jar lid","Ice chute","Last batch"],"lines":["A dime trapped in the threads drops free.","Madison asks if anybody wants a drink.","The basket rattles. From the phone, a perfect imitation."],
	"choice":["Ask for her station ID","Leave the channel open"],
	"result":["For the first time you hear her introduce herself with the name of another city.","She puts the phone on a windowsill. You wash up with two kitchens running."],
	"dish":"Hall special","ending":"two rooms full of people making dinner"}
]
const STATIONS := ["Grill","Cold","Fryer"]
const SONG := [[0,1,2],[2,1,0],[1,2,0],[0,2,1],[0,1,2]]

static func available(c: RefCounted) -> bool:
	return c.s.slot!=1 and c.s.day>0 and not c.s.get("shows",{}).has(c.age())

static func begin(ui: Node) -> void:
	if not available(ui.c): return
	ui.c.s.recording={"age":ui.c.age(),"mix":[]}
	ui.mode="radio"
	ui.arena.family_print(ui.c.age(),ui.c.age())
	ui.save()
	ui.render()

static func controls(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	var take: Dictionary=s.recording
	var age: int=take.age
	var show: Dictionary=SHOWS[age]
	var mix: Array=take.mix
	ui.stage_title.text=show.title
	ui.hud.text="KITCHEN RADIO   /   %d of 2 clips   /   1 family slot on air" % mix.size()
	ui.text.text=show.intro
	if mix.is_empty():
		var older: Array=s.get("shows",{}).values()
		if not older.is_empty():
			var prior: Dictionary=older.back()
			ui.work.text=("Last time on air: " if prior.pick==0 else "From the private tape: ")+SHOWS[prior.age].lines[prior.mix.back()]
	else:
		var notes: PackedStringArray=[]
		for i in mix: notes.append(show.lines[i])
		ui.text.text="\n".join(notes)
		ui.work.text=show.dish+" · "+route(take)
	if mix.size()<2:
		for i in 3:
			ui.btn(ui.rows,"clip_"+str(i),show.clips[i]+" · "+STATIONS[SONG[age][i]],func():
				if mix.size()>=2 or i in mix: return
				mix.append(i)
				ui.save()
				ui.render()).disabled=i in mix
	else:
		for i in 2:
			ui.btn(ui.rows,"air_"+str(i),show.choice[i],func(): finish(ui,i))
	var pair: HBoxContainer=ui.pair()
	ui.btn(pair,"rewind","Undo",func(): mix.pop_back(); ui.save(); ui.render()).disabled=mix.is_empty()
	ui.btn(pair,"discard","Discard · free",func(): s.erase("recording"); ui.save(); ui.to_city())

static func route(take: Dictionary) -> String:
	var steps: PackedStringArray=[]
	for clip in take.mix: steps.append(STATIONS[SONG[take.age][clip]])
	return " > ".join(steps)

static func finish(ui: Node, pick: int) -> void:
	var c: RefCounted=ui.c
	var s: Dictionary=c.s
	if ui.mode!="radio" or not available(c) or not s.has("recording") or pick not in [0,1]: return
	var take: Dictionary=s.recording
	if take.age!=c.age() or take.mix.size()!=2: return
	var show: Dictionary=SHOWS[take.age]
	take.pick=pick
	take.played=false
	if not s.has("shows"): s.shows={}
	s.shows[take.age]=take
	s.erase("recording")
	s.relation+=1
	s.note=show.result[pick]+" Next regular shift: "+show.dish+" · "+route(take)+"."
	c.advance()
	ui.save()
	ui.to_city()

static func request(s: Dictionary, rail: Dictionary, k: RefCounted) -> void:
	for take in s.get("shows",{}).values():
		if take.played: continue
		var steps:=["Prep"]
		for clip in take.mix: steps.append(STATIONS[SONG[take.age][clip]])
		steps.append("Plate")
		var title: String=SHOWS[take.age].dish
		k.orders[0].recipe={"name":title,"steps":steps,"wait":1.6}
		rail.radio={"age":take.age,"served":false}
		k.message="Octavia’s mix · "+title+" · "+route(take)
		return

static func settle(s: Dictionary, rail: Dictionary) -> void:
	if not rail.has("radio"): return
	var take: Dictionary=s.shows[rail.radio.age]
	take.played=rail.radio.served
	if take.played:
		s.note+="\n"+SHOWS[take.age].dish+" sold. "+("Sonny calls for an encore." if take.pick==0 else "Your copy stays at home.")
	else: s.note+="\nThe crew will ask for the mix again."

static func on_air(s: Dictionary) -> String:
	var shows: Array=s.get("shows",{}).values()
	if shows.is_empty(): return ""
	var take: Dictionary=shows.back()
	var show: Dictionary=SHOWS[take.age]
	return ("The hall radio plays " if take.pick==0 else "She hands you one earbud. You hear ")+show.ending+". "+("Someone asks for "+show.dish+"." if take.played else "She saved the uncut version.")
