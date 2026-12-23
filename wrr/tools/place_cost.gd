## What each fight place costs: surfaces (one draw each, plus its ink and shadow), triangles, build time.
## Run: godot --headless --path . --script tools/place_cost.gd
extends SceneTree
func _init():
	var seen := {}
	for id in Encounters.LIST.keys() + Encounters.M5.keys(): seen[Encounters.get_fight(id).set] = 1
	for kind in seen:
		var st := Node3D.new(); get_root().add_child(st)
		var t := Time.get_ticks_msec()
		var p := Places.dress(st, kind)
		var n := 0
		for m in p.get_children(): n += m.mesh.get_faces().size() / 3
		print("TRI %s surfaces=%d tris=%d ms=%d labels=%d" % [kind, p.get_child_count(), n, Time.get_ticks_msec() - t, st.find_children("*", "Label3D", true, false).size()])
		st.free()
	quit()
