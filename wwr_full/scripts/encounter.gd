extends RefCounted
## Deterministic objective rules. Nothing here touches cash, time slots, or life state.
const RELAY := [Vector2(-4,0),Vector2(3,-4),Vector2(4,2)]
var kind := "clear"
var progress := 0.0
var goal := 0.0
var seconds := 0.0
var index := 0
var started := false
var alternate := false

func configure(mode: String, alternate_route: bool) -> void:
	kind = mode
	progress = 0
	index = 0
	started = true
	alternate = alternate_route
	match kind:
		"guard": goal = 5.0; seconds = 35.0
		"relay": goal = 3; seconds = 22.0 if alternate else 28.0
		"rounds": goal = 2; seconds = 0
		_: goal = 1; seconds = 0

func target() -> Vector2:
	if kind == "guard": return Vector2(-1.4,0) if alternate else Vector2(1.4,0)
	if kind == "relay":
		var pointed: Vector2 = RELAY[mini(index,RELAY.size()-1)]
		return pointed * (Vector2(-1,1) if alternate else Vector2.ONE)
	return Vector2.ZERO

func tick(dt: float, player: Vector2, opponents: Array) -> void:
	if won() or failed() or kind in ["clear","rounds"]: return
	seconds = maxf(0,seconds-dt)
	if seconds <= 0: return
	var spot := target()
	if kind == "relay" and player.distance_to(spot) <= 1.05:
		index += 1
		progress = index
	if kind == "guard" and player.distance_to(spot) <= 1.55:
		for opponent: Vector2 in opponents:
			if opponent.distance_to(spot) <= 1.48: return
		progress = minf(goal,progress+dt)

func on_wave_clear() -> bool:
	if kind not in ["clear","rounds"]: return won()
	progress = minf(goal,progress+1)
	return won()

func won() -> bool:
	return started and progress >= goal

func failed() -> bool:
	return started and not won() and kind in ["guard","relay"] and seconds <= 0

func hint() -> String:
	match kind:
		"guard": return "Clear the marked zone and hold it. %0.1f/%ds secured · %ds left" % [progress,int(goal),ceili(seconds)]
		"relay": return "Reach the lit markers in order. %d/%d · %ds left" % [index,int(goal),ceili(seconds)]
		"rounds": return "Clear both rounds. Round %d/%d" % [mini(int(progress)+1,int(goal)),int(goal)]
		_: return ""
