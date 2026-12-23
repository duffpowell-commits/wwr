# Art pass: every placeholder in Wash, Rinse, Regret (after M6)

**Dec 21, 2026, full art pass:** the bosses, the crowd, the 3D props and the 3D places below are DONE, built by hand
to match Duff's model (no Meshy). How to rebuild or change them: `docs/HANDOFF.md`, "Full art pass". Still open: the
2D rows marked below and Brittany's corner pose in a fight.

Swap any of these without code: point its slot in `data/art.json` at the new file (characters: a
Meshy GLB + clips on the shared 24-bone rig, or a `.tscn`; props/portraits: a `.tscn` or a texture).
Sets are built in code from primitives (`scenes/*.gd`, `_build_*` / `_street`, `_pit`...); a set can be
replaced by a `.tscn` per place when the art lands (add a `sets` slot then; it's one `match` in
`scenes/street.gd`).

## 3D characters (Meshy)
| Slot | Now | Needs |
|---|---|---|
| `sonny` | DONE (Dec 21): his own body, built in code (`tools/build_sonny.py`, `models/sonny.glb`), on the cast's rig and clips | finger and face bones, if a scene ever needs them |
| `octavia` | DONE (Dec 20): four Meshy ages in `models/octavia/` for six stages (`art.json` `octavia.stages`; kid + big kid use the adolescent, college uses the teen), heights per stage, baby lies in the crib, cast cel shading (`Look.octavia_model`) | RIGGED Dec 23 (`tools/octavia/rig.py`); a cut-in LOD for close shots |
| bosses | DONE (Dec 21): nine bodies of their own (`tools/cast/people_bosses.py`), still scaled by `Tune.BOSS_SCALE` | nothing |
| crowd | DONE (Dec 21): 66 bodies (`tools/cast/people_day.py`, `people_quests.py`); the six old ones are gone | nothing |
| Brittany | model exists, not yet on screen (text + quest pages) | her corner pose for The League |

## 3D props: DONE Dec 21 (`scripts/prop_shapes.gd`, `scripts/rooms.gd`, `models/props/wrr/`)
Was: `lid`, `pan`, `chair`, `monitor` (weapons, primitives in `Look.weapon`); kitchen stations, food items and
plates (`scenes/kitchen.gd`); crib, couch, fridge + jar, punching bag, bed, door, gym bag
(`scenes/home.gd`); stroller, diaper box, food truck, shopping carts, dumpsters (`scenes/street.gd`).

## 3D places: DONE Dec 21 (`scripts/places.gd`, `scripts/rooms.gd`, surfaces in `models/surfaces/`)
Apartment (3 times of day), The Ninth Round kitchen, Sonny's ring, street (day and night), the alley,
the doorstep, The Pit, Price Pharaoh, Little Lambs, Brittany's garage, Octavia's room at 3 AM, the walk-in,
the offices, the civic-center stage, the Landlord's roof, the milestone photo set, the college campus.
Dec 23: the attic, two parking lots, the lobby, the law office, the Strip, the lunch-rush kitchen, the bus, Vic's street, the cook-off and the garage sale.

## 2D (Foxboard)
| Slot | Now | Needs |
|---|---|---|
| `portraits/*` | DONE (Dec 23): Sonny, Madison, Brittany, and Octavia at four ages, rendered from their own models (`tools/portraits.tscn`, then `tools/portrait_tiles.py`), on cards, Sonny's shouts, Brittany's texts and the DAY card | bosses, Duff, more than one expression |
| fridge photos | real captures of the scene, plain white frame | a frame texture / polaroid style |
| `title_card` | a staged render of the cast (`tools/title_art.tscn` -> `models/title/`, sideways and upright) behind the code-drawn logo | painted key art and a logo, if wanted |
| UI | code-drawn comic panels and round thumb buttons | button/panel skins, icons for LIGHT/HEAVY/DODGE/GRAB/FINISH/TAG |
| city map | DONE Dec 23: a hand-built model town with live signs | nothing |
| studio card | DONE Dec 23: the fox badge is the boot image | nothing |

## Sound
Clips reused from the Duff Quest projects (`audio/SOURCES.md`); no kitchen sizzle, crowd or voice yet.
