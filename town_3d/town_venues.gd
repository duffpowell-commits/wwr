extends RefCounted
## The three interiors: Grocery, Seen Cafe, Club Cloud 9. Procedural sets (no generated or bought assets) built on
## the approved palette; roughly 1 unit = 1 m. Local space: door in the west wall near z = 1.2, camera looks north
## from +z, east and south walls are collision-only so the room reads. Hero props that have no matching stock or
## approved source are built procedurally and listed in HERO_GAPS: they are stand-ins, not final art.
const Mk = preload("res://town_kit.gd")
const Model = preload("res://town_day.gd")
const BOUNDS := Rect2(-4.3,-3.1,8.6,5.3)
const DOOR_Z := 1.2
## Hero props built procedurally because the lock lists no matching stock/approved source (see
## docs/art/town_hero_gaps.md). Never to be called final art.
const HERO_GAPS := {
	"grocery": ["teal gondola shelf (procedural)", "glass-front cooler (procedural)", "vintage register (procedural)", "clear baskets (procedural)"],
	"cafe": ["espresso machine (procedural)", "curved cream-tile counter (straight procedural)", "cushioned booth (procedural)", "glass pastry case (procedural)"],
	"club": ["upright walnut piano (procedural)", "burgundy bench (procedural)", "silver floor mic + stand (procedural)", "walnut speaker (procedural)"],
}
static func spot(label: String, at: Vector3) -> Array: return [label, at]
## Wall shell: floor, back wall, west wall with a door opening, collision-only east/south walls.
static func shell(root: Node3D, k: Node3D, floor_m: Material, wall_m: Material, base_m: Material, trim_m: Material, door_m: Material, wall_h := 3.2, base_h := 1.1) -> void:
	k.box(Vector3(0,-.1,-.4),Vector3(9.4,.2,6.4),floor_m)
	k.box(Vector3(0,wall_h/2,-3.5),Vector3(9.4,wall_h,.2),wall_m)
	k.box(Vector3(0,base_h/2,-3.38),Vector3(9.2,base_h,.06),base_m)
	k.box(Vector3(0,base_h+.03,-3.36),Vector3(9.2,.06,.1),trim_m)
	# west wall: two segments and a lintel around the door opening (z .7 to 1.7)
	k.box(Vector3(-4.7,wall_h/2,-1.4),Vector3(.2,wall_h,4.2),wall_m)
	k.box(Vector3(-4.7,wall_h/2,2.2),Vector3(.2,wall_h,.9),wall_m)
	k.box(Vector3(-4.7,2.7,1.2),Vector3(.2,1.0,1.0),wall_m)
	k.box(Vector3(-4.6,base_h/2,-1.4),Vector3(.06,base_h,4.2),base_m)
	k.box(Vector3(-4.6,base_h/2,2.2),Vector3(.06,base_h,.9),base_m)
	# door frame, open leaf and the daylight outside
	for z in [.68,1.72]: k.box(Vector3(-4.68,1.1,z),Vector3(.22,2.2,.08),door_m)
	k.box(Vector3(-4.68,2.2,1.2),Vector3(.22,.08,1.12),door_m)
	k.box(Vector3(-4.95,1.1,1.2),Vector3(.04,2.2,1.0),Mk_glow(k))
	k.box(Vector3(-4.35,1.05,.55),Vector3(.05,2.1,.9),door_m,deg_to_rad(-62))
	Mk.blocker(root,"WallBack",Vector3(0,1.6,-3.55),Vector3(9.6,3.2,.3))
	Mk.blocker(root,"WallWestA",Vector3(-4.75,1.6,-1.4),Vector3(.3,3.2,4.2))
	Mk.blocker(root,"WallWestB",Vector3(-4.75,1.6,2.2),Vector3(.3,3.2,.9))
	Mk.blocker(root,"WallEast",Vector3(4.75,1.6,-.4),Vector3(.3,3.2,6.6))
	Mk.blocker(root,"WallSouth",Vector3(0,1.6,2.75),Vector3(9.6,3.2,.3))
	Mk.blocker(root,"Floor",Vector3(0,-.15,-.4),Vector3(9.8,.3,6.8))
static func Mk_glow(k: Node3D) -> Material: return k.mat("outside",Color("#eadfc4"),1.0,"",1.0,0.0,.9)
static func stock_row(k: Node3D, x0: float, x1: float, y: float, z: float, seed_v: int, kinds: Array) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_v
	var x := x0
	while x < x1:
		var kind: Array = kinds[rng.randi() % kinds.size()]
		var m: Material = kind[0]
		if kind[1] == "can": k.cyl(Vector3(x,y+kind[2]/2,z),.055,kind[2],m); x += .13
		else: k.box(Vector3(x,y+kind[2]/2,z),Vector3(kind[3],kind[2],.1),m); x += kind[3] + .02
## Teal metal gondola. length along x; double = products on both faces; against = back panel only.
static func gondola(k: Node3D, root: Node3D, name: String, c: Vector3, length: float, height: float, double: bool, kinds: Array, seed_v: int) -> void:
	var teal = k.mat("teal",Color("#2c7a77"),.5,"",1.0,.25)
	var wear = k.mat("teal_wear",Color("#5aa39d"),.55,"",1.0,.2)
	var dark = k.mat("plinth",Color("#2d2a28"),.9)
	var depth := .62 if double else .42
	k.box(c+Vector3(0,.07,0),Vector3(length,.14,depth+.04),dark)
	for i in int(length / 1.0) + 2:
		var x := -length/2 + minf(i * 1.0,length)
		k.box(c+Vector3(x,height/2,0),Vector3(.05,height,depth-.06),teal)
	k.box(c+Vector3(0,height/2,0),Vector3(length,height,.03),teal) # perforated back panel
	for i in int(length / .22):
		k.box(c+Vector3(-length/2+.12+i*.22,height*.55,.0),Vector3(.02,height*.8,.034),wear) # pegboard wear stripes
	var tiers := [.4,.82,1.24] if height > 1.4 else [.4,.82]
	for ty in tiers:
		k.box(c+Vector3(0,ty,0),Vector3(length,.035,depth),teal)
		k.box(c+Vector3(0,ty+.012,depth/2-.015),Vector3(length,.045,.025),wear)
		var faces := [1.0,-1.0] if double else [1.0]
		for f in faces:
			stock_row(k,c.x-length/2+.1,c.x+length/2-.1,ty+.02,c.z+f*depth*.28,seed_v+int(ty*10)+int(f*3),kinds)
	k.box(c+Vector3(0,height+.04,0),Vector3(length+.04,.08,depth+.04),teal)
	Mk.blocker(root,"Gondola_"+name,c+Vector3(0,height/2,0),Vector3(length,height,depth))
static func lamp_glow(k: Node3D, root: Node3D, lamps: Array, at: Vector3, color: Color, energy: float, rng_v: float, rod := 3.2) -> void:
	var glow = k.mat("practical_"+color.to_html(),color,.5,"",1.0,0.0,1.4)
	k.cyl(at+Vector3(0,.16,0),.17,.12,glow)
	k.cyl(at+Vector3((rod-at.y)/2*0,(rod-at.y)/2+.1,0),.012,rod-at.y,k.mat("rod",Color("#2b2522"),.8))
	lamps.append(Mk.lamp(root,at+Vector3(0,-.15,0),color,energy,rng_v))
# --------------------------------------------------------------------------------------------- GROCERY
static func build_grocery(root: Node3D) -> Dictionary:
	var k = Mk.new(); root.add_child(k)
	var lamps: Array = []
	var cream_floor = k.mat("g_floor",Color("#e9ddc0"),.7,"tile",.32)
	var plaster = k.mat("g_wall",Color("#e8d9b6"),.95,"plaster",.5)
	var wain = k.mat("g_wain",Color("#efe3c6"),.45,"tile",.5)
	var trim = k.mat("g_trim",Color("#2c7a77"),.5)
	var doorm = k.mat("g_door",Color("#4b3426"),.8,"kit:door.jpg",.6)
	shell(root,k,cream_floor,plaster,wain,trim,doorm)
	var steel = k.mat("steel",Color("#a9aeb0"),.35,"",1.0,.7)
	var oak = k.mat("oak",Color("#b98f5b"),.8,"oak",.5)
	var red = k.mat("apple",Color("#b3392f"),.6); var org = k.mat("orange",Color("#e08a2a"),.6); var onion = k.mat("onion",Color("#c9a46a"),.7)
	var cans := [[k.mat("can_a",Color("#c9c1b0"),.4,"",1.0,.6),"can",.16,.0],[k.mat("can_b",Color("#b7503f"),.5),"can",.15,.0],[k.mat("can_c",Color("#d9b45a"),.5),"can",.12,.0],
		[k.mat("box_a",Color("#d9b45a"),.8),"box",.26,.12],[k.mat("box_b",Color("#e8e2d0"),.8),"box",.22,.14],[k.mat("box_c",Color("#6d8fb3"),.8),"box",.2,.11]]
	var goods := [[k.mat("box_c",Color("#6d8fb3"),.8),"box",.24,.12],[k.mat("box_d",Color("#d65e4d"),.8),"box",.2,.12],[k.mat("can_a",Color("#c9c1b0"),.4,"",1.0,.6),"can",.15,.0],[k.mat("box_b",Color("#e8e2d0"),.8),"box",.28,.13]]
	gondola(k,root,"Island",Vector3(0,0,0),3.2,1.45,true,cans,11)
	gondola(k,root,"DryWall",Vector3(-.1,0,-3.15),3.0,1.95,false,goods,29)
	# produce crates with fruit and onions
	for i in 3:
		var cx := -3.4 + i * 1.0
		k.box(Vector3(cx,.26,-3.0),Vector3(.92,.52,.62),oak)
		k.box(Vector3(cx,.54,-2.69),Vector3(.94,.07,.04),oak)
		var fruit: Material = [red,org,onion][i]
		for gx in 6:
			for gz in 4:
				k.ball(Vector3(cx-.36+gx*.145,.58+.03*((gx+gz)%2),-3.22+gz*.14),Vector3(.13,.12,.13),fruit)
	Mk.blocker(root,"Crates",Vector3(-2.9,.3,-3.0),Vector3(3.0,.6,.64))
	# glass-front cooler
	var cdark = k.mat("cooler_body",Color("#3b4547"),.5,"",1.0,.4)
	var glass = k.mat("glass",Color("#bfd9de"),.1,"",1.0,0.0,0.0,.28)
	var cool = k.mat("cooler_light",Color("#e8f6ff"),.4,"",1.0,0.0,1.2)
	k.box(Vector3(3.0,.95,-3.05),Vector3(2.2,1.9,.7),cdark)
	for dx in [-.55,.55]: k.box(Vector3(3.0+dx,.95,-2.68),Vector3(1.05,1.7,.04),glass)
	k.box(Vector3(3.0,.95,-2.7),Vector3(.04,1.7,.05),steel)
	k.box(Vector3(3.0,1.88,-2.69),Vector3(2.2,.05,.06),cool)
	var milk = k.mat("milk",Color("#e9eef2"),.5); var egg = k.mat("eggbox",Color("#d9c9a0"),.8); var jug = k.mat("juice",Color("#e9a23c"),.5)
	for sy in [.45,.95,1.45]:
		k.box(Vector3(3.0,sy,-3.0),Vector3(2.0,.03,.5),steel)
		for i in 9: k.box(Vector3(2.1+i*.225,sy+.12,-2.92),Vector3(.15,.22,.12),[milk,egg,jug][i%3])
	Mk.blocker(root,"Cooler",Vector3(3.0,.95,-3.05),Vector3(2.2,1.9,.7))
	# checkout counter, register, candy rack
	var cream = k.mat("counter",Color("#ece1c6"),.6,"tile",.4); var topw = k.mat("counter_top",Color("#8a6a45"),.7,"oak",.5)
	k.box(Vector3(3.95,.48,.95),Vector3(.7,.96,2.1),cream); k.box(Vector3(3.95,.97,.95),Vector3(.76,.06,2.16),topw)
	k.box(Vector3(3.62,.08,.95),Vector3(.06,.16,2.1),k.mat("teal_kick",Color("#2c7a77"),.5))
	var regm = k.mat("register",Color("#2d2c2a"),.5,"",1.0,.3)
	k.box(Vector3(3.95,1.14,1.35),Vector3(.38,.28,.42),regm); k.box(Vector3(3.9,1.36,1.35),Vector3(.06,.2,.28),k.mat("reg_screen",Color("#9fe0b0"),.3,"",1.0,0.0,.8))
	k.box(Vector3(3.95,1.02,.55),Vector3(.3,.05,.3),steel); k.box(Vector3(3.9,1.04,.15),Vector3(.2,.04,.26),k.mat("receipt",Color("#f3efe0"),.9))
	Mk.blocker(root,"Counter",Vector3(3.95,.5,.95),Vector3(.76,1.0,2.16))
	# clear baskets by the door
	var clear = k.mat("basket",Color("#b9d3e0"),.2,"",1.0,0.0,0.0,.4)
	k.box(Vector3(-3.95,.4,-.7),Vector3(.5,.8,.5),k.mat("stand",Color("#2d2a28"),.8))
	for i in 4: k.box(Vector3(-3.95,.88+i*.07,-.7),Vector3(.46,.14,.34),clear)
	Mk.blocker(root,"BasketStand",Vector3(-3.95,.4,-.7),Vector3(.5,.8,.5))
	k.box(Vector3(-4.1,.01,1.2),Vector3(.9,.02,1.2),k.mat("mat",Color("#2a4a4a"),.95))
	# signs and prices (the same prices the checkout charges)
	var S: Dictionary = Model.SHOP
	Mk.tag(root,"GROCERY",Vector3(-.1,2.45,-3.38),64,Color("#2c7a77"),.006)
	Mk.tag(root,"%s $%d   %s $%d" % [S.apples[0].to_upper(),S.apples[1],S.onions[0].to_upper(),S.onions[1]],Vector3(-2.9,1.25,-2.66),40,Color("#3a2c22"))
	Mk.tag(root,"%s $%d   %s $%d" % [S.pasta[0].to_upper(),S.pasta[1],S.rice[0].to_upper(),S.rice[1]],Vector3(-.1,1.7,-2.9),40,Color("#f5ecd5"))
	Mk.tag(root,"%s $%d   %s $%d" % [S.milk[0].to_upper(),S.milk[1],S.eggs[0].to_upper(),S.eggs[1]],Vector3(3.0,2.08,-2.66),40,Color("#f5ecd5"))
	for p in [Vector3(-2.0,2.7,-.8),Vector3(1.2,2.7,-.8),Vector3(3.0,2.7,1.2)]: lamp_glow(k,root,lamps,p,Color("#ffc46b"),.7,5.5)
	k.finish()
	var spots := {"t_produce": spot("Produce crates",Vector3(-2.9,0,-1.9)), "t_dry": spot("Dry goods",Vector3(-.1,0,-2.0)),
		"t_cooler": spot("Cooler",Vector3(3.0,0,-1.9)), "t_checkout": spot("Checkout",Vector3(2.85,0,1.0)), "t_exit": spot("Leave",Vector3(-3.55,0,1.2))}
	return {"spots": spots, "lamps": lamps, "light": {"bg": Color("#2a2622"), "amb": Color("#e2d8c4"), "amb_e": .72, "key_col": Color("#fff0d8"), "key_e": .3, "rot": Vector3(-58,-25,0)}, "spawn": Vector3(-3.55,0,1.2)}
# ------------------------------------------------------------------------------------------- SEEN CAFE
static func build_cafe(root: Node3D) -> Dictionary:
	var k = Mk.new(); root.add_child(k)
	var lamps: Array = []
	var oakf = k.mat("c_floor",Color("#c79a62"),.7,"oak",.45)
	var brick = k.mat("c_brick",Color("#c98a68"),.9,"kit:brick.jpg",.5)
	var wain = k.mat("c_wain",Color("#efe3c6"),.45,"tile",.5)
	var trim = k.mat("c_trim",Color("#7a5634"),.7,"oak",.5)
	var doorm = k.mat("c_door",Color("#4b3426"),.8,"kit:door.jpg",.6)
	shell(root,k,oakf,brick,wain,trim,doorm,3.3,.95)
	var oak = k.mat("c_oak",Color("#b98f5b"),.7,"oak",.5)
	var teal = k.mat("c_teal",Color("#3f8582"),.85); var tealdk = k.mat("c_teal_dk",Color("#2c6967"),.9)
	var steel = k.mat("steel",Color("#a9aeb0"),.3,"",1.0,.75); var cream = k.mat("cup",Color("#f0e7d2"),.5)
	var sky = k.mat("c_window",Color("#fff2cf"),.5,"",1.0,0.0,1.1)
	# two tall arched windows on the back wall: frame, daylight pane, arch crown
	for wx in [-2.7,.1]:
		k.box(Vector3(wx,1.55,-3.38),Vector3(1.34,2.1,.08),trim); k.box(Vector3(wx,1.55,-3.33),Vector3(1.14,1.9,.06),sky)
		k.cyl_lying(Vector3(wx,2.62,-3.38),.67,.08,trim,"z"); k.cyl_lying(Vector3(wx,2.62,-3.33),.57,.06,sky,"z")
		k.box(Vector3(wx,1.55,-3.3),Vector3(.05,1.9,.05),trim); k.box(Vector3(wx,1.1,-3.3),Vector3(1.14,.05,.05),trim)
		k.box(Vector3(wx,.96,-3.2),Vector3(1.5,.07,.3),trim) # sill
	# meeting nook: L booth in the back-left corner, small table, warm pendant
	k.box(Vector3(-2.75,.3,-3.1),Vector3(2.9,.6,.55),tealdk); k.box(Vector3(-2.75,.78,-3.34),Vector3(2.9,.52,.14),teal)
	k.box(Vector3(-4.3,.3,-1.95),Vector3(.55,.6,2.1),tealdk); k.box(Vector3(-4.52,.78,-1.95),Vector3(.14,.52,2.1),teal)
	for i in 4: k.box(Vector3(-4.0+i*.7,.62,-3.12),Vector3(.62,.08,.46),teal)
	k.cyl(Vector3(-3.0,.7,-1.95),.42,.05,oak); k.cyl(Vector3(-3.0,.36,-1.95),.05,.7,tealdk); k.cyl(Vector3(-3.0,.03,-1.95),.2,.04,tealdk)
	k.cyl(Vector3(-3.1,.77,-2.0),.06,.1,cream); k.cyl(Vector3(-2.88,.77,-1.88),.06,.1,cream)
	Mk.blocker(root,"BoothBack",Vector3(-2.75,.5,-3.1),Vector3(2.9,1.0,.55)); Mk.blocker(root,"BoothWest",Vector3(-4.3,.5,-1.95),Vector3(.55,1.0,2.1)); Mk.blocker(root,"NookTable",Vector3(-3.0,.4,-1.95),Vector3(.9,.8,.9))
	lamp_glow(k,root,lamps,Vector3(-3.0,2.5,-2.0),Color("#ffb869"),.7,3.8)
	# counter: straight oak-topped cream-tile bar with espresso machine, pastry case, cups
	var tile = k.mat("c_tile",Color("#ece1c6"),.5,"tile",.4)
	k.box(Vector3(2.7,.5,-2.55),Vector3(3.2,1.0,.7),tile); k.box(Vector3(2.7,1.03,-2.55),Vector3(3.3,.07,.8),oak); k.box(Vector3(2.7,.09,-2.18),Vector3(3.2,.18,.05),teal)
	Mk.blocker(root,"CafeCounter",Vector3(2.7,.55,-2.55),Vector3(3.3,1.1,.8))
	k.box(Vector3(3.5,1.34,-2.62),Vector3(.62,.55,.45),steel); k.box(Vector3(3.5,1.66,-2.62),Vector3(.5,.1,.4),steel)
	for dx in [-.14,.14]: k.cyl(Vector3(3.5+dx,1.14,-2.4),.035,.08,k.mat("portafilter",Color("#2a2724"),.5))
	k.box(Vector3(3.5,1.22,-2.38),Vector3(.5,.05,.06),k.mat("drip",Color("#2a2724"),.5))
	var glass = k.mat("glass",Color("#cfe3e8"),.1,"",1.0,0.0,0.0,.3)
	k.box(Vector3(1.8,1.3,-2.55),Vector3(1.0,.42,.5),glass); k.box(Vector3(1.8,1.12,-2.55),Vector3(1.0,.04,.5),steel)
	var croi = k.mat("croissant",Color("#c98a45"),.7)
	for i in 5: k.ball(Vector3(1.5+i*.15,1.17,-2.5),Vector3(.12,.07,.09),croi)
	for i in 5: k.cyl(Vector3(2.5+i*.1,1.1,-2.4),.04,.08,cream)
	k.box(Vector3(2.7,1.7,-3.38),Vector3(3.0,.9,.06),k.mat("c_menu",Color("#2f2a26"),.9))
	Mk.tag(root,"COFFEE $4",Vector3(2.7,1.9,-3.34),52,Color("#f3e6c8"),.0052)
	Mk.tag(root,"SEEN CAFE",Vector3(2.7,1.5,-3.34),40,Color("#7fc2bd"),.0052)
	# tables and chairs, a clear walking loop through the middle
	for t in [Vector3(.6,0,-.7),Vector3(2.6,0,.5),Vector3(-1.2,0,.9)]:
		k.cyl(t+Vector3(0,.72,0),.4,.05,oak); k.cyl(t+Vector3(0,.37,0),.045,.72,k.mat("tbl_leg",Color("#2a2724"),.6)); k.cyl(t+Vector3(0,.03,0),.2,.04,k.mat("tbl_leg",Color("#2a2724"),.6))
		for ch in [Vector3(-.55,0,0),Vector3(.55,0,0)]:
			k.box(t+ch+Vector3(0,.45,0),Vector3(.38,.05,.38),oak); k.box(t+ch+Vector3(sign(ch.x)*.17,.7,0),Vector3(.04,.45,.34),oak)
			for lx in [-.15,.15]:
				for lz in [-.15,.15]: k.box(t+ch+Vector3(lx,.22,lz),Vector3(.04,.44,.04),oak)
		k.cyl(t+Vector3(.08,.77,.05),.05,.09,cream)
		Mk.blocker(root,"Table_%d" % int(t.x*10),t+Vector3(0,.4,0),Vector3(1.0,.8,.7))
	# plants, radiator under the window, framed menu
	for p in [Vector3(4.0,0,-.3),Vector3(-4.0,0,2.0)]:
		k.cyl(p+Vector3(0,.25,0),.2,.5,k.mat("pot",Color("#a9553f"),.8))
		for i in 5: k.ball(p+Vector3(sin(i*1.3)*.15,.75+i*.07,cos(i*1.3)*.15),Vector3(.34,.3,.34),k.mat("leaf",Color("#5d7a43"),.9))
		Mk.blocker(root,"Plant_%d" % int(p.x),p+Vector3(0,.4,0),Vector3(.45,.8,.45))
	for p in [Vector3(1.5,1.9,.5),Vector3(-.1,2.6,-3.0)]: lamps.append(Mk.lamp(root,p,Color("#ffe3b0"),1.1,6.5))
	k.finish()
	var spots := {"t_counter": spot("Counter",Vector3(2.7,0,-1.5)), "t_nook": spot("Meeting nook",Vector3(-2.3,0,-.9)), "t_exit": spot("Leave",Vector3(-3.55,0,1.2))}
	return {"spots": spots, "lamps": lamps, "light": {"bg": Color("#2a2320"), "amb": Color("#e8d6b4"), "amb_e": .78, "key_col": Color("#ffe6bd"), "key_e": .45, "rot": Vector3(-52,-35,0)}, "spawn": Vector3(-3.55,0,1.2)}
# --------------------------------------------------------------------------------------- CLUB CLOUD 9
static func build_club(root: Node3D) -> Dictionary:
	var k = Mk.new(); root.add_child(k)
	var lamps: Array = []
	var floor_m = k.mat("k_floor",Color("#6b4a36"),.55,"walnut",.45)
	var brick = k.mat("k_brick",Color("#7a5148"),.9,"kit:brick.jpg",.5)
	var navy = k.mat("k_navy",Color("#1f2b47"),.85)
	var trim = k.mat("k_trim",Color("#c9a35d"),.4,"",1.0,.5)
	var doorm = k.mat("k_door",Color("#33241c"),.8,"kit:door.jpg",.6)
	shell(root,k,floor_m,brick,navy,trim,doorm,3.3,1.15)
	var walnut = k.mat("walnut",Color("#5a3a28"),.45,"walnut",.45); var burg = k.mat("burgundy",Color("#6a2231"),.85)
	var silver = k.mat("silver",Color("#c7ccd0"),.25,"",1.0,.9); var black = k.mat("black",Color("#1a1716"),.5)
	var ivory = k.mat("ivory",Color("#efe8d4"),.5); var amber = k.mat("amber",Color("#ffb04a"),.5,"",1.0,0.0,1.5)
	# central rug (the clear social floor)
	k.box(Vector3(.9,.012,.6),Vector3(3.6,.02,2.6),k.mat("rug",Color("#5a1d2b"),.95))
	# stage left: platform, amber edge strip
	k.box(Vector3(-3.0,.15,-2.1),Vector3(3.0,.3,2.5),k.mat("stage",Color("#3f2a1f"),.6,"walnut",.45)); k.box(Vector3(-3.0,.2,-.84),Vector3(3.0,.05,.04),amber)
	k.box(Vector3(-1.5,.2,-2.1),Vector3(.04,.05,2.5),amber)
	Mk.blocker(root,"Stage",Vector3(-3.0,.15,-2.1),Vector3(3.0,.3,2.5))
	# separate full-size upright walnut piano against the back wall (procedural stand-in; hero source missing)
	var px := -3.45; var pz := -3.05; var py := .3
	k.box(Vector3(px,py+.62,pz),Vector3(1.55,.78,.58),walnut)          # cabinet
	k.box(Vector3(px,py+1.12,pz),Vector3(1.6,.22,.62),walnut)          # top board
	k.box(Vector3(px,py+1.34,pz+.03),Vector3(1.4,.2,.14),walnut)         # music desk back
	k.box(Vector3(px,py+.26,pz),Vector3(1.55,.52,.58),walnut)          # lower panel
	k.box(Vector3(px,py+.8,pz+.36),Vector3(1.6,.07,.22),walnut)         # key slip
	k.box(Vector3(px,py+.86,pz+.38),Vector3(1.4,.04,.2),ivory)          # white keys
	for i in 36:
		var kx := px-.68+i*.0378
		if i % 7 not in [2,6]: k.box(Vector3(kx+.019,py+.895,pz+.33),Vector3(.02,.03,.1),black)
	for lx in [-.72,.72]: k.box(Vector3(px+lx,py+.25,pz+.3),Vector3(.07,.5,.07),walnut)
	for lx in [-.18,.18]: k.box(Vector3(px+lx,py+.1,pz+.34),Vector3(.07,.04,.16),k.mat("brass",Color("#c9a35d"),.3,"",1.0,.8))
	Mk.blocker(root,"Piano",Vector3(px,py+.7,pz),Vector3(1.6,1.4,.64))
	# burgundy bench, separate from the piano
	k.box(Vector3(px,py+.5,-2.2),Vector3(1.0,.12,.38),burg)
	for lx in [-.42,.42]:
		for lz in [-.14,.14]: k.box(Vector3(px+lx,py+.22,-2.2+lz),Vector3(.05,.44,.05),walnut)
	Mk.blocker(root,"Bench",Vector3(px,py+.3,-2.2),Vector3(1.0,.6,.4))
	# floor-standing silver mic on its own stand at the stage front
	var mx := -1.95; var mz := -1.15
	k.cyl(Vector3(mx,py+.015,mz),.2,.03,silver); k.cyl(Vector3(mx,py+.75,mz),.012,1.44,silver)
	k.cyl_lying(Vector3(mx,py+1.5,mz+.06),.012,.16,silver,"z")
	k.ball(Vector3(mx,py+1.53,mz+.16),Vector3(.1,.14,.1),silver); k.cyl(Vector3(mx,py+1.46,mz+.14),.035,.07,k.mat("mic_grille",Color("#5a5f63"),.4,"",1.0,.6))
	Mk.blocker(root,"Mic",Vector3(mx,py+.7,mz),Vector3(.4,1.4,.4))
	# compact walnut speaker on the stage corner
	k.box(Vector3(-4.2,py+.4,-.95),Vector3(.45,.8,.4),walnut); k.box(Vector3(-4.2,py+.42,-.74),Vector3(.36,.62,.03),black); k.cyl(Vector3(-4.2,py+.55,-.72),.1,.02,k.mat("cone",Color("#2a2724"),.6))
	Mk.blocker(root,"Speaker",Vector3(-4.2,py+.4,-.95),Vector3(.45,.8,.4))
	# bar with a brass rail, stools and a back shelf of plain bottles (decor only)
	k.box(Vector3(2.9,.55,-2.7),Vector3(3.0,1.1,.7),walnut); k.box(Vector3(2.9,1.13,-2.7),Vector3(3.1,.06,.8),k.mat("bar_top",Color("#3a261b"),.35,"walnut",.45))
	k.cyl_lying(Vector3(2.9,.28,-2.28),.025,3.0,k.mat("brass",Color("#c9a35d"),.3,"",1.0,.8),"x")
	Mk.blocker(root,"Bar",Vector3(2.9,.6,-2.7),Vector3(3.1,1.2,.8))
	for sx in [1.9,2.9,3.9]:
		k.cyl(Vector3(sx,.62,-2.05),.18,.07,burg); k.cyl(Vector3(sx,.3,-2.05),.03,.6,silver); k.cyl(Vector3(sx,.02,-2.05),.18,.04,silver)
		Mk.blocker(root,"Stool_%d" % int(sx*10),Vector3(sx,.35,-2.05),Vector3(.36,.7,.36))
	k.box(Vector3(2.9,1.7,-3.4),Vector3(3.0,.05,.28),walnut)
	var bot := [k.mat("bottle_a",Color("#2f5a3d"),.3),k.mat("bottle_b",Color("#7a4b22"),.3),k.mat("bottle_c",Color("#d6c9a2"),.3)]
	for i in 12: k.cyl(Vector3(1.55+i*.24,1.88,-3.4),.04,.3,bot[i%3])
	# burgundy lounge sofa on the east side + low table + navy chair, leaving the middle clear
	k.box(Vector3(4.0,.25,.3),Vector3(.75,.5,2.0),burg); k.box(Vector3(4.28,.7,.3),Vector3(.2,.55,2.0),burg)
	for z in [-.7,1.3]: k.box(Vector3(4.0,.5,z),Vector3(.78,.28,.18),burg)
	Mk.blocker(root,"Sofa",Vector3(4.05,.45,.3),Vector3(.8,.9,2.1))
	k.cyl(Vector3(3.0,.38,.3),.34,.05,walnut); k.cyl(Vector3(3.0,.19,.3),.04,.38,black); k.cyl(Vector3(3.0,.46,.3),.045,.1,amber)
	Mk.blocker(root,"LowTable",Vector3(3.0,.3,.3),Vector3(.7,.6,.7))
	k.box(Vector3(-3.7,.3,.0),Vector3(.7,.6,.7),navy) # navy armchair beside the stage, clear of the door path
	k.box(Vector3(-4.05,.7,.0),Vector3(.12,.6,.7),navy)
	Mk.blocker(root,"Armchair",Vector3(-3.8,.35,.0),Vector3(.8,.7,.75))
	# amber practicals: sconces, table lamp, stage wash
	for p in [Vector3(-.6,2.1,-3.3),Vector3(1.0,2.1,-3.3),Vector3(-4.5,2.0,-.6),Vector3(-4.5,2.0,-2.4)]:
		k.box(p,Vector3(.14,.3,.1),amber); lamps.append(Mk.lamp(root,p+Vector3(.3,0,.25),Color("#ffb04a"),.85,4.2))
	lamps.append(Mk.lamp(root,Vector3(3.0,1.2,.3),Color("#ffb04a"),.6,3.0))
	lamps.append(Mk.lamp(root,Vector3(-2.6,2.3,-1.4),Color("#ffd08a"),.9,4.0))
	Mk.tag(root,"CLUB CLOUD 9",Vector3(.5,2.8,-3.38),52,Color("#ffb04a"),.0062)
	k.finish()
	var spots := {"t_stage": spot("Stage",Vector3(-2.9,0,-.35)), "t_tip": spot("Tip jar",Vector3(2.9,0,-1.35)), "t_exit": spot("Leave",Vector3(-3.55,0,1.2))}
	return {"spots": spots, "lamps": lamps, "light": {"bg": Color("#14141f"), "amb": Color("#4a4d6e"), "amb_e": .5, "key_col": Color("#ffcf8a"), "key_e": .08, "rot": Vector3(-60,-20,0)}, "spawn": Vector3(-3.55,0,1.2)}
