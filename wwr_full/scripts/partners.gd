extends RefCounted
## Keep two promises. The one Brittany takes on herself follows her to the next meeting.
const MEETINGS := [
	["No pitch today","Brittany has put away the sign. ‘Can I just sit here for a minute?’ She turns over a flyer. On the back are three jobs and two names, yours and hers.",
	["Count the cash","Take down the stall","Walk the new kid home"],
	["She counts the float twice. ‘I kept expecting the last bill to be mine.’","She carries the table home alone. Tomorrow it has wheels.","The kid comes back with two friends who want a turn."]],
	["A name on the permit","The city will print one name on the vending permit. ‘I thought I wanted it to be mine. Turns out I want somebody to pick up if I call in sick.’",
	["Read the fine print","Test the spare cart","Find a relief cook"],
	["She finds a box for an alternate. The clerk has to find a second pen.","She loads the cart with bricks. One wheel goes straight to the river.","She trains Nell before breakfast. Nell makes her take the afternoon off."]],
	["Returns desk","There’s an envelope on the table addressed to BOTH OF YOU. Brittany has opened it with a butter knife. ‘They’re inviting us to teach.’",
	["Cost out a plate","Bring a demo table","Invite the buyers"],
	["Her students cost out the napkin, too. Nobody goes home hungry.","She flips the table over to show the repairs. That’s when the room starts taking notes.","The first buyer shows up early. She gives him the chalk."]],
	["A chair at the back","Octavia wants to record a piece about the stall. ‘Ask me before you tell the funny version,’ Brittany says. ‘I was there for the expensive one.’",
	["Check the figures","Set up the room","Ask who wants credit"],
	["Brittany reads the real loss into the mic. Then she asks for another take.","She sets two chairs facing each other. You’re on the program too.","She leaves a space for everyone to say their own name."]],
	["The spare key","Brittany slides you a key. ‘The cart lives indoors now. You can say no. Don’t make me practice my speech again.’",
	["Sign the lease","Open the shutters","Meet the new crew"],
	["She signs her own name and gives you the first receipt. It says FRIEND, balance zero.","She raises the shutter herself. Someone on the street claps. It’s you.","The new kid takes you round the stall. Brittany stands in line like a customer."]]
]
const ROLES := ["Buyer · match grocery offers","Runner · prep the second breakfast","Coach · flag tasting finishes"]
const EFFECT := ["Brittany shops with you. Two matched offers on ordinary baskets.","Brittany takes Prep on ticket two of regular breakfasts.","Brittany calls out the station on Uptown finishes."]

static func ready(s: Dictionary) -> bool:
	var past: Array=s.get("partners",[])
	if s.slot==1 or past.size()>=MEETINGS.size(): return false
	return s.day>=[2,9,20,36,55][past.size()] and (past.is_empty() or s.day>past.back().day)

static func role(s: Dictionary) -> int:
	var past: Array=s.get("partners",[])
	return -1 if past.is_empty() else past.back().role

static func begin(ui: Node) -> void:
	if not ready(ui.c.s): return
	ui.c.s.promise=[]
	ui.mode="partners"
	ui.arena.stage_story("big_idea",0)
	ui.save()
	ui.render()

static func controls(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	var past: Array=s.get("partners",[])
	var meet: Array=MEETINGS[past.size()]
	var plan: Array=s.promise
	ui.stage_title.text=meet[0]
	ui.hud.text="BRITTANY   /   Two jobs together   /   1 slot on agreement"
	ui.text.text=meet[1]
	if past.size()==2 and s.choices.has("big_idea:1"):
		ui.text.text+=" "+("She still has the refund slips." if s.choices["big_idea:1"]==0 else "The three buyers signed the same napkin.")
	if not past.is_empty():
		ui.work.text="Last time: "+MEETINGS[past.size()-1][3][past.back().role]
	if plan.size()<2:
		for i in 3:
			ui.btn(ui.rows,"job_"+str(i),("+ " if i in plan else "")+meet[2][i],func():
				if i in plan: plan.erase(i)
				elif plan.size()<2: plan.append(i)
				ui.save()
				ui.render())
		ui.btn(ui.rows,"leave","Leave it open · free",func(): s.erase("promise"); ui.save(); ui.to_city())
	else:
		var solo: int=3-plan[0]-plan[1]
		ui.text.text="Together: "+meet[2][plan[0]]+" / "+meet[2][plan[1]]+".\nBrittany: "+meet[2][solo]+"."
		ui.work.text=EFFECT[solo]+" Replaces previous role."
		ui.btn(ui.rows,"agree",ROLES[solo],func(): agree(ui))
		ui.btn(ui.rows,"reverse","Change the split",func(): plan.pop_back(); ui.save(); ui.render())

static func agree(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	if ui.mode!="partners" or not ready(s) or not s.has("promise") or s.promise.size()!=2: return
	var solo: int=3-s.promise[0]-s.promise[1]
	if not s.has("partners"): s.partners=[]
	var meet: Array=MEETINGS[s.partners.size()]
	s.partners.append({"role":solo,"day":s.day})
	s.erase("promise")
	s.note=meet[3][solo]+" "+EFFECT[solo]
	ui.c.advance()
	ui.save()
	ui.to_city()

static func farewell(s: Dictionary) -> String:
	if role(s)<0: return ""
	return ["Brittany clipped the campus grocery specials.","Brittany packed breakfast for the morning bus.","Brittany left a card. ‘Call me when they let you run the place.’"][role(s)]
