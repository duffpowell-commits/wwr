extends SceneTree
func _init() -> void:
	await process_frame
	var G = root.get_node("Game")
	for spec in [["fight-day1", 1, [], 0], ["fight-strong", 12, ["counter","haymaker","sweep"], 3]]:
		G.save_path = "/tmp/kit/%s.json" % spec[0]
		G.new_game(); G.run_seed = 7
		G.slot = "shift"; G.done_today = ["paid"]; G.cash = 88.5; G.last_pay = 66.0
		G.strength = spec[1]; G.moves = spec[2]; G.losses = spec[3]
		G.save_game()
	quit()
