class_name Tune
## Every gameplay number in one place. Change numbers here, never inline.

# --- Money (US dollars) ---
const WAGE := 11.0               ## per hour on the line
const SHIFT_HOURS := 6.0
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
	"kid": {"name": "School lunches & shoes", "amount": 11.0},
	"big_kid": {"name": "School stuff & a growth spurt", "amount": 12.0},
	"teen": {"name": "Phone, gas & 'just twenty bucks'", "amount": 15.0},
	"college": {"name": "Care packages", "amount": 12.0},
}
const TIPS := {"A+": 45.0, "A": 38.0, "B": 28.0, "C": 18.0, "D": 8.0, "F": 0.0}
const MILESTONES := [100, 500, 1000, 2500, 5000]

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
const GRADE_CUTS := [[0.95, "A+"], [0.85, "A"], [0.70, "B"], [0.50, "C"], [0.30, "D"]]
const BURN_PENALTY := 0.03
const TIME_BONUS_CAP := 10.0  ## Duff's ruling (Dec 18): the time bonus never pays more than $10
const TIME_BONUS_PER_SECOND := 0.5  ## $ per whole second left when every customer is served early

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
const FOE_COOL_MIN := 1.1
const FOE_COOL_MAX := 2.0
const FOE_HURT := 0.35
const FOE_DOWN := 1.2
const MAX_ATTACKERS := 2
const ARENA := Rect2(-7.0, -3.4, 14.0, 6.8)

# --- Life stats from slot activities ---
const ACTIVITY_GAIN := 1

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
const COUNTER_DMG := 20.0
const HAYMAKER_DMG := 26.0
const HAYMAKER_RANGE := 1.75
const SWEEP_RANGE := 1.9
const SWEEP_DMG := 14.0
const SWEEP_MIN_FOES := 2

# --- M2: street weapons ---
const WEAPONS := {
	"lid": {"name": "TRASH CAN LID", "mult": 1.7, "uses": 5, "reach": .25, "finisher": "LID LOCK"},
	"pan": {"name": "FRYING PAN", "mult": 1.9, "uses": 6, "reach": .3, "finisher": "PAN-DEMONIUM"},
	"chair": {"name": "FOLDING CHAIR", "mult": 2.4, "uses": 3, "reach": .45, "finisher": "CHAIR-ITY CASE", "knockdown": true},
	"monitor": {"name": "BABY MONITOR", "mult": 1.3, "uses": 4, "reach": .2, "finisher": "NAP TIME", "screech": 2.4},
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
const STRENGTH_CAP := 30           ## Strength past this still counts for unlocks, not damage
const STRENGTH_DMG := 0.6          ## damage per point of Strength (1.0 through M5; M6 balance)
const CALENDAR_HARDER := 220.0     ## foes get +100% tougher over this many played days
const NG_PLUS_POWER := 0.35        ## each New Game+ adds this much to foe toughness
const PRICE_SWING := 0.12          ## each run's prices move up to this much either way
const LITE_FPS := 40.0             ## below this in the first seconds, LITE mode turns itself on

## The game is played sideways; a browser page taller than it is wide gets asked to turn (scripts/turn_phone.gd).
static func upright(size: Vector2) -> bool:
	return size.y > size.x
