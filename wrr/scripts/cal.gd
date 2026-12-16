class_name Cal
## The in-game calendar. Day 1 is a Monday, March 1. Octavia starts at six months.
const WEEKDAYS := ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const MONTH_DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const START_MONTH := 2  # March
const START_DAY := 1
const OCTAVIA_START_MONTHS := 6
const SLOTS := ["morning", "shift", "evening", "night"]
const SLOT_NAMES := {"morning": "MORNING", "shift": "SHIFT", "evening": "EVENING", "night": "NIGHT"}

static func weekday(day: int) -> String:
	return WEEKDAYS[(day - 1) % 7]

static func month_day(day: int) -> Array:
	var m := START_MONTH
	var d := START_DAY + day - 1
	while d > MONTH_DAYS[m]:
		d -= MONTH_DAYS[m]
		m = (m + 1) % 12
	return [m, d]

static func label(day: int) -> String:
	var md := month_day(day)
	return "%s, %s %d" % [weekday(day), MONTHS[md[0]], md[1]]

## Whole months Octavia has been alive (she grows as the calendar runs).
static func octavia_months(day: int) -> int:
	return OCTAVIA_START_MONTHS + int((day - 1) / 30)

static func next_slot(slot: String) -> String:
	var i := SLOTS.find(slot)
	return SLOTS[(i + 1) % SLOTS.size()]
