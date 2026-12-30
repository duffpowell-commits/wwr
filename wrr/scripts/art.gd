class_name Art
## Every character, prop and portrait the game draws comes through here, read from data/art.json,
## so the art pass can swap a placeholder for a real model or picture without touching code.

## The hand-built cast is painted in natural skin tones; this lifts them to where Duff's texture sits, so a
## crowd at the far kerb reads as clearly as he does.
const CAST_GAIN := 1.22

# These are the civilian scene entry points. Training, the corner, and street
# fights keep the original rig/idle. Kitchen gameplay has no routing edits.
const ORDINARY_SCENES := {
	"res://scenes/home.gd": ["duff", "madison"],
	"res://scenes/kitchen.gd": ["duff", "sonny"],
	"res://scenes/milestone.gd": ["duff", "madison"],
	"res://scenes/credits.gd": ["duff", "madison"],
}


static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
	return _data

static func character(id: String) -> Dictionary:
	return data().characters.get(id, {"model": id, "height": 1.78})

## A rigged, cel-shaded character (Duff, Madison, Sonny, a foe...). Returns the rig_actor node.
static func actor(parent: Node3D, id: String, outline_px := 2.6) -> Node3D:
	var c := character(id)
	var a: Node3D
	if c.has("scene"):
		a = (load(c.scene) as PackedScene).instantiate()
		parent.add_child(a)
	else:
		a = load("res://rig_actor.gd").make(parent, c.get("model", id), float(c.get("height", 1.78)), c.get("clips", ""))
		Look.skin(a, outline_px, load(c.skin) if c.has("skin") else null, (CAST_GAIN if str(c.model).begins_with("cast/") else 1.0) * float(c.get("gain", 1.0)))
	if ResourceLoader.exists("res://models/idles/%s.res" % id):  # everybody stands their own way (tools/idles/cast.json)
		a.use_manner(load("res://models/idles/%s.res" % id))
	var scene_script: Script = parent.get_script()
	if scene_script and id in ORDINARY_SCENES.get(scene_script.resource_path, []):
		a.use_scene_idle(load("res://models/ordinary/%s.tres" % id) as Animation, &"ordinary")
	a.name = id.capitalize()
	return a

## A prop: the art pass's scene if there is one, else the built-in placeholder.
static func prop(id: String) -> Node3D:
	var p = data().props.get(id, {})
	if p.has("scene"):
		return (load(p.scene) as PackedScene).instantiate()
	return Look.weapon(id)

## A 2D portrait texture, or null while it's still a placeholder. Octavia has one per age: hers is the one for `stage`
## (Cal.stage), folded onto her four ages the same way her models are.
static func portrait(id: String, stage := "") -> Texture2D:
	var p: Dictionary = data().portraits.get(id, {})
	if p.has("ages"):
		return load(p.ages[character(id).stages.get(stage, "baby")])
	return load(p.texture) if p.has("texture") else null

## Who's talking in a card or a line: "SONNY DUTTON: ...", "BRITTANY (text): ...", or Madison named and then quoted.
## `other` if it's nobody with a portrait. A buff ("MADISON: +3 damage") isn't talk.
static var _talk: RegEx
static var _quote: RegEx
static func speaker(text: String, other := "") -> String:
	if _talk == null:
		_talk = RegEx.create_from_string("\\b(SONNY|MADISON|BRITTANY)(?: DUTTON)?(?: \\(text\\))?: (?!\\+|customers)")
		_quote = RegEx.create_from_string("Madison[^\"]*\"")
	var m := _talk.search(text)
	if m:
		return m.get_string(1).to_lower()
	return "madison" if _quote.search(text) else other

## Every slot still marked placeholder, for the art pass list.
static func placeholders() -> Array:
	var out := []
	for group in ["characters", "props", "portraits"]:
		for id in data()[group]:
			var v = data()[group][id]
			if typeof(v) == TYPE_DICTIONARY and v.has("placeholder"):
				out.append("%s/%s: %s" % [group, id, v.placeholder])
	if data().title_card.has("placeholder"):
		out.append("title_card: " + data().title_card.placeholder)
	return out
