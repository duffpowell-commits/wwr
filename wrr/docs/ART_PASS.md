# Art pass: every placeholder in Wash, Rinse, Regret (after M6)

Swap any of these without code: point its slot in `data/art.json` at the new file (characters: a
Meshy GLB + clips on the shared 24-bone rig, or a `.tscn`; props/portraits: a `.tscn` or a texture).
Sets are built in code from primitives (`scenes/*.gd`, `_build_*` / `_street`, `_pit`...); a set can be
replaced by a `.tscn` per place when the art lands (add a `sets` slot then; it's one `match` in
`scenes/street.gd`).

## 3D characters (Meshy)
| Slot | Now | Needs |
|---|---|---|
| `sonny` | DONE (Dec 21): his own body, built in code (`tools/build_sonny.py`, `models/sonny.glb`), on the cast's rig and clips | finger and face bones, if a scene ever needs them |
| `octavia` | DONE (Dec 20): four Meshy ages in `models/octavia/` for six stages (`art.json` `octavia.stages`; kid + big kid use the adolescent, college uses the teen), heights per stage, baby lies in the crib, cast cel shading (`Look.octavia_model`) | rigging (she's static), a cut-in LOD for close shots |
| bosses | crowd bodies scaled up (`Tune.BOSS_SCALE`) | The Champ, the Coupon Queen, Ms. Prim, Vic Vargas, Inspector Grimes, Mr. Silk, Blaze Bellamy, the Landlord, the Sandman |
| crowd | 6 reused bodies (sendback, coupon, camper, mike, pirate, allergy) | more variety for groups of five |
| Brittany | model exists, not yet on screen (text + quest pages) | her corner pose for The League |

## 3D props (Meshy)
`lid`, `pan`, `chair`, `monitor` (weapons, primitives in `Look.weapon`); kitchen stations, food items and
plates (`scenes/kitchen.gd`); crib, couch, fridge + jar, punching bag, bed, door, gym bag
(`scenes/home.gd`); stroller, diaper box, food truck, shopping carts, dumpsters (`scenes/street.gd`).

## 3D places (code-built sets)
Apartment (3 times of day), The Ninth Round kitchen, Sonny's ring, street (day and night), the alley,
the doorstep, The Pit, Price Pharaoh, Little Lambs, Brittany's garage, Octavia's room at 3 AM, the walk-in,
the offices, the civic-center stage, the Landlord's roof, the milestone photo set, the college campus.

## 2D (Foxboard)
| Slot | Now | Needs |
|---|---|---|
| `portraits/*` | name plates only | Sonny, Madison, Brittany, Octavia (+ bosses) for dialogue cards |
| fridge photos | real captures of the scene, plain white frame | a frame texture / polaroid style |
| `title_card` | drawn in code (`scenes/title.gd`) | title key art + logo |
| UI | code-drawn comic panels and round thumb buttons | button/panel skins, icons for LIGHT/HEAVY/DODGE/GRAB/FINISH/TAG |
| city map | code-drawn grid (`scenes/city.gd`) | an illustrated city map with five districts |
| studio card | text only | the approved 3i'd Fox Studios publisher card |

## Sound
Clips reused from the Duff Quest projects (`audio/SOURCES.md`); no kitchen sizzle, crowd or voice yet.
