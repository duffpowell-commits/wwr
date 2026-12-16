extends Control
## Octavia's paper map. Distances are pencil marks, never a real-time countdown.
const STOPS := ["Porch","Bakery","Gym","School","Diner","Market","Library","Ferry","Campus"]
const EDGES := [[0,1,2],[1,2,3],[3,4,1],[4,5,2],[6,7,2],[7,8,1],[0,3,3],[1,4,2],[2,5,1],[3,6,2],[4,7,3],[5,8,2]]
# Start, destination, closed stop, two possible detours, budget, occasion, two keepsakes.
const TRIPS := [
	[0,4,8,1,3,5,"‘Show me a way to find you at work.’ She holds the map upside down.",
	"The baker draws a bun for north. It works until somebody rotates the bag.","Octavia counts the classroom windows. You’ve never looked up at them."],
	[3,2,8,4,0,8,"Sonny agreed to coach the field trip. ‘Can we bring him something?’",
	"You pick up his usual. She draws the sandwich with the crusts cut off.","She finds his old towel in the laundry. He pins it to the wall."],
	[6,1,5,3,7,7,"The class owes the baker a thank-you note. Octavia wants a stamp from somewhere special.",
	"The principal stamps it EXCUSED. It’s the first day off the baker’s had in years.","The captain punches a little anchor out of the corner."],
	[5,0,6,1,4,6,"The grocery bag split. ‘Who’s got a box?’",
	"She arrives home holding a dozen eggs in a very expensive cake box.","Sonny writes FRAGILE on a fry carton. She adds DAD underneath."],
	[7,2,3,1,8,8,"She wants a person who works nights for her school paper. Sonny can wait one more stop.",
	"The baker starts at two. Octavia writes YESTERDAY beside his name.","A custodian opens the quietest building on campus. The floor is still singing."],
	[0,6,5,4,3,7,"The library is taking donations. ‘Let’s find a book somebody else is done with.’",
	"She finds a cookbook in lost property. Every recipe has one extra zero.","Her teacher signs the inside cover. ‘To the next person who needs this.’"],
	[2,7,0,4,5,6,"Octavia wants to record the last boat. ‘Pick somewhere loud first. I need the contrast.’",
	"The counter bell rings under a ferry horn. She plays the chord twice.","The caller sells the last pear just as the horn comes in."],
	[6,5,1,4,8,6,"The market has a junior shift. She wants to ask someone about losing a weekend.",
	"You show her a Sunday rota. She notices how often you swapped.","A student shows her the study lounge. It’s full of people asleep in uniform."],
	[1,8,0,2,7,6,"First visit without a school group. ‘Who do I call if I get stuck?’",
	"Sonny puts his number in her phone under Somebody Awake.","The captain shows her the free return ticket on the back of every pass."],
	[3,8,1,7,5,6,"She has an interview in an hour and a stain on her cuff. ‘Where do we go?’",
	"The wind dries the cuff. She decides the stain looks like a tiny boat.","A vendor rolls both sleeves up. ‘There. Symmetry.’"],
	[0,5,4,1,3,10,"The diner is closed for repairs. ‘I can still get there on my own. Watch.’",
	"She waves to the baker through the glass. You remember when you had to lift her.","She points out the room where they used to draw bus routes. The blinds are new."],
	[0,8,4,1,6,8,"One last rehearsal before move-in. ‘Should I take your way or show you mine?’",
	"She circles the bakery. ‘This time you get the window.’","She marks the library return slot. ‘You can follow me for a change.’"]
]
signal hop_requested(stop: int)
var route: Dictionary
var paper := Color("#f4dba8")
var ink := Color("#193347")

static func next(c: RefCounted) -> int:
	if c.s.slot==1 or c.age() not in [2,3]: return -1
	var base:=0 if c.age()==2 else 6
	for i in range(base,base+6):
		if c.s.day>=c.DAYS[c.age()]+(i-base)*4 and not c.s.get("bus_book",{}).has(i): return i
	return -1

static func cost(a: int, b: int) -> int:
	for edge in EDGES:
		if (a==edge[0] and b==edge[1]) or (a==edge[1] and b==edge[0]): return edge[2]
	return 0

static func spent(r: Dictionary) -> int:
	var out:=0
	for i in range(1,r.path.size()): out+=cost(r.path[i-1],r.path[i])
	return out

static func legal(r: Dictionary, stop: int) -> bool:
	var row: Array=TRIPS[r.id]
	var distance:=cost(r.path.back(),stop)
	return distance>0 and stop not in r.path and stop!=row[2] and spent(r)+distance<=row[5] and r.path.back()!=row[1]

static func begin(ui: Node) -> void:
	var id:=next(ui.c)
	if id<0: return
	ui.c.s.sketch={"id":id,"path":[TRIPS[id][0]]}
	ui.mode="mapbook"
	ui.save()
	ui.render()

static func finish(ui: Node, pick: int) -> void:
	var s: Dictionary=ui.c.s
	if ui.mode!="mapbook" or not s.has("sketch") or pick not in [0,1]: return
	var r: Dictionary=s.sketch
	var row: Array=TRIPS[r.id]
	if r.id!=next(ui.c) or r.path.back()!=row[1] or row[3+pick] not in r.path: return
	if not s.has("bus_book"): s.bus_book={}
	s.bus_book[r.id]={"path":r.path,"pick":pick}
	s.erase("sketch")
	s.note=row[7+pick]
	s.relation+=1
	ui.c.advance()
	ui.save()
	ui.to_city()

static func hop(ui: Node, i: int) -> void:
	if ui.mode!="mapbook" or not legal(ui.c.s.sketch,i): return
	ui.c.s.sketch.path.append(i)
	ui.save()
	ui.render()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		for i in STOPS.size():
			if Rect2(point(i)-Vector2(53,25),Vector2(106,50)).has_point(event.position):
				hop_requested.emit(i)
				accept_event()
				return

static func controls(ui: Node) -> void:
	var s: Dictionary=ui.c.s
	var r: Dictionary=s.sketch
	var row: Array=TRIPS[r.id]
	ui.map_sheet.route=r
	ui.map_sheet.show()
	ui.map_sheet.queue_redraw()
	ui.stage_title.text="Octavia’s bus book"
	ui.hud.text="%s to %s   /   %d marks left   /   no repeats" % [STOPS[row[0]],STOPS[row[1]],row[5]-spent(r)]
	ui.text.text=row[6]
	ui.work.text="Visit "+STOPS[row[3]]+" or "+STOPS[row[4]]+" before "+STOPS[row[1]]+". Red stop closed."
	var choices:=0
	if r.path.back()==row[1]:
		for i in 2:
			if row[3+i] in r.path:
				choices+=1
				ui.btn(ui.rows,"keep_stop_"+str(i),"Remember "+STOPS[row[3+i]]+" · 1 slot",func(): finish(ui,i))
	else:
		var pair: HBoxContainer
		for i in STOPS.size():
			if not legal(r,i): continue
			if choices%2==0: pair=ui.pair()
			choices+=1
			ui.btn(pair,"hop_"+str(i),STOPS[i]+" · "+str(cost(r.path.back(),i)),func(): hop(ui,i))
	if choices==0: ui.work.text="Try a different transfer. Undo is free."
	var bottom: HBoxContainer=ui.pair()
	ui.btn(bottom,"undo_stop","Undo",func(): r.path.pop_back(); ui.save(); ui.render()).disabled=r.path.size()==1
	ui.btn(bottom,"close_book","Put away · free",func(): s.erase("sketch"); ui.save(); ui.to_city())
	ui.btn(ui.rows,"quiet","Quiet family time instead · 1 slot",func():
		s.erase("sketch")
		ui.c.family()
		ui.save()
		ui.to_city())

func point(i: int) -> Vector2:
	var y:=clampf(size.y*.16,36,74)
	return Vector2(63+(size.x-126)*.5*(i%3),y+(size.y-2*y)*.5*int(i/3.0))

func label(p: Vector2, words: String, color: Color, px: int) -> void:
	draw_string(ThemeDB.fallback_font,p+Vector2(-52,5),words,HORIZONTAL_ALIGNMENT_CENTER,104,px,color)

func _draw() -> void:
	if route.is_empty(): return
	var row: Array=TRIPS[route.id]
	draw_rect(Rect2(Vector2.ZERO,size),paper)
	for y in range(12,int(size.y),16):
		draw_line(Vector2(4,y),Vector2(size.x-4,y),Color("#e7c998"),1)
	draw_rect(Rect2(Vector2(5,5),size-Vector2(10,10)),Color("#b68655"),false,2)
	if size.y>=320:
		label(Vector2(68,24),"PAGE %02d" % (route.id+1),ink,14)
		label(Vector2(size.x-72,24),"BUS BOOK",ink,14)
		draw_string(ThemeDB.fallback_font,Vector2(0,size.y-17)," • ".join(route.path.map(func(i): return STOPS[i])),HORIZONTAL_ALIGNMENT_CENTER,size.x,14,ink)
	for edge in EDGES:
		var a:=point(edge[0])
		var b:=point(edge[1])
		var used: bool=edge[0] in route.path and edge[1] in route.path and absi(route.path.find(edge[0])-route.path.find(edge[1]))==1
		draw_line(a,b,Color("#13705a") if used else ink,7 if used else 2,true)
		var mid:=a.lerp(b,.5)
		draw_circle(mid,12,paper)
		label(mid,str(edge[2]),ink,16)
	for i in STOPS.size():
		var p:=point(i)
		var color:=ink
		if i==row[2]: color=Color("#992f32")
		elif i in route.path: color=Color("#13705a")
		elif i==row[1]: color=Color("#744381")
		elif legal(route,i): color=Color("#286695")
		draw_rect(Rect2(p-Vector2(46,18),Vector2(92,36)),color)
		label(p,STOPS[i],Color.WHITE,15)
		if i==route.path.back(): draw_rect(Rect2(p-Vector2(49,21),Vector2(98,42)),ink,false,2)
		if i==row[2]: draw_line(p-Vector2(44,-16),p+Vector2(44,-16),Color.WHITE,2)

static func pages(ui: Node) -> void:
	var book: Dictionary=ui.c.s.bus_book
	ui.stage_title.text="The finished pages"
	ui.hud.text="OCTAVIA’S BUS BOOK   /   "+str(book.size())+" drawings"
	ui.text.text="Pick a page to trace the ride."
	ui.btn(ui.rows,"back","Back to the fridge",func(): ui.mode="bank"; ui.render())
	for key in book:
		var row: Array=TRIPS[key]
		ui.btn(ui.rows,"page_"+str(key),STOPS[row[0]]+" to "+STOPS[row[1]],func():
			ui.arena.hide()
			ui.map_sheet.route={"id":key,"path":book[key].path}
			ui.map_sheet.show()
			ui.map_sheet.queue_redraw()
			ui.text.text=row[7+book[key].pick]
			ui.work.text="Via "+STOPS[row[3+book[key].pick]]+" · "+str(spent(ui.map_sheet.route))+" marks")
