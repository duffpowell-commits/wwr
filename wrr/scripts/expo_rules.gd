class_name ExpoRules
extends FightRules
## The last man of the night. He calls tickets for a living, so he fights like it: hands up, reading out an order of
## punches. Hit him with those, in that order, and his guard comes down for a few seconds. Get one wrong and he swings.

const NAMES := {"light": "LIGHT", "heavy": "HEAVY"}
var order: Array = []        ## "light" / "heavy", as called. Empty while his guard's down or he's drawing breath
var at := 0                  ## how many of them have landed
var broken := 0.0            ## seconds his guard stays down
var rest := 1.2              ## seconds until he reads out the next one

func expo() -> Dictionary:
	return foes[0]

func guarding() -> bool:
	return broken <= 0 and expo().state != "ko"

func step(dt: float, move := Vector2.ZERO) -> void:
	if result == "":
		var was := broken
		broken = maxf(0.0, broken - dt)
		if was > 0 and broken <= 0:
			rest = Tune.ORDER_REST
			events.append("guard_up")
		if broken <= 0 and order.is_empty():
			rest -= dt
			if rest <= 0:
				_call_order()
	super.step(dt, move)

func _call_order() -> void:
	var left: float = expo().hp / expo().max
	var n: int = Tune.ORDER_LENGTH[0 if left > .67 else 1 if left > .34 else 2]
	var before := order
	while order.is_empty() or order == before or (order.all(func(o): return o == order[0])):
		order = []
		for i in n:
			order.append("light" if rng.randf() < .55 else "heavy")
	at = 0
	events.append("order")

## Everything that lands on him comes through here.
func _damage(i: int, dmg: float, kind: String) -> void:
	if i != 0 or not guarding() or duff.state == "finisher":
		super._damage(i, dmg, "fly" if duff.state == "finisher" and i == 0 else kind)
		return
	var punch := "light" if duff.state == "light" else "heavy"
	if order.is_empty():
		super._damage(i, dmg * Tune.GUARD_LEAK, "blocked")
		events.append("blocked:0")
		return
	if punch == order[at]:
		at += 1
		super._damage(i, dmg * Tune.ORDER_LEAK, "blocked")
		events.append("call_right:%d" % at)
		if at == order.size() and expo().state != "ko":
			_break()
		return
	at = 0
	super._damage(i, dmg * Tune.GUARD_LEAK, "blocked")
	events.append("call_wrong")
	if expo().state in ["approach", "circle", "hurt"] and time >= gate:
		_wind_up(0, Tune.WRONG_WINDUP)

func _break() -> void:
	order = []
	at = 0
	broken = Tune.BREAK_TIME
	expo().state = "hurt"  # nothing he can do for a moment but take it
	events.append("order_up")

## His head's in the tickets: he never ducks a big one, because he may have asked for it.
func _reads(_it: Dictionary, _kind: String, _armed: bool) -> bool:
	return false

func finisher_target() -> int:
	return super.finisher_target() if not guarding() else -1

func _tick_foe(i: int, dt: float, attackers: int) -> int:
	if i == 0 and broken > 0 and foes[0].state not in ["ko", "held", "down"]:
		foes[0].state = "hurt"
		foes[0].t = .1
	return super._tick_foe(i, dt, attackers)
