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
	actor.set_meta("line_cook_materials",originals)
	actor.set_meta("line_cook_apron",cloth)

static func remove(actor) -> void:
	if not actor.has_meta("line_cook_apron"): return
	for entry in actor.get_meta("line_cook_materials"): entry[0].set_surface_override_material(entry[1],entry[2])
	actor.get_meta("line_cook_apron").queue_free()
	actor.remove_meta("line_cook_apron"); actor.remove_meta("line_cook_materials")
