extends SceneTree
## Bakes tools/fight/moves.json and the clips made out of others into models/fight/<duff|madison|cast>_moves.res. `lands`: when each blow gets there.
## godot --headless --path . --script tools/bake_fight.gd
const Mover = preload("res://tools/fight/mover.gd")
const RigActor = preload("res://rig_actor.gd")
const GUARD := 1.4        ## seconds into the jab: both fists up by his face
const JAB := .65          ## and when each of these gets there
const HOOK := .33
const KICK := .74
const COCKED := .06

func _init() -> void:
	var said: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/fight/moves.json"))
	var duff_body := _body("duff")
	var duff_rig: AnimationLibrary = load("res://models/duff_clips.res")
	for who in ["duff", "madison", "cast"]:
		var model: String = {"cast": "cast/lot_pete"}.get(who, who)
		var body := _body(model)
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		var rig: AnimationLibrary = load("res://models/%s_clips.res" % who)
		if who == "cast":
			rig = RigActor._fitted(rig, "bake", sk)
		var m := Mover.new(sk)
		var like := rig.get_animation("idle")
		var out := AnimationLibrary.new()
		var lands := {}
		var jab := rig.get_animation("jab")
		out.add_animation("cross", m.film(like, jab.length, func(t): return m.wear(Mover.other_hand(Mover.turned(sk, jab, t)))))
		lands["jab"] = JAB
		lands["cross"] = JAB
		if rig.has_animation("hook"):
			var hook := rig.get_animation("hook")
			out.add_animation("hook_r", m.film(like, hook.length, func(t): return m.wear(Mover.other_hand(Mover.turned(sk, hook, t)))))
			lands["hook"] = HOOK
			lands["hook_r"] = HOOK
		var guard := func(t): return m.wear(Mover.turned(sk, jab, GUARD + .1 * sin(TAU * t / 1.1)))
		if who == "cast":
			var from: Skeleton3D = duff_body.find_child("Skeleton3D", true, false)
			var kick := duff_rig.get_animation("kick")
			out.add_animation("kick", m.film(like, kick.length, func(t): return m.wear(Mover.turned(from, kick, t))))
			var walk := rig.get_animation("walking")
			var up: Dictionary = guard.call(0.0)
			out.add_animation("guard", m.film(like, 1.1, guard, true))
			out.add_animation("guard_walk", m.film(like, walk.length, func(t): return Mover.half(up, m.wear(Mover.turned(sk, walk, t))), true))
			out.add_animation("side", m.film(like, said.side.loop, func(t): return m.aside(said.side, t), true))
			out.set_meta("side", said.side.speed / 100.0)
		if who == "duff":
			var run := rig.get_animation("running")
			var cocked := m.wear(Mover.turned(sk, rig.get_animation("hook"), COCKED))
			out.add_animation("step_in", m.film(like, run.length, func(t): return Mover.half(cocked, m.wear(Mover.turned(sk, run, t))), true))
		lands["kick"] = KICK
		for clip in said.get(who, {}):
			var spec: Dictionary = said[who][clip].merged({"breath": 0.0})
			out.add_animation(clip, m.film(like, spec.loop, func(t): return m.pose(Mover.moment(spec, t)), false, 60.0))
			lands[clip] = spec.lands
		if who == "cast":  # the shared library is for hips this high; every body gets its own fit when it's dressed
			for clip in out.get_animation_list():
				var a := out.get_animation(clip)
				for t in a.get_track_count():
					if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
						for k in a.track_get_key_count(t):
							a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) * RigActor.CLIP_HIPS / sk.get_bone_rest(sk.find_bone("Hips")).origin.y)
		out.set_meta("lands", lands)
		out.set_meta("spec", Mover.seal())
		var path := "res://models/fight/%s_moves.res" % who
		ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
		print("BAKED ", who, " ", out.get_animation_list().size(), " clips, ", FileAccess.get_file_as_bytes(path).size(), " bytes")
		body.free()
	duff_body.free()
	quit()

func _body(model: String) -> Node:
	return (load("res://models/%s.glb" % model) as PackedScene).instantiate()
