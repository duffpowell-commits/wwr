class_name Encounters
## Every street fight as data, and which fights a given day throws at Duff. Life starts the fight;
## the fight never changes the life side. `set` picks the 3D place, `madison` lets her tag in.

const LIST := {
	"bus_stop": {
		"set": "street_night", "title": "BUS STOP BRAWL", "when": "after_shift", "madison": false,
		"foes": [
			{"name": "SIR SENDS-IT-BACK", "model": "sir_sendsback", "pos": Vector2(3.2, 0.2), "hp": 55.0},
			{"name": "COUPON CLIPPER", "model": "coupon_clipper", "pos": Vector2(4.4, 1.7), "hp": 45.0},
			{"name": "PARKING LOT PETE", "model": "lot_pete", "pos": Vector2(4.8, -1.6), "hp": 45.0},
		],
		"weapons": [{"kind": "lid", "pos": Vector2(-2.6, -1.4)}],
	},
	"bus_seat": {
		"set": "bus", "title": "WINDOW SEAT WAR", "when": "morning", "madison": false,
		"foes": [
			{"name": "WINDOW SEAT WARRIOR", "model": "window_warrior", "pos": Vector2(2.8, 0.6), "hp": 40.0},
			{"name": "THE MANSPREADER", "model": "manspreader", "pos": Vector2(3.8, -1.2), "hp": 50.0},
		],
		"weapons": [{"kind": "lid", "pos": Vector2(-2.6, -1.4)}],
	},
	"dine_dash": {
		"set": "alley", "title": "DINE AND DASH", "when": "after_shift", "madison": false,
		"foes": [
			{"name": "THE TAB DODGER", "model": "tab_dodger", "pos": Vector2(2.6, 0.0), "hp": 45.0},
			{"name": "SPLIT-CHECK STEVE", "model": "split_steve", "pos": Vector2(3.6, 1.8), "hp": 40.0},
			{"name": "BIRTHDAY GUY", "model": "birthday_guy", "pos": Vector2(4.2, -1.8), "hp": 40.0},
			{"name": "MR. COMPED", "model": "mr_comped", "pos": Vector2(5.2, 0.8), "hp": 40.0},
			{"name": "THE CRITIC", "model": "the_critic", "pos": Vector2(5.8, -0.6), "hp": 45.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.8, -1.6)}, {"kind": "chair", "pos": Vector2(0.2, 2.0)}],
	},
	"porch_pirate": {
		"set": "doorstep", "title": "PORCH PIRATES", "when": "evening", "madison": true,
		"foes": [
			{"name": "THE PORCH PIRATE", "model": "porch_pirate", "pos": Vector2(3.0, 0.4), "hp": 60.0},
			{"name": "LOOKOUT LARRY", "model": "lookout_larry", "pos": Vector2(4.2, -1.5), "hp": 45.0},
			{"name": "THE GETAWAY GUY", "model": "getaway_guy", "pos": Vector2(4.6, 1.6), "hp": 45.0},
		],
		"weapons": [{"kind": "monitor", "pos": Vector2(-2.4, -1.5)}, {"kind": "chair", "pos": Vector2(-0.4, 2.0)}],
	},
	# ---- M4: quest fights
	"scheme_brawl": {
		"set": "garage", "title": "BAD INVESTMENT", "when": "quest", "madison": false,
		"foes": [
			{"name": "ANGRY INVESTOR", "model": "angry_investor", "pos": Vector2(3.0, 0.3), "hp": 50.0},
			{"name": "ANGRIER INVESTOR", "model": "regional_manager", "pos": Vector2(4.4, -1.5), "hp": 50.0},
			{"name": "HIS LAWYER", "model": "lawyer_f", "pos": Vector2(4.8, 1.5), "hp": 40.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.6, -1.4)}],
	},
	"league_10": {
		"set": "pit", "title": "RANK 10", "when": "quest", "madison": false,
		"foes": [
			{"name": "PORCH SCRAPPER", "model": "porch_pirate", "pos": Vector2(2.8, 0.4), "hp": 55.0},
			{"name": "THE UNDERCARD", "model": "undercard", "pos": Vector2(4.2, -1.2), "hp": 55.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}],
	},
	"league_7": {
		"set": "pit", "title": "RANK 7", "when": "quest", "madison": false,
		"foes": [
			{"name": "TWIN ONE", "model": "the_twin", "pos": Vector2(2.8, 0.8), "hp": 60.0, "dmg": 10.0},
			{"name": "TWIN TWO", "model": "the_twin", "pos": Vector2(3.2, -1.0), "hp": 60.0, "dmg": 10.0},
			{"name": "THE COUSIN", "model": "getaway_guy", "pos": Vector2(4.8, 0.2), "hp": 60.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}],
	},
	"league_3": {
		"set": "pit", "title": "RANK 3", "when": "quest", "madison": false,
		"foes": [
			{"name": "THE BOUNCER", "model": "the_bouncer", "pos": Vector2(2.6, 0.0), "hp": 65.0, "dmg": 11.0},
			{"name": "THE BOOKIE", "model": "the_bookie", "pos": Vector2(3.6, 1.8), "hp": 55.0},
			{"name": "THE REF", "model": "the_ref", "pos": Vector2(4.4, -1.8), "hp": 55.0},
			{"name": "THE CUTMAN", "model": "the_cutman", "pos": Vector2(5.4, 0.6), "hp": 55.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}, {"kind": "lid", "pos": Vector2(0.4, 2.2)}],
	},
	"league_title": {
		"set": "pit", "title": "TITLE FIGHT", "when": "quest", "madison": false,
		"foes": [
			{"name": "THE CHAMP", "model": "the_champ", "pos": Vector2(3.0, 0.0), "hp": 170.0, "dmg": 14.0, "boss": true},
			{"name": "HIS HYPE MAN", "model": "hype_man", "pos": Vector2(4.8, 1.6), "hp": 50.0},
		],
		"weapons": [{"kind": "chair", "pos": Vector2(-2.4, -1.6)}],
	},
	"coupon_aisle": {
		"set": "grocery", "title": "AISLE 4", "when": "quest", "madison": false,
		"foes": [
			{"name": "BINDER BARB", "model": "binder_barb", "pos": Vector2(2.8, 0.4), "hp": 45.0},
			{"name": "CLIPPER CARL", "model": "clipper_carl", "pos": Vector2(4.0, -1.4), "hp": 45.0},
			{"name": "RAIN-CHECK RON", "model": "rain_ron", "pos": Vector2(4.6, 1.5), "hp": 45.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.4, -1.6)}],
	},
	"coupon_lot": {
		"set": "store_lot", "title": "DOUBLE COUPON DAY", "when": "quest", "madison": false,
		"foes": [
			{"name": "BINDER BARB", "model": "binder_barb", "pos": Vector2(2.6, 0.4), "hp": 50.0},
			{"name": "CART KNIGHT", "model": "cart_knight", "pos": Vector2(3.6, -1.6), "hp": 55.0, "dmg": 11.0},
			{"name": "CLIPPER CARL", "model": "clipper_carl", "pos": Vector2(4.2, 1.6), "hp": 50.0},
			{"name": "THE SAMPLE LADY", "model": "sample_lady", "pos": Vector2(5.4, 0.0), "hp": 45.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.4, -1.6)}, {"kind": "lid", "pos": Vector2(0.4, 2.2)}],
	},
	"coupon_queen": {
		"set": "grocery", "title": "THE COUPON QUEEN", "when": "quest", "madison": false,
		"foes": [
			{"name": "THE COUPON QUEEN", "model": "coupon_queen", "pos": Vector2(3.0, 0.0), "hp": 150.0, "dmg": 13.0, "boss": true},
			{"name": "HER BAGGER", "model": "the_bagger", "pos": Vector2(4.6, -1.6), "hp": 50.0},
			{"name": "HER OTHER BAGGER", "model": "the_bagger_b", "pos": Vector2(4.6, 1.6), "hp": 50.0},
		],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.4, -1.6)}],
	},
	"daycare_parents": {
		"set": "daycare_lot", "title": "THE OTHER PARENTS", "when": "quest", "madison": false,
		"foes": [
			{"name": "SOCCER MOM", "model": "soccer_mom", "pos": Vector2(2.8, 0.4), "hp": 50.0},
			{"name": "CROSSFIT DAD", "model": "crossfit_dad", "pos": Vector2(4.0, -1.4), "hp": 60.0, "dmg": 10.0},
			{"name": "LAWYER DAD", "model": "lawyer_m", "pos": Vector2(4.6, 1.5), "hp": 45.0},
		],
		"weapons": [{"kind": "monitor", "pos": Vector2(-2.4, -1.6)}],
	},
	"daycare_director": {
		"set": "daycare", "title": "THE INTERVIEW", "when": "quest", "madison": false,
		"foes": [
			{"name": "MS. PRIM, DIRECTOR", "model": "ms_prim", "pos": Vector2(3.0, 0.0), "hp": 140.0, "dmg": 13.0, "boss": true},
		],
		"weapons": [{"kind": "monitor", "pos": Vector2(-2.4, -1.6)}, {"kind": "chair", "pos": Vector2(0.4, 2.2)}],
	},
}
## M5 quest fights, written short: [title, set, foes [[name, model, hp, dmg, boss]], weapons [[kind, x, y]], madison]
const M5 := {
	"nosleep_1": ["NIGHT ONE", "nightmare", [["HALLWAY SHADOW", "the_shadow", 50], ["CLOSET SHADOW", "closet_shadow", 50]], [["monitor", -2.4, -1.6]], true],
	"nosleep_2": ["NIGHT NINE", "nightmare", [["THE CEILING FAN", "ceiling_fan", 60, 11], ["GIANT MOBILE SHEEP", "mobile_sheep", 60], ["SLEEP DEBT", "sleep_debt", 50]], [["monitor", -2.4, -1.6]], true],
	"nosleep_boss": ["THE SANDMAN", "nightmare", [["THE SANDMAN", "the_sandman", 170, 14, true], ["A YAWN", "sleep_debt", 45]], [["monitor", -2.4, -1.6], ["chair", 0.4, 2.2]], true],
	"rival_crew": ["GRAND OPENING", "vic_street", [["THE POACHED DISHWASHER", "dishwasher", 55], ["THE POACHED SERVER", "server_f", 50], ["THE OTHER POACHED SERVER", "server_m", 50]], [["pan", -2.4, -1.6]], false],
	"rival_cookoff": ["THE COOK-OFF BRAWL", "cookoff", [["VIC VARGAS", "vic_vargas", 150, 13, true], ["HIS SOUS CHEF", "sous_chef", 55]], [["pan", -2.4, -1.6], ["chair", 0.4, 2.2]], false],
	"cousins": ["THE ATTIC", "attic", [["COUSIN DALE", "cousin_dale", 55], ["COUSIN DALE'S WIFE", "dales_wife", 50], ["THE OTHER COUSIN DALE", "other_dale", 55]], [["chair", -2.4, -1.6]], false],
	"inspector_goons": ["BY THE DUMPSTER", "alley", [["GOON IN A HAIRNET", "goon_hairnet", 55], ["GOON WITH A CLIPBOARD", "goon_clipboard", 50]], [["lid", -2.4, -1.6]], false],
	"inspector_enforcers": ["THE ENFORCERS", "alley", [["THE HAIRNET", "goon_hairnet", 70, 12], ["THE THERMOMETER", "goon_clipboard", 55], ["THE SANITIZER", "goon_sanitizer", 55], ["THE FINE PRINT", "the_notary", 55]], [["pan", -2.4, -1.6], ["chair", 0.4, 2.2]], false],
	"inspector_boss": ["MID-INSPECTION", "kitchen_rush", [["INSPECTOR GRIMES", "inspector_grimes", 175, 14, true], ["HIS NOTARY", "the_notary", 50]], [["pan", -2.4, -1.6]], false],
	"debt_1": ["COLLECTOR #1", "doorstep", [["THE VELVET TRACKSUIT", "velvet_tracksuit", 60, 11], ["HIS DRIVER", "the_driver", 50]], [["monitor", -2.4, -1.6]], true],
	"debt_2": ["COLLECTOR #2", "doorstep", [["BOFFO THE CLOWN", "boffo", 70, 12], ["BOFFO'S BALLOON GUY", "balloon_guy", 50], ["BOFFO'S MOM", "binder_barb", 50]], [["chair", -2.4, -1.6]], true],
	"debt_boss": ["MR. SILK", "doorstep", [["MR. SILK", "mr_silk", 180, 15, true], ["SILK'S ACCOUNTANT", "the_bookie", 55]], [["chair", -2.4, -1.6], ["monitor", 0.4, 2.2]], true],
	"gent_hr": ["HUMAN RESOURCES", "office", [["HR KAREN", "hr_karen", 55], ["HR KEVIN", "hr_kevin", 55], ["THE INTERN", "the_intern", 45]], [["chair", -2.4, -1.6]], false],
	"gent_managers": ["MIDDLE MANAGEMENT", "office", [["REGIONAL MANAGER", "regional_manager", 65, 12], ["ASSISTANT TO THE REGIONAL", "hr_kevin", 55], ["SYNERGY CONSULTANT", "synergy", 55], ["THE LANYARD", "hr_karen", 50]], [["chair", -2.4, -1.6], ["lid", 0.4, 2.2]], false],
	"gent_ceo": ["THE WALK-IN", "walkin", [["BLAZE BELLAMY", "blaze_bellamy", 200, 15, true], ["HIS PUBLICIST", "lawyer_f", 55]], [["pan", -2.4, -1.6]], false],
	"pageant_prelims": ["THE PRELIMS", "stage", [["STAGE MOM", "dales_wife", 55], ["STAGE DAD", "split_steve", 55], ["THE CHOREOGRAPHER", "choreographer", 50]], [["chair", -2.4, -1.6]], true],
	"pageant_finals": ["THE FINALS", "stage", [["STAGE GRANDPA", "stage_grandpa", 70, 12], ["REIGNING CHAMP'S MOM", "soccer_mom", 60], ["SPRAY TAN GUY", "spray_tan", 55], ["THE MC", "the_mc", 55]], [["chair", -2.4, -1.6], ["monitor", 0.4, 2.2]], true],
	"landlord_lobby": ["THE LOBBY", "lobby", [["THE DOORMAN", "the_doorman", 70, 12], ["THE CONCIERGE", "server_m", 55]], [["lid", -2.4, -1.6]], false],
	"landlord_lawyers": ["FLOOR 20", "lawoffice", [["SENIOR PARTNER", "lawyer_m", 65, 12], ["JUNIOR PARTNER", "angry_investor", 55], ["PARALEGAL", "lawyer_f", 50], ["NOTARY", "the_notary", 50]], [["chair", -2.4, -1.6]], false],
	"landlord_boss": ["THE ROOF", "roof", [["THE LANDLORD", "the_landlord", 210, 15, true], ["HIS SUPER", "the_super", 60]], [["chair", -2.4, -1.6], ["lid", 0.4, 2.2]], false],
	"garage_1": ["THE BABY CLOTHES", "garage_sale", [["HAGGLER HANK", "other_dale", 50], ["HAGGLER HELEN", "window_warrior", 50], ["HAGGLER HANK JR.", "the_bagger", 45]], [["chair", -2.4, -1.6]], true],
	"garage_2": ["THE OLD CRIB", "garage_sale_crib", [["THE COLLECTOR", "sir_sendsback", 65, 12], ["THE RESELLER", "tab_dodger", 60], ["THE FLIPPER", "lot_pete", 55], ["THE NEIGHBOR", "the_super", 50]], [["chair", -2.4, -1.6], ["lid", 0.4, 2.2]], true],
	"gig_1": ["FIRST DELIVERY", "strip", [["THE GROOM", "the_groom", 55], ["BEST MAN", "best_man", 55], ["THE OTHER BEST MAN", "birthday_guy", 50]], [["lid", -2.4, -1.6]], false],
	"gig_2": ["SURGE PRICING", "strip", [["ONE-STAR RIDER", "the_critic", 55], ["BACKSEAT DRIVER", "coupon_clipper", 55], ["THE CHATTY ONE", "synergy", 55], ["THE QUIET ONE", "lookout_larry", 60, 12]], [["lid", -2.4, -1.6], ["chair", 0.4, 2.2]], false],
	"gig_boss": ["THE BIG TIPPER", "strip", [["BODYGUARD ONE", "the_bouncer", 120, 14, true], ["BODYGUARD TWO", "the_driver", 90, 13], ["THE GOLD SUIT", "gold_suit", 50]], [["chair", -2.4, -1.6]], false],
	"falcor_aisle": ["AISLE 9", "pet_store", [["THE COLLAR GUY", "the_bagger", 60, 11], ["THE FREE SAMPLE KID", "the_intern", 40], ["A VERY LARGE CAT", "large_cat", 45]], [["chair", -2.4, -1.6]], false],
	"fare_reader": ["THE 7:10", "bus", [["THE DRIVER'S COUSIN", "the_driver", 60, 11], ["EXACT CHANGE GUY", "coupon_clipper", 45], ["THE WINDOW SEAT", "window_warrior", 45]], [["lid", -2.4, -1.6]], false],
}
## Fights Madison joins once she has this many hearts: things she'd turn up for. The ones with `madison` true need none.
const HEARTS_TO_JOIN := {"daycare_parents": 1, "daycare_director": 1, "coupon_aisle": 2, "coupon_lot": 2, "coupon_queen": 2,
	"landlord_lobby": 3, "landlord_lawyers": 3, "landlord_boss": 4}
const HEART_NEWS := {1: "She can tag in at the daycare fights now.", 2: "She can tag in at the Coupon Wars now.",
	3: "She can tag in at the Landlord's tower now.", 4: "She can tag in on the Landlord's roof now."}
const SLOTS_XY := [Vector2(2.8, 0.2), Vector2(4.0, -1.6), Vector2(4.4, 1.6), Vector2(5.4, -0.4), Vector2(5.8, 1.0)]

static var _built := {}

static func get_fight(id: String, on_foot := false, day := 3) -> Dictionary:
	if id == "bus_seat" and on_foot:
		# Change the presentation only. The roster, weapon and encounter ID are the same.
		return get_fight(id).merged({"set": "street_day", "title": "SIDEWALK SHOWDOWN",
			"foe_display_names": {"window_warrior": "THE SIDEWALK BULLY"}}, true)
	if LIST.has(id):
		if not _built.has(id):
			_built[id] = LIST[id].duplicate(true)
			for f in _built[id].foes:
				f.hp = roundf(f.hp * Tune.FOE_TOUGH)
		# The planned first Dine and Dash is on day 2. Never trim the cached later roster.
		if id == "dine_dash" and day == 2:
			var first: Dictionary = _built[id].duplicate(true)
			first.foes = first.foes.slice(0, 3)
			return first
		return _built[id]
	if M5.has(id):
		if not _built.has(id):
			var e: Array = M5[id]
			var foes := []
			for i in e[2].size():
				var f: Array = e[2][i]
				var d := {"name": f[0], "model": f[1], "pos": SLOTS_XY[i], "hp": roundf(float(f[2]) * Tune.FOE_TOUGH)}
				if f.size() > 3:
					d["dmg"] = float(f[3])
				if f.size() > 4:
					d["boss"] = f[4]
				foes.append(d)
			var weapons := []
			for w in e[3]:
				weapons.append({"kind": w[0], "pos": Vector2(w[1], w[2])})
			_built[id] = {"set": e[1], "title": e[0], "when": "quest", "madison": e[4], "foes": foes, "weapons": weapons}
		return _built[id]
	return get_fight("bus_stop")

static func exists(id: String) -> bool:
	return LIST.has(id) or M5.has(id)

## Which fight (if any) each part of the day brings. Day 1 is always the bus stop; day 2 shows the
## morning, after-shift and doorstep fights. Rotate the walk-home fight without repeating the
## previous night's chain; the morning/doorstep draws still use the original run-seed stream.
static func plan(day: int, run_seed := 0) -> Dictionary:
	if day == 1:
		return {"after_shift": "bus_stop"}
	if day == 2:
		return {"morning": "bus_seat", "after_shift": "dine_dash", "evening": "porch_pirate"}
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed * 7919 + day * 104729
	rng.randi()  # keep the old seeded morning and doorstep results, including existing saves
	var p := {"after_shift": "bus_stop" if day % 2 == 1 else "dine_dash"}
	if rng.randf() < .35:
		p["morning"] = "bus_seat"
	if rng.randf() < .3:
		p["evening"] = "porch_pirate"
	return p

## From day 5 the walk home isn't always a brawl. Which kind it is runs in threes while the place alternates, so the same
## evening comes round once in six. "" = the brawl.
const KINDS := ["", "talk", "walk"]
const VARIED := {
	"talk": {"title": "TALK IT OUT", "button": "TALK TO THEM", "how": "Two of them, both angry. Don't hit anybody.\n\nGet close and press TALK while nobody's swinging. Getting hit shuts you up. When a RED ring comes up, DODGE: a miss calms them down too. Empty their TEMPER and they go home."},
	"walk": {"title": "WALK THE INTERN OUT", "button": "GO", "how": "The Intern's walking to the bus. They stop when somebody's in the way.\n\nKeep the crowd off them until they reach the end of the street. Anyone you hit comes after you, and nobody stays down for long."},
}
const TALKERS := {"bus_stop": [0, 1], "dine_dash": [3, 4]}  ## who's angry about their food, out of each fight's own crowd

static func variant(id: String, day: int, run_seed: int) -> String:
	return KINDS[posmod(run_seed + day, KINDS.size())] if day >= 5 and TALKERS.has(id) else ""

## A walk-home fight as one of those kinds. The place, the people and the encounter's id stay what they are, so it settles,
## rotates and saves like the brawl it stands in for.
static func vary(e: Dictionary, id: String, kind: String) -> Dictionary:
	if not VARIED.has(kind):
		return e
	var out := e.duplicate(true)
	out.merge(VARIED[kind], true)
	out["mode"] = kind
	if kind == "talk":
		out.foes = TALKERS[id].map(func(i): return out.foes[i])
		out.weapons = []
		for i in out.foes.size():
			out.foes[i].pos = [Vector2(2.6, .5), Vector2(3.8, -1.2)][i]
	else:
		out.foes = out.foes.slice(0, 3)
		for foe in out.foes:
			foe["dmg"] = Tune.WALK_DMG
		out["ward"] = "the_intern"
	return out

## Original pre-rotation v7 walk-home draw. Only used when a save lacks rotation history.
static func legacy_after_shift(day: int, run_seed: int) -> String:
	if day == 1:
		return "bus_stop"
	if day == 2:
		return "dine_dash"
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed * 7919 + day * 104729
	return ["bus_stop", "dine_dash"][rng.randi() % 2]
