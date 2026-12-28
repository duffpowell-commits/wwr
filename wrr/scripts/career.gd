class_name Career
## How far Duff has come at The Ninth Round. Game.career_progress counts shifts that qualified (Game.get_paid): the first
## one he served anybody on, two more at D or better for Sonny's trust, then C or better. It only goes up, so a bad week
## costs nothing, and no quest, day or bill waits on it. Later ranks open a choice before a quiet shift.

const TRUSTED := 3
const TRAINER := 6
const LEAD := 12

## What a shift lead can call. every = time between orders, tips = tips.
const CALLS := {
	"slow": {"name": "KEEP IT SMALL", "every": 1.3, "tips": .75, "text": "Fewer orders, smaller tips."},
	"usual": {"name": "THE USUAL", "every": 1.0, "tips": 1.0, "text": "Nothing changes."},
	"pack": {"name": "PACK THE PLACE", "every": .8, "tips": 1.35, "text": "Orders come fast, tips are bigger."},
}
## Where the new cook can stand.
const HELP := {
	"board": {"name": "ON THE BOARD", "text": "They chop the lettuce you put down."},
	"pans": {"name": "ON THE PANS", "text": "They watch the food, so nothing burns."},
	"": {"name": "NOT TODAY", "text": "You work alone and keep all the tips."},
}
## The new cook is The Intern, who already has several jobs in this town (Encounters).
const COOK := "the_intern"

## The grade that counts toward the next step.
static func needs(progress: int) -> String:
	return "D" if progress < TRUSTED else "C"

static func counts(progress: int, grade: String) -> bool:
	return progress < LEAD and (progress == 0 or Economy.grade_at_least(grade, needs(progress)))

## Tips multiplier for having the new cook in: they cost him something until they're trained.
static func help_cut(helper: String, trained: int) -> float:
	return 1.0 if helper == "" or trained >= Tune.HELPER_TRAINED else Tune.HELPER_CUT

static func chop_time(trained: int) -> float:
	return lerpf(Tune.HELPER_CHOP[0], Tune.HELPER_CHOP[1], clampf(float(trained) / Tune.HELPER_TRAINED, 0, 1))
