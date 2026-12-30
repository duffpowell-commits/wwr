class_name Tune
## Every gameplay number in one place. Change numbers here, never inline.

# --- Money (US dollars) ---
const WAGE := 11.0               ## per hour on the line
const SHIFT_HOURS := 6.0
## Per-hour performance premium; the $11 floor and permanent quest raises still apply.
const GRADE_WAGE_PREMIUM := {"F": 0.0, "D": .2, "C": .4, "B": .6, "A": .8, "A+": 1.0}
## Four-night supply savings after the fixed opening night; never raise the legacy bill
## on an already-saved day when the player may have put the former SPARE amount in the jar.
const NIGHT_SUPPLY_SWING := [-2.0, 0.0, -1.0, -3.0]
const BUS_FARE := 2.5
const START_CASH := 25.0
const START_FUND := 62.0         ## the jar already has some in it, so day 1 can reach $100
const BILLS := [
	{"name": "Rent (today's share)", "amount": 24.0},
	{"name": "Diapers & formula", "amount": 9.0},
	{"name": "Phone", "amount": 2.0},
]
## The Octavia line of the bills changes as she grows (M3).
const STAGE_BILLS := {
	"baby": {"name": "Diapers & formula", "amount": 9.0},
	"toddler": {"name": "Diapers, snacks & a lost shoe", "amount": 10.0},
	"kid": {"name": "School lunches & shoes", "amount": 13.0},
	"big_kid": {"name": "School stuff & a growth spurt", "amount": 16.0},
	"teen": {"name": "Phone, gas & 'just twenty bucks'", "amount": 18.0},
	"college": {"name": "Care packages", "amount": 16.0},
}
const TIPS := {"A+": 45.0, "A": 38.0, "B": 28.0, "C": 18.0, "D": 8.0, "F": 0.0}
const MILESTONES := [100, 500, 1000, 2500, 5000, 10000, 25000]

# --- Kitchen shift (seconds, metres) ---
const SHIFT_SECONDS := 150.0
const LAST_TICKET_BEFORE_END := 25.0
const TICKET_EVERY := 13.0
const TICKET_JITTER := 3.0
const TICKET_PATIENCE := 62.0
const RAIL_MAX := 4
const GRILL_COOK := 6.0
const GRILL_BURN := 15.0
const FRYER_COOK := 5.0
const FRYER_BURN := 13.0
const CHOP_PER_TAP := 0.25
const CHEF_SPEED := 4.0
const REACH := 1.45
const GRILL_ZONE := Rect2(1.85, -2.2, 1.55, 1.7)  ## marked working area, stops short of the fryer
const COOK_BURN_WARNING := 3.0  ## seconds of explicit warning before either pan burns
const GRADE_CUTS := [[0.95, "A+"], [0.85, "A"], [0.70, "B"], [0.50, "C"], [0.30, "D"]]
const BURN_PENALTY := 0.03
const TIME_BONUS_CAP := 10.0  ## Duff's ruling (Dec 18): the time bonus never pays more than $10
const TIME_BONUS_PER_SECOND := 0.5  ## $ per whole second left when every customer is served early

# --- The new cook and the shift lead (scripts/career.gd) ---
const HELPER_CHOP := [9.0, 4.0]   ## seconds the new cook takes over a head of lettuce: day one, and once trained
const HELPER_CUT := 0.85          ## what's left of the tips while they're learning
const HELPER_TRAINED := 5         ## shifts beside him until they've got it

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

# --- Fights that aren't only about knocking people down (FightRules.mode) ---
const TALK_TIME := 0.85            ## seconds to get a sentence out
const TALK_RANGE := 3.4
const TALK_CALMS := 16.0           ## TEMPER starts at 100
const MISS_CALMS := 8.0            ## a swing he slips takes some of the fight out of them too
const WALK_FROM := Vector2(-4.8, -1.9)  ## the one walking home starts behind Duff...
const WALK_TO := 6.0               ## ...and is safe once they're this far along the street
const WALK_SPEED := 1.35
const WALK_STOPS := 1.5            ## nobody walks past a man this close
const WALK_BLOCKS := 1.5           ## a man this close to Duff has to deal with Duff first
const WALK_CROSS := 4.0            ## and one he's hit is after him for this long
const WALK_HP := 100.0
const WALK_DMG := 8.0              ## they never run out, so they hit a bit softer than in a brawl (FOE_DMG)
const WALK_FLOORED := 6.5          ## a man who's had enough sits this long...
const WALK_COMEBACK := 0.35        ## ...and gets up with this share of his health

# --- Life stats from slot activities ---
const ACTIVITY_GAIN := 1

const DAY_OFF_GAIN := 2            ## Bond or Family for the whole day at home instead of the shift's pay (an evening gives 1)

# --- What a time slot buys (scripts/buffs.gd). One day each; home's are the strongest (Duff, Dec 22) ---
const MADISON_DMG := 4.0         ## on every punch
const MADISON_PATIENCE := 1.2    ## customers wait this much longer
const OCTAVIA_HP := 20.0
const OCTAVIA_TIPS := 1.25
const BAG_DMG := 1.5             ## on top of the Strength it leaves behind
const OUT_TIPS := 1.05
const HEARTS := [2, 6, 14, 28, 50]  ## time with Madison (bond) each heart takes
const HEART_TAG := 9.0           ## each heart starts her TAG meter this much fuller (five = ready at the bell)
const HEART_ALLY_DMG := 1.5      ## and adds this to her hits

# --- M2: moves Duff learns (strength needed for Sonny to teach them) ---
const COUNTER_WINDOW := 0.6       ## after a dodge, LIGHT becomes a counter for this long
const COUNTER_DMG := 13.0            ## was 20 when it mostly missed. Now that it lands, this keeps a whole fight as hard as it was
const COUNTER_STEP := 6.0           ## and if he really slipped a swing, he steps in with it. Always far enough (Duff, Dec 30: "Always for wrr"): the longest way back in tests needs 5.8
const COUNTER_STEP_SPEED := 14.0
const COUNTER_STEP_TIME := .22     ## never longer than this on the way: from far off he comes faster
const COUNTER_LEAD := .4          ## he aims this much long, in case the man backs up or walks off, and stops early if he doesn't
const COUNTER_NEAR := .2          ## nobody slipped, so no step: then a man has to be this far inside his reach, or he could back out of it
const COUNTER_GAP := 1.0          ## where that step stops, in front of the man
const HAYMAKER_DMG := 26.0
const HAYMAKER_RANGE := 1.75
const SWEEP_RANGE := 1.9
const SWEEP_DMG := 14.0
const SWEEP_MIN_FOES := 2

# --- M2: street weapons ---
const WEAPONS := {
	"lid": {"name": "TRASH CAN LID", "mult": 1.7, "uses": 7, "reach": .25, "finisher": "LID LOCK"},
	"pan": {"name": "FRYING PAN", "mult": 1.9, "uses": 8, "reach": .3, "finisher": "PAN-DEMONIUM"},
	"chair": {"name": "FOLDING CHAIR", "mult": 2.4, "uses": 5, "reach": .45, "finisher": "CHAIR-ITY CASE", "knockdown": true},
	"monitor": {"name": "BABY MONITOR", "mult": 1.3, "uses": 5, "reach": .2, "finisher": "NAP TIME", "screech": 2.4},
}
const SCREECH_STUN := 0.9

# --- M2: Madison tags in ---
const TAG_PER_HIT := 9.0
const TAG_PER_HURT := 8.0
const TAG_PER_SEC := 3.0
const TAG_START := 55.0          ## Madison already has her shoes on
const ALLY_TIME := 9.0
const ALLY_SPEED := 3.6
const ALLY_COOL := 0.9
const ALLY_JAB := 8.0
const ALLY_BAG := 12.0
const ALLY_BAG_RANGE := 1.7
const ALLY_GLARE_RANGE := 4.0
const ALLY_GLARE_STUN := 1.2
const TAG_FINISH_SPLASH := 20.0

# --- M2: Sonny's pad drill ---
const DRILL_COUNT := 12
const DRILL_WINDOW := 1.05        ## seconds to hit each call
const ON_RAMP_WINDOW := 1.5      ## days 1 and 2 only: pad and yellow-ring timing
const DRILL_GAP := 0.3
const DRILL_PASS := 8             ## hits out of DRILL_COUNT to learn a move

# --- M4: perks from milestones and quests ---
const PERK_NAMES := {
	"bus_pass": "Monthly bus pass", "hand_wraps": "Sonny's old hand wraps", "good_shoes": "Good shoes",
	"champ_belt": "The League belt", "coupon_binder": "The Coupon Queen's binder", "daycare": "Little Lambs daycare",
	"full_night": "A full night's sleep", "a_sticker": "A real A sticker", "no_rent": "No more rent",
	"tenant_union": "The tenant union",
}
const FULL_NIGHT_HP := 15.0
const A_STICKER_TIPS := 1.1
const TENANT_UNION_RENT := 10.0
const HAND_WRAPS_DMG := 2.0
const GOOD_SHOES_IFRAME := 0.1
const CHAMP_BELT_DMG := 3.0
const DAYCARE_BILL := 5.0         ## Little Lambs isn't free
const DAYCARE_INCOME := 20.0      ## but Madison can pick up shifts
const COUPON_SAVINGS := 3.0
const BOSS_SCALE := 1.18
const COOKOFF_SECONDS := 100.0

# --- M6: replay and balance ---
const STRENGTH_DMG := 0.6          ## damage a point, for the first STRENGTH_QUICK points: the first days feel as they did
const STRENGTH_QUICK := 9
const STRENGTH_MORE := 5.0         ## after that it keeps climbing toward this much more, slower and slower. It used to
const STRENGTH_SLOW := 80.0        ## reach +18 by day 10 and stop, and nothing in town could stand up to it
const CALENDAR_HARDER := 220.0     ## foes get +100% tougher over this many played days
const NG_PLUS_POWER := 0.35        ## each New Game+ adds this much to foe toughness
const PRICE_SWING := 0.12          ## each run's prices move up to this much either way
const LITE_FPS := 40.0             ## below this in the first seconds, LITE mode turns itself on

# --- The town gets harder (Duff, Dec 22: "too easy all around", "all equally", "dont over do it, no dark souls") ---
const RAMP_FROM := 3               ## the first days stay as they are
const RAMP_DAYS := 110.0            ## then it climbs for this long, and stays there
const RAMP_SOON := 40.0            ## smaller = more of the climb comes in the first weeks, while he's learning moves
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
const TOWN_STARTS := 0.25          ## fights begin this far up the climb (Duff, Dec 22, after playing it: "Still too easy")
const FOE_HITS := 1.25              ## and a punch that lands costs this much more than it did, all game long
const FOE_TOUGH := 1.2             ## and he takes this much more putting down: a fight should last long enough to be one
const TOUGH_MORE := 0.6
const TOUGH_SOON := 12.0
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
const KITCHEN_STARTS := 0.3        ## shifts begin this far up it
const SQUEEZE := 2                 ## once a shift, this many tickets land at once
const SQUEEZE_AT := 0.45           ## this far into it
const SQUEEZE_REST := 9.0          ## and then at least this long before the next one
const RAMP_TICKET := 0.86          ## tickets come this share as far apart
const RAMP_PATIENCE := 0.86        ## and wait this share as long
const RAMP_MAIN_EVENT := 4         ## and the three-part plate gets ordered this often (2 at the start)
const RAMP_RENT := 7.0             ## a day's rent goes up by this much
const UPKEEP := 12.0               ## owning the building ends the rent, not the plumbing
const RAMP_GROCERIES := 8.0        ## and food for a growing kid turns up on the bills

static func on_ramp_window(day: int) -> float:
	return ON_RAMP_WINDOW if day >= 1 and day <= 2 else 1.0

static func ramp(day: int) -> float:
	var d := clampf(day - RAMP_FROM, 0.0, RAMP_DAYS)
	return (1.0 - exp(-d / RAMP_SOON)) / (1.0 - exp(-RAMP_DAYS / RAMP_SOON))

## The same climb for fights, which start part of the way up.
static func fight_ramp(day: int) -> float:
	return lerpf(TOWN_STARTS, 1.0, ramp(day))

## How much more a man takes as Duff gets stronger. His punches double in the first two weeks, so this climbs early too.
static func tough(day: int) -> float:
	return 1.0 + TOUGH_MORE * (1.0 - exp(-(day - 1) / TOUGH_SOON))

## And for shifts.
static func shift_ramp(day: int) -> float:
	return lerpf(KITCHEN_STARTS, 1.0, ramp(day))

## Losing in a row takes the edge off the next one: up to three steps, gone with the first win. Nobody gets stuck.
const EASE_STEP := 0.15             ## a step: foes hit this much softer, and are this much less sharp twice over
const EASE_HP := 0.7                ## times the step: how much less health they have
const EASE_ONE_AT_A_TIME := 0.3    ## from the second loss running, they come one at a time
const EASE_PATIENCE := 0.06        ## a step, after shifts graded D or F: customers wait this much longer

static func ease(losses: int) -> float:
	return mini(losses, 3) * EASE_STEP

static func strength_dmg(strength: int) -> float:
	var past := maxf(0.0, strength - STRENGTH_QUICK)
	return mini(strength, STRENGTH_QUICK) * STRENGTH_DMG + STRENGTH_MORE * past / (past + STRENGTH_SLOW)

## The game is played sideways; a browser page taller than it is wide gets asked to turn (scripts/turn_phone.gd).
static func upright(size: Vector2) -> bool:
	return size.y > size.x
