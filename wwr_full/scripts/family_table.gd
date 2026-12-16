extends RefCounted

# Seats run clockwise from the window. Octavia has her own place at the center.
const SEATS := ["Window","Pass","Door","Wall"]
const GUESTS := ["Duff","Madison","Brittany","Sonny"]
const TABLES := [
	{"title":"A hundred singles","scene":"The jar has its own seat. ‘Good,’ says Sonny. ‘Only one here who can cover the check.’ Brittany has a camera but no timer.",
	"clue":"Brittany needs the window light. Seat Sonny across from her so he can hold up the jar.",
	"fixed":[2,0,3,2],"ask":"Who gets the first print from the pass?",
	"reply":["You tuck it into your apron. The first time it goes through the wash, Madison draws the faces back in.","Madison signs the back with all five names. She includes the jar."],
	"plates":["Apron toast","Five stack"]},
	{"title":"Blink twice","scene":"The baker gives you the room after closing. Madison wants a photo with everyone’s eyes open. ‘Then you should’ve booked it before my shift.’",
	"clue":"Madison takes the wall to prop up the camera. Duff sits opposite her, beside the pass.",
	"fixed":[1,3,0,1],"ask":"Who gets the window to call the count?",
	"reply":["Brittany shouts ‘Audit!’ The whole table looks straight at the camera.","Sonny counts down from ten. You’re the only one still standing at two."],
	"plates":["Shutter fries","Ten count eggs"]},
	{"title":"One bus ticket","scene":"A thousand dollars. The driver hands over a strip of old transfers. ‘Some of us are trying to retire. Make ’em into something.’",
	"clue":"Sonny takes the pass to fold paper. Keep Madison by the door for the glue delivery.",
	"fixed":[3,1,1,2],"ask":"Who sits by the wall to finish the crown?",
	"reply":["You staple one end to your cuff. Octavia gets a crown and a very tall puppet.","Brittany makes a second one for the driver. He wears it all the way to the depot."],
	"plates":["Crown melt","Driver’s pie"]},
	{"title":"Before the bell","scene":"Sonny brought an envelope for the late card. Nobody opens it. ‘I want to see what the four of us look like with a little hope,’ says Madison.",
	"clue":"Duff has the window. Brittany wants the pass to intercept the check before Sonny can.",
	"fixed":[0,0,2,1],"ask":"Who gets the door to greet the late shift?",
	"reply":["Madison waves them in. Seven people crowd around a letter that starts ‘Dear Cook or Current Resident.’","Sonny hands out spare aprons. The night shift sits down. He serves them."],
	"plates":["Envelope rolls","Boss special"]},
	{"title":"A spare key","scene":"The jar finally weighs more than the shelf. Brittany brings a key cut from cardboard. ‘One day there’ll be a room at the other end of this thing.’",
	"clue":"Sonny checks the hinge at the door. Put Madison opposite, in the window.",
	"fixed":[3,2,1,0],"ask":"Who sits at the pass to cut the duplicate?",
	"reply":["You cut a second key. Madison puts it on the ring with the one to the apartment.","Brittany makes hers the size of a menu. ‘I’m going to lose it anyway.’"],
	"plates":["House toast","Key lime cake"]}
]

static func pending(s: Dictionary) -> int:
	for i in TABLES.size():
		if s.photos.size()>i and not s.get("tables",{}).has(i): return i
	return -1

static func begin(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	var i:=pending(s)
	if s.slot==1 or i<0: return
	s.seating={"id":i,"order":[]}
	ui.mode="seating"
	ui.save()
	ui.render()

static func valid(order: Array, f: Array) -> bool:
	return order.size()==4 and order[f[1]]==f[0] and order[f[3]]==f[2]

static func controls(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	var r: Dictionary=s.seating
	var row: Dictionary=TABLES[r.id]
	var order: Array=r.order
	var f: Array=row.fixed
	ui.arena.family_print(r.id,ui.c.age())
	ui.stage_title.text=row.title
	ui.hud.text="$%d · Photo costs 1 slot" % ui.c.FUND[r.id]
	ui.text.text=row.scene
	ui.work.text=row.clue
	var chart: PackedStringArray=[]
	for i in 4: chart.append(SEATS[i]+" · "+(GUESTS[order[i]] if i<order.size() else "—"))
	ui.work.text+="\n"+chart[0]+"     "+chart[1]+"\n"+chart[3]+"     "+chart[2]
	if order.size()<4:
		ui.hud.text+="   /   "+SEATS[order.size()]+" next"
		var pair: HBoxContainer
		for i in GUESTS.size():
			if i%2==0: pair=ui.pair()
			ui.btn(pair,"guest_"+str(i),GUESTS[i],func():
				if i in order or order.size()>=4: return
				order.append(i)
				ui.save()
				ui.render()).disabled=i in order
	elif valid(order,f):
		ui.text.text=row.ask+" "+GUESTS[order[free_seat(r.id)]]+" calls in "+dish(r.id,order)+" for the next shift."
		ui.btn(ui.rows,"take","Take the picture · one slot",func(): settle(ui))
		ui.btn(ui.rows,"swap","Trade the two open places",func():
			var free: Array=[]
			for n in 4:
				if n not in [f[1],f[3]]: free.append(n)
			var other: int=order[free[0]]
			order[free[0]]=order[free[1]]
			order[free[1]]=other
			ui.save()
			ui.render())
	else:
		var wrong:=0 if order[f[1]]!=f[0] else 2
		ui.text.text=GUESTS[f[wrong]]+" needs the "+SEATS[f[wrong+1]].to_lower()+". You can move everyone for free."
	var nav: HBoxContainer=ui.pair()
	ui.btn(nav,"undo","Undo",func(): order.pop_back(); ui.save(); ui.render()).disabled=order.is_empty()
	ui.btn(nav,"later","Leave · free",func(): s.erase("seating"); ui.save(); ui.to_city())

static func free_seat(i: int) -> int:
	return [1,0,3,2,1][i]

static func side(i: int, order: Array) -> int:
	return int(order[free_seat(i)]>[0,2,0,1,0][i])

static func dish(i: int, order: Array) -> String:
	return TABLES[i].plates[side(i,order)]

static func settle(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	if ui.mode!="seating" or not s.has("seating") or s.slot==1: return
	var r: Dictionary=s.seating
	if r.id!=pending(s) or not valid(r.order,TABLES[r.id].fixed): return
	if not s.has("tables"): s.tables={}
	s.tables[r.id]={"order":r.order,"served":false}
	s.note=TABLES[r.id].reply[side(r.id,r.order)]+"\nNext breakfast request: "+dish(r.id,r.order)+"."
	s.erase("seating")
	s.relation+=1
	ui.c.advance()
	ui.save()
	ui.to_city()

static func request(s: Dictionary, k: RefCounted) -> void:
	var tables: Dictionary=s.get("tables",{})
	if tables.is_empty(): return
	var i: int=-1
	for key in tables:
		if not tables[key].served:
			i=key
			break
	# Let a dish come back without crowding the rest of the breakfast menus.
	if i<0:
		if s.day%4!=0: return
		i=tables.keys()[int(s.day/4.0)%tables.size()]
	var record: Dictionary=tables[i]
	var steps:=["Prep"]
	for who in record.order:
		steps.append(["Grill","Cold","Fryer","Grill"][who])
	steps.append("Plate")
	k.family={"id":i,"served":false,"recipe":{"name":dish(i,record.order),"steps":steps,"wait":1.5}}
	k.message+=" Table order on #2."

static func settle_shift(s: Dictionary, rail: Dictionary) -> void:
	if not rail.has("table"): return
	var order: Dictionary=rail.table
	if s.tables[order.id].served: return
	s.tables[order.id].served=order.served
	s.note+="\n"+order.recipe.name+(" made the menu." if order.served else " gets another chance tomorrow.")
