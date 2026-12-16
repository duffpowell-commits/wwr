extends RefCounted
## Finite cue state machine; no idle health loss, no advance until finished.
var phase := "reset"
var countdown := .72
var progress := 0
var missed := 0
var pressure := false

const CURRICULUM := {
	"sweep":["Clear the crowd","A heavy hit catches everyone in reach.",[["jab","heavy"],["dodge","heavy"],["jab","heavy"]]],
	"rush":["Beat the bell","Your dodge covers more ground.",[["dodge","jab"],["jab","dodge"],["dodge","jab"]]],
	"uppercut":["Save the finish","Your finisher hits harder at 75 momentum.",[["jab","counter"],["heavy","counter"],["dodge","counter"]]]
}
var course: String=""

func begin(quick: bool, skill: String="") -> void:
	course=skill if CURRICULUM.has(skill) else ""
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
	if not course.is_empty() and phase in ["tell","open"]:
		var index:=0 if phase=="tell" else 1
		if action!=CURRICULUM[course][2][progress][index]:
			missed+=1
			phase="reset"
			countdown=.72
			return false
		if index==1:
			phase="reset"
			countdown=.72
			progress+=1
		else:
			phase="open"
			countdown=1.2
		return true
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
	if not course.is_empty():
		if passed(): return CURRICULUM[course][1]
		var rep: Array=CURRICULUM[course][2][progress]
		if phase=="reset": return "Wait for the turn. Next: "+rep[0]+" then "+rep[1]+"."
		return ("TURN · "+rep[0] if phase=="tell" else "OPEN · "+rep[1]).to_upper()
	if passed(): return "Sonny nods. You came back to guard instead of admiring the punch."
	match phase:
		"tell": return "SHOULDER TURNS · DODGE"
		"open": return "GUARD OPEN · COUNTER"
		_: return "Hands up. Wait for Sonny’s shoulder."
