extends RefCounted
## Finite cue state machine; no idle health loss, no advance until finished.
var phase := "reset"
var countdown := .72
var progress := 0
var missed := 0
var pressure := false

func begin(quick: bool) -> void:
	pressure = quick
	phase = "reset"
	countdown = .72
	progress = 0
	missed = 0

func tick(dt: float) -> void:
	if passed(): return
	countdown -= dt
	if countdown > 0: return
	match phase:
		"reset":
			phase = "tell"
			countdown = .68 if pressure else 1.04
		"tell","open":
			missed += 1
			phase = "reset"
			countdown = .72

func react(action: String) -> bool:
	if passed(): return false
	if phase == "tell" and action == "dodge":
		phase = "open"
		countdown = .8 if pressure else 1.2
		return true
	if phase == "open" and action == "counter":
		progress += 1
		phase = "reset"
		countdown = .72
		return true
	return false

func passed() -> bool:
	return progress >= 3

func cue() -> String:
	if passed(): return "Sonny nods. You came back to guard instead of admiring the punch."
	match phase:
		"tell": return "SHOULDER TURNS · DODGE"
		"open": return "GUARD OPEN · COUNTER"
		_: return "Hands up. Wait for Sonny’s shoulder."
