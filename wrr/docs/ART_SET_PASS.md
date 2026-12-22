# Set pass: CC0 asset installs (Dec 20, 2026)

Duff approved the clear winners from the Dec 19 pick sheet (W-items). This file records what went
where. Source, licence and SHA-256 for every binary are in `models/props/SOURCES.md`.

Rules followed:
- Every model goes through `Look.model()`. Each one becomes a toon mesh in the WRR look, with an
  optional WRR palette per material, the ink outline (off in LITE mode), and one mesh per untextured
  model.
- Sizes are real metres against Duff (1.8 m).
- Placement only. Every station, spot, collision circle and fight arena is where it was. No
  gameplay logic changed.
- Character models are untouched.

## Installed

| W | Model(s) | Room (scene) | Placement |
|---|---|---|---|
| W12 | dojo/boxing-ring | Sonny's gym (`training.gd`) | Replaces the primitive ring. Scale 0.82 puts the canvas at 0.5 m, where Duff and Sonny stand. Blue apron, red ropes |
| W13 | dojo/heavy-bag | Sonny's gym | Right of the ring |
| W14 | dojo/dumbbell-set, kettlebells, weight-rack, flat-bench, mirror-wall, corner-stool, ring-bell | Sonny's gym | Around the ring. The mirror sits clear of the sign |
| W22 | dojo/platform-stage + podium | Civic center (`street.gd` `_stage`) | A raised strip behind the fight area (the arena ends at z -3.4), stretched to 20 x 1.6 m. The winners' podium stands on it |
| W1 | kaykit/stove_single | Ninth Round kitchen (`kitchen.gd`) | Is the GRILL station. Same spot, 0.9 m top. Red body, white top in the flat WRR atlas |
| W2 | wrr/fryer | Ninth Round kitchen | Is the FRYER station: a studio-made twin-basket fryer (`tools/build_fryer.py`), built to the 1.0 x 0.9 x 1.0 m footprint, so nothing is squashed. Baskets are separate nodes; fries cook in the lowered one. Stills: `tools/fryer_stills.tscn` |
| W2 | kaykit/kitchencounter_straight_A, kitchencounter_straight_B, extractorhood | Ninth Round kitchen | Counter A is the CHOP, PLATE and PASS stations, its drawer fronts in each station's old colour under a wood top. Counter B is the back bar, the hood hangs over it at 1.75 m, clear of Sonny |
| W5 | kaykit/food_ingredient_burger_uncooked, _cooked, _trash, food_burger, food_dinner; kenney/food/fries | Ninth Round kitchen | One KayKit model per patty state (raw, cooked, burnt). The burger shows once a plate holds bun, patty and lettuce. `food_dinner` is staff-meal dressing on the back bar. KayKit has no fries, so fries stay Kenney's, tinted per state |
| W9 | kaykit/knife + cuttingboard; kenney/food/knife-block | Ninth Round kitchen | The KayKit knife lies on a KayKit board on the CHOP station. KayKit has no knife block, so it stays Kenney's |
| W10 | kaykit/fridge_A | Ninth Round kitchen | Back wall, teal |
| W11 | kenney/furniture/bedDouble, washer, dryer; quaternius/Couch_Medium1, Shelf_1 | Apartment (`home.gd`) | The bed and couch replace the primitives in the same footprints and colours. The washer and dryer go under the window, the shelf by the fridge. All of it sits on the strip Duff can't walk |
| W6 | kenney/food/frying-pan + lid | Apartment | On the kitchenette counter |
| W27 | quaternius/Shelf_2 | Walk-in (`street.gd` `_walkin`) | Four to a run, in ice blue, replacing the box shelves |
| W30 | kenney/furniture/desk, computerScreen, bookcaseOpen | Offices (`street.gd` `_office`) | The desks replace the primitive desks. Open bookcases with books stand under the windows |
| W7 | kenney/furniture/chair | Offices | Behind each desk |
| W8 | kenney/furniture/computerScreen | Offices | On each desk |
| W21 | kenney/furniture/bear, books, chairRounded | Daycare (`street.gd` `_daycare`) | A teddy bear, book stacks and two kid-size chairs along the back |

## Kitchen source: KayKit (Duff, Dec 21)

At 68aced0 the kitchen used the Kenney files that the Dec 20 dispatch's W-rows named. On Dec 21 at
04:17 CT Duff looked at both side by side and picked KayKit Restaurant Bits (Torque posted the call
on this PR), with an addendum: the pieces are recoloured to WRR's palette and carry the same cel
shade and ink, geometry as shipped, and any piece that can't sit right is flagged here with the
Kenney piece as its fallback.

| W | KayKit piece | What changed to fit |
|---|---|---|
| W1 stove | `stove_single` | Squashed to the old 1.0 x 0.9 x 1.0 m footprint (see below) |
| W2 cabinet | `kitchencounter_straight_A` | Same squash; drawer fronts take the station colour |
| W2 bar | `kitchencounter_straight_B` | Same squash |
| W2 hood | `extractorhood` | Uniform 0.5; its mesh starts 2 units up, so it's placed 1 m lower to hang at 1.75 m |
| W5 patty | `food_ingredient_burger_uncooked` / `_cooked` / `_trash` | A model per state instead of a tint |
| W5 burger, plate-dinner | `food_burger`, `food_dinner` | None |
| W5 fries | none in KayKit | **Fallback: Kenney fries stay** (tinted, raw fades toward white) |
| W9 knife | `knife` (+ `cuttingboard` under it) | Laid flat (rotated 90 degrees) |
| W9 knife block | none in KayKit | **Fallback: Kenney knife block stays** |
| W10 fridge | `fridge_A` | Uniform 0.7 (1.75 m tall), back to the wall |

**Flagged: counters and stove are squashed.** KayKit sits on a 2-unit grid: a counter is 2 x 1 x 2.
At the 0.9 m counter height that is 1.8 m wide, and the two PLATE stations are 1.6 m apart, so they
would overlap. The counters, bar and stove are scaled (0.5, 0.9, 0.5): the old footprint, with the
mesh stretched 1.8x upward relative to its width. It reads fine in the stills (low-poly boxes with
drawers), but it is a stretch, not geometry as shipped. The alternative is the Kenney cabinet for
those stations. Duff's look check decides.

**Recolour.** KayKit paints every model from one 8 x 4 grid of gradient swatches. In game that atlas
is swapped (`Look.model` palette key `"@atlas"`) for a flat copy built in memory by
`scripts/kaykit_look.gd`: one colour per swatch, the main ones moved onto WRR's palette (red, teal,
yellow, green, white, a lighter stainless, a darker cooked brown), and each station's colour on the
counter's drawer swatch. Every piece goes through the same toon shader and ink outline as the rest
of the game. The pack files on disk are unchanged (`models/props/SOURCES.md` has their hashes).

## Not installed (needs a call)

- **W12 in The Pit.** The Pit's fight area is 14 x 6.8 m on the ground, and the ring is 7.1 m
  square with a raised canvas. The ring can't hold the fight without raising the fight surface,
  which would be a gameplay change, and there's only 1.6 m of space behind the arena.

## Engine note

The dojo GLBs require `KHR_mesh_quantization`, which Godot 4.8 refuses. `addons/wrr_gltf_quant` is
an import-time editor plugin that declares the extension, so Godot's own accessor reader decodes the
files. The pack files stay unmodified, and nothing runs in the game.

## Stills

`docs/renders/art_pass/<room>_before.png` / `_after.png` (game camera) and `_wide_*` (whole set),
plus `kitchen_<size>_{kenney,after}` (the game camera at 844x390 and 390x844, Kenney set vs KayKit
set), `kitchen_swap_sheet_<size>` (those side by side with the cook states), and
the food comparison (review point 2), rendered at two phone sizes, 844x390 and 390x844:
`kitchen_food_game_<size>` (the six cook states at the real game camera, true size),
`kitchen_food_states_<size>` and `kitchen_food_build_<size>` (closer, same angle, one 2D label per
item, the room's 3D station labels and the cast hidden). `_before` is `main` (primitives), `_kenney`
is this branch at f0f4bd6 (Kenney set), `_after` is the KayKit set.
Regenerate with `tools/room_stills.tscn` (run once per `--resolution`).

Raw fries now fade their texture toward white before the tint (`FOOD_WASH` in `kitchen.gd`, the
toon shader's `wash`, `Look.model` palette key `"~"`), so the three fry states read pale, gold and
dark. Nothing else about the food changed.
