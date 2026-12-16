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
}

static func get_fight(id: String) -> Dictionary:
	return LIST.get(id, LIST.bus_stop)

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
