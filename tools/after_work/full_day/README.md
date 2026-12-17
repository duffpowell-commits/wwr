# WRR isolated full-day preview

Local branch `preview/full-day-loop`, base `31961a9` (verified walkable apartment polish). No production merge, push, publishing, signing or save changes.

## Recovered source and scope

- Apartment commits `325bdd4` (evening), `6b2041e` (walkable), `31961a9` (polished debug candidate), tested patches and handoff recovered and checked before coding. The owner authorized fallback because the separate playable first-shift patch was unavailable in all visible worktrees, refs and shared artifacts. We did not claim it was recovered.
- Kitchen source and visual-test handoff recovered from PR #233 `24499b58f2af8e1834f660cd9e18e63fcd69b069` (visual-only). The staging helper copies that exact kitchen builder, disables duplicate idle cast and idle particles only in its disposable copy, preserves five station transforms and adds physical preview colliders and a small dish sink using the existing material/geometry conventions. The original branch remains unchanged.
- `OWNER-CONFIRMATION.md` is Duff's report that branding/save compatibility were verified; this is separate from automated evidence. Not evidence of a physical test of this full-day build.

## Playable route and state

Wake at 7 AM, use bed/get ready, walk to the front door, choose bus plus scheduled wait to 11:45 clock-in. The kitchen uses the existing immersive art, canonical Duff rig, and recovered Line Cook apron/shoe material preview. Walk to cold prep (lineup/FIFO), dish sink (wash/rinse/sanitize), grill, fryer, cold orders, and pass. Each location has a contextual confirmation with time/cost, not a permanent grid. Dinner is a compressed, fixed Grade A fixture: the six station actions create the eight canonical `Shift.FULL` station records, with scores .86, using `Shift.grade_for`, `Shift.compute_pay`, `Daily.shift_pay` and `Shift.ENERGY_COST`. This is not the missing playable first-shift minigame candidate and it does not claim live variable minigame scoring. Closing applies cash/fatigue/rapport once; $8→$80, energy 58→38, rapport 50→45. The existing apartment fixture has no shift meal refill; no change to production Shift behavior. The return bus takes 15 minutes and arrives at 6 PM. Evening uses the unchanged `evening.gd` actions, obligations, continuous clock, recovery formula, and save/replay. Bed or 9 PM transitions to the morning journal. Daytime is scheduled by completed actions, not a second continuous simulation; travel is a contextual transition, not a walkable neighborhood commute.

The full-day adapter extends the verified evening class, records ordered daytime and evening actions/time, and uses its inherited `SaveGame` history replay. Explicit paths only: `user://full_day_preview.json` and `user://full_day_preview_test.json`, in the dedicated `WRR Full Day Preview` app data directory. Opening starts before pay; reloading reconstructs the entire sequence, never adds pay to loaded cash. Close twice and out-of-order actions are rejected. Original `Shift`, `Life`, `Daily`, `SaveGame`, `evening.gd`, root/porch projects and canonical model textures/UVs remain byte-identical. The 3D apartment script gained only a virtual spot lookup; the existing preview's default map stays the same.

## Reproduce

From the branch root, first ensure the pinned kitchen commit is available (`git fetch origin refs/pull/233/head` if needed). Use a fresh destination:

```sh
bash tools/after_work/prepare_full_day.sh /absolute/new/full-day-project
godot --headless --path /absolute/new/full-day-project --import
godot --path /absolute/new/full-day-project
```

Tests:

```sh
godot --headless --path . --script tools/after_work/test_full_day.gd
godot --headless --path . --script tools/after_work/test_loop.gd
bash tools/test.sh
godot --headless --path spike_full3d --script smoke.gd
godot --headless --path /absolute/new/full-day-project --resolution 844x390 --script test_day_scene.gd
godot --path /absolute/new/full-day-project --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script test_day_scene.gd -- /absolute/capture-directory
```

The full-day scene test uses real injected touch joystick navigation and native confirm buttons, runs two entire days, reloads the second after prep, close and eat, and compares full state and room position. It holds the evening's ambient clock slow for equivalent routes; a separate model comparison includes elapsed minutes and fractional save time. Existing evening tests also verify time-limits/affordability, legacy saves and automatic morning transitions. Existing root and porch tests were run after imports.

## Verified results

- New model: 76 PASS, including uninterrupted/resumed comparison after every action, timed parity, rejecting early or duplicate pay, reset and isolated-path guard.
- Existing evening parity: 36 PASS.
- Headless full-day touch/navigation: 126 PASS.
- Actual mobile-sized graphical integration: 146 PASS at 844×390 and 915×412, complete uninterrupted and interrupted days equivalent. Final morning cash $2, Energy 97, Rapport 45, shoe bill paid, laundry unresolved, Day 8. All commands exit 0. Existing root/porch resource shutdown warnings remain; no script errors in final logs.
- Root regression: 609 PASS. Porch regression: 159 PASS.
- Software OpenGL llvmpipe 60-frame benchmark, 844×390: apartment 17.35 ms mean / 44 draws; kitchen 34.66 ms mean / 67 draws. Kitchen remains the heavier scene; no claimed physical Android FPS.
- Actual game-window captures include wake/ready, travel, kitchen arrival, prep, wash, grill, fryer, cold orders, pass, close, return, evening decisions, morning journal, replay, wide wake. A separate actual engine inspection angle documents the Line Cook apron and existing mapped tattoos. Hair is still original rather than tied, apron is preview cloth and may clip in movement. Kitchen top station signs partly overlap the HUD and the pass/booths may obscure the character. Steel is stylized and brighter than desired. No production visual acceptance inferred.

## Android candidate

`WRR Full Day Preview`, `com.duffpowell.duffquest.fulldaypreview`, version 1 / 0.1.0-debug, arm64-v8a, min SDK 24, target 36. Exported with matching Godot 4.7.2 debug template, signed with the **existing separate preview debug key**, not production signing. Same provider-authority exporter correction as prior preview; both provider authorities are unique to this package. Verified v2/v3 signature, ZIP integrity, 16 KiB alignment, launcher alias and compiled scene/custom data name. Phone not connected, so actual Android install/startup/touch/FPS are still S26 owner gates.

```sh
godot --headless --path /absolute/new/full-day-project --export-debug Android /absolute/full-day-unsigned.apk
# WRR_PREVIEW_DEBUG_PASSWORD supplied separately, use only dedicated preview debug key:
bash tools/after_work/sign_preview.sh <sdk-build-tools> <unsigned.apk> <preview-debug-keystore> <new-signed.apk>
```

Current signing helpers on this branch refuse packages other than the full-day ID. The private key is not in the repository or review archive. Production 2D, signing, URLs and existing saves are untouched. No merge or publication.

## S26 polish follow-up (Nov 29)

Based on PR #236 `56d56d97f2d14f34b885e2a22e82ecba80aa436d`, not a rebuilt prototype. Main fetched at `e91f1ee148e7ea3dd47d68967e3539e01af29d7c`; four approved launcher PNGs are staged directly from PR #239 `2f0df832b92bf51ff59286dc851ee9f8051240b9`, never applied to the root or porch export. Fetch both pinned source commits before staging. The full-day package, signing certificate, title, canonical rig/UVs and isolated save namespace remain unchanged.

Portrait adapts the canvas and follows Duff; landscape camera clears station signs and foreground cover. Contextual prompt replaces overlapping world labels. Controls are separated, pause checkpoints and freezes the preview, large/high-contrast text is session-local, and the morning journal scrolls while Replay stays visible. Apron clearance is increased without changing the canonical mesh; the baked single-mesh hair cannot be independently re-rigged here. Static sink meshes are batched, empty kitchen processing is disabled, and a stationary camera no longer recalculates its transform each physics frame. No artwork resolution reduction.

Run `test_day_scene.gd` on rendered 360x800, 390x844 and 844x390 viewports; it includes touch, pause, contrast/large text, two complete days, reload after prep/close/eat and replay. `audit_day.gd -- /capture/directory` separately captures and profiles 120 warmed frames in each room. CI uploads render evidence without running the production export job on `preview/full-day-s26-polish`. Desktop software rendering is not a physical S26 benchmark. Owner device acceptance, including animation clipping and frame pacing, remains outstanding. No merge, release or itch change.

## Walk and apron follow-up (Nov 30)

Isolated branch `preview/full-day-walk-apron` begins at verified `41d56f5855cb80b06689c2192416d2ab5517ca18` (PR #240 source, not its later workflow-only head). The exact source tree `3878336866ee8d8dbc531d06c15a4a6fe066dab3` was verified locally against GitHub. Duff reports smooth S26 fresh-install completion of the whole day, rotations and pause/resume. His remaining feedback was the slow-running appearance and apron deformation.

At full input the old rig chose running at 0.538× speed; its measured walking speed is 1.280 m/s and running speed 4.833 m/s. Full-day alone now selects the approved walking cycle, scales playback to measured real ground speed and blends to idle with a small hysteresis band. Movement velocity, collision, controls, clock and state are unchanged. The apron is one skinned mesh with normalized hip, lower spine and upper-leg weights, fitted to Duff's measured waist and thighs. The original body mesh, texture/UVs, clips, hair and tattoos are unchanged. No cloth simulation or new render material pass.

Verification: `test_motion.gd` reproduced the speed and unskinned-apron failures on the source (4 failures), then passed after the fix. Local engine capture uses `capture_motion.gd` on both versions, scripted full/half-stick movement, stop and pause/resume. The full-day functional suite includes save/reload after prep, close and eat and compares final uninterrupted/resumed state. Local engine outputs are review evidence, not a physical device performance or absolute clipping guarantee. CI runs the existing three viewport regressions and captures before/after motion footage; it packages only `com.duffpowell.duffquest.fulldaypreview.walkaprontest` with a disposable test key, verifies signature/ZIP/alignment/badging and uploads a seven-day artifact with source SHA and checksum. No release, shared preview overwrite, merge, production signing or old-save upgrade claim. Fresh install required; the follow-up S26 visual/performance acceptance remains outstanding.

## Dish pit minigame follow-up (Nov 30)

Isolated branch `ccr-47c2c211-847imp`, begins at Duff's phone-approved walk/apron candidate `775a5f6a2ab47d47d7ffd1df83be1eefbfa80104` (PR #241). Only the dish-sink station changed. Walk cycle, apron, movement speed (2.6 m/s), kitchen art, schedule, pay, energy, rapport and every other station are untouched.

**What it is.** Confirming the dish sink now opens a short dish pit instead of finishing instantly: three plates, each scrub → rinse → rack.
- Scrub: drag back and forth across the grime (ketchup smear, grease ring, baked-on cheese with two stubborn spots). Grime fades under the brush, suds appear, a sparkle when it's clean.
- Rinse: drag the plate under the running tap; the stream splashes on it and washes the suds off.
- Rack: drag it onto the drying rack; a soft clink, and the rack fills up.
- Accessible alternative: one big full-width button does a fixed share of the current step (4 taps scrub, 3 rinse, 1 rack; 24 taps total). Keyboard E/Space does the same. Large text and high contrast from the pause menu reach the sink too.
- Feedback is procedural (no assets, nothing paid): drawn steel basin, faucet, dishwater foam, sponge, wire rack; running-tap loop (louder while rinsing), scrub squeak, rack clink, all quiet.
- Pace: a brisk scripted player with no hesitation finishes in about 21 s after opening the sink (`capture_sink.gd` prints `SINK_PACED_SECONDS`); a real player should land in the 20–40 s window.

**Reward and safety rules (decisions).**
- The existing `wash` action is still the only reward (+45 min, the `prep` station record). It's applied in exactly one place, when the third plate is racked, via the unchanged `Day.choose("wash")`. Phase and choose guards make any repeat a no-op.
- Interim progress is whole racked plates only (`wash_racked`), capped at 2 of 3, so a save can never complete or skip the task. Saved in the same isolated preview save, only while the phase is `wash`. Tampered, junk or out-of-phase counts are clamped or ignored; a rejected save keeps the live run's progress. Older saves without the field load as 0.
- Step away (top-right, away from the joystick thumb zone) closes with no reward. The plate in hand is kept for the session. A cold restart keeps racked plates and redoes the half-done one.
- Pause, the Android background notification and Escape freeze and hide the sink and checkpoint. Resume continues the same plate. While it's open the joystick can't move Duff and the clock doesn't run (daytime is already action-scheduled).
- Rotating mid-plate re-lays out the sink and keeps progress.

**Tests.**
- Root model `test_full_day.gd`: 14 new rule checks (record/cap/save/resume/tamper/out-of-phase/reject/once/reset).
- New `test_dish_sink.gd`, real injected `InputEventScreenTouch`/`ScreenDrag` through the GUI: completion by drag and by taps, cancel, pause, background, cold resume, rotation, layout and touch-size checks in portrait and landscape, and repeat-completion no-ops.
- `test_day_scene.gd`: its full two-day route now plays the dish pit with real taps at the wash stop. Uninterrupted and resumed day parity is still checked.
- `bench_sink.gd`: perf (same method as `audit_day.gd`). `capture_sink.gd`: footage.

CI adds the sink test at 360×800, 390×844 and 844×390, records portrait and landscape dish-pit footage, and on this branch only packages `com.duffpowell.duffquest.fulldaypreview.dishpittest` ("WRR Full Day Dish Pit Test"). It uses a disposable signing key and its own app-data folder, so it installs beside the earlier previews without overwriting them. No production export, release, itch or pages. Not upgrade-compatible.

**Local verification (Nov 30, Godot 4.7.2, this sandbox).**
- Root: `tools/test.sh` 609 PASS / ALL PASS. `test_full_day` 96 (82 + 14 new). `test_loop` 36. `test_ui` 19. Porch smoke 159.
- Staged project, headless 844×390: `test_3d` 66, `test_motion` 11, `test_day_scene` 143 (139 + 4 sink), `test_dish_sink` 39.
- Rendered (xvfb, opengl3) at 360×800, 390×844 and 844×390: `test_day_scene` 322 each, including uninterrupted vs resumed day identical. `test_dish_sink` 64 each. All exit 0.
- Footage: `docs/renders/full-day-preview/dish-pit/{landscape,portrait}.mp4`, actual engine recording. Video only, because the sandbox audio driver is a dummy. Stills are in the same folder.
- Perf (llvmpipe software GL, 844×390, 120 warmed frames, sequential runs). The kitchen and apartment are unchanged against `775a5f6`: same draws (57 / 46) and primitives (64,503 / 28,533), and kitchen mean 37.2–37.5 ms vs 38.6–38.7 ms baseline (noise). Standing at the sink adds the small sink geometry: 60 draws, about 36–38 ms. With the dish pit open and animating it's 80 draws, +628 primitives, about 40–42 ms mean and p95 47–51 ms. Small circles are batched into one triangle array per layer (it was 201 draws before batching). Portrait: 30.6 → 34 ms. The extra ~4 ms is mostly software fill of the full-screen panel, so a desktop CPU rasterizer is not an S26 number. Physical S26 frame pacing is still Duff's check.
- Not claimed: physical device install, touch feel, audio levels on the phone, old-save upgrade.

## Dish pit visual polish (Nov 30)

Branch `preview/full-day-dish-pit-polish`, starts at dish-pit PR #242 head `082f5c6b6bcef838b3f090b8d2397f9a997e5bc6`. Duff likes the gameplay, so this pass is visual only, and only on the dish-pit screen. The next station hasn't been started.

**What changed (in `dish_sink.gd` `_draw` and helpers):**
- **Steel:** brushed, worn steel rim, plus a darker bowl stretched along the grain. Back-wall shading, a lit lip, a rusty waterline, rust freckles, scuffs, and a chrome-ringed drain with a cross.
- **Faucet and water:** chrome pipe with shadow and highlight, a red kitchen handle with a brass collar. The running water has flowing highlights and a splash ring. The grey dishwater has a gradient, drifting grease sheen, wobbling foam and a ripple line.
- **Ceramic plate:** glazed rim, recessed well, red diner stripe, a chipped rim, hairline crazing, and a glaze reflection that slides with the plate and brightens under the tap.
- **Food grime, one look per plate:** glossy ketchup smears, a congealed grease ring with an oily sheen, and crusted cheese with char specks.
- **Sponge:** textured, with porous foam, a worn green scour pad and a greasy corner. It sits on the rim, follows the finger while scrubbing and squishes as it moves. Accessible taps make it hop around the plate.
- **Feedback:** suds wobble and pop, and slide off under the tap. Food flakes fly while scrubbing. Water sheets over the plate when rinsing. Racked plates drop in with a bounce, show the red stripe edge-on and drip into a rubber tray. A fading tag reads "+1 CLEAN-ISH", "+1 HEALTH CODE ADJACENT" or "+1 GOOD ENOUGH FOR THE LINE".
- **High contrast:** black and white steel, white plate and rack outlines, yellow accents.

**Reusable palette: `station_palette.gd`.** It holds the approved kitchen material colours from `kitchen_preview.gd` @ `24499b58` (steel, dark, ivory, red, wood, green, chrome, rubber, brass, amber, toast, patty, towel), the preview HUD colours, and derived station tones and food colours. It also has `hc()` for the high-contrast swap and two cached procedural textures: `brushed_steel()` (the kitchen `weather()` recipe) and `sponge()`. Later stations should take colours and textures from here rather than adding new hues.

**Assets.** Foxboard's shared library was checked (140 items). It has no sink, plate, sponge, rack, suds or water art, and its kitchen items are 3D Meshy thumbnails that don't fit a 2D station. Everything here is procedural: no new asset files, no paid tools.

**Unchanged, and how it's checked:**
- Touch geometry and tuning: `dump_sink_geometry.gd` prints the plate, stream, rack, buttons and every tuning constant. Output is identical to `082f5c6b` at 360×800, 390×844 and 844×390, and CI fails if it differs.
- Input code, timing, rewards, save/resume, walk/apron and every other station.
- Visual-only state uses its own RNG, so the gameplay RNG sequence is untouched.

**Local verification (Dec 1, Godot 4.7.2).**
- Root: `tools/test.sh` 609 / ALL PASS. `test_full_day` 96. `test_loop` 36. `test_ui` 19. Porch smoke 159.
- Staged headless: `test_3d` 66, `test_motion` 11, `test_day_scene` 143, `test_dish_sink` 42 (39 + 3 visual-feedback checks).
- Rendered at 360×800, 390×844 and 844×390: `test_day_scene` 322 each. That covers the full two-day route with the sink played by taps, pause, high contrast and large text, and uninterrupted vs resumed day identical. `test_dish_sink` 67 each, covering drag and tap, Step away, pause, background, cold resume, rotation, high contrast and touch sizes. All exit 0.
- Paced footage still finishes in 21.5 s landscape and 21.1 s portrait, the same as before (`phase=grill washes=1`).
- Before/after engine renders: `docs/renders/full-day-preview/dish-pit-polish/` (BEFORE = `082f5c6b`, AFTER = this branch; scrub, rinse, racked, high contrast and rotated, portrait and landscape) plus after-footage in both orientations. Before-footage is `docs/renders/full-day-preview/dish-pit/`.
- Perf (llvmpipe, 120 warmed frames, two sequential rounds):
  - Sink open: draws drop 80 → 74 in landscape and 67 → 61 in portrait, since more shapes now share one batch. Primitives are +~700, and mean frame time is 39.8–41.5 ms vs 39.8–40.9 ms before (portrait 33.3–34.1 vs 33.8–35.4), which is noise.
  - Kitchen and apartment: draws and primitives are identical to before. This is a desktop software renderer, not an S26 number.

## Grill minigame (Dec 1)

Branch `ccr-27ed726e-asiij3`, starts at dish-pit polish PR #243 head `160254671e31c34fb68ee84541fc993d99df007b` after its CI passed (test, gitleaks, gate, lock, rule-lock and the dish-polish APK job all green; fresh-eyes still pending there). Only the grill station changed. Movement, walk/apron, the dish pit (`dish_sink.gd` byte-identical, touch geometry identical), pay, energy, rapport, save and day order are untouched, and so is every other station.

**What it is.** Confirming the grill now opens a short grill station instead of finishing instantly: two patties, each place → watch the meter → flip → plate.
- Place: drag the raw patty from the sheet pan onto the grate. Dropped anywhere else, it slides back.
- Meter: one big bar over the grill. RAW (dark red), then the gold band (labelled FLIP on side 1, PLATE on side 2), then a hatched char zone. A white pointer rides it; it turns gold, the band flashes and a soft bell rings the moment the band opens. The patty's crust browns in from the edge as it cooks, juice beads up on the raw top just before flip time, and it gets a gold ring while it's ready.
- Flip: tap the patty. Side 1's sear shows as grill marks after the flip.
- Plate: drag it onto the bun on the plate; a clink, a little hop and a fading "+1 ON THE PASS" / "+1 CHEF NODDED, PROBABLY".
- Misses (deliberate or not) are forgiving and never touch the reward: an early flip or early plate buzzes, shakes and says so ("Still raw." / "Pink in the middle. Back on the grate."), and the patty stays on. Leave it past the char zone and it burns: it's tossed and a fresh patty waits on the pan. Flipping inside the char zone still works ("Crispy edges. Chef calls that flavor.").
- Forgiving tap-only alternative: the full-width button places, flips and plates. Tapped early, the flip/plate is held ("Flip held for the band") and fires the instant the band opens, so it's one tap per step, no timing and no dragging (3 taps a patty). Keyboard E/Space does the same. Large text and high contrast from the pause menu reach the grill (black and white steel, yellow band, hatched char zone, grey-scale patty with a white outline).
- Feedback is procedural (no assets, nothing paid): worn brushed-steel housing, cast-iron bars with lit tops and ember-lit undersides, a flickering fire bed and embers, rising smoke, grease spits; sizzle loop (louder as it cooks), flip thwap, band bell, miss buzz, plate clink, all quiet. Colours and textures come from `station_palette.gd`; two derived tones were added there (`RAW_MEAT`, `EMBER`), nothing else in the palette changed.
- Pace: side 1 burns at 10 s and side 2 at 8.5 s, the band is 60–85 % of each. `capture_grill.gd` (patty 1 by drag with one early-flip miss and ~0.4 s reactions, patty 2 by the button) prints `GRILL_PACED_SECONDS`; it lands in the 20–40 s window.

**Reward and safety rules (same as the dish pit).**
- The existing `grill` action is still the only reward (+60 min, the `temp` station record). It's applied in exactly one place, when the second patty is plated, via the unchanged `Day.choose("grill")`. Phase and choose guards make any repeat a no-op.
- Interim progress is whole plated patties only (`grill_plated`), capped at 1 of 2, saved in the same isolated preview save only while the phase is `grill`. Tampered, junk or out-of-phase counts are clamped or ignored; a rejected save keeps the live run's progress; older saves without the field load as 0.
- Step away (top-right) closes with no reward. The patty in play is kept for the session and doesn't cook while the grill is closed. A cold restart keeps plated patties and starts a fresh one.
- Pause, the Android background notification and Escape freeze and hide the grill (the meter stops) and checkpoint. While it's open the joystick can't move Duff and the clock doesn't run.
- Rotating mid-patty re-lays out the grill from the patty's stage and keeps progress.

**Tests.**
- Root model `test_full_day.gd`: 13 new grill rule checks (record/cap/save/resume/tamper/junk/out-of-phase/reject/once/reset).
- New `test_grill.gd`, real injected `InputEventScreenTouch`/`ScreenDrag` through the GUI: completion by drag + patty tap and by the button alone, deliberate misses (off-grill drop, early flip, early plate, burn), cancel, pause, background, cold resume, rotation, layout, touch sizes, meter size and repeat-completion no-ops.
- `test_day_scene.gd`: the full two-day route now plays the grill with real taps at the grill stop; uninterrupted vs resumed day parity is still checked.
- `bench_grill.gd`: perf (same method as `bench_sink.gd`). `capture_grill.gd`: footage.

CI runs `test_grill.gd` headless and rendered at 360×800, 390×844 and 844×390 on every branch that stages the preview. On this branch only it also checks `dish_sink.gd` is byte-identical to `16025467` and its touch geometry dump is identical at all three sizes, records portrait and landscape grill footage plus a perf bench, and packages only `com.duffpowell.duffquest.fulldaypreview.grilltest` ("WRR Full Day Grill Test") with a disposable signing key and its own app data, so it installs beside the earlier previews without overwriting them. No production export, release, itch or pages. Not upgrade-compatible.

## Grill visual polish (Dec 1)

Same branch as the grill (`ccr-27ed726e-asiij3`, PR #244), on top of the reviewed grill head `fb867e29`. This is a visual-only pass on the grill screen. Gameplay, timing, the gold band, touch targets, accessibility, rewards and saves are unchanged.

**What changed (in `grill_station.gd` draw code and `station_palette.gd`):**
- **Patties:** each has an irregular hand-pressed outline, fixed per patty. They carry ground-beef grain from a baked 96×96 luminance texture, `P.ground_beef()`, which is multiplied by the doneness colour so one tiny texture covers raw, browned and seared meat. There's a visible side wall, and the crust browns in from the edge as the meter climbs. The browning ramp is built from palette tones: raw pink, then golden toast-brown, then deep patty brown, then char. Char flecks appear once the crust sets. Juice beads pool on the raw top just before flip time.
- **Grill marks:** four tapered, slightly wavy strokes running along the bars, broken in places, darker the longer side 1 sat.
- **Grate:** worn cast-iron bars from a baked 128×16 texture, `P.cast_iron()`, with pits and rust freckles. The middle of each bar is worn brighter, a highlight runs along the seasoned top, and the undersides catch the ember glow. There are grease beads with a pin of light, a flickering fire bed with embers, and a warm heat reflection on the housing lip.
- **Steam:** at most 10–14 soft drifting wisps, a little busier as it cooks, with a small puff when the flipped patty lands. It replaces the old smoke discs, which washed out the patty.
- **Flip:** a worn steel spatula slides under the patty, which lifts, turns edge-on and lands on the seared face with a slight squash. The shadow stays on the grate. The old face shows for the first half of the flip. It runs 0.45 s and is visual only. The state changes on the tap exactly as before.
- **Plating:** the waiting raw patties sit on butcher paper. A plated patty sits on a toasted bun heel with a ruffle of lettuce, the seared face, grill marks and a juice glisten.
- **High contrast:** grey-scale grain, white outlines and white sear marks. The yellow band and hatched char zone are unchanged.
- **Assets:** Foxboard's game-art outputs were checked. Its grill (`rush-st-grill`) is a flat-top griddle, and its burger (`rush-dish-burger`) is a stacked cheeseburger. Both are bold flat-vector three-quarter icons that don't fit a top-down grate, so everything here is procedural: two small textures baked once and cached, no new asset files, no paid tools. `P.ground_beef()` and `P.cast_iron()` are shared, so the fryer can reuse them.

**Unchanged, and how it's checked:**
- `dump_grill_geometry.gd` prints the meter, tray, grate, plate, patty spots, buttons, radius, the patty hit test and every timing constant. Its output is identical to `fb867e29` at 360×800, 390×844 and 844×390, and CI fails if it differs.
- Paced footage still finishes in 26.6 s landscape and 26.3 s portrait (`phase=fryer grills=1`), the same as before.
- Visual-only state uses the separate `vfx` RNG. Nothing gameplay reads was touched.

**Local verification (Dec 1, Godot 4.7.2):**
- Rendered at all three sizes: `test_grill` 81 each, before and after. `test_dish_sink` 67 each. `test_day_scene` 327 each, with uninterrupted vs resumed day identical.
- Headless: `test_3d` 66, `test_motion` 11, `test_dish_sink` 42, `test_grill` 50, `test_day_scene` 147.
- Model: `test_full_day` 109, `test_loop` 36, `test_ui` 12. Root `tools/test.sh` ALL PASS. Porch smoke 159.
- Before/after engine stills for side 1, band, side 2, plated, high contrast with large text, and rotated, at all three sizes, plus comparison sheets, a flip sequence and after-footage, are in `docs/renders/full-day-preview/grill-polish/`.
- Perf (llvmpipe, 120 warmed frames, two rounds): with the grill open, draws go 65 → 71 in portrait and 78 → 84 in landscape, about +530 primitives. Mean frame time is +0.4–1.5 ms in portrait and +2.7–3.7 ms in landscape. The kitchen-only frames, which are unchanged, swing up to 2.7 ms between rounds on this software renderer. This is not an S26 number.

CI renders the same before/after comparison and diffs the grill geometry on this branch. It packages **`com.duffpowell.duffquest.fulldaypreview.grillpolishtest`** ("WRR Full Day Grill Polish Test") with a disposable key, so it installs beside the first grill test. No production export, release, itch or pages.
