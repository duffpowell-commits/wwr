extends SceneTree
const Scenes = preload("res://scripts/inspection.gd")
func _initialize() -> void:
	var state := {"progress":{}}
	Scenes.begin(state,0,"inspector")
	state.casework.read.append(2)
	state.casework.active = false
	Scenes.begin(state,0,"grandmas_recipe")
	assert(state.casework.read.is_empty())
	assert(Scenes.current(state).answer == 2)
	state.casework.read.append(1)
	Scenes.begin(state,1,"inspector")
	assert(state.casework.read == [2])
	Scenes.begin(state,0,"grandmas_recipe")
	assert(state.casework.read == [1])
	print("PASS: family recipe clues cannot replace Inspector progress or solve it early")
	quit()
