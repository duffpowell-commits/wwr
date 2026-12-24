class_name Night
extends RefCounted
## One dinner shift, as pure rules (no nodes): what each part of a round is worth, how Duff shapes up, and what Sonny
## makes of it at the end. The one record that gets saved is made here too.

const ROUNDS := 3
const HP := {"A+": 130.0, "A": 120.0, "B": 110.0, "C": 100.0, "D": 85.0, "F": 70.0}  ## cook clean and you walk outside with more
const PADS := 8              ## calls in a drill
const PADS_PASS := 5         ## hits that teach you the round's move
const PAD_HEAT := 6.0        ## each pad you hit starts the fight with this much HEAT
const WINDOW := [1.15, 1.0, .88]  ## seconds to answer a call, round by round

## How he stands, moves and hits, from the start of the night to closing. `slouch` bends his back, `belly` is a fork's
## worth of staff meal, `pace` is how quick his feet and hands are, `strength` goes into every punch.
const SHAPES := [
	{"name": "SOFT", "slouch": 1.0, "belly": 1.0, "pace": .84, "strength": 0},
	{"name": "SCRAPPY", "slouch": .55, "belly": .6, "pace": .92, "strength": 5},
	{"name": "SHARP", "slouch": .2, "belly": .25, "pace": 1.0, "strength": 10},
	{"name": "SHAPED UP", "slouch": -.12, "belly": 0.0, "pace": 1.07, "strength": 16},
]
const CUTS := [[93, "A+"], [84, "A"], [70, "B"], [52, "C"], [34, "D"]]

static func shape(level: int) -> Dictionary:
	return SHAPES[clampi(level, 0, SHAPES.size() - 1)]

## The one saved record. `round` is the next one to play (ROUNDS = the boss), `stage` "night", "over" (Sonny's grade is
## waiting to be read) or "none" (no night on). `best` outlives every night.
static func fresh(run_seed: int, best := {}) -> Dictionary:
	return {"v": 1, "seed": run_seed, "stage": "night", "round": 0, "rounds": [], "moves": [], "boss_tries": 0, "boss_won": false, "best": best}

## A round's fight is over, won or lost: the night moves on, and what he learned stays learned.
static func close_round(rec: Dictionary, turn: Dictionary, won: bool) -> Dictionary:
	var r := rec.duplicate(true)
	r.rounds.append({"rush": turn.get("grade", "F"), "rating": turn.get("rating", 0.0), "pads": turn.get("pads", 0), "won": won})
	if turn.get("move", "") != "" and not r.moves.has(turn.move):
		r.moves.append(turn.move)
	r.round = int(r.round) + 1
	return r

static func close_boss(rec: Dictionary, won: bool) -> Dictionary:
	var r := rec.duplicate(true)
	r.boss_tries = int(r.boss_tries) + 1
	if won:
		r.boss_won = true
		return call_it(r)
	return r

## The night's over: the grade is worked out once, and the best one is kept.
static func call_it(rec: Dictionary) -> Dictionary:
	var r := rec.duplicate(true)
	r.stage = "over"
	var s := score(r)
	if s >= int(r.best.get("score", -1)):
		r.best = {"score": s, "grade": grade(s)}
	return r

static func clock_out(rec: Dictionary) -> Dictionary:
	var r := rec.duplicate(true)
	r.stage = "none"
	return r

## 0..100: the rushes 30, the pads 15, the three fights 45, the last man 10 (5 if it took more than one go).
static func score(rec: Dictionary) -> int:
	var s := 0.0
	for r in rec.rounds:
		s += 30.0 / ROUNDS * float(r.rating) + 15.0 / ROUNDS * float(r.pads) / PADS + (45.0 / ROUNDS if r.won else 0.0)
	if rec.boss_won:
		s += 10.0 if int(rec.boss_tries) <= 1 else 5.0
	return roundi(s)

static func grade(s: int) -> String:
	for c in CUTS:
		if s >= c[0]:
			return c[1]
	return "F"

static func is_boss(rec: Dictionary) -> bool:
	return int(rec.round) >= ROUNDS

## A record read from disk: whole numbers come back as decimals. {} if it isn't one of ours.
static func read(text: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK:
		return {}
	var d = j.data
	if typeof(d) != TYPE_DICTIONARY or int(d.get("v", 0)) != 1:
		return {}
	for k in ["v", "seed", "round", "boss_tries"]:
		d[k] = int(d.get(k, 0))
	for r in d.rounds:
		r.pads = int(r.pads)
	if d.best.has("score"):
		d.best.score = int(d.best.score)
	return d
