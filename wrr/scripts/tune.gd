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
const WEAPON_MULT := 1.7
const WEAPON_USES := 5
const HEAT_PER_HIT := 14.0
const HEAT_PER_HURT := 6.0
const FINISH_RANGE := 1.8
const FINISH_DMG := 60.0
const FINISH_TIME := 1.1
const STRENGTH_DMG := 1.0         ## extra damage per point of Strength
const DUFF_HURT_TIME := 0.4
const FOE_SPEED := 2.0
const FOE_RANGE := 1.25
const FOE_WINDUP := 0.7
const FOE_STRIKE_TIME := 0.35
const FOE_DMG := 9.0
const FOE_COOL_MIN := 1.4
const FOE_COOL_MAX := 2.4
const FOE_HURT := 0.35
const FOE_DOWN := 1.2
const MAX_ATTACKERS := 2
const ARENA := Rect2(-7.0, -3.4, 14.0, 6.8)

# --- Life stats from slot activities ---
const ACTIVITY_GAIN := 1
