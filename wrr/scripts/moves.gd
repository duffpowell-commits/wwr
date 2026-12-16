class_name Moves
## Moves Duff can learn. Fights raise Strength; Sonny teaches the next move once Strength is enough.
const LIST := [
	{"id": "counter", "name": "COUNTER PUNCH", "req": 0,
		"how": "Dodge a swing, then tap LIGHT right away. Hits like a truck."},
	{"id": "haymaker", "name": "HAYMAKER", "req": 1,
		"how": "LIGHT, LIGHT, then HEAVY. Sends them into next week."},
	{"id": "sweep", "name": "STREET SWEEPER", "req": 2,
		"how": "HEAVY with two or more around you hits all of them."},
]

static func by_id(id: String) -> Dictionary:
	for m in LIST:
		if m.id == id:
			return m
	return {}

## The next move Sonny can teach (in order), or {} if none yet.
static func next_teachable(known: Array, strength: int) -> Dictionary:
	for m in LIST:
		if not known.has(m.id):
			return m if strength >= m.req else {}
	return {}
