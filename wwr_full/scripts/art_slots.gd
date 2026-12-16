extends RefCounted

## Replace any slot with a PackedScene in art/<id>.tscn. Root origin is ground center,
## Y up, nominal actor height 1.45m. Gameplay never reads visual meshes.
static func model(id: String, color: Color, size: Vector3, rounded := false) -> Node3D:
	var path := "res://art/" + id + ".tscn"
	if ResourceLoader.exists(path):
		var packed := ResourceLoader.load(path) as PackedScene
		if packed:
			var node := packed.instantiate()
			if node is Node3D: return node
			node.free()
	var root := Node3D.new()
	if rounded:
		figure(root,id,color)
	else:
		box(root,Vector3(0,size.y*.5,0),size,color)
	return root

static func box(owner: Node3D, where: Vector3, size: Vector3, col: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = col
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.mesh = cube
	node.material_override = material
	owner.add_child(node)
	node.position = where
	return node

## Join static pieces per moving body part. One draw per limb, not one per tattoo.
static func bake(parent: Node3D, outlined := false, collar := false) -> void:
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for part in parent.get_children():
		if not (part is MeshInstance3D and part.mesh is BoxMesh): continue
		var data: Array = part.mesh.surface_get_arrays(0)
		var tint: Color = part.material_override.albedo_color
		for index in data[Mesh.ARRAY_INDEX]:
			var n: Vector3 = part.basis * data[Mesh.ARRAY_NORMAL][index]
			var side := .35 if n.y < -.55 else (.25 if abs(n.x)>.55 else (.0 if n.y>.55 else .1))
			faces.set_color(tint.darkened(side))
			faces.add_vertex(part.transform * data[Mesh.ARRAY_VERTEX][index])
			count += 1
		# Inverted silhouettes share the same baked surface. Leave the smallest
		# facial features alone so the line never swallows a pupil or earring.
		if outlined and part.mesh.size[part.mesh.size.min_axis_index()]>.075:
			faces.set_color(Color("#1b1629"))
			var reverse: PackedInt32Array=data[Mesh.ARRAY_INDEX].duplicate()
			reverse.reverse()
			for index in reverse:
				var point: Vector3=data[Mesh.ARRAY_VERTEX][index]
				faces.add_vertex(part.transform*(point+point.sign()*.009))
		part.free()
	if count == 0: return
	if collar: fox_mark(faces)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	faces.set_material(m)
	var node := MeshInstance3D.new()
	node.mesh = faces.commit()
	parent.add_child(node)

# Add the fox directly to the torso surface. Both sides of the neck
# use a single layer of ink, with opposite winding for the back.
static func fox_mark(faces: SurfaceTool) -> void:
	var emblem := ["XX     XX","XXX   XXX","XXXXXXXXX","XXoXXXoXX"," XooXooX ","  XXoXX  ","    X    "]
	for side in [-1,1]:
		for y in emblem.size():
			for x in emblem[y].length():
				if emblem[y][x] == " ": continue
				faces.set_color(Color("#201a2c") if emblem[y][x] == "X" else Color("#f6bd55"))
				for p in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					faces.add_vertex(Vector3((x+p.x-4.5)*.017*side,1.18-(y+p.y)*.013,.137*side))

static func figure(actor: Node3D, id: String, shirt: Color) -> void:
	var ink := Color("#201a2c")
	var skin := Color("#e7a27a")
	var gold := Color("#f6bd55")
	var duff := id == "duff"
	var foe := id.begins_with("street_opponent")
	var variant := posmod(id.hash(),4)
	if foe: skin = Color(["#be745b","#d88c72","#9d6248","#edae81"][variant])
	var hair := ink if duff else Color(["#6e353d","#e39557","#301d31","#4a3138"][variant])
	if id == "sonny_dutton": hair = Color("#e9d4ae")
	if id=="brittany": hair=Color("#a84330")
	if id=="madison": hair=Color("#47243d")
	if id in ["brittany","madison","nell"]:
		box(actor,Vector3(0,1.23,-.24),Vector3(.54,.56,.11),hair)
		if id=="brittany":
			box(actor,Vector3(.13,1.6,-.16),Vector3(.23,.22,.23),hair)
			box(actor,Vector3(0,1.51,.02),Vector3(.51,.06,.45),gold)
		else:
			box(actor,Vector3(-.22,1.28,.03),Vector3(.09,.45,.34),hair)
	if id=="sonny_dutton":
		box(actor,Vector3(0,1.25,.213),Vector3(.23,.045,.026),hair)
		box(actor,Vector3(0,.75,.23),Vector3(.45,.53,.05),Color("#ebe2c9"))
	box(actor,Vector3(0,.79,0),Vector3(.56,.57,.39),ink)
	box(actor,Vector3(0,.82,0),Vector3(.54,.5,.415),shirt)
	var lift := .08 if duff else 0.0
	box(actor,Vector3(0,1.07+lift*.5,0),Vector3(.32,.14+lift,.27),skin)
	box(actor,Vector3(0,1.32+lift,0),Vector3(.47,.4,.405),skin)
	box(actor,Vector3(0,1.53+lift,-.018),Vector3(.49,.14,.452),hair)
	box(actor,Vector3(0,1.34+lift,-.19),Vector3(.48,.27,.08),hair)
	box(actor,Vector3(-.035,1.22+lift,.205),Vector3(.12,.023,.02),ink)
	if duff:
		box(actor,Vector3(0,1.5+lift,.19),Vector3(.51,.048,.25),ink)
		box(actor,Vector3(0,1.55+lift,.207),Vector3(.13,.05,.018),gold)
		box(actor,Vector3(0,.725,.221),Vector3(.4,.56,.04),Color("#f3d39e"))
		box(actor,Vector3(0,.61,.25),Vector3(.26,.126,.03),Color("#bd7953"))

	for s in [-1,1]:
		box(actor,Vector3(s*.108,1.35+lift,.205),Vector3(.053,.062,.02),ink)
		box(actor,Vector3(s*.112,1.421+lift,.204),Vector3(.134,.031,.03),ink).rotation.z=s*(.25 if foe else .09)
		box(actor,Vector3(s*.24,1.33+lift,0),Vector3(.06,.1,.11),skin)
		if duff:
			box(actor,Vector3(s*.25,1.285+lift,.0),Vector3(.057,.056,.12),gold)
			box(actor,Vector3(s*.161,1,.226),Vector3(.049,.15,.033),Color("#f3d39e"))
			box(actor,Vector3(s*.267,1.321+lift,.035),Vector3(.026,.025,.044),gold)
		var arm := Node3D.new()
		arm.name = "Left" if s<0 else "Right"
		actor.add_child(arm)
		arm.position = Vector3(s*.35,1.02,0)
		box(arm,Vector3(0,-.08,0),Vector3(.18,.22,.26),shirt)
		box(arm,Vector3(0,-.34,.014),Vector3(.16,.34,.19),skin)
		box(arm,Vector3(0,-.506,.055),Vector3(.174,.157,.215),skin)
		if duff:
			box(arm,Vector3(0,-.32,.016),Vector3(.168,.286,.2),Color("#3a3659"))
			for mark in range(3):
				box(arm,Vector3(0,-.22-mark*.08,.016),Vector3(.175,.035,.21),Color("#79909d")).rotation.z=s*.31
		bake(arm,true)
		var leg := Node3D.new()
		leg.name = "BackFoot" if s<0 else "FrontFoot"
		actor.add_child(leg)
		leg.position = Vector3(s*.15,.51,0)
		box(leg,Vector3(0,-.21,0),Vector3(.245,.45,.3),shirt.darkened(.55))
		box(leg,Vector3(0,-.44,.05),Vector3(.251,.132,.416),ink)
		bake(leg,true)
	if foe:
		var warn := Label3D.new()
		warn.name = "Warning"
		warn.text = "!"
		warn.font_size = 89
		warn.modulate = gold
		warn.outline_size = 20
		warn.position.y = 1.86
		warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		warn.hide()
		actor.add_child(warn)
	bake(actor,true,duff)

static func pose(node: Node3D, phase: float, reach: float) -> void:
	if not node.has_node("Left") or not node.has_node("BackFoot"): return
	node.get_node("Left").rotation.x = phase
	node.get_node("Right").rotation.x = -reach-phase
	node.get_node("BackFoot").rotation.x = -phase
	node.get_node("FrontFoot").rotation.x = phase

## Replacement scenes take precedence over all fallback decoration.
static func galley(id: String, color: Color, size: Vector3) -> Node3D:
	var root := model(id,color,size)
	if ResourceLoader.exists("res://art/"+id+".tscn"): return root
	var steel := Color("#acc3c8")
	var ink := Color("#243149")
	var butter := Color("#ffdd8d")
	var bright := Color("#ef7750")
	var herbs := Color("#6ba27f")
	if id.begins_with("kitchen_wall"):
		box(root,Vector3(0,1.8,.158),Vector3(11,.31,.04),Color("#467676"))
		box(root,Vector3(0,3.5,.18),Vector3(11,.17,.06),Color("#7a5244"))
		for side in [-1,1]:
			box(root,Vector3(side*2.8,2.84,.22),Vector3(3,.13,.45),ink)
			for j in range(5):
				box(root,Vector3(side*(1.72+j*.55),3.08,.27),Vector3(.35,.38,.24),[butter,bright,herbs,steel,ink][j])
				box(root,Vector3(side*(1.72+j*.55),3.31,.27),Vector3(.4,.09,.27),ink)
		box(root,Vector3(0,2.84,.25),Vector3(2.16,1.48,.12),ink)
		box(root,Vector3(0,2.84,.33),Vector3(1.94,1.23,.08),Color("#2e4945"))
		for n in 4: box(root,Vector3(-.12,3.2-.23*n,.39),Vector3(1.27-n*.12,.052,.04),butter)
		for n in 4: box(root,Vector3(.74,3.2-.23*n,.39),Vector3(.14,.063,.04),bright)
	elif id.begins_with("dish_"):
		box(root,Vector3(0,.17,0),Vector3(.49,.115,.34),Color("#813c36"))
		box(root,Vector3(0,.24,0),Vector3(.55,.045,.4),herbs)
		box(root,Vector3(0,.31,0),Vector3(.5,.122,.36),butter)
	else:
		box(root,Vector3(0,.93,0),Vector3(1.62,.08,1.47),steel)
		box(root,Vector3(0,.12,.675),Vector3(1.5,.19,.06),ink)
		box(root,Vector3(0,.67,.687),Vector3(1.19,.076,.065),ink)
		match id:
			"kitchen_prep":
				box(root,Vector3(0,.99,0),Vector3(1.1,.045,.82),butter)
				for n in 3: box(root,Vector3(-.42+.13*n,1.055,-.17),Vector3(.1,.09,.26),bright)
			"kitchen_grill":
				box(root,Vector3(0,1,0),Vector3(1.38,.052,1.09),ink)
				for i in range(-3,4): box(root,Vector3(i*.17,1.04,0),Vector3(.045,.045,.88),bright)
			"kitchen_fryer":
				for s in [-1,1]:
					box(root,Vector3(s*.34,1,0),Vector3(.58,.07,.94),ink)
					box(root,Vector3(s*.34,1.04,0),Vector3(.42,.046,.78),butter)
					box(root,Vector3(s*.34,1.1,.53),Vector3(.11,.055,.57),ink)
			"kitchen_cold":
				for x in [-1,0,1]:
					for z in [-1,1]:
						box(root,Vector3(x*.43,1,z*.23),Vector3(.39,.055,.4),ink)
						box(root,Vector3(x*.43,1.045,z*.23),Vector3(.32,.05,.33),[herbs,butter,bright][posmod(x+z,3)])
			"kitchen_plate":
				for n in 3: box(root,Vector3(.32,1.0+n*.09,0),Vector3(.6,.069,.59),Color("#fff0cd"))
	bake(root)
	return root
