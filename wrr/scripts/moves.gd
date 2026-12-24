class_name Moves
## The moves Sonny teaches tonight, one a round, in this order.
const LIST := [
	{"id": "counter", "name": "COUNTER PUNCH", 
		"how": "Dodge a swing, then tap LIGHT right away. He's still leaning into it when yours lands."},
	{"id": "haymaker", "name": "HAYMAKER", 
		"how": "LIGHT, LIGHT, then HEAVY. He'll see the first two coming."},
	{"id": "sweep", "name": "STREET SWEEPER", 
		"how": "HEAVY with two or more around you hits all of them."},
]

static func by_id(id: String) -> Dictionary:
	for m in LIST:
		if m.id == id:
			return m
	return {}
