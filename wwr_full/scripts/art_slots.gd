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
static func bake(parent: Node3D) -> void:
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
		part.free()
	if count == 0: return
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	faces.set_material(m)
	var node := MeshInstance3D.new()
	node.mesh = faces.commit()
	parent.add_child(node)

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
	box(actor,Vector3(0,.79,0),Vector3(.56,.57,.39),ink)
	box(actor,Vector3(0,.82,0),Vector3(.54,.5,.415),shirt)
	box(actor,Vector3(0,1.07,0),Vector3(.32,.14,.27),skin)
	box(actor,Vector3(0,1.32,0),Vector3(.47,.4,.405),skin)
	box(actor,Vector3(0,1.53,-.018),Vector3(.49,.14,.452),hair)
	box(actor,Vector3(0,1.34,-.19),Vector3(.48,.27,.08),hair)
	box(actor,Vector3(-.035,1.22,.205),Vector3(.12,.023,.02),ink)
	if duff:
		box(actor,Vector3(0,1.5,.19),Vector3(.51,.048,.25),ink)
		box(actor,Vector3(0,1.55,.207),Vector3(.13,.05,.018),gold)
		box(actor,Vector3(0,.725,.221),Vector3(.4,.56,.04),Color("#f3d39e"))
		box(actor,Vector3(0,.61,.25),Vector3(.26,.126,.03),Color("#bd7953"))
		box(actor,Vector3(0,1.09,.147),Vector3(.066,.066,.023),ink).rotation.z=.78
		box(actor,Vector3(0,1.09,-.151),Vector3(.083,.073,.023),ink).rotation.z=.78
	for s in [-1,1]:
		box(actor,Vector3(s*.108,1.35,.205),Vector3(.053,.062,.02),ink)
		box(actor,Vector3(s*.112,1.421,.204),Vector3(.134,.031,.03),ink).rotation.z=s*(.25 if foe else .09)
		box(actor,Vector3(s*.24,1.33,0),Vector3(.06,.1,.11),skin)
		if duff:
			box(actor,Vector3(s*.25,1.285,.0),Vector3(.057,.056,.12),gold)
			box(actor,Vector3(s*.161,1,.226),Vector3(.049,.15,.033),Color("#f3d39e"))
			box(actor,Vector3(s*.048,1.118,-.158),Vector3(.029,.039,.025),ink)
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
		bake(arm)
		var leg := Node3D.new()
		leg.name = "BackFoot" if s<0 else "FrontFoot"
		actor.add_child(leg)
		leg.position = Vector3(s*.15,.51,0)
		box(leg,Vector3(0,-.21,0),Vector3(.245,.45,.3),shirt.darkened(.55))
		box(leg,Vector3(0,-.44,.05),Vector3(.251,.132,.416),ink)
		bake(leg)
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
	bake(actor)

static func pose(node: Node3D, phase: float, reach: float) -> void:
	if not node.has_node("Left") or not node.has_node("BackFoot"): return
	node.get_node("Left").rotation.x = phase
	node.get_node("Right").rotation.x = -reach-phase
	node.get_node("BackFoot").rotation.x = -phase
	node.get_node("FrontFoot").rotation.x = phase
