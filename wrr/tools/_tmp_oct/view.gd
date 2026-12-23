extends Node3D
# rest views from any glb file(s): --files=a,b --out=dir
func _ready():
	var files=[]; var out="/tmp/oct/v"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--files="): files=Array(a.get_slice("=",1).split(","))
		if a.begins_with("--out="): out=a.get_slice("=",1)
	DirAccess.make_dir_recursive_absolute(out)
	Look.world(self, Color(.75,.78,.8), Color(.8,.8,.8), .6)
	Look.sun(self,-40,-30,Color(1,.95,.85),1.0)
	var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=2.05; add_child(cam)
	for f in files:
		var doc:=GLTFDocument.new(); var st:=GLTFState.new()
		doc.append_from_file(f,st)
		var n:Node3D=doc.generate_scene(st); add_child(n)
		Look.skin(n,2.2,null,1.0,.06)
		for v in [["front",0],["side",90],["back",180]]:
			var r:=deg_to_rad(v[1])
			cam.position=Vector3(sin(r)*4,0,cos(r)*4); cam.look_at(Vector3.ZERO)
			for i in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png"%[out,f.get_file().get_basename(),v[0]])
		n.free()
	get_tree().quit()
