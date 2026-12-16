extends RefCounted
const Art = preload("res://scripts/art_slots.gd")
## Public-facing place, swappable slot, X/Z, stories. The bus is always the last entry.
const BLOCKS := {
	"home":[
		["The Ninth Round","ninth",Vector2(-4.3,-3.7),["league"]],
		["Apartment","stoop",Vector2(2.8,-5.0),["no_sleep","garage_sale"]],
		["Folding table","stall",Vector2(4.5,1.6),["big_idea"]],
		["Bus","bus",Vector2(-3.5,2.0),[]]],
	"market":[
		["Grocer","grocer",Vector2(-5.2,-1.6),["coupon_wars"]],
		["Daycare","daycare",Vector2(1.3,-4.9),["daycare","pageant"]],
		["Bakery","bakery",Vector2(4.7,.7),["inspector"]],
		["Bus","bus",Vector2(-3.5,3),[]]],
	"river":[
		["Church sale","sale",Vector2(4.0,-4.5),["grandmas_recipe"]],
		["Loan desk","loan",Vector2(-4,-4.3),["debt"]],
		["Dispatch","dispatch",Vector2(-4.5,.9),["gig_night"]],
		["Bus","bus",Vector2(4.0,1.8),[]]],
	"uptown":[
		["Head office","office",Vector2(-4.6,-5.1),["gentrified"]],
		["Cook-off","rival",Vector2(3.3,-3.3),["rival"]],
		["Walk-up","tower",Vector2(-3.4,.9),["landlord"]],
		["Bus","bus",Vector2(4.6,1.4),[]]]
}

static func near(key: String, pos: Vector3) -> int:
	for i in range(4):
		var p: Vector2 = BLOCKS[key][i][2]
		if p.distance_to(Vector2(pos.x,pos.z)) < 1.2: return i
	return -1

static func place(arena: Node3D) -> void:
	var data: Array = BLOCKS[arena.district]
	for i in range(4):
		var entry: Array = data[i]
		var tile: Vector2 = entry[2]
		var color := Color(["#f4ad62","#88cab0","#e47e85","#9bbdec"][i])
		var gate := Art.model("door_"+entry[1],color.darkened(.32),Vector3(1.4,1.7,.22))
		arena.backdrop.add_child(gate)
		gate.position = Vector3(tile.x,0,tile.y-.65)
		Art.box(gate,Vector3(0,1.72,0),Vector3(1.7,.15,.7),color)
		Art.box(gate,Vector3(0,.01,.9),Vector3(1.5,.03,1.2),color)
		var sign := Label3D.new()
		gate.add_child(sign)
		sign.text = entry[0]
		sign.position = Vector3(0,2.15,0)
		sign.font_size = 48
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.outline_size = 12
