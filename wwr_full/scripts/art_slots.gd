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
		box(root,Vector3(0,0.68,0),Vector3(size.x,0.85,size.z),color)
		box(root,Vector3(0,1.28,0),Vector3(size.x*0.78,0.43,size.z*0.9),Color("#ce977f"))
		box(root,Vector3(0,1.5,0),Vector3(size.x*0.9,0.11,size.z),Color("#25203b"))
		for sign_x in [-1.0,1.0]:
			box(root,Vector3(sign_x*size.x*0.24,0.21,0),Vector3(size.x*0.36,0.42,size.z),color.darkened(.47))
			box(root,Vector3(sign_x*size.x*.62,.63,0),Vector3(.16,.48,.18),Color("#ce977f"))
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
