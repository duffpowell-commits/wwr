class_name Tune
## Every gameplay number in one place. Change numbers here, never inline.

# --- Kitchen shift (seconds, metres) ---
const SHIFT_SECONDS := 60.0
const LAST_TICKET_BEFORE_END := 18.0
const TICKET_EVERY := 12.0
const TICKET_JITTER := 2.0
const TICKET_PATIENCE := 44.0
const RAIL_MAX := 4
const GRILL_COOK := 6.0
const GRILL_BURN := 15.0
const FRYER_COOK := 5.0
const FRYER_BURN := 13.0
const CHOP_PER_TAP := 0.25
const CHEF_SPEED := 4.0
const REACH := 1.45
const GRADE_CUTS := [[0.95, "A+"], [0.85, "A"], [0.70, "B"], [0.50, "C"], [0.30, "D"]]
const BURN_PENALTY := 0.03
# --- Street fight (seconds, metres, hit points) ---
const DUFF_HP := 100.0
const DUFF_SPEED := 4.2
const LIGHT_TIME := 0.32
const LIGHT_HIT_AT := 0.12
const LIGHT_RANGE := 1.4
const LIGHT_DMG := 7.0
const COMBO_WINDOW := 0.45
const COMBO_FINAL_DMG := 11.0
const HEAVY_TIME := 0.62
const HEAVY_HIT_AT := 0.34
const HEAVY_RANGE := 1.6
const HEAVY_DMG := 17.0
const DODGE_TIME := 0.42
const DODGE_IFRAME := 0.32
const DODGE_SPEED := 6.5
const AIM_ASSIST := 2.6
const GRAB_RANGE := 1.3
const HEAT_PER_HIT := 14.0
const HEAT_PER_HURT := 6.0
const FINISH_RANGE := 1.8
const FINISH_DMG := 60.0
const FINISH_TIME := 1.1
const DUFF_HURT_TIME := 0.4
const FOE_SPEED := 2.0
const FOE_RANGE := 1.25
const FOE_WINDUP := 0.62
const FOE_STRIKE_TIME := 0.35
const FOE_DMG := 11.0
const FOE_COOL_MIN := 0.6
const FOE_COOL_MAX := 1.3
const FOE_HURT := 0.28
const FOE_DOWN := 1.2
const MAX_ATTACKERS := 2
const ARENA := Rect2(-7.0, -3.4, 14.0, 6.8)

# --- Moves Sonny teaches him tonight ---
const COUNTER_WINDOW := 0.6       ## after a dodge, LIGHT becomes a counter for this long
const COUNTER_DMG := 20.0
const HAYMAKER_DMG := 26.0
const HAYMAKER_RANGE := 1.75
const SWEEP_RANGE := 1.9
const SWEEP_DMG := 14.0
const SWEEP_MIN_FOES := 2

# --- What is lying around out back ---
const WEAPONS := {
	"lid": {"name": "TRASH CAN LID", "mult": 1.7, "uses": 7, "reach": .25, "finisher": "LID LOCK"},
	"pan": {"name": "FRYING PAN", "mult": 1.9, "uses": 8, "reach": .3, "finisher": "PAN-DEMONIUM"},
	"chair": {"name": "FOLDING CHAIR", "mult": 2.4, "uses": 5, "reach": .45, "finisher": "CHAIR-ITY CASE", "knockdown": true},
}

const BOSS_SCALE := 1.18
const STRENGTH_DMG := 0.6          ## damage a point, for the first STRENGTH_QUICK points: the first days feel as they did
const STRENGTH_QUICK := 9
const STRENGTH_MORE := 5.0         ## after that it keeps climbing toward this much more, slower and slower. It used to
const STRENGTH_SLOW := 80.0        ## reach +18 by day 10 and stop, and nothing in town could stand up to it
const LITE_FPS := 40.0             ## below this in the first seconds, LITE mode turns itself on

# --- The town gets harder (Duff, Dec 22: "too easy all around", "all equally", "dont over do it, no dark souls") ---
const FIGHT_RAMP := [.18, .32, .5, .4]    ## how far up it each round's fight is, and the last man
const KITCHEN_RAMP := [.15, .5, .85]
const RAMP_WINDUP := 0.56          ## seconds of red ring before a swing lands (0.62 at the start)
const RAMP_COOL := 0.50            ## foes rest this share as long between swings
const RAMP_THIRD := 0.3            ## from this far up the climb, three can come at once in a crowd of four or more
const FOE_HP_GROWS := 0.65         ## and foes gain health a little slower than they did
const THIRD_NEEDS := 3
const RAMP_ONE_TWO := 0.5         ## chance of a second swing right behind the first
const ONE_TWO_WINDUP := 0.46
const RAMP_GUARD := 0.55           ## chance a foe covers up when jabbed. Jabs bounce off; HEAVY, a counter, a weapon or FINISH breaks it
const RAMP_LUNGE := 3.0            ## metres a second a foe steps in while he winds up: backing off isn't enough, dodge it
const RAMP_SPREAD := 0.4           ## a swing that hits a crowd lands in full on the nearest man, and this share on the rest
const RAMP_STEADY := 3.5           ## seconds after getting up that a foe keeps his feet: no more knocking a crowd down over and over
const GUARD_TIME := 1.1            ## and when he comes out of it he swings
const GUARD_LEAK := 0.2            ## what a jab still does to a covered-up foe
const FOE_HITS := 1.25              ## and a punch that lands costs this much more than it did, all game long
const FOE_TOUGH := 1.2             ## and he takes this much more putting down: a fight should last long enough to be one
const TURN_GAP := 0.5             ## a crowd takes turns: seconds between one man's swing starting and the next man's
const RAMP_GAP := 0.42
const HURT_SAFE := 0.36            ## and a hit gives Duff this long before the next one can land. Under RAMP_GAP, so it's a breath, not a shield
const RAMP_CLOSE := 1.6            ## a man whose turn it is comes in this many times quicker
const RAMP_UP_AGAIN := 0.6          ## a man who is hit or floored is back in it this share as soon
const RAMP_SHAKEN := 0.1            ## and has this many seconds before he may swing again (0.6 at the bottom of the climb)
const RAMP_FAKE := 0.6             ## chance (times how far past FAKE_FROM) that a swing is pulled and thrown again
const FAKE_FROM := 0.45            ## not in the first week
const FAKE_AT := 0.5               ## he pulls it when the ring has grown this far
const FAKE_PAUSE := 0.28
const OPEN_TIME := 0.6             ## seconds a man who swung and missed stands there, off balance
const RAMP_OPEN := 0.4
const OPEN_DMG := 1.35
const FLOOR_DMG := 0.4             ## hitting a man who's down is worth this much, and doesn't keep him there
const READ_EARLY := 0.75           ## chance a man on his feet ducks the second big swing running (certain at the top of the climb)
const READ_WINDOW := 0.9           ## seconds after a big swing in which another one counts as the same trick again
const DUCK_TIME := 0.35
const SQUEEZE := 1                 ## once a shift, this many tickets land at once
const SQUEEZE_AT := 0.45           ## this far into it
const SQUEEZE_REST := 9.0          ## and then at least this long before the next one
const RAMP_TICKET := 0.86          ## tickets come this share as far apart
const RAMP_PATIENCE := 0.86        ## and wait this share as long
const RAMP_MAIN_EVENT := 4         ## and the three-part plate gets ordered this often (2 at the start)
static func strength_dmg(strength: int) -> float:
	var past := maxf(0.0, strength - STRENGTH_QUICK)
	return mini(strength, STRENGTH_QUICK) * STRENGTH_DMG + STRENGTH_MORE * past / (past + STRENGTH_SLOW)

const EASE_STEP := 0.15             ## a step for every go the last man has already won: he hits this much softer
const EASE_HP := 0.7                ## times the step: how much less health he has
const EASE_ONE_AT_A_TIME := 0.3

static func ease(losses: int) -> float:
	return mini(losses, 3) * EASE_STEP

# --- The last man: he calls the order, you hit it in that order (scripts/expo_rules.gd) ---
const EXPO_HP := 380.0
const EXPO_DMG := 13.0
const ORDER_LEAK := 0.25            ## what a right call still does to him while his guard is up
const BREAK_TIME := 3.6             ## seconds his guard stays broken once the order's filled
const ORDER_LENGTH := [3, 3, 4]     ## calls on the ticket: at full health, two thirds, one third
const ORDER_REST := 0.8             ## seconds before he reads out the next one
const WRONG_WINDUP := 0.5           ## call it wrong and he swings this soon

## The game is played sideways; a browser page taller than it is wide gets asked to turn (scripts/turn_phone.gd).
static func upright(size: Vector2) -> bool:
	return size.y > size.x
