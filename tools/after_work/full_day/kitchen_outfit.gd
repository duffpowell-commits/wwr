extends RefCounted
## Recovered from the approved-reference isolated Line Cook preview.
static func apply(actor) -> void:
	if actor.has_meta("line_cook_apron"): return
	var originals: Array = []
	# The canonical mesh, its skin, UVs and all animation resources are untouched.
	# Only this preview gets a shoe colour overlay and a separate apron mesh.
	for m in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := m as MeshInstance3D
		for surface in mesh_instance.mesh.get_surface_count():
			var base = mesh_instance.get_active_material(surface)
			if not base is StandardMaterial3D: continue
			var shader := Shader.new()
			shader.code = """shader_type spatial;
			uniform sampler2D original_tex : source_color, filter_linear_mipmap;
			varying float height;
			void vertex(){ height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
			void fragment(){
			 vec3 c = texture(original_tex, UV).rgb;
			 float shoe = 1.0-smoothstep(0.14, 0.185, height);
			 ALBEDO = mix(c, vec3(dot(c, vec3(0.2126,0.7152,0.0722))*0.25+0.025),shoe);
			 ROUGHNESS = 0.88;
			}"""
			var mat := ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter("original_tex", base.albedo_texture)
			originals.append([mesh_instance,surface,mesh_instance.get_surface_override_material(surface)])
			mesh_instance.set_surface_override_material(surface, mat)
	# A low-poly skinned apron, in the existing skeleton's rest space. The waist
	# spans the lower torso, and the lower panels follow their corresponding hip/thigh.
	var cloth := MeshInstance3D.new()
	cloth.name = "LineCookApron"
	var skeleton: Skeleton3D = actor.skeleton
	var to_skeleton: Transform3D = skeleton.global_transform.affine_inverse() * actor.global_transform
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hips := skeleton.find_bone("Hips")
	var spine := skeleton.find_bone("Spine02")
	var left := skeleton.find_bone("LeftUpLeg")
	var right := skeleton.find_bone("RightUpLeg")
	for row in 8:
		for col in 16:
			for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				var u := float(col+corner.x)/16.0
				var v := float(row+corner.y)/8.0
				var x := u*2.0-1.0
				var pos := Vector3(x*lerpf(.205,.245,v),lerpf(.99,.60,v)+.015*x*x*v,lerpf(-.205,-.265,v)+.085*x*x)
				var torso := .25*(1.0-smoothstep(0.0,.35,v))
				var thigh := .70*smoothstep(.15,1.0,v)
				var side := smoothstep(.30,.70,u)
				st.set_bones(PackedInt32Array([hips,spine,left,right]))
				st.set_weights(PackedFloat32Array([1.0-torso-thigh,torso,thigh*(1.0-side),thigh*side]))
				st.set_uv(Vector2(u,v))
				st.add_vertex(to_skeleton*pos)
	st.generate_normals()
	cloth.mesh = st.commit()
	cloth.skin = skeleton.create_skin_from_rest_transforms()
	# The skeleton-relative mesh and rest skin use the same coordinate system.
	skeleton.add_child(cloth)
	cloth.skeleton = NodePath("..")
	var apron_shader := Shader.new()
	apron_shader.code = """shader_type spatial;
	render_mode cull_disabled;
	void fragment(){
	 float stain = 1.0-smoothstep(.06,.19,length((UV-vec2(.65,.65))*vec2(1.,1.6)));
	 stain += .55*(1.0-smoothstep(.025,.12,length((UV-vec2(.22,.82))*vec2(1.,1.5))));
	 float seam = step(.025,UV.x)*step(UV.x,.975)*step(.025,UV.y)*step(UV.y,.975);
	 ALBEDO = mix(vec3(.70,.63,.50),vec3(.28,.16,.08),clamp(stain*.55,0.,.65));
	 ALBEDO *= mix(.77,1.,seam);
	 float waistband = 1.0-step(.085,UV.y);
	 ALBEDO *= mix(1.0,.83,waistband);
	 float pocket = step(.2,UV.x)*step(UV.x,.65)*step(.24,UV.y)*step(UV.y,.48);
	 float inner = step(.215,UV.x)*step(UV.x,.635)*step(.26,UV.y)*step(UV.y,.46);
	 ALBEDO *= 1.0-.16*(pocket-inner);
	 ROUGHNESS = 1.;
	}"""
	var fabric := ShaderMaterial.new()
	fabric.shader = apron_shader
	cloth.material_override = fabric
	var ties := _ties_and_towel(skeleton,to_skeleton,[hips,spine,left,right])
	cloth.add_child(ties)
	ties.skeleton = ties.get_path_to(skeleton)
	actor.set_meta("line_cook_materials",originals)
	actor.set_meta("line_cook_apron",cloth)

## Visual only (owner + Blitzo, Dec 2): the apron above is a front panel, and the kitchen camera sits behind Duff
## whenever he works a station, so on a fresh day he looked like he never put it on (a reload faces him to the
## camera, which is why it "appeared" then). Waist ties with a bow at the back and a side towel make the outfit read
## from behind and above. Same skeleton and rest skin as the apron; freed with it (it's the apron's child).
const TIE := Color(.66,.59,.46)
const TOWEL := Color(.90,.88,.82)
const STRIPE := Color(.22,.36,.62)
static func _ties_and_towel(skeleton: Skeleton3D, to_skeleton: Transform3D, b: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bones := PackedInt32Array(b)
	# Waistband: around the sides and back (the apron's own top edge covers the front), just over the tee.
	var cz := -.022; var ax := .214; var az := .180
	var steps := 24
	for i in steps:
		var a0 := lerpf(-2.55,2.55,float(i)/steps); var a1 := lerpf(-2.55,2.55,float(i+1)/steps)
		var p0 := Vector3(ax*sin(a0),0,cz+az*cos(a0)); var p1 := Vector3(ax*sin(a1),0,cz+az*cos(a1))
		_quad(st,to_skeleton,bones,p0+Vector3(0,1.000,0),p1+Vector3(0,1.000,0),p1+Vector3(0,.948,0),p0+Vector3(0,.948,0),TIE,[0.0,0.0])
	# The bow at the small of the back: two loops, a knot and two tails that fall toward the thighs.
	var z := cz+az+.012
	for side in [-1.0,1.0]:
		_quad(st,to_skeleton,bones,Vector3(0,.992,z),Vector3(side*.100,1.026,z+.008),Vector3(side*.106,.930,z+.008),Vector3(0,.956,z),TIE,[0.0,0.0])
		_quad(st,to_skeleton,bones,Vector3(side*.004,.966,z+.004),Vector3(side*.040,.966,z+.004),Vector3(side*.074,.745,z-.006),Vector3(side*.036,.745,z-.006),TIE,[0.0,.45])
	_quad(st,to_skeleton,bones,Vector3(-.024,.996,z+.012),Vector3(.024,.996,z+.012),Vector3(.024,.952,z+.012),Vector3(-.024,.952,z+.012),TIE.darkened(.12),[0.0,0.0])
	# Side towel tucked into the band on his right hip (+x), folded over the band, with two blue stripes.
	var rows := 6
	for r in rows:
		var v0 := float(r)/rows; var v1 := float(r+1)/rows
		var y0 := lerpf(.985,.735,v0); var y1 := lerpf(.985,.735,v1)
		var x0 := lerpf(.222,.246,v0); var x1 := lerpf(.222,.246,v1)
		var c := STRIPE if r == 3 else TOWEL
		_quad(st,to_skeleton,bones,Vector3(x0,y0,-.165),Vector3(x0,y0,-.020),Vector3(x1,y1,-.015),Vector3(x1,y1,-.170),c,[v0*.65,v1*.65],true)
	_quad(st,to_skeleton,bones,Vector3(.229,1.000,-.170),Vector3(.229,1.000,-.015),Vector3(.233,.925,-.012),Vector3(.233,.925,-.173),TOWEL.darkened(.06),[0.0,0.0],true)
	st.generate_normals()
	var ties := MeshInstance3D.new()
	ties.name = "LineCookTies"
	ties.mesh = st.commit()
	ties.skin = skeleton.create_skin_from_rest_transforms()
	# A ShaderMaterial (like the apron's), so a later apply() never mistakes these for body surfaces to re-shade.
	var shader := Shader.new()
	shader.code = """shader_type spatial;
	render_mode cull_disabled;
	void fragment(){ ALBEDO = COLOR.rgb; ROUGHNESS = 1.; }"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	ties.material_override = mat
	return ties

## One quad (two triangles) in actor space, weighted to the hips; `thigh` [top,bottom] moves weight to the leg on the
## quad's side (the right leg when `right` is true, else the nearer one by x).
static func _quad(st: SurfaceTool, to_skeleton: Transform3D, bones: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, thigh: Array, right := false) -> void:
	var tops := [a,b]
	for p in [a,b,c,a,c,d]:
		var t: float = thigh[0] if p in tops else thigh[1]
		var r := 1.0 if right or p.x > 0.0 else 0.0
		st.set_color(color)
		st.set_bones(bones)
		st.set_weights(PackedFloat32Array([1.0-t,0.0,t*(1.0-r),t*r]))
		st.add_vertex(to_skeleton*p)

static func remove(actor) -> void:
	if not actor.has_meta("line_cook_apron"): return
	for entry in actor.get_meta("line_cook_materials"): entry[0].set_surface_override_material(entry[1],entry[2])
	actor.get_meta("line_cook_apron").queue_free()
	actor.remove_meta("line_cook_apron"); actor.remove_meta("line_cook_materials")
