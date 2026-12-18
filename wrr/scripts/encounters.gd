class_name Encounters
## Every street fight as data, and which fights a given day throws at Duff. Life starts the fight;
## the fight never changes the life side. `set` picks the 3D place, `madison` lets her tag in.

const LIST := {
	"bus_stop": {
		"set": "street_night", "title": "BUS STOP BRAWL", "when": "after_shift", "madison": false,
		"foes": [
			{"name": "SIR SENDS-IT-BACK", "model": "sendback", "pos": Vector2(3.2, 0.2), "hp": 55.0},
			{"name": "COUPON CLIPPER", "model": "coupon", "pos": Vector2(4.4, 1.7), "hp": 45.0},
			{"name": "PARKING LOT PETE", "model": "camper", "pos": Vector2(4.8, -1.6), "hp": 45.0},
		],
		"weapons": [{"kind": "lid", "pos": Vector2(-2.6, -1.4)}],
	},
	"bus_seat": {
		"set": "street_day", "title": "WINDOW SEAT WAR", "when": "morning", "madison": false,
		"foes": [
			{"name": "WINDOW SEAT WARRIOR", "model": "allergy", "pos": Vector2(2.8, 0.6), "hp": 40.0},
			{"name": "THE MANSPREADER", "model": "camper", "pos": Vector2(3.8, -1.2), "hp": 50.0},
		],
		"weapons": [{"kind": "lid", "pos": Vector2(-2.6, -1.4)}],
	},
	"dine_dash": {
		"set": "alley", "title": "DINE AND DASH", "when": "after_shift", "madison": false,
		"foes": [
			{"name": "THE TAB DODGER", "model": "mike", "pos": Vector2(2.6, 0.0), "hp": 45.0},
			{"name": "SPLIT-CHECK STEVE", "model": "sendback", "pos": Vector2(3.6, 1.8), "hp": 40.0},
			{"name": "BIRTHDAY GUY", "model": "camper", "pos": Vector2(4.2, -1.8), "hp": 40.0},
			{"name": "MR. COMPED", "model": "coupon", "pos": Vector2(5.2, 0.8), "hp": 40.0},
			{"name": "THE CRITIC", "model": "allergy", "pos": Vector2(5.8, -0.6), "hp": 45.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.8, -1.6)}, {"kind": "chair", "pos": Vector2(0.2, 2.0)}],
	},
	"porch_pirate": {
		"set": "doorstep", "title": "PORCH PIRATES", "when": "evening", "madison": true,
		"foes": [
			{"name": "THE PORCH PIRATE", "model": "pirate", "pos": Vector2(3.0, 0.4), "hp": 60.0},
			{"name": "LOOKOUT LARRY", "model": "mike", "pos": Vector2(4.2, -1.5), "hp": 45.0},
			{"name": "THE GETAWAY GUY", "model": "coupon", "pos": Vector2(4.6, 1.6), "hp": 45.0},
		],
		"weapons": [{"kind": "monitor", "pos": Vector2(-2.4, -1.5)}, {"kind": "chair", "pos": Vector2(-0.4, 2.0)}],
	},
	# ---- M4: quest fights
	"scheme_brawl": {
		"set": "garage", "title": "BAD INVESTMENT", "when": "quest", "madison": false,
		"foes": [
			{"name": "ANGRY INVESTOR", "model": "sendback", "pos": Vector2(3.0, 0.3), "hp": 50.0},
			{"name": "ANGRIER INVESTOR", "model": "camper", "pos": Vector2(4.4, -1.5), "hp": 50.0},
			{"name": "HIS LAWYER", "model": "allergy", "pos": Vector2(4.8, 1.5), "hp": 40.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.6, -1.4)}],
	},
	"league_10": {
		"set": "pit", "title": "RANK 10", "when": "quest", "madison": false,
		"foes": [
			{"name": "PORCH SCRAPPER", "model": "pirate", "pos": Vector2(2.8, 0.4), "hp": 55.0},
			{"name": "THE UNDERCARD", "model": "camper", "pos": Vector2(4.2, -1.2), "hp": 55.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}],
	},
	"league_7": {
		"set": "pit", "title": "RANK 7", "when": "quest", "madison": false,
		"foes": [
			{"name": "TWIN ONE", "model": "coupon", "pos": Vector2(2.8, 0.8), "hp": 60.0, "dmg": 10.0},
			{"name": "TWIN TWO", "model": "coupon", "pos": Vector2(3.2, -1.0), "hp": 60.0, "dmg": 10.0},
			{"name": "THE COUSIN", "model": "mike", "pos": Vector2(4.8, 0.2), "hp": 60.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}],
	},
	"league_3": {
		"set": "pit", "title": "RANK 3", "when": "quest", "madison": false,
		"foes": [
			{"name": "THE BOUNCER", "model": "mike", "pos": Vector2(2.6, 0.0), "hp": 65.0, "dmg": 11.0},
			{"name": "THE BOOKIE", "model": "sendback", "pos": Vector2(3.6, 1.8), "hp": 55.0},
			{"name": "THE REF", "model": "allergy", "pos": Vector2(4.4, -1.8), "hp": 55.0},
			{"name": "THE CUTMAN", "model": "camper", "pos": Vector2(5.4, 0.6), "hp": 55.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}, {"kind": "lid", "pos": Vector2(0.4, 2.2)}],
	},
	"league_title": {
		"set": "pit", "title": "TITLE FIGHT", "when": "quest", "madison": false,
		"foes": [
			{"name": "THE CHAMP", "model": "mike", "pos": Vector2(3.0, 0.0), "hp": 170.0, "dmg": 14.0, "boss": true},
			{"name": "HIS HYPE MAN", "model": "pirate", "pos": Vector2(4.8, 1.6), "hp": 50.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}],
	},
	"coupon_aisle": {
		"set": "grocery", "title": "AISLE 4", "when": "quest", "madison": false,
		"foes": [
			{"name": "BINDER BARB", "model": "coupon", "pos": Vector2(2.8, 0.4), "hp": 45.0},
			{"name": "CLIPPER CARL", "model": "sendback", "pos": Vector2(4.0, -1.4), "hp": 45.0},
			{"name": "RAIN-CHECK RON", "model": "camper", "pos": Vector2(4.6, 1.5), "hp": 45.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.4, -1.6)}],
	},
	"coupon_lot": {
		"set": "grocery", "title": "DOUBLE COUPON DAY", "when": "quest", "madison": false,
		"foes": [
			{"name": "BINDER BARB", "model": "coupon", "pos": Vector2(2.6, 0.4), "hp": 50.0},
			{"name": "CART KNIGHT", "model": "mike", "pos": Vector2(3.6, -1.6), "hp": 55.0, "dmg": 11.0},
			{"name": "CLIPPER CARL", "model": "sendback", "pos": Vector2(4.2, 1.6), "hp": 50.0},
			{"name": "THE SAMPLE LADY", "model": "allergy", "pos": Vector2(5.4, 0.0), "hp": 45.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.4, -1.6)}, {"kind": "lid", "pos": Vector2(0.4, 2.2)}],
	},
	"coupon_queen": {
		"set": "grocery", "title": "THE COUPON QUEEN", "when": "quest", "madison": false,
		"foes": [
			{"name": "THE COUPON QUEEN", "model": "coupon", "pos": Vector2(3.0, 0.0), "hp": 150.0, "dmg": 13.0, "boss": true},
			{"name": "HER BAGGER", "model": "camper", "pos": Vector2(4.6, -1.6), "hp": 50.0},
			{"name": "HER OTHER BAGGER", "model": "sendback", "pos": Vector2(4.6, 1.6), "hp": 50.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.4, -1.6)}],
	},
	"daycare_parents": {
		"set": "daycare", "title": "THE OTHER PARENTS", "when": "quest", "madison": false,
		"foes": [
			{"name": "SOCCER MOM", "model": "allergy", "pos": Vector2(2.8, 0.4), "hp": 50.0},
			{"name": "CROSSFIT DAD", "model": "mike", "pos": Vector2(4.0, -1.4), "hp": 60.0, "dmg": 10.0},
			{"name": "LAWYER DAD", "model": "sendback", "pos": Vector2(4.6, 1.5), "hp": 45.0},
		],
		"weapons": [{"kind": "monitor", "pos": Vector2(-2.4, -1.6)}],
	},
	"daycare_director": {
		"set": "daycare", "title": "THE INTERVIEW", "when": "quest", "madison": false,
		"foes": [
			{"name": "MS. PRIM, DIRECTOR", "model": "allergy", "pos": Vector2(3.0, 0.0), "hp": 140.0, "dmg": 13.0, "boss": true},
		],
		"weapons": [{"kind": "monitor", "pos": Vector2(-2.4, -1.6)}, {"kind": "chair", "pos": Vector2(0.4, 2.2)}],
	},
}
## M5 quest fights, written short: [title, set, foes [[name, model, hp, dmg, boss]], weapons [[kind, x, y]], madison, sign (optional: the store banner on the grocery set)]
const M5 := {
	"nosleep_1": ["NIGHT ONE", "nightmare", [["HALLWAY SHADOW", "pirate", 50], ["CLOSET SHADOW", "camper", 50]], [["monitor", -2.4, -1.6]], true],
	"nosleep_2": ["NIGHT NINE", "nightmare", [["THE CEILING FAN", "mike", 60, 11], ["GIANT MOBILE SHEEP", "coupon", 60], ["SLEEP DEBT", "allergy", 50]], [["monitor", -2.4, -1.6]], true],
	"nosleep_boss": ["THE SANDMAN", "nightmare", [["THE SANDMAN", "mike", 170, 14, true], ["A YAWN", "allergy", 45]], [["monitor", -2.4, -1.6], ["chair", 0.4, 2.2]], true],
	"rival_crew": ["GRAND OPENING", "street_day", [["THE POACHED DISHWASHER", "camper", 55], ["THE POACHED SERVER", "allergy", 50], ["THE OTHER POACHED SERVER", "coupon", 50]], [["pan", -2.4, -1.6]], false],
	"rival_cookoff": ["THE COOK-OFF BRAWL", "street_day", [["VIC VARGAS", "sendback", 150, 13, true], ["HIS SOUS CHEF", "camper", 55]], [["pan", -2.4, -1.6], ["chair", 0.4, 2.2]], false],
	"cousins": ["THE ATTIC", "doorstep", [["COUSIN DALE", "camper", 55], ["COUSIN DALE'S WIFE", "allergy", 50], ["THE OTHER COUSIN DALE", "sendback", 55]], [["chair", -2.4, -1.6]], false],
	"inspector_goons": ["BY THE DUMPSTER", "alley", [["GOON IN A HAIRNET", "mike", 55], ["GOON WITH A CLIPBOARD", "sendback", 50]], [["lid", -2.4, -1.6]], false],
	"inspector_enforcers": ["THE ENFORCERS", "alley", [["THE HAIRNET", "mike", 70, 12], ["THE THERMOMETER", "pirate", 55], ["THE SANITIZER", "allergy", 55], ["THE FINE PRINT", "sendback", 55]], [["pan", -2.4, -1.6], ["chair", 0.4, 2.2]], false],
	"inspector_boss": ["MID-INSPECTION", "walkin", [["INSPECTOR GRIMES", "sendback", 175, 14, true], ["HIS NOTARY", "coupon", 50]], [["pan", -2.4, -1.6]], false],
	"debt_1": ["COLLECTOR #1", "doorstep", [["THE VELVET TRACKSUIT", "mike", 60, 11], ["HIS DRIVER", "camper", 50]], [["monitor", -2.4, -1.6]], true],
	"debt_2": ["COLLECTOR #2", "doorstep", [["BOFFO THE CLOWN", "coupon", 70, 12], ["BOFFO'S BALLOON GUY", "allergy", 50], ["BOFFO'S MOM", "sendback", 50]], [["chair", -2.4, -1.6]], true],
	"debt_boss": ["MR. SILK", "doorstep", [["MR. SILK", "pirate", 180, 15, true], ["SILK'S ACCOUNTANT", "allergy", 55]], [["chair", -2.4, -1.6], ["monitor", 0.4, 2.2]], true],
	"gent_hr": ["HUMAN RESOURCES", "office", [["HR KAREN", "allergy", 55], ["HR KEVIN", "sendback", 55], ["THE INTERN", "camper", 45]], [["chair", -2.4, -1.6]], false],
	"gent_managers": ["MIDDLE MANAGEMENT", "office", [["REGIONAL MANAGER", "mike", 65, 12], ["ASSISTANT TO THE REGIONAL", "sendback", 55], ["SYNERGY CONSULTANT", "coupon", 55], ["THE LANYARD", "allergy", 50]], [["chair", -2.4, -1.6], ["lid", 0.4, 2.2]], false],
	"gent_ceo": ["THE WALK-IN", "walkin", [["BLAZE BELLAMY", "mike", 200, 15, true], ["HIS PUBLICIST", "allergy", 55]], [["pan", -2.4, -1.6]], false],
	"pageant_prelims": ["THE PRELIMS", "stage", [["STAGE MOM", "allergy", 55], ["STAGE DAD", "camper", 55], ["THE CHOREOGRAPHER", "coupon", 50]], [["chair", -2.4, -1.6]], true],
	"pageant_finals": ["THE FINALS", "stage", [["STAGE GRANDPA", "mike", 70, 12], ["REIGNING CHAMP'S MOM", "allergy", 60], ["SPRAY TAN GUY", "sendback", 55], ["THE MC", "pirate", 55]], [["chair", -2.4, -1.6], ["monitor", 0.4, 2.2]], true],
	"landlord_lobby": ["THE LOBBY", "office", [["THE DOORMAN", "mike", 70, 12], ["THE CONCIERGE", "sendback", 55]], [["lid", -2.4, -1.6]], false],
	"landlord_lawyers": ["FLOOR 20", "office", [["SENIOR PARTNER", "pirate", 65, 12], ["JUNIOR PARTNER", "sendback", 55], ["PARALEGAL", "allergy", 50], ["NOTARY", "coupon", 50]], [["chair", -2.4, -1.6]], false],
	"landlord_boss": ["THE ROOF", "roof", [["THE LANDLORD", "mike", 210, 15, true], ["HIS SUPER", "camper", 60]], [["chair", -2.4, -1.6], ["lid", 0.4, 2.2]], false],
	"garage_1": ["THE BABY CLOTHES", "doorstep", [["HAGGLER HANK", "camper", 50], ["HAGGLER HELEN", "allergy", 50], ["HAGGLER HANK JR.", "coupon", 45]], [["chair", -2.4, -1.6]], true],
	"garage_2": ["THE OLD CRIB", "doorstep", [["THE COLLECTOR", "sendback", 65, 12], ["THE RESELLER", "mike", 60], ["THE FLIPPER", "pirate", 55], ["THE NEIGHBOR", "coupon", 50]], [["chair", -2.4, -1.6], ["lid", 0.4, 2.2]], true],
	"gig_1": ["FIRST DELIVERY", "street_night", [["THE GROOM", "camper", 55], ["BEST MAN", "mike", 55], ["THE OTHER BEST MAN", "sendback", 50]], [["lid", -2.4, -1.6]], false],
	"gig_2": ["SURGE PRICING", "street_night", [["ONE-STAR RIDER", "allergy", 55], ["BACKSEAT DRIVER", "coupon", 55], ["THE CHATTY ONE", "sendback", 55], ["THE QUIET ONE", "pirate", 60, 12]], [["lid", -2.4, -1.6], ["chair", 0.4, 2.2]], false],
	"gig_boss": ["THE BIG TIPPER", "street_night", [["BODYGUARD ONE", "mike", 120, 14, true], ["BODYGUARD TWO", "pirate", 90, 13], ["THE GOLD SUIT", "sendback", 50]], [["chair", -2.4, -1.6]], false],
	"falcor_aisle": ["AISLE 9", "grocery", [["THE COLLAR GUY", "mike", 60, 11], ["THE FREE SAMPLE KID", "camper", 40], ["A VERY LARGE CAT", "allergy", 45]], [["chair", -2.4, -1.6]], false, "PAWS & CLAWS · PET SUPPLY"],
}
const SLOTS_XY := [Vector2(2.8, 0.2), Vector2(4.0, -1.6), Vector2(4.4, 1.6), Vector2(5.4, -0.4), Vector2(5.8, 1.0)]

static var _built := {}

static func get_fight(id: String) -> Dictionary:
	if LIST.has(id):
		return LIST[id]
	if M5.has(id):
		if not _built.has(id):
			var e: Array = M5[id]
			var foes := []
			for i in e[2].size():
				var f: Array = e[2][i]
				var d := {"name": f[0], "model": f[1], "pos": SLOTS_XY[i], "hp": float(f[2])}
				if f.size() > 3:
					d["dmg"] = float(f[3])
				if f.size() > 4:
					d["boss"] = f[4]
				foes.append(d)
			var weapons := []
			for w in e[3]:
				weapons.append({"kind": w[0], "pos": Vector2(w[1], w[2])})
			_built[id] = {"set": e[1], "title": e[0], "when": "quest", "madison": e[4], "foes": foes, "weapons": weapons}
			if e.size() > 5:
				_built[id]["sign"] = e[5]
		return _built[id]
	return LIST.bus_stop

static func exists(id: String) -> bool:
	return LIST.has(id) or M5.has(id)

## Which fight (if any) each part of the day brings. Day 1 is always the bus stop; day 2 shows the
## morning, after-shift and doorstep fights; later days are drawn from the run's seed.
static func plan(day: int, run_seed := 0) -> Dictionary:
	if day == 1:
		return {"after_shift": "bus_stop"}
	if day == 2:
		return {"morning": "bus_seat", "after_shift": "dine_dash", "evening": "porch_pirate"}
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed * 7919 + day * 104729
	var p := {"after_shift": ["bus_stop", "dine_dash"][rng.randi() % 2]}
	if rng.randf() < .35:
		p["morning"] = "bus_seat"
	if rng.randf() < .3:
		p["evening"] = "porch_pirate"
	return p
