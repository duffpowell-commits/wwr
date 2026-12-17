extends SceneTree
## WRR art lane: bake kitchen_dress.gd's procedural textures to PNGs (capture/tool only, excluded from both exports).
## From a staged project: godot --headless --path <staged> --script bake_textures.gd -- <out_dir>
## then copy <out_dir>/*.png to tools/after_work/full_day/art/kitchen_tex/.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/wrr_tex"
	for p in load("res://kitchen_dress.gd").bake(out): print("BAKED ", p)
	quit()
