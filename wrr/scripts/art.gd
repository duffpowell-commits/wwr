class_name Art
## Every character and portrait the game draws comes through here, read from data/art.json.

const CAST_GAIN := 1.22  ## the hand-built cast is painted in natural skin tones; this lifts them to where Duff's texture sits

static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
	return _data

static func character(id: String) -> Dictionary:
	return data().characters[id]

## A rigged, cel-shaded character. Returns the rig_actor node.
static func actor(parent: Node3D, id: String, outline_px := 2.6) -> Node3D:
	var c := character(id)
	var a: Node3D = load("res://rig_actor.gd").make(parent, c.model, float(c.height), c.get("clips", ""))
	Look.skin(a, outline_px, null, CAST_GAIN if str(c.model).begins_with("cast/") else 1.0)
	a.name = id.capitalize()
	if id == "the_expo":
		ExpoGear.give(a)
	return a

## Duff in the shape he's in: `level` 0 is the start of the night, Night.ROUNDS is closing time.
static func duff(parent: Node3D, level: int, outline_px := 2.6) -> Node3D:
	var a := actor(parent, "duff", outline_px)
	var p := Posture.new()
	p.name = "Posture"
	a.skeleton.add_child(p)
	p.take(level)
	a.set_meta("posture", p)
	return a

static func prop(id: String) -> Node3D:
	return PropShapes.weapon(id)

static func portrait(id: String) -> Texture2D:
	var p: Dictionary = data().portraits.get(id, {})
	return load(p.texture) if p.has("texture") else null

## Who's talking: "SONNY DUTTON: ..." or "SONNY: ...". "" if it's nobody with a portrait.
static func speaker(text: String) -> String:
	return "sonny" if text.begins_with("SONNY") or text.contains("\nSONNY") else ""
