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
	# Waist apron: separate curved cloth surface attached to the hips in the existing rig.
	var cloth := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := -1.0 + 2.0 * i / 12.0
		var b := -1.0 + 2.0 * (i + 1) / 12.0
		var tl := Vector3(a*.235, .95, -.33 + .10*a*a)
		var tr := Vector3(b*.235, .95, -.33 + .10*b*b)
		var bl := Vector3(a*.255, .60 + .015*a*a, -.43 + .075*a*a)
		var br := Vector3(b*.255, .60 + .015*b*b, -.43 + .075*b*b)
		for v in [tl, bl, tr, tr, bl, br]:
			st.set_uv(Vector2(v.x / .52 + .5, (.95-v.y)/.35))
			st.add_vertex(v)
	st.generate_normals()
	cloth.mesh = st.commit()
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
	actor.add_child(cloth)
	var attachment := BoneAttachment3D.new()
	attachment.name = "LineCookApronSocket"
	attachment.bone_name = "Hips"
	actor.skeleton.add_child(attachment)
	cloth.reparent(attachment, true)
	actor.set_meta("line_cook_materials",originals)
	actor.set_meta("line_cook_apron",attachment)

static func remove(actor) -> void:
	if not actor.has_meta("line_cook_apron"): return
	for entry in actor.get_meta("line_cook_materials"): entry[0].set_surface_override_material(entry[1],entry[2])
	actor.get_meta("line_cook_apron").queue_free()
	actor.remove_meta("line_cook_apron"); actor.remove_meta("line_cook_materials")
