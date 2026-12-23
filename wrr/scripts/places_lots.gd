class_name PlacesLots
## Two parking lots: Price Pharaoh's and Little Lambs'.
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.

const P := preload("res://scripts/prop_shapes.gd")
const W := Places.W
const BACK := Places.BACK

static func light(parent: Node3D, _kind: String) -> void:
	Look.world(parent, Color(.7, .75, .8), Color(.75, .75, .78), .5)
	Look.sun(parent, -55, 25, Color(1, .97, .9), .8)

static func store_lot(k: SetKit, _parent: Node) -> void:
	k.floor_(Vector2(W * 2, 11), Vector3(0, 0, .3), "concrete")

static func daycare_lot(k: SetKit, _parent: Node) -> void:
	k.floor_(Vector2(W * 2, 11), Vector3(0, 0, .3), "concrete")
