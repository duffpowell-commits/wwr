class_name Encounters
## Who's out back in each round, and who turns up at closing.

const LIST := [
	{"title": "DINE AND DASH", "foes": [
		{"name": "THE TAB DODGER", "model": "tab_dodger", "pos": Vector2(2.6, .2), "hp": 46.0},
		{"name": "SPLIT-CHECK STEVE", "model": "split_steve", "pos": Vector2(4.0, 1.5), "hp": 42.0}],
		"weapons": [{"kind": "lid", "pos": Vector2(-2.6, -1.4)}]},
	{"title": "BIRTHDAY PARTY", "foes": [
		{"name": "BIRTHDAY GUY", "model": "birthday_guy", "pos": Vector2(2.6, 0), "hp": 56.0},
		{"name": "MR. COMPED", "model": "mr_comped", "pos": Vector2(4.2, -1.6), "hp": 52.0},
		{"name": "SPLIT-CHECK STEVE, AGAIN", "model": "split_steve", "pos": Vector2(4.6, 1.5), "hp": 48.0}],
		"weapons": [{"kind": "pan", "pos": Vector2(-2.8, -1.6)}]},
	{"title": "ONE STAR", "foes": [
		{"name": "THE CRITIC", "model": "the_critic", "pos": Vector2(2.8, .2), "hp": 72.0, "dmg": 12.0},
		{"name": "HIS PLUS ONE", "model": "mr_comped", "pos": Vector2(4.2, -1.6), "hp": 58.0},
		{"name": "THE TAB DODGER, STILL HERE", "model": "tab_dodger", "pos": Vector2(4.6, 1.6), "hp": 58.0}],
		"weapons": [{"kind": "chair", "pos": Vector2(-.4, 2.0)}, {"kind": "lid", "pos": Vector2(-2.8, -1.6)}]},
	{"title": "THE EXPO", "foes": [
		{"name": "THE EXPO", "model": "the_expo", "pos": Vector2(2.8, 0), "hp": Tune.EXPO_HP, "dmg": Tune.EXPO_DMG, "boss": true}],
		"weapons": []},
]

static func get_fight(round_: int) -> Dictionary:
	return LIST[clampi(round_, 0, LIST.size() - 1)]
