class_name Buffs
## What a time slot buys: one day's help, plus Madison's hearts, which build up for good. Duff, Dec 22: every slot gives a
## buff, and home's are the strongest. Pure rules; the numbers are in tune.gd.
##
## A morning's pick helps the same day. An evening's or night's pick helps the whole next day. The same buff twice for one
## day is still one buff, so doing both parents' halves of the job beats doing one of them twice.

## What each slot at home can go on: [the spot in the apartment, the buff].
const PICKS := {"morning": [["crib", "octavia"], ["couch", "madison"], ["bag", "bag"], ["gym", "gym"]],
	"evening": [["crib", "octavia"], ["couch", "madison"], ["bag", "bag"], ["door", "out"]],
	"night": [["crib", "octavia"], ["bag", "bag"]]}

const ORDER := ["octavia", "madison", "bag", "gym", "out"]
const NAMES := {"octavia": "OCTAVIA", "madison": "MADISON", "bag": "PUNCHING BAG", "gym": "SONNY'S GYM", "out": "OUT IN TOWN"}

## What one day of each is worth. dmg = every punch, hp = health in fights, patience = how long customers wait, tips = tips.
static func day(id: String) -> Dictionary:
	match id:
		"madison": return {"dmg": Tune.MADISON_DMG, "patience": Tune.MADISON_PATIENCE}
		"octavia": return {"hp": Tune.OCTAVIA_HP, "tips": Tune.OCTAVIA_TIPS}
		"bag": return {"dmg": Tune.BAG_DMG}
		"out": return {"tips": Tune.OUT_TIPS}
	return {}

## Two short lines for every pick, one thing each, so they can be compared at a glance.
static func lines(id: String, strength := 0) -> Array:
	var out := Array(short(day(id)).split(", ", false))
	match id:
		"bag", "gym": out.push_front("+1 Strength to keep" if strength < Tune.STRENGTH_CAP else "Your punches can't get stronger")
		"out": out.push_front("What the quest pays")
	if id == "gym":
		out.append("A new move when you're ready")
	return out

static func short(b: Dictionary) -> String:
	var out := []
	if b.has("dmg"): out.append("+%s damage" % _num(b.dmg))
	if b.has("hp"): out.append("+%s health" % _num(b.hp))
	if b.get("patience", 1.0) != 1.0: out.append("customers wait %d%% longer" % roundi((b.patience - 1) * 100))
	if b.get("tips", 1.0) != 1.0: out.append("+%d%% tips" % roundi((b.tips - 1) * 100))
	return ", ".join(out)

static func _num(x: float) -> String:
	return str(int(x)) if x == int(x) else str(x)

## Everything on for a day, added up. `on` is Game.buffs: buff id -> the day it helps.
static func total(on: Dictionary, today: int) -> Dictionary:
	var t := {"dmg": 0.0, "hp": 0.0, "patience": 1.0, "tips": 1.0}
	for id in active(on, today):
		var b := day(id)
		t.dmg += b.get("dmg", 0.0)
		t.hp += b.get("hp", 0.0)
		t.patience *= b.get("patience", 1.0)
		t.tips *= b.get("tips", 1.0)
	return t

static func active(on: Dictionary, today: int) -> Array:
	return ORDER.filter(func(id): return Array(on.get(id, [])).has(today) and not day(id).is_empty())

## "MADISON: +3 damage, customers wait 20% longer" for each buff on that day, or "" with none. `only` keeps the part that
## counts there: FIGHT or SHIFT.
const FIGHT := ["dmg", "hp"]
const SHIFT := ["patience", "tips"]
static func summary(on: Dictionary, today: int, only := FIGHT + SHIFT) -> String:
	var out := []
	for id in active(on, today):
		var b := day(id)
		for k in b.keys():
			if k not in only:
				b.erase(k)
		if not b.is_empty():
			out.append("%s: %s" % [NAMES[id], short(b)])
	return "\n".join(out)

# ---------------------------------------------------------------- Madison's hearts
static func hearts(bond: int) -> int:
	return Tune.HEARTS.filter(func(need): return bond >= need).size()

## Time with her still to go before the next heart (0 = all five).
static func to_next(bond: int) -> int:
	for need in Tune.HEARTS:
		if bond < need:
			return need - bond
	return 0

## Does she fight beside him here? Where the story already has her, always. Elsewhere it takes hearts.
static func joins(enc_id: String, always: bool, bond: int) -> bool:
	return always or hearts(bond) >= int(Encounters.HEARTS_TO_JOIN.get(enc_id, 99))

## What heart number `n` brought, for the card.
static func heart_text(n: int) -> String:
	var bits := ["Her TAG starts fuller and she hits harder."]
	var where: String = Encounters.HEART_NEWS.get(n, "")
	if where != "":
		bits.append(where)
	return " ".join(bits)
