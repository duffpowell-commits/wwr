class_name DrillRules
extends RefCounted
## Sonny Dutton's pad drill: he calls JAB / HOOK / SLIP one at a time, and you have a moment to
## hit the right button (LIGHT / HEAVY / DODGE). Pure rules; the training scene draws it.

const CALLS := {"light": "JAB!", "heavy": "HOOK!", "dodge": "SLIP!"}

const GAP := .3
var calls: Array = []
var index := 0
var t := 0.0        ## time into the current call (negative = the gap before it)
var hits := 0
var misses := 0
var events: Array = []
var rng := RandomNumberGenerator.new()

var window := 1.0  ## seconds to answer a call

func _init(seed_value := 1, which := 0, count := Night.PADS) -> void:
	rng.seed = seed_value
	window = Night.WINDOW[which]
	var keys := CALLS.keys()
	for i in count:
		calls.append(keys[rng.randi() % keys.size()])
	t = -1.0  # a breath before the first call

func done() -> bool:
	return index >= calls.size()

## The call that's up right now ("" in a gap or when done).
func current() -> String:
	return calls[index] if not done() and t >= 0 else ""

## 1 at the start of a call, 0 when it runs out.
func left() -> float:
	return clampf(1.0 - t / window, 0.0, 1.0)

func step(dt: float) -> void:
	if done():
		return
	t += dt
	if t >= window:
		_next(false)

func press(action: String) -> String:
	var c := current()
	if c == "":
		return ""
	_next(action == c)
	return "hit" if action == c else "miss"

func _next(hit: bool) -> void:
	if hit:
		hits += 1
	else:
		misses += 1
	events.append("hit" if hit else "miss")
	index += 1
	t = -GAP

func passed() -> bool:
	return hits >= Night.PADS_PASS
