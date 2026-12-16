extends SceneTree
## Run twice with --fixed-fps 10, first -- new then -- continue.
## Real GUI hit tests and engine frames. No signal emission, state injection or simulated wages.
## Accelerated automation, never player duration. Use an isolated test save.
var ui: Node
var path := "user://touch-route-only.save"
var taps := 0
var shifts := 0
var seats := 0
var perfect := 0
var sides := 0
var breakfasts := 0
var first_funded := 0
var seatings := {}
var quiet := 0
const PLACES := [[2,0,3,1],[2,0,3,1],[2,3,1,0],[0,2,1,3],[1,0,3,2]]
const RIDES := [[3,4],[0,1,2],[7,4,1],[4,1,0],[8,5,2],[3,6],
	[5,8,7],[7,8,5],[4,7,8],[4,5,8],[3,6,7,8,5],[3,6,7,8]]

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, why: String) -> void:
	if ok: return
	push_error(why+" in "+ui.mode+" at tap "+str(taps))
	quit(1)
	assert(false)

func touch(p: Vector2, down: bool, finger:=0) -> void:
	var e:=InputEventScreenTouch.new()
	e.position=p
	e.index=finger
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(id: String) -> void:
	require(ui.buttons.has(id),"Missing "+id)
	var b: Button=ui.buttons[id]
	require(not b.disabled,"Locked "+id)
	var scroll: ScrollContainer=ui.rows.get_parent()
	var bounds:=scroll.get_global_rect()
	var p:=b.get_global_rect().get_center()
	for n in 18:
		if bounds.has_point(p): break
		var sign_y:=1 if p.y>bounds.end.y else -1
		var start:=bounds.get_center()+Vector2(-36,75*sign_y)
		touch(start,true)
		for i in range(1,7):
			var e:=InputEventScreenDrag.new()
			e.position=start-Vector2(0,25*i*sign_y)
			e.relative=Vector2(0,-25*sign_y)
			Input.parse_input_event(e)
			Input.flush_buffered_events()
		touch(start-Vector2(0,150*sign_y),false)
		require(is_instance_valid(b) and b.is_inside_tree(),"Swipe triggered an action")
		await process_frame
		p=b.get_global_rect().get_center()
	require(bounds.has_point(p) and Rect2(0,0,450,800).has_point(p),"Unreachable "+id+" "+str(p))
	touch(p,true)
	touch(p,false)
	taps+=1
	await process_frame
	await process_frame

func service() -> void:
	for i in 3000:
		if ui.mode=="city":
			shifts+=1
			return
		if ui.mode=="briefing":
			if ui.line.index==1 and shifts%5>=2:
				await tap("local")
				await tap("accept")
			else: await tap("service_b" if shifts%2 else "service_a")
			continue
		if ui.mode=="slip":
			var evidence: String=ui.text.text
			var till:=evidence.get_slice("#",1).get_slice(".",0)
			var visit:=evidence.get_slice("#",2).get_slice(" ",0)
			var opened:=int(evidence.get_slice("6:",1).left(2))
			var cited:=int(evidence.get_slice("6:",2).left(2))
			await tap("slip_"+str(1 if till==visit else (2 if cited<opened else 0)))
			continue
		require(ui.mode=="cook","Expected line")
		var k: RefCounted=ui.kitchen
		if ui.buttons.has("finish_activity"):
			seats+=1
			var title: String=k.service_name if k.service_name!="" else ui.stage_title.text
			seatings[title]=seatings.get(title,0)+1
			if not k.breakfast.is_empty(): breakfasts+=1
			if k.served==k.total: perfect+=1
			await tap("finish_activity")
			continue
		var acted:=false
		for idx in k.orders.size():
			var t: Dictionary=k.orders[idx]
			var step: String=t.recipe.steps[t.step]
			if t.ready>k.clock or k.busy(step): continue
			if step=="Plate" and k.local.get("block","")=="river" and k.local.queue.front()!=t.id: continue
			if t.id!=k.active:
				if ui.buttons["ticket"+str(idx)].disabled: continue
				await tap("ticket"+str(idx))
			elif k.needs_clean(): await tap("Sanitize")
			elif ui.buttons.has("side") and not ui.buttons.side.disabled and ui.line.batch.pans>=2:
				await tap("side")
				sides+=1
			else: await tap(step)
			acted=true
			break
		if not acted: await process_frame
	require(false,"Stalled line")

func run() -> void:
	Input.emulate_mouse_from_touch=true
	root.size=Vector2i(450,800)
	root.content_scale_size=Vector2i(450,800)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	ui=load("res://scenes/main.tscn").instantiate()
	ui.save_path=path
	ui.measure_run=false
	root.add_child(ui)
	for frame in 5: await process_frame
	if OS.get_cmdline_user_args()==PackedStringArray(["new"]):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await tap("new")
		await tap("family")
		await tap("cook")
		await tap("Prep")
		await tap("pause_line")
		require(ui.mode=="paused_line" and ui.kitchen.orders[0].step==1,"Ticket not paused")
		print("PASS: fresh game and first prep saved. Exit before Continue.")
		quit()
		return
	await tap("continue")
	require(ui.mode=="paused_line" and ui.kitchen.orders[0].step==1 and ui.c.s.wallet==28,"Cold save")
	await tap("return_line")
	await service()
	# Voicemail retrieval does not spend a calendar slot.
	for turn in 336:
		if ui.c.can_finish(): break
		var s: Dictionary=ui.c.s
		if s.wallet>=100:
			await tap("deposit")
			await tap("deposit_100")
			if first_funded==0 and ui.c.s.fund>=1000:
				first_funded=ui.c.s.day+1
			await tap("back")
		if s.slot==1:
			var block: String=s.districts[int(s.day/3.0)%s.districts.size()]
			if block!=s.district:
				await tap("bus")
				await tap("bus_"+block)
			await tap("cook")
			await service()
		elif ui.buttons.has("table"):
			await tap("table")
			var index: int=ui.c.s.seating.id
			for who in PLACES[index]: await tap("guest_"+str(who))
			if index%2: await tap("swap")
			await tap("take")
		elif ui.buttons.has("radio"):
			await tap("radio")
			await tap("clip_0")
			await tap("clip_2")
			await tap("air_"+str(ui.c.age()%2))
		elif ui.buttons.has("partners"):
			await tap("partners")
			await tap("job_0")
			await tap("job_1")
			await tap("agree")
		elif ui.buttons.has("mapbook"):
			await tap("mapbook")
			for hop in RIDES[ui.c.s.sketch.id]: await tap("hop_"+str(hop))
			await tap("keep_stop_1")
		elif ui.buttons.has("callback"):
			await tap("callback")
			await tap("archive")
		elif ui.buttons.has("call"):
			await tap("call")
			await tap("reply_"+str(s.day%2))
		else:
			if s.slot!=2: quiet+=1
			await tap("family" if s.slot==2 else "rest")
		if ui.c.s.day%10==0 and ui.c.s.slot==0 and not ui.buttons.has("callback"): print("Day ",ui.c.s.day," shifts ",shifts)
	require(ui.c.can_finish() and ui.c.s.bookings.size()==4 and ui.c.s.bus_book.size()==12 and ui.c.s.tables.size()==5,"College and districts")
	print("At college day ",ui.c.s.day+1," fund ",ui.c.s.fund," shifts ",shifts," perfect seatings ",perfect,"/",seats)
	print("First $1,000 on day ",first_funded,", Pass time taps ",quiet)
	print("Seatings by title ",seatings)
	print("Sides used ",sides,", family breakfasts ",breakfasts)
	require(sides>0 and breakfasts>0,"Missing ordinary lunch or supper payoff")
	var moves: Array=ui.c.s.moves.duplicate()
	for key in ["college","photo_0","pack_0","pack_1","seal_box","route_0","route_1","postcard","goodbye_0"]: await tap(key)
	require(ui.mode=="epilogue" and ui.c.s.timecard.is_empty(),"Arrival or automated clock")
	await tap("roll_credits")
	require(ui.mode=="credits" and ui.c.s.credits,"Credits")
	await tap("endless")
	await tap("plus")
	require(ui.c.s.plus==1 and ui.c.s.moves==moves and ui.c.s.day==0,"NG+")
	print("PASS: ",taps," automated GUI taps after restart through college, credits and NG+")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit()
