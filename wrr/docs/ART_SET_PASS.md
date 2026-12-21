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
| W1 | kenney/furniture/kitchenStove | Ninth Round kitchen (`kitchen.gd`) | Is the GRILL station. Same spot, 0.9 m top |
| W2 | kenney/furniture/kitchenCabinet, kitchenBar, hoodLarge | Ninth Round kitchen | The cabinet is the FRYER, CHOP, PLATE and PASS stations, its doors in each station's old colour. The bar and hood are on the back wall, clear of Sonny |
| W5 | kenney/food/meat-patty, fries, burger, plate-dinner | Ninth Round kitchen | The patty and fries are tinted per state (raw, cooked, burnt). The burger shows once a plate holds bun, patty and lettuce. `plate-dinner` comes with food on it, so it's staff-meal dressing on the back bar, not the empty plate |
| W9 | kenney/food/cooking-knife, knife-block | Ninth Round kitchen | On the CHOP station |
| W10 | kenney/furniture/kitchenFridge | Ninth Round kitchen | Back wall |
| W11 | kenney/furniture/bedDouble, washer, dryer; quaternius/Couch_Medium1, Shelf_1 | Apartment (`home.gd`) | The bed and couch replace the primitives in the same footprints and colours. The washer and dryer go under the window, the shelf by the fridge. All of it sits on the strip Duff can't walk |
| W6 | kenney/food/frying-pan + lid | Apartment | On the kitchenette counter |
| W27 | quaternius/Shelf_2 | Walk-in (`street.gd` `_walkin`) | Four to a run, in ice blue, replacing the box shelves |
| W30 | kenney/furniture/desk, computerScreen, bookcaseOpen | Offices (`street.gd` `_office`) | The desks replace the primitive desks. Open bookcases with books stand under the windows |
| W7 | kenney/furniture/chair | Offices | Behind each desk |
| W8 | kenney/furniture/computerScreen | Offices | On each desk |
| W21 | kenney/furniture/bear, books, chairRounded | Daycare (`street.gd` `_daycare`) | A teddy bear, book stacks and two kid-size chairs along the back |

## Kitchen source: why Kenney, not KayKit (review at 68aced0, point 1)

The pick sheet itself (`asset-picks-salt-wrr-2026-12-19.md`) isn't in Drive or any repo I can reach,
so this goes by the W-rows as the Dec 20 dispatch quoted them. That dispatch said:

> KITCHEN (attached KayKit Restaurant Bits + Foxboard seed models from your PR #25 branch): W1
> kitchenStove, W2 kitchenCabinet/kitchenBar/hoodLarge, W5 food set (burger, fries, patty,
> plate-dinner), W9 cooking-knife + knife-block, W10 kitchenFridge → Ninth Round kitchen.

Every one of those names is a file in Kenney's Furniture Kit or Food Kit, as Foxboard PR #25's seed
holds them. None is a KayKit Restaurant Bits file name:

| W | Name in the dispatch | Kenney file installed | Closest KayKit file (not installed) |
|---|---|---|---|
| W1 | kitchenStove | `kenney/furniture/kitchenStove.glb` | `stove_single.gltf` |
| W2 | kitchenCabinet | `kenney/furniture/kitchenCabinet.glb` | `kitchencabinet.gltf` |
| W2 | kitchenBar | `kenney/furniture/kitchenBar.glb` | none |
| W2 | hoodLarge | `kenney/furniture/hoodLarge.glb` | `extractorhood.gltf` |
| W5 | burger, fries, patty, plate-dinner | `kenney/food/burger.glb`, `fries.glb`, `meat-patty.glb`, `plate-dinner.glb` | `food_burger`, no fries, `food_ingredient_burger_*`, `food_dinner` |
| W9 | cooking-knife, knife-block | `kenney/food/cooking-knife.glb`, `knife-block.glb` | `knife.gltf`, no block |
| W10 | kitchenFridge | `kenney/furniture/kitchenFridge.glb` | `fridge_A.gltf` |

So the kitchen keeps the Kenney files the rows name, and `SOURCES.md` no longer credits KayKit (no
KayKit file is in the build). If Duff or Torque meant the KayKit versions, swapping them is a
placement-only change in `scenes/kitchen.gd` (station spots and rules stay); say so on the PR.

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
plus the food comparison (review point 2), rendered at two phone sizes, 844x390 and 390x844:
`kitchen_food_game_<size>` (the six cook states at the real game camera, true size),
`kitchen_food_states_<size>` and `kitchen_food_build_<size>` (closer, same angle, one 2D label per
item, the room's 3D station labels and the cast hidden). `_before` is `main`, `_after` is this branch.
Regenerate with `tools/room_stills.tscn` (run once per `--resolution`).

Raw fries now fade their texture toward white before the tint (`FOOD_WASH` in `kitchen.gd`, the
toon shader's `wash`, `Look.model` palette key `"~"`), so the three fry states read pale, gold and
dark. Nothing else about the food changed.
