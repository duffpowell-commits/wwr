class_name Cal
## The calendar. Each played day is one day in a month of Octavia's life: day 1 is March of
## Year 1 with Octavia at six months, and every new day moves a month on. That puts her first
## day of college (18 years) about 210 played days in, roughly 20 hours on a first run.
const WEEKDAYS := ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const START_MONTH := 2  # March
const OCTAVIA_START_MONTHS := 6
const COLLEGE_MONTHS := 216
const SLOTS := ["morning", "shift", "evening", "night"]
const SLOT_NAMES := {"morning": "MORNING", "shift": "SHIFT", "evening": "EVENING", "night": "NIGHT"}
## Octavia's stages by age in months (inclusive lower bound).
const STAGES := [[0, "baby"], [12, "toddler"], [36, "kid"], [72, "big_kid"], [156, "teen"], [216, "college"]]
const STAGE_NAMES := {"baby": "BABY", "toddler": "TODDLER", "kid": "KID", "big_kid": "BIG KID", "teen": "TEEN", "college": "COLLEGE"}

static func month(day: int) -> int:
	return (START_MONTH + day - 1) % 12

static func year(day: int) -> int:
	return int((START_MONTH + day - 1) / 12) + 1

static func weekday(day: int) -> String:
	return WEEKDAYS[(day - 1) % 7]

static func label(day: int) -> String:
	return "%s %s, Year %d" % [weekday(day), MONTHS[month(day)], year(day)]

## Octavia's age in months on a played day.
static func octavia_months(day: int) -> int:
	return OCTAVIA_START_MONTHS + day - 1

static func stage(day: int) -> String:
	var m := octavia_months(day)
	var s := "baby"
	for st in STAGES:
		if m >= st[0]:
			s = st[1]
	return s

static func age_text(day: int) -> String:
	var m := octavia_months(day)
	if m < 24:
		return "%d months" % m
	return "%d years" % int(m / 12)

## The played day Octavia starts college (the credits).
static func college_day() -> int:
	return COLLEGE_MONTHS - OCTAVIA_START_MONTHS + 1

static func next_slot(slot: String) -> String:
	var i := SLOTS.find(slot)
	return SLOTS[(i + 1) % SLOTS.size()]
