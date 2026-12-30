extends SceneTree
## Whose hands hang in front of their crotch (Duff, Dec 30, on his own idle)? Every idle in the game, seen from the cameras that show it.
## godot --headless --path . --script tools/idle_hands.gd
const Hands = preload("res://tests/hands_rules.gd")
func _init() -> void:
	for row in Hands.everybody():
		var worst: Dictionary = Hands.look(row.who, row.clip, row.pitch)
		print("%5.1f cm  %4.0f%%  %-16s %-14s from %d degrees up, turned %d, at %.1f s (%s hand)" % [worst.gap, worst.share * 100, row.who, row.where, row.pitch, worst.yaw, worst.at, worst.side])
	quit()
