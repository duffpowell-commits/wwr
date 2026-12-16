extends RefCounted
## Consecutive plates determine how much of the lunch batch is left.
## A pan can cover a final station at dinner or go home at closing.
const FOOD := ["onion rings","pear slaw"]
const MENU := [
	["Naptime nest","FG","You lay the rings on a napkin. Madison puts her phone in the middle. The baby monitor finally has a cup holder.","Octavia is asleep. You both chew with your mouths open to make the crunch quieter. It doesn’t work."],
	["Pram toast","CG","Madison feeds you a forkful over the baby’s head. There’s a little pear in Octavia’s hair.","A shred of pear comes out of your sleeve at bath time. Madison checks the other one."],
	["Round wheels","FFG","Octavia balances a ring on the edge of her plate. ‘Bus.’ She eats the front wheel.","She parks two rings in the salt. The rest of the bus is in the shop."],
	["Snow toast","GCC","Octavia leaves a trail of slaw across the table. ‘It snowed.’ Madison gets the tiny plow from the toy box.","The plow is waiting by the plates. Octavia has a new contract for the windowsill."],
	["Saturn stack","GFG","Octavia builds Saturn for science class. She bites the ring. ‘It’s a model of a disaster now.’","‘The teacher asked about my sources.’ Sonny gets his first citation in a paper."],
	["Orchard cup","CCG","‘You have to list every ingredient.’ You find a pencil. She writes Dad at the top.","The class sends back sixteen copies. One kid has crossed out Dad and written Uncle Art."],
	["Spare tire","FCG","Octavia sets aside a ring. ‘I had a driving lesson. We were on speaking terms when I started parking.’","‘I parked.’ She waits for the applause to die down. ‘Next week I get out.’"],
	["Pear pocket","CGF","She divides the slaw into five tubs. ‘Breakfast for the week.’ You show her how to pack the dressing separately.","Octavia gives you a tub with your name on it. ‘You forgot lunch three times last week.’"],
	["Study rings","GFF","A photo comes in from the dorm. Someone has made a graph of the missing onion rings. Madison admits nothing.","‘New data point.’ The photo shows a roommate holding up one empty bag and two fingers."],
	["Hall salad","CGC","Octavia wants the dressing recipe for the hall fridge. You start with a bowl. ‘Dad. All I have is a mug.’","A video from the hall. Seven mugs. A very professional shake. Then somebody asks who bought lids."]
]

static func start(menu: int) -> Dictionary:
	return {"menu":menu,"pans":0,"last":""}

static func hint(batch: Dictionary) -> String:
	if batch.pans==3: return "Three sides packed for dinner"
	var cue: String
	if batch.menu==0:
		cue="Plate two fryer dishes in a row" if batch.last=="" else "Next plate · basket or rings"
	else:
		cue={"":"Pair slaw with a hot dish","hot":"Plate pear slaw next","cold":"Plate squash or toast next"}[batch.last]
	return "%s · %d/3 sides" % [cue,batch.pans]

static func plate(batch: Dictionary, first: String) -> void:
	if batch.pans==3: return
	var next: String="cold" if first=="Cold" else "hot"
	if batch.menu==0:
		if first!="Fryer":
			batch.last=""
			return
		if batch.last=="":
			batch.last="hot"
			return
	elif batch.last in ["",next]:
		batch.last=next
		return
	batch.last=""
	batch.pans+=1

static func eligible(rail: Dictionary, k: RefCounted) -> Dictionary:
	if rail.get("index",0)!=2 or rail.get("batch",{}).get("pans",0)<=0 or k.finished: return {}
	for t in k.orders:
		if t.id!=k.active or t.ready>k.clock: continue
		if t.id==0 and rail.has("regular"): return {}
		if t.step>=2 and t.step==t.recipe.steps.size()-2: return t
	return {}

static func serve(rail: Dictionary, k: RefCounted) -> void:
	var t:=eligible(rail,k)
	if t.is_empty(): return
	t.step+=1
	t.ready=k.clock
	rail.batch.pans-=1
	k.message="Added "+FOOD[rail.batch.menu]+". Ready to plate."

static func pack(s: Dictionary, rail: Dictionary) -> void:
	if rail.get("batch",{}).get("pans",0)<=0: return
	s.boxed=rail.batch.menu
	s.note+="\nFamily time tonight · bring home "+FOOD[s.boxed]+"."

static func share(c: RefCounted) -> void:
	var s: Dictionary=c.s
	if not s.has("boxed") or s.slot not in [2,3]: return
	var i: int=2*c.age()+s.boxed
	if not s.has("favorites"): s.favorites={}
	var visit: int=s.favorites.get(i,0)
	s.favorites[i]=visit+1
	s.note=MENU[i][2+visit%2]+" Next breakfast · "+MENU[i][0]+"."
	s.favorite=i
	s.erase("boxed")

static func order(i: int) -> Dictionary:
	var steps:=["Prep"]
	for code in MENU[i][1]: steps.append({"G":"Grill","F":"Fryer","C":"Cold"}[code])
	steps.append("Plate")
	return {"name":MENU[i][0],"steps":steps,"wait":1.6}
