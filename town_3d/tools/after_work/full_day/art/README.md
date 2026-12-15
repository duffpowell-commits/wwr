# WRR art lane (WRR-ART-001)

Art only. No logic, scoring, timing, input or save code changes. Geometry and collisions untouched.

## Staging contract
`prepare_full_day.sh` still pulls `spike_full3d/kitchen_preview.gd` from pinned `24499b58`; that pin is not changed.
Art reaches the clean export through a scoped overlay instead:
- `art/food/*.png` is copied to `res://wrr_food/` in the staged project (one added line in `prepare_full_day.sh`).
- `food_art.gd` (in `full_day/`, so the existing `*.gd` copy stages it) loads and draws those sprites.
- Every draw falls back to the old placeholder shape if a sprite is missing. High-contrast mode keeps the old shapes.

## Food sprites (batch 1)
Built by `art/make_food.py` (Pillow, deterministic, free):
- Drawn in the `kf_*` house style (thick ink outline, flat cel shade, one highlight): club, burger, melt, chips, slaw, cheddar.
- Adapted from the repo's own `assets/art/kf_*`: pickle, romaine, spring mix, tomato (diced), ranch, vinaigrette, red onion, jalapeño (onion re-hued).

Used in: pass (6 bins, plate, drag ghost), cold orders/salad (6 pans, bowl greens + topping), cold prep (tub contents).
Grill patty and fryer fries already use the procedural textures in `station_palette.gd`; unchanged in this batch.

## Kitchen surfaces and light (batch 2)
`kitchen_dress.gd` runs once, right after the pinned builder's `lighting()` (one asserted line patched into the
disposable staged copy by `prepare_full_day.sh`). It only retunes existing materials and lamps in place:
- Floor: quarry-tile texture (worn face, bevelled edge, grout shadow, scuffs, chips, grease bloom), world-space
  triplanar at 0.5 m per tile so it lines up with the builder's grid. Cream and red keep their hues.
- Steel deeper and warmer with a bit more sheen (the handoff called it too bright); dark rubber/black a touch deeper.
- Plaster: soft stains. Glazed tile and plates catch the lamps.
- The three heat lamps: a little stronger and longer. No lights, meshes, transforms or colliders added.
Measured in the staged project (`audit_day.gd`, 844x390, llvmpipe): kitchen draws 57 and primitives 64503 before
and after. Mean frame time across three runs: before 35.1-40.1 ms, after 39.7-40.8 ms. That is within software-renderer
noise, but it may be a real 1-3 ms. Not a phone benchmark.

## Appliance detail (batch 5, after Blitzo's 6.5 review)
`kitchen_dress.gd` `appliance_detail()` adds surface-mounted parts with the pinned builder's own `box()`/`cylinder()`
helpers, then `batch_static()` merges them into one mesh per existing material (steel, dark, red: +3 draws):
- Cooler: door gaskets, chrome bar pulls on stand-offs, top vent grille, temperature readout, louvred kick plate.
- Line and cold-prep fronts: corner trim, louvred kick fronts, lip rivets.
- Grill: control panel with four knobs and a grease trough lip. Fryer: panel, two dials, thermostat, drain valves.
- Saute: a plate behind its existing knobs. Cold prep: a cooler readout.
Nothing moves, no colliders or station transforms change. Kitchen draws 57 -> 60, primitives 64503 -> 66939
(`audit_day.gd`, 844x390); llvmpipe frame time is within noise. Renders: `appliance_detail_before_after.png` (three
sizes) and `appliance_detail_zoom.png`.
Also: cheddar shreds are brighter and thicker with a thinner brown line, so they read as cheese at 360x800
(`salad_cheddar_360x800.png`), and the unused `tomato_slices.png` sprite is dropped.

## Station signs (batch 6)
`kitchen_dress.gd` `station_signs()` restyles the builder's Label3D signs (GRILL, FRYER, SAUTÉ, COLD PREP, PASS) so they
read at 360x800: the HUD's display face (Baloo 2 ExtraBold), size 44 -> 56 (still inside each board), warm cream text
with a dark outline. Same nodes, positions and boards; draw count unchanged. Render: `station_signs_before_after.png`.

## Close review: restaurant front and apartment furniture (batch 6b)
`art_shots.gd -- <out> <tag> close` adds four close review cameras (both booth rows, the couch, the bed), capture-only.
`close_review_restaurant_apartment.png` compares 0812ec70 with the current art. Booth vinyl, table grain, couch cushions
and the bed read well up close. The flattest thing left is the dining-room window glass (plain blue-grey panes). That's
marginal, so it's left as it is under the "fix only what's clearly weak" rule. No art change in this step.

## High contrast shows the food (batch 7)
A check of the packaged APK (#245 a97bce69) found that high contrast drew the old placeholder shapes. The food art was
skipped whenever `hc` was on. Now, in high contrast:
- Tiles (pass, salad pans) show the food on a black tile with a 3 px white frame (`Food.hc_tile`). Labels, gold
  ticket highlight and white outlines are unchanged.
- Plate, bowl, prep tubs and the drag ghost draw the food too.
- Each sprite uses an `<id>_hc.png` copy with a white halo around its silhouette (`make_food.py`), so dark food and the
  black ink outline still separate from black.
Contrast: halo and frame vs black 21:1. Label text white on #333 12.6:1 (unchanged). The old high-contrast shapes were
3.5:1. The normal-contrast look is unchanged. Renders: `high_contrast_food_before_after.png` (390x844) and
`high_contrast_food_{844x390,360x800}.png`.

## Pass bell and plate (batch 8, after Blitzo's 8.5 review)
- The BELL label sits in its own strip under the bell, with the text shrunk to fit narrow landscape columns. Before,
  it was drawn over the bell's base and got clipped.
- In high contrast the bell has a gold dome with a black outline and a white base with a black outline, and the plate
  has bold black rim rings.
- The bell's tap area (`bell_rect`) is unchanged. Render: `pass_bell_plate_hc_before_after.png`.

## Pre-baked textures
`kitchen_dress.gd` used to build its five textures pixel by pixel when the kitchen loaded (about 110 ms on a desktop,
more on a phone). They are now baked to `art/kitchen_tex/*.png`, each with a minimal `.import` that turns mipmaps on.
`prepare_full_day.sh` stages them as `res://wrr_tex/`, and loading takes about 29 ms including script load.
If a PNG is missing, `kitchen_dress.gd` builds the same image itself, so the look never depends on the bake.
To re-bake after changing a texture: `godot --headless --path <staged> --script bake_textures.gd -- <repo>/tools/after_work/full_day/art/kitchen_tex`
(`bake_textures.gd` is excluded from both exports). Then keep the `.import` files as they are.

## Restaurant front (batch 3)
Also in `kitchen_dress.gd`, same in-place rules: diner booth vinyl (creases, wear, glossy patchy sheen) and varnished
wood grain on the shared wood material (booth tables, boards). Kitchen draws 57 / primitives 64503 unchanged.

## Apartment couch and bed (batch 4)
`apartment_dress.gd` runs once after the staged `apartment_preview.gd` builds the room (one asserted line patched into
the disposable copy). Visual mesh only, approved by the lead Dec 1: `Couch` and `PreviewBed` keep their node, transform,
material (and the room tint) and colliders, and is still one vertex-coloured surface. The couch mesh stays inside
its old bounds. The bed is about 1 cm wider per side than the old box and now reaches the floor
(AABB P(-3.635, 0, 0.92) S(1.27, 1.1, 1.56) vs P(-3.625, 0.03, 0.92) S(1.25, 1.07, 1.56)); no collider is involved. Couch: legs, piped seat cushions, tufted leaning back cushions, rolled arms. Bed: slatted headboard, frame,
footboard, two pillows, plaid quilt with the sheet turned down. Apartment draws 46 before and after (+0);
primitives 28533 -> 30693. The worn throw and rug edging still sit where they did.

## Evidence
`art_shots.gd` (staged with the other full-day scripts, excluded from both exports) renders the same views in any staged project:
```sh
bash tools/after_work/prepare_full_day.sh /abs/new/dir && godot --headless --path /abs/new/dir --import
xvfb-run -a godot --path /abs/new/dir --rendering-driver opengl3 --audio-driver Dummy --resolution 390x844 --script art_shots.gd -- /out after
```
Before/after sheets (390x844, 844x390, 360x800), `kitchen_before_after.png`, `kitchen_zoom_before_after.png`, `restaurant_front_before_after.png`, `apartment_before_after.png`, `apartment_zoom_before_after.png` and the Gemini sheet: `docs/renders/wrr_art/`.

## WRR-ART-002 (Duff's phone check, Dec 2): food that reads, kitchen equipment, home pass
Branch `art/wrr-art-002` off frozen #245 head e1f96ac; integrates only after Blitzo's e1f96ac review.
- **Tomato and cheddar.** Duff: both still unrecognizable. `make_food.py` now draws a whole tomato (green calyx, lobes)
  with two seeded slices and diced chunks, and a cheddar block (rind, crumbly pits) with thick curled shreds. Bowls and
  prep tubs scatter `<id>_bits` pieces (`Food.piece`) instead of shrinking the hero sprite, so a salad never gets whole
  tomatoes. High contrast gets the same art on the halo copies. Renders: `docs/renders/wrr_art/art002/food_*`.
- **Kitchen equipment** (`kitchen_dress.gd` `equipment_detail()`): dish sink (rim, drain, splash guard, gooseneck,
  wrist handles, pre-rinse sprayer with spring), cold prep (over-shelf of labelled deli quarts and bottles, wrap box,
  ticket rail with tickets, scored board, knife, side towel), rear-wall shelving (wire deck and lips, wall brackets,
  uprights, lidded tubs with date tape, sheet pans, cans). Fixed world spots, so `day_scene.gd` and the pinned builder
  don't change. No colliders, lights or floor objects. Cylinders 12-sided.
- **Home** (`apartment_dress.gd`, same mesh-swap rule as the couch/bed): kitchenette with painted doors, inset panels,
  worn edges, brass knobs, drawers, an oven door with a tea towel, cooktop with grates and a kettle, tiled backsplash,
  under-cabinet light, crown, split fridge with a cereal box; crib with turned posts, finials, rounded rails, a printed
  sheet, stitched blanket and a teddy with ears; floor lamp with a weighted base, knuckle, rims and pull chain; a clamp
  reading light on the bed's headboard. Node names, transforms, materials and colliders unchanged.
- **Cost** (`audit_day.gd`, 844x390, llvmpipe, interleaved runs): kitchen draws 70 -> 76 (+1 per material), primitives
  67021 -> 71257; apartment draws 46 -> 46, primitives 30741 -> 36245. Kitchen mean 43.7-48.4 ms before vs 47.2-47.3 ms
  after: inside this box's noise. Not a phone benchmark.
- Capture: `food_shots.gd` (salad + prep tubs, normal and high contrast) and new close views in `art_shots.gd`; both
  excluded from the exports. Sheets: `docs/renders/wrr_art/art002/`.
- **Dressing and fryer (Duff's Contrast screenshots, Vig 17:31).** The bowl's dressing was a hard geometric spiral.
  `salad_station.gd` `draw_dressing()` now pours three uneven passes that thin and pool, with a wet sheen: ranch creamy
  with herb flecks, vinaigrette a thin translucent balsamic with olive-oil beads. High contrast keeps the real colour on
  a black outline. `fryer_station.gd`: high contrast keeps the fries' colour with a black outline per baton (grey read
  as wood); the basket gets a rolled rim, corner rods, skids, a front hook and old-oil spots. Draw-only; touch geometry
  and `basket_rect` unchanged. Sheet: `docs/renders/wrr_art/art002/dressing_fryer_before_after_390x844.png`.
- **Not fixed: grey patty in high contrast.** `grill_station.gd:635` greyscales the patty in high contrast, and that file
  is held byte-identical to dfcc670 by the CI grill gate. Fixing it needs the lead's OK to change the gate (one line:
  keep the browned hue, add a dark rim).
