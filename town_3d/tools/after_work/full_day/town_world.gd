extends RefCounted
## The outdoor block, ported from the #231 neighbourhood foundation (c310fe61) as its own labelled step:
## same 64 x 36 m footprint, 13 building footprints and 8 location markers. Added here: colliders so the street
## is walked, not looked at. Exterior blockout art; not final environment art.
const Geo = preload("res://nb_geography.gd")
const Kit = preload("res://nb_kit.gd")
const Mk = preload("res://town_kit.gd")
## Builds into root (local space). Returns {"kit", "lamps"}.
static func build(root: Node3D) -> Dictionary:
	var kit: Node3D = Kit.new(); root.add_child(kit)
	var lamps: Array = []
	var lawn = kit.material("lawn",Color("7c9356"),"concrete")
	var road = kit.material("road",Color("53585a"),"concrete")
	var walk = kit.material("walk",Color("b9b1a0"),"concrete")
	var stripe = kit.material("stripe",Color("d8bf76"))
	kit.box(Vector3(0,-.16,0),Vector3(84,.3,56),lawn)
	kit.box(Geo.world(Vector2(320,175))+Vector3(0,.01,0),Vector3(84,.04,4.4),road)
	kit.box(Geo.world(Vector2(316,180))+Vector3(0,.02,0),Vector3(4.4,.04,56),road)
	for y in [141,211]: kit.box(Geo.world(Vector2(320,y))+Vector3(0,.04,0),Vector3(64,.12,1.7),walk)
	for x in [283,349]: kit.box(Geo.world(Vector2(x,180))+Vector3(0,.04,0),Vector3(1.7,.12,36),walk)
	for x in range(15,640,32):
		if abs(x-316) > 35: kit.box(Geo.world(Vector2(x,175))+Vector3(0,.045,0),Vector3(1.5,.01,.09),stripe)
	for y in range(12,360,32):
		if abs(y-175) > 35: kit.box(Geo.world(Vector2(316,y))+Vector3(0,.045,0),Vector3(.09,.01,1.5),stripe)
	Mk.blocker(root,"StreetFloor",Vector3(0,-.15,0),Vector3(66,.3,42))
	for place in Geo.PLACES:
		var r: Rect2 = place[2]
		kit.building(Geo.world(r.get_center()),r.size*.1,place[4],place[1])
		var door: Vector2 = place[3]
		kit.box(Geo.world(door)+Vector3(0,.04,0),Vector3(1.8,.1,1.4),walk)
		var c := Geo.world(r.get_center())
		Mk.blocker(root,"Bld_"+str(place[0]),c+Vector3(0,1.5,0),Vector3(r.size.x*.1,3.0,r.size.y*.1))
	Mk.blocker(root,"EdgeN",Vector3(0,1,-19.6),Vector3(66,2,.4)); Mk.blocker(root,"EdgeS",Vector3(0,1,19.6),Vector3(66,2,.4))
	Mk.blocker(root,"EdgeW",Vector3(-31.8,1,0),Vector3(.4,2,40)); Mk.blocker(root,"EdgeE",Vector3(31.8,1,0),Vector3(.4,2,40))
	var metal = kit.material("iron",Color("49474a"))
	var light = kit.material("lamp",Color("ffd59c"),"plain",true)
	for x in [20,170,290,350,450,625]:
		for y in [132,218]:
			var at := Geo.world(Vector2(x,y))
			if Geo.clear(Vector2(x,y)):
				kit.tree(at); Mk.blocker(root,"Tree%d_%d" % [x,y],at+Vector3(0,1,0),Vector3(.7,2,.7))
	for x in [55,155,275,365,465,595]:
		var at := Geo.world(Vector2(x,205))
		kit.box(at+Vector3(0,1.8,0),Vector3(.12,3.6,.12),metal)
		kit.box(at+Vector3(0,3.6,-.35),Vector3(.12,.12,.8),metal)
		kit.box(at+Vector3(0,3.5,-.7),Vector3(.35,.16,.35),light)
		if x in [275,465]:
			lamps.append(Mk.lamp(root,at+Vector3(0,3.3,-.7),Color("ffd59c"),1.0,5.0))
	var timber = kit.material("utility",Color("786046"),"siding")
	for x in [20,180,340,500,630]:
		var at := Geo.world(Vector2(x,125))
		kit.box(at+Vector3(0,2.7,0),Vector3(.19,5.4,.19),timber)
		kit.box(at+Vector3(0,5.1,0),Vector3(.18,.14,1.2),timber)
	for line_z in [-.5,.5]:
		kit.box(Geo.world(Vector2(325,125))+Vector3(0,5.23,line_z),Vector3(61,.035,.035),metal)
	var car_glass = kit.material("car_glass",Color("3e525e"))
	var rubber = kit.material("rubber",Color("292a2c"))
	for car in [[Vector2(75,189),Color("607c81")],[Vector2(455,160),Color("a95c49")],[Vector2(590,189),Color("d1b799")]]:
		var at := Geo.world(car[0]); var paint = kit.material("car"+str(car[0]),car[1])
		kit.box(at+Vector3(0,.47,0),Vector3(3.6,.65,1.5),paint)
		kit.box(at+Vector3(-.1,1.03,0),Vector3(1.9,.6,1.32),car_glass)
		kit.box(at+Vector3(-.1,1.34,0),Vector3(1.8,.1,1.34),paint)
		for x in [-1.05,1.05]:
			for z in [-.72,.72]: kit.shape("ball",at+Vector3(x,.3,z),Vector3(.65,.65,.21),rubber)
		Mk.blocker(root,"Car%d" % int(car[0].x),at+Vector3(0,.6,0),Vector3(3.6,1.2,1.5))
	var mailbox := Geo.world(Vector2(116,123))
	kit.box(mailbox+Vector3(0,.55,0),Vector3(.1,1.1,.1),timber)
	kit.box(mailbox+Vector3(0,1.18,0),Vector3(.45,.35,.65),metal)
	var bench = kit.material("bench",Color("876147"),"siding")
	for xy in [Vector2(170,205),Vector2(445,145),Vector2(610,210)]:
		var at := Geo.world(xy)
		kit.box(at+Vector3(0,.45,0),Vector3(1.6,.12,.5),bench)
		kit.box(at+Vector3(0,.8,.23),Vector3(1.6,.55,.12),bench)
		for side in [-1,1]: kit.box(at+Vector3(side*.6,.22,0),Vector3(.12,.45,.45),metal)
	for marker in Geo.MARKERS:
		var at := Geo.world(Geo.MARKERS[marker])
		kit.box(at+Vector3(0,.7,0),Vector3(.1,1.4,.1),metal)
		kit.box(at+Vector3(0,1.4,0),Vector3(.55,.35,.1),light)
		if marker.begins_with("bus_"): Mk.tag(root,"BUS STOP",at+Vector3(0,1.95,0),36,Color("#f5ecd5"),.0046)
	kit.finish()
	return {"kit": kit, "lamps": lamps}
