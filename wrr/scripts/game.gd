extends Node
## Autoload "Game": tonight's record, saving and loading it, sound, settings and the play log.
## Scenes read and change this; it never touches nodes in a scene.

var save_path := "user://shape_up_save.json"
var meta_path := "user://shape_up_settings.json"
var night := {}          ## the record (Night.fresh), {} before the first night ever
var turn := {}           ## this round so far: {"grade", "rating", "pads", "move"}. Only kept once the round's fight is over
var play_log: Array = []
var meta := {"music": true, "sfx": true, "lite": false}

# ---------------------------------------------------------------- the night
func new_night() -> void:
	night = Night.fresh(randi() % 1000000 + 1, night.get("best", {}))
	turn = {}
	save_game()
	note("New night, seed %d." % night.seed)

func on_now() -> bool:
	return night.get("stage", "none") != "none"

## A fight is over. Its result is saved here, once, before a word of it is shown.
func fight_over(won: bool) -> void:
	night = Night.close_boss(night, won) if Night.is_boss(night) else Night.close_round(night, turn, won)
	turn = {}
	save_game()
	note("Fight %s. Next: round %d, stage %s." % ["won" if won else "lost", night.round, night.stage])

func call_it() -> void:
	night = Night.call_it(night)
	save_game()

func clock_out() -> void:
	night = Night.clock_out(night)
	save_game()

## How far he's shaped up: a step for every round behind him.
func level() -> int:
	return mini(int(night.get("round", 0)), Night.ROUNDS)

func run_seed() -> int:
	return int(night.get("seed", 1)) * 31 + int(night.get("round", 0)) * 7919 + int(night.get("boss_tries", 0)) * 13

func note(text: String) -> void:
	play_log.append(text)
	print("LOG: " + text)

# ---------------------------------------------------------------- the save
var saved_text := ""  ## the last save that really went to disk, as written, and where. Kept waits until the browser has exactly this
var saved_path := ""
var save_no := 0  ## counts every try, so a choice about one save can't pass for a choice about the next
var save_failed := false  ## the newest try didn't make it to disk, so what's on screen is ahead of what's kept

## Written beside the old save and swapped in whole, so a full phone or a crash halfway leaves the last good one alone.
## True once the new one is in place.
func save_game() -> bool:
	save_no += 1
	var text := JSON.stringify(night)
	save_failed = not _swap_in(text)
	if save_failed:
		note("The save didn't go through.")
	else:
		saved_text = text
		saved_path = save_path
	return not save_failed

## The last good save, written once more as it was, so a browser that lost its copy makes another (scripts/kept.gd).
func save_again() -> void:
	if saved_text != "" and FileAccess.file_exists(saved_path):
		_swap_in(saved_text, saved_path)

func _swap_in(text: String, to := save_path) -> bool:
	var part := to + ".part"
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return false
	var whole := f.store_string(text)
	f.close()
	return whole and FileAccess.get_file_as_string(part) == text and DirAccess.rename_absolute(ProjectSettings.globalize_path(part), ProjectSettings.globalize_path(to)) == OK

func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var d := Night.read(FileAccess.get_file_as_string(save_path))
	if d.is_empty():
		return false
	night = d
	turn = {}
	note("Loaded: round %d, stage %s." % [night.round, night.stage])
	return true

# ---------------------------------------------------------------- settings
func load_meta() -> void:
	if FileAccess.file_exists(meta_path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				if meta.has(k):
					meta[k] = bool(d[k])
	Look.lite = meta.lite
	muted = not meta.music

func save_meta() -> void:
	var f := FileAccess.open(meta_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta))

## The game stands still while anybody holds it: the pause menu, a phone held upright. Each lets go of its own hold only.
var _holds := {}
func hold(who: String, on: bool) -> void:
	if on:
		_holds[who] = true
	else:
		_holds.erase(who)
	get_tree().paused = not _holds.is_empty()

func held() -> bool:
	return not _holds.is_empty()

# ---------------------------------------------------------------- words
var lines := {}

## A line by path ("sonny/served"). A list picks one, and never the same one twice running.
var _last := {}
func line(path: String) -> String:
	var v: Variant = lines
	for p in path.split("/"):
		if typeof(v) != TYPE_DICTIONARY or not v.has(p):
			push_error("No line: " + path)
			return ""
		v = v[p]
	if typeof(v) == TYPE_ARRAY:
		var i: int = randi() % v.size()
		if v.size() > 1 and _last.get(path, -1) == i:
			i = (i + 1) % v.size()
		_last[path] = i
		return v[i]
	return str(v)

## Seconds of real time, whatever the fight does to its own clock.
const CLOCK := 1.0e6
var _clock: SceneTreeTimer
func real_time() -> float:
	if _clock == null:
		_clock = get_tree().create_timer(CLOCK, false, false, true)  # stands still while the game is paused
	return CLOCK - _clock.time_left

# ---------------------------------------------------------------- sound
var muted := false
var _music: AudioStreamPlayer
var _music_name := ""
var _voices: Array = []
var _voice := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	_music = AudioStreamPlayer.new()
	_music.volume_db = -12
	add_child(_music)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_keys()
	load_meta()
	load_game()

func sfx(sound: String, pitch := 1.0) -> void:
	if not meta.sfx or not ResourceLoader.exists("res://audio/%s.wav" % sound):
		return
	var p: AudioStreamPlayer = _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	p.stream = load("res://audio/%s.wav" % sound)
	p.pitch_scale = pitch
	p.play()

func music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	if track == "" or muted:
		_music.stop()
		return
	var s: AudioStream = load("res://audio/%s.ogg" % track)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_music.stream = s
	_music.play()

func _keys() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"use": [KEY_E, KEY_ENTER], "light": [KEY_J], "heavy": [KEY_K], "dodge": [KEY_SPACE, KEY_L],
		"grab": [KEY_E], "finisher": [KEY_F],
	}
	for action in keys:
		InputMap.add_action(action)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
