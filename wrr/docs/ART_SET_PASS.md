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
plus `kitchen_food_*` (every food state in a row). Regenerate with `tools/room_stills.tscn`.
