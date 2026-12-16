extends RefCounted
const Art=preload("res://scripts/art_slots.gd")

static func begin(ui: Node) -> void:
	ui.c.s.roll={"x":0,"close":false,"shots":0,"option":ui.choice,"age":ui.c.age(),"hint":false}
	ui.mode="pageant"
	ui.save()
	ui.render()

static func recover(ui: Node) -> bool:
	if not ui.c.s.has("roll") or ui.c.s.progress.get("pageant",0)!=0: return false
	for q in ui.c.quests:
		if q.id=="pageant" and ui.c.quest_available(q):
			ui.quest=q
			ui.choice=ui.c.s.roll.option
			ui.mode="pageant"
			ui.render()
			return true
	return false

const MARKS := ["Left","Center","Right"]
const DIRECT := [
	["Dad has the ribbon upside down.","Octavia is trying to fix the knot.","Mom wears it like a medal."],
	["Mom gives the toy a pep talk.","Octavia and the toy have the same expression.","Dad has been asked to hold a very important bear."]]

static func stage(ui: Node, opt: int, age: int, shot: int, x: int, close: bool) -> void:
	var arena:Node3D=ui.arena
	arena.family_print(shot,age,true)
	var prop:=Art.model("pageant_ribbon" if opt==0 else "pageant_bear",Color("#ed6697" if opt==0 else "#ad692e"),Vector3(.19,.17,.12))
	arena.backdrop.add_child(prop)
	var tx: int=(shot-1)*(1 if opt==0 else -1)
	prop.position=Vector3(tx*.80,.99,3.61)
	if opt==0:
		for v in [-.05,.05]: Art.box(prop,Vector3(v,-.08,0),Vector3(.055,.19,.045),Color("#e894aa"))
	else:
		for v in [-.08,.08]: Art.box(prop,Vector3(v,.17,0),Vector3(.068,.065,.08),Color("#ad692e"))
		Art.box(prop,Vector3(0,.065,.075),Vector3(.096,.05,.03),Color("#fce8bc"))
	arena.actor.rotation.z=.075 if tx==-1 else 0.
	arena.speaker.rotation.z=-.075 if tx==1 else 0.
	arena.camera.position=Vector3(x*.64,1.34,6.96 if close else 8.95)
	arena.camera.look_at(Vector3(x*.80,.49,3.2))
	arena.ended=true

static func controls(ui: Node) -> void:
	ui.stage_title.text="Contestant number six"
	if ui.mode=="fair_print":
		var a:Dictionary=ui.c.s.pageant_photo
		stage(ui,a.option,a.age,a.frame,(a.frame-1)*(1 if a.option==0 else -1),a.frame!=0)
		ui.hud.text="From the pageant · kept by Madison"
		ui.text.text=DIRECT[a.option][a.frame]
		ui.btn(ui.rows,"back","Back to photos",func(): ui.mode="fridge"; ui.render())
		return
	var r:Dictionary=ui.c.s.roll
	var i:=mini(2,r.shots)
	stage(ui,r.option,r.age,i,r.x,r.close)
	if r.shots==3:
		ui.hud.text="Contact sheet · one frame for the fridge"
		ui.text.text="The photographer offers you one free picture. Madison leans over the counter."
		ui.work.text="Choose one · finishes this family slot"
		for j in 3: ui.btn(ui.rows,"keep_"+str(j),DIRECT[r.option][j],func(): keep(ui,j))
		return
	var target:int=(i-1)*(1 if r.option==0 else -1)
	ui.hud.text="FRAME %d/3    %s · %s" % [i+1,MARKS[1+r.x],"Close" if r.close else "Wide"]
	ui.text.text=DIRECT[r.option][i]
	ui.work.text=("Try again. " if r.hint else "")+"Frame the "+("ribbon" if r.option==0 else "bear")+": "+MARKS[target+1]+(" · Close" if i!=0 else " · Wide")
	var row=ui.pair()
	for j in 3: ui.btn(row,["fr_left","fr_center","fr_right"][j],MARKS[j],func(): move(ui,j-1))
	ui.btn(ui.rows,"closer","Zoom out" if r.close else "Zoom in",func(): r.close=not r.close; move(ui,r.x))
	ui.btn(ui.rows,"shutter","Take picture",func():
		r.hint=r.x!=target or r.close!=(i!=0)
		if not r.hint: r.shots+=1
		ui.save()
		ui.render())
	ui.btn(ui.rows,"cancel","Leave · reset shots",func(): ui.c.s.erase("roll"); ui.save(); ui.to_city())

static func move(ui:Node, x:int) -> void:
	ui.c.s.roll.x=x
	ui.c.s.roll.hint=false
	ui.save()
	ui.render()

static func keep(ui:Node, frame:int) -> void:
	if ui.mode!="pageant" or ui.c.s.roll.shots!=3 or frame not in [0,1,2]: return
	var r:Dictionary=ui.c.s.roll
	if not ui.c.resolve_quest(ui.quest,r.option,"family",true): return
	ui.c.s.pageant_photo={"option":r.option,"age":r.age,"frame":frame}
	ui.c.s.erase("roll")
	ui.save()
	ui.to_city()
