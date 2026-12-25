class_name Moves
## Moves Duff can learn. Fights raise Strength; Sonny teaches the next move once Strength is enough.
const LIST := [
	{"id": "counter", "name": "COUNTER PUNCH", "req": 0,
		"how": "Dodge a swing, then tap LIGHT right away. He's still leaning into it when yours lands."},
	{"id": "haymaker", "name": "HAYMAKER", "req": 1,
		"how": "LIGHT, LIGHT, then HEAVY. He'll see the first two coming."},
	{"id": "sweep", "name": "STREET SWEEPER", "req": 2,
		"how": "When HEAVY says SWEEP, hit it. It gets everybody in reach."},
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
