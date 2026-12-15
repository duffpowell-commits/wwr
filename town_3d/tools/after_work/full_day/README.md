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

## Fryer minigame (Dec 1)

Branch `ccr-c3daa19f-39sgdn` (PR #245), stacked on grill-polish PR #244 at its exact head `dfcc670498fad35e8ad054babca4abef369b698c` (Duff's fryer brief, Dec 1). Only the fryer station changed. `dish_sink.gd` and `grill_station.gd` are byte-identical to `dfcc670`, and their touch-geometry dumps are identical at 360×800, 390×844 and 844×390. Movement, walk/apron, pay, energy, rapport, day order and every other station are untouched.

**What it is.** Confirming the fryer opens a short station instead of finishing instantly: two baskets, each lower → watch the meter → lift → drain → plate.
- Lower: drag the basket of cut fries from the rack into the oil. Dropped anywhere else, it slides back.
- Meter: PALE, then the gold LIFT band (60–85 %), then a hatched overdone zone. Bell + flash when the band opens. The oil roils hard at first and calms as the fries crisp (a real fry cook's cue).
- Lift: tap the basket. While it fries it stays hooked in the oil, so a drag can't pull it out early.
- Drain: it hangs over the oil and drips for 1.4 s (drip bar under the meter, gold when done), then drag it to the paper-lined red fry basket. Salt lands with the fries; "+1 CRISPY" / "+1 SALTED, PROBABLY".
- Misses never touch the reward: an early lift or plating while it drips buzzes, shakes and says so, and the basket stays put. Forgotten past the meter it burns, is dumped, and a fresh basket waits. Lifting in the overdone zone still works ("Extra dark...").
- Tap-only alternative: the full-width button lowers, lifts and plates. Early taps are held ("Lift held for the band", "Plate held until it drips dry"): 3 taps a basket, no timing, no dragging. E/Space too. Large text + high contrast reach it.
- Look and sound, all procedural (no assets, nothing paid): worn brushed-steel well, back wall with hanger rail and a 350°F thermostat with a pilot light, amber oil darkening with depth, meniscus, shimmer and glowing elements, foam crown and rising bubbles, drips, steam. Chunky square-cut fries on a baked `P.fry_grain()` texture, browning raw → pale → golden → deep brown → burnt with a fried sheen. The basket is drawn bigger while hooked in the well than on the rack. Bubbling loop, drop hiss, band bell, miss buzz, paper rustle. `station_palette.gd` gains `POTATO`, `OIL`, `OIL_DEEP` (derived tones) and `fry_grain()`; nothing existing there changed.
- Pace: 9 s to burnt for basket 1, 8 s for basket 2. `capture_fryer.gd` (basket 1 by drag with one early-lift miss and ~0.4 s reactions, basket 2 by the button) prints `FRYER_PACED_SECONDS`: 17.2 s landscape, 17.0 s portrait.

**Reward and safety rules (same as the dish pit and grill).**
- The existing `fryer` action is the only reward (+60 min, `pickles` + `fryer` records), applied once on the last basket via the unchanged `Day.choose("fryer")`. Repeats are no-ops.
- Interim progress is whole plated baskets (`fryer_plated`), capped at 1 of 2, saved only in the `fryer` phase. Tampered, junk or out-of-phase counts are clamped or ignored; a rejected save keeps live progress; older saves load as 0.
- Step away closes with no reward; the basket in play is kept for the session and doesn't fry while closed. Cold restart keeps plated baskets and starts a fresh one. Pause, background and Escape freeze, hide and checkpoint. Rotation re-seats the basket from its stage. A long frame is capped so a hitch can't skip the band.

**Tests.** `test_full_day.gd` +14 fryer rule checks (123 total). New `test_fryer.gd` with real injected touches: completion by drag + basket tap and by the button alone; misses (off-well drop, early lift, plate while dripping, burn); a drag can't pull the basket from the oil; cancel, pause, background, cold resume, cancelled touch, long frame, rotation, layout and touch sizes, once-only completion. `test_day_scene.gd` plays the fryer by taps on the full route. `test_grill.gd`'s last check now reads "fryer is next" (it was "next and instant"; same condition). New tests were seen failing: three deliberate breaks gave 6, 28 and 1 failures. Also `capture_fryer.gd`, `bench_fryer.gd`, `dump_fryer_geometry.gd`.

**Local verification (Dec 1, Godot 4.7.2):** root `tools/test.sh` ALL PASS; `test_full_day` 123. Staged headless: `test_3d` 66, `test_day_scene` 151, `test_motion` 11, `test_dish_sink` 42, `test_grill` 50, `test_fryer` 53. Rendered at all three sizes: `test_fryer` 87, `test_grill` 81, `test_dish_sink` 67, `test_day_scene` 332 each. Perf (llvmpipe, 120 warmed frames, not an S26 number): fryer open 85 draws / 33.8 ms portrait and 97 / 36.3 ms landscape, vs grill 71 / 33.3 ms and 84 / 35.3 ms. Stills, footage, bench and geometry: `docs/renders/full-day-preview/fryer/`.

CI runs `test_fryer.gd` headless and rendered on every branch that stages the preview. On this branch only it also diffs the sink and grill against `dfcc670`, records fryer footage and a bench, and packages only **`com.duffpowell.duffquest.fulldaypreview.fryertest`** ("WRR Full Day Fryer Test") with a disposable key and its own app data. No production export, release, itch or pages. Not upgrade-compatible.

### Review fixes on #245 (Dec 1, from Blitzo's code review of build 1337)
- **Dish pit cancelled touch:** `dish_sink.gd` `_gui_input` now treats a system-cancelled touch (gesture nav, incoming call) as letting go, never as a drop, so it can't rack a plate. The grill and fryer already did this. This is the only change to `dish_sink.gd`, and its touch-geometry dump is still identical to `dfcc670`.
- **Done card holds:** after the last plate, patty or basket, the sink, grill and fryer apply and save their reward at once, then stay up for `STATION_HOLD` (1 s) so RACK FULL, ORDER UP or FRIES UP is readable before they close (`close_station` in `day_scene.gd`). Repeat finishes during the hold are no-ops, and a reset during the hold cancels the close. `grill_station.gd` is still byte-identical to `dfcc670`.
- **New checks, seen failing on the old code first:** "cancelled touch over the rack doesn't rack the plate" and "reward lands at once and RACK FULL / ORDER UP / FRIES UP stays up a beat". The route test now taps the dish pit until the wash lands, then waits for the close.
- **Local results at all three sizes:** `test_fryer` 88, `test_grill` 82, `test_dish_sink` 70, `test_day_scene` 332. Headless: `test_dish_sink` 45, `test_grill` 51, `test_fryer` 54, `test_day_scene` 151. `test_full_day` 123, and root ALL PASS.
- **Hold is pause-aware (Blitzo, build 1341):** the 1 s hold counts down in `_physics_process` only while unpaused (`station_hold_left`), so pausing during it no longer eats the done card. The HUD refreshes as soon as the reward lands; only the close waits. Checks "pause during the hold keeps the station for after resume" and "resume shows FRIES UP again" failed on the old timer first. Rendered: `test_fryer` 90 at all three sizes; `test_grill` 82, `test_dish_sink` 70, `test_day_scene` 332 at 390×844.
- **Background during the hold (Blitzo, build 1343):** `test_grill.gd` backgrounds the app (Android focus loss) during the ORDER UP hold. The hold freezes, the reward is already in the save, and the card is back after resume. Both checks failed on `2f8df4c`'s timer. `test_grill` now has 53 checks headless and 84 rendered at each size.
- **Duff's calls applied (Dec 1, relayed via Vig's board 11:13 UTC, "Do it, knock em out"):**
  - **Early taps:** a direct tap on the patty or basket before the gold band stays a miss. It gives early feedback (buzz, shake, the EARLY line), takes no action and queues nothing, so direct play keeps its timing skill. The big button is the accessible no-timing path: early presses are held and fire when allowed. New checks "an early tap on the patty/basket itself is never queued" in `test_grill.gd` and `test_fryer.gd` fail if a direct tap ever queues (seen failing with a queueing mutant).
  - **Foreground without a tap:** the OS bringing the app back during the ORDER UP hold keeps the game paused and the hold frozen until Resume.
  - **Browser ZIP (artifact only):** CI job `full-day-fryer-web` exports the same staged preview with `web_preview_preset.cfg` (stock non-threaded web template, Compatibility) and uploads `wrr-full-day-preview-web-<sha>`: the zip, `source-commit.txt`, `HOW-TO-PLAY.txt`, `SHA256SUMS`. No Pages, itch, release, production export or signing. Local check: the export boots in headless Chromium at 390×844 with touch and 0 console errors.
  - **Grade:** proposal only, posted on #245 for Duff. Nothing changed.

## Prep minigame: FIFO stock rotation (Dec 1)

Same branch and PR as the fryer (#245, `ccr-c3daa19f-39sgdn`). This session can only push this branch, so the instant stations land here one increment at a time. Duff's order (relayed via Vig's board, Dec 1): prep, then salad, then the pass. Only the prep station is new. The other stations, the route, pay and saves are untouched.

**What it is.** Confirming Cold prep opens a short station instead of finishing instantly: two shelves of three dated deli tubs. Line each shelf up oldest-first, with the oldest at the USE FIRST end on the left, the way a real walk-in works.
- Each tub has a tape label (item) and a day dot: SAT green, SUN amber, MON red. The day and date are written on the dot, so colour is never the only cue.
- **Drag** a tub onto another slot to swap them. **Tap** one tub (it pulses gold), then another, to swap them. Tap the same tub again to un-pick it. Touch targets are the fixed slots, and a grabbed tub follows the finger from its slot even while it's still gliding after a swap.
- A green tick shows under each tub that's in its right place. When the whole shelf is right: a chime, "+1 ROTATED", 0.7 s with green outlines, then the next shelf slides in.
- **Tap-only alternative:** the big button fixes the leftmost misplaced tub, one swap per tap. There's no timing and nothing can be missed (at most 2 taps a shelf). E/Space does the same. Large text and high contrast reach it.
- No misses. Every swap is legal and the shelf just isn't done until it's in order. `swaps` is counted for the grade proposal only.
- Procedural only: brushed-steel walk-in wall, wire shelf, translucent tubs with food flecks, tape labels. Sounds: a plastic-scrape slide, a tick when a tub lands in place, a two-note chime. No assets, nothing paid.
- Pace: `capture_prep.gd` (shelf 1 by one drag and one tap-swap, shelf 2 by the button) prints `PREP_PACED_SECONDS` 7.4 landscape and 6.6 portrait.

**Rules (same as the other stations).** The existing `prep` action is the only reward (+60 min, the `quiz` record), applied once on the last shelf via the unchanged `Day.choose("prep")`, then the 1 s pause-aware hold shows FIFO DONE. Interim progress is whole shelves (`prep_done`), capped at 1 of 2 and saved only in the `prep` phase, with the same clamp/tamper/reject rules. Step away keeps the shelf for the session. A cold restart keeps finished shelves and redoes the current one. Pause, background and rotation are handled as in the other stations.

**Tests.**
- `test_full_day.gd` +13 prep rule checks (136 total).
- New `test_prep.gd`: real injected touches covering a drag back onto its own slot, drag-swap, a cancelled touch, tap-to-swap, the lined-up beat ignoring taps, shelf progress saved, joystick ignored, the button fix, Step away, reopen, pause, background, cold resume, rotation, a long frame, layout and touch sizes, once-only completion and the reward.
- `test_day_scene.gd` plays prep by taps on the full route.
- **Seen failing:** finishing on shelf 1 gave 18 FAIL. Dropping the cancelled-touch guard gave 2 FAIL, which also exposed and fixed the grab-while-gliding bug.

**Local (Godot 4.7.2):**
- Rendered: `test_prep` 67 at 360×800, 390×844 and 844×390. `test_day_scene` 337 at 390×844.
- Headless: `test_prep` 42, `test_day_scene` 155, `test_fryer` 57, `test_grill` 55, `test_dish_sink` 45, `test_3d` 66, `test_motion` 11.
- Stills and footage: `docs/renders/full-day-preview/prep/`.

CI runs `test_prep.gd` headless and rendered at all three sizes, records prep footage both orientations and adds `bench_prep` to the fryer branch's bench. The isolated fryer test APK and the browser ZIP on this branch now include prep.

## Salad minigame: cold orders from a ticket (Dec 1)

Same branch and PR (#245). This is the second of Duff's three instant-station increments (prep → salad → pass). Only the salad station is new.

**What it is.** Confirming Cold orders opens a short station instead of finishing instantly: two cold orders, each built from its thermal ticket in order (greens, then topping, then dressing).
- HOUSE SALAD is romaine, tomato and ranch. CHEF SALAD is spring mix, cheddar and vinaigrette.
- There are six labelled 1/6 pans on the rail, two per step.
- The ticket highlights the next item in gold, ticks and strikes through each one added, and the title says which step is next.
- **Tap the right bin, or drag from it into the bowl.**
  - A wrong bin buzzes, shakes and says so ("Not on the ticket."), and adds nothing.
  - A drag that misses the bowl adds nothing.
  - A system-cancelled touch adds nothing.
- Each item shows in the bowl as its own layer: leafy greens, then topping bits, then a dressing drizzle spiral. The last one lands with a small bounce.
- When the bowl is complete: a chime, "+1 HOUSE SALAD UP", a 0.7 s green rim, then the next ticket.
- **Tap-only alternative:** the big button adds the next item on the ticket ("Tap: add tomato"), so nothing can be missed and each bowl takes 3 taps. E/Space does the same. Large text and high contrast reach it.
- Procedural only: steel counter, pans with food flecks, a ticket clipped to the rail, a thud-and-rustle plop, buzz and chime.
- Pace: `capture_salad.gd` (bowl 1 with one wrong bin, a tap and a drag; bowl 2 by the button) prints `SALAD_PACED_SECONDS` 8.2 landscape and 7.9 portrait.

**Rules (same as the other stations).**
- The existing `salad` action is the only reward (+45 min, the `salad` record), applied once on the last bowl via the unchanged `Day.choose("salad")`. Then the pause-aware 1 s hold shows ORDERS UP.
- Interim progress is whole bowls (`salad_done`), capped at 1 of 2 and saved only in the `salad` phase, with the same clamp, tamper and reject rules.
- Step away keeps the bowl for the session. A cold restart keeps finished bowls and redoes the current one.
- Pause, background, rotation and a long frame are handled as elsewhere.
- `misses` is counted for the grade proposal only.

**Tests.**
- `test_full_day.gd`: +13 salad rule checks (149 total).
- New `test_salad.gd` with real injected touches. It covers a wrong bin, the right bin, a drag that misses, a cancelled touch, a drag into the bowl, the bowl-up beat ignoring taps, bowl progress saved, joystick, the button, Step away, reopen, pause, background, cold resume, rotation, a long frame, layout and touch sizes, once-only completion and the reward.
- `test_day_scene.gd` plays the salad by taps on the full route.
- **Seen failing:** accepting any bin gave 7 FAIL. Finishing after bowl 1 gave 22. No cancelled-touch guard gave 1.

**Local (Godot 4.7.2):**
- Rendered: `test_salad` 64 at 360×800, 390×844 and 844×390. `test_day_scene` 342 at 390×844.
- Headless: `test_salad` 42, `test_day_scene` 159, `test_prep` 42, `test_fryer` 57, `test_grill` 55, `test_dish_sink` 45.
- Stills and footage are in `docs/renders/full-day-preview/salad/`.

CI runs `test_salad.gd` headless and rendered at all three sizes, records salad footage and benches it. The `test` job timeout is now 70 min, since this branch renders five stations at three sizes plus footage.

## Pass minigame: plate dinner tickets and ring the bell (Dec 1)

Same branch and PR (#245). This is the last of the three instant-station increments. With it, **every kitchen station in the full day is interactive**: prep, dish pit, grill, fryer, salad and pass. Only the pass station is new here.

**What it is.** Confirming the Pass opens a short station instead of finishing instantly: two dinner tickets.
- For each ticket, plate the right sandwich, then the right garnish, from the heat-lamp shelf. Then ring the brass service bell to send it.
- TABLE 4 is a club with a pickle. TABLE 7 is a melt with slaw.
- The ticket highlights the next step in gold and ticks off each step as it's done. The bell glows when it's the next step.
- **Tap the right item, or drag it onto the plate. Then tap the bell.**
  - A wrong item buzzes and adds nothing ("Wrong plate. Table 4 will riot.").
  - Ringing the bell before the plate is complete buzzes and sends nothing ("Plate's not done.").
  - A drag that misses the plate adds nothing, and so does a system-cancelled touch. A drag can never ring the bell.
- When the bell rings: a bright bell sound, "+1 TABLE 4 SENT", the plate nudges toward the dining room with a green rim, then the next ticket comes up.
- **Tap-only alternative:** the big button does the next step ("Tap: plate pickle", "Tap: ring the bell"). Nothing can be missed, and each ticket takes 3 taps. E/Space does the same. Large text and high contrast reach it.
- **Look and sound:** all procedural. Steel pass under amber heat lamps, a plated sandwich cut on the diagonal with the filling showing, garnish at the side, and a brass bell that swings when rung.
- **Pace:** `capture_pass.gd` (ticket 1 with one wrong item, a tap, a drag and the bell; ticket 2 by the button) prints `PASS_PACED_SECONDS` 8.0 in landscape and 8.3 in portrait.

**Rules (same as the other stations).**
- The existing `pass` action is the only reward: +90 min and the `sandwich` + `garnish` records. It's applied once on the last ticket via the unchanged `Day.choose("pass")`, then SERVICE DONE holds for a pause-aware 1 s.
- Interim progress is whole sent tickets (`pass_done`), capped at 1 of 2, saved only in the `pass` phase, with the same clamp, tamper and reject rules.
- Close/pay is still the fixed Grade A fixture ($72, 8 station records). See the grade proposal on #245.

**Tests.**
- `test_full_day.gd`: +13 pass rule checks (162 total).
- New `test_pass.gd`: wrong item, empty-plate bell, right item, missed drag, cancelled touch, drag onto the plate, bell send, the sent beat ignoring taps, ticket progress saved, joystick, button, Step away, reopen, pause, background, cold resume, rotation, long frame, layout and touch sizes (bell included), once-only, reward, and clock out next.
- `test_day_scene.gd` plays the pass by taps on the full route, so the whole two-pass route test now plays **all six kitchen stations**.
- Seen failing first: bell rings early → 7 FAIL; any item accepted → 8; done after ticket 1 → 24.

**Local results (Godot 4.7.2):**

| Run | Results |
|---|---|
| Rendered, 360×800, 390×844 and 844×390 | `test_pass` 66 at each size |
| Rendered, 390×844 | `test_day_scene` 347 |
| Headless | `test_pass` 44, `test_salad` 42, `test_prep` 42, `test_fryer` 57, `test_grill` 55, `test_dish_sink` 45, `test_day_scene` 163, `test_3d` 66, `test_motion` 11 |
| Rules | `test_full_day` 162 |

Stills and footage are in `docs/renders/full-day-preview/pass/`.

**Still open for WRR-COMPLETION** (Vig's board, Dec 1):
- Blitzo's actual play of the browser ZIP.
- Two consecutive in-game days from a fresh save. `test_day_scene` plays one full day, saves and reloads at prep, close and eat, then replays it with uninterrupted vs resumed parity. It does not yet play day 2 straight after day 1.
- Duff's phone check and the fresh-eyes review on the exact head.

### Review batch after Blitzo's actual play and fresh-eyes PASS on `cdbe1b9` (Dec 1)
All of these go in one commit, so there's one CI run and one re-review.
- **Web save lost on a quick reload (Blitzo's item 1, real and confirmed).**
  - In the browser build, `user://` lives in IndexedDB and Godot flushes it asynchronously. In headless Chromium, reloading 50 ms after a save brought back the earlier state (7:00 instead of 7:30). After 4 s the save was kept.
  - Fix in `day.gd`: on web only, every save is also mirrored to `localStorage`, which writes synchronously, under `wrr_full_day:<path>`. `resume()` restores the mirror when it's newer than the file (by `saved_ms`). `reset()` clears it.
  - Re-tested on a rebuilt web export: the 50 ms reload now keeps 7:30 AM. Phone builds are unaffected (`OS.has_feature("web")` guard).
  - This predates the PR: every station's progress used the same path.
- **Salad and pass: Step away during the 0.7 s UP/SENT beat kept nothing.** The finished bowl or ticket is now kept, like prep keeps a lined-up shelf (`keep` no longer requires an unfinished round). New checks "reopening keeps the finished bowl" and "reopening keeps the sent ticket". The salad check failed on `cdbe1b9`. The pass check could not run against `cdbe1b9` (the new test uses new helpers), but the fresh-eyes re-review restored the old keep condition as a mutation and got 20 FAIL in `test_pass`.
- **Pass miss line:** "Wrong plate. Table 4 will riot." now names the ticket in hand (`wrong_lines()`), so Table 7 says Table 7.
- **HOW-TO-PLAY.txt** in the web ZIP lists all six stations and the review shortcut.
- **Review shortcut (Blitzo's item 4):** `index.html?station=pass` (also `prep`, `wash`, `grill`, `fryer`, `salad`, `close`) starts a fresh day at that station.
  - It goes through the normal `Day.choose` path only, so the state is exactly what playing there gives.
  - Tested in `test_pass.gd`: unknown ids are rejected, the jumped state equals a direct replay, and it resumes after a reload. In the browser, `?station=pass` lands at the pass at 4:15 PM with 0 page errors.
  - It's web-only (it reads the page URL) and reachable only from the isolated preview's URL.
- **Noted, not fixed here:** the web build probably doesn't auto-pause stations on a tab switch (`day_scene.gd` only listens for `NOTIFICATION_APPLICATION_PAUSED`). This predates the PR and needs its own small change.
- **Local results:**
  - Rendered `test_salad` 68 and `test_pass` 74 at all three sizes. `test_day_scene` passes every gameplay check at 390×844.
  - Headless: salad 46, pass 52, prep 42, fryer 57, grill 55, dish pit 45, day scene 163, 3d 66, motion 11.
  - `test_full_day` 162.

### Reliability batch after Blitzo's play of build 1355 (Dec 1)
In one commit. Performance grading (approved by Duff, 16:42 UTC via Vig) comes separately, with its own review.
- **Opening tap shielded.** For 0.3 s after any station opens, a full-screen shield (`StationShield` in `day_scene.gd`, `STATION_SHIELD`) swallows touches, and E/Space are ignored. The tap that opened the station, or a lagged double tap, can never land on a bin, plate or tub. This matters because misses are about to count toward the grade.
  - Checked in `test_pass.gd`: a tap during the shield is neither a miss nor an add, and the shield lifts on its own.
  - The station tests wait out the shield after Confirm, as a real next tap would.
  - Seen failing: a zero-length shield gave 39 FAIL.
- **`?station=` is one-shot.** After jumping, the page URL drops the parameter (`history.replaceState`), so a reload resumes the day instead of starting another. Checked in Chromium.
- **New shortcut stops:** `home` (the Service door after clock-out) and `evening`.
- **Shortcut days are marked.** A shortcut day sets `Day.shortcut`, which is saved and survives a reload. The clock-out card then says "Review shortcut: earlier stations auto-completed."
- **Clock-out card shows the rapport cost** ("-5 rapport (late night)"). It was always applied (`day.gd` close action) but never shown.
- **The Service door is reachable by touch.** `test_pass.gd` walks there with the joystick from the pass after clock-out (about 7 s) and gets "Use Service door". Blitzo's trouble reaching it was input lag on that box.
- **Reset, then an instant reload, on web:** `reset()` leaves a dated "cleared" marker in the localStorage mirror instead of removing it. A file older than that marker is dropped on resume, so the old day can't come back while the async IndexedDB delete is still pending. Checked in Chromium: Restart, then a reload 50 ms later, gave a fresh 7:00 AM.
- **Tab switch pauses on web.** `NOTIFICATION_APPLICATION_FOCUS_OUT` pauses the preview when `pause_on_focus_loss` is set, which is on for web builds only, since phones already pause through the OS. Checked in `test_pass.gd`.
- **The Table 7 miss line is now tested.** Two wrong items on ticket 2 must name Table 7 and never Table 4.
- **Seen failing** (deliberate breaks):
  - Removing the rapport text failed the card check.
  - Removing the focus-out line failed the tab-pause check.
  - A whitelist without `home` failed the jump, walk and evening checks.

### Performance grading (Dec 1, approved by Duff 16:42 UTC via Vig; separate commit, separate review)
The close card's grade now comes from how the six kitchen stations actually went. Pay stays the fixed $72 whatever the grade.
- **Score per station.** Each station reports its result once, when it finishes (`Day.record_station_result`, called by the scene's `*_finished` just before the unchanged `Day.choose`). The score is `clamp(1.0 - minor_cost × slips - 0.15 × burns, 0.55, 1.0)`.

| Station | What counts | Cost each |
|---|---|---|
| Dish pit | Plate *carried during the rack step* and let go short of the rack (new `misses` counter). Lifting after holding the plate under the tap, or a plain tap on the plate, is never a slip (fixed after the fresh-eyes BLOCK on `fdd9375`). | 0.05 |
| Grill | Early flip/plate | 0.06 |
| Grill | Burnt patty | 0.15, charged once as a burn |
| Fryer | Early lift / plating while dripping | 0.06 |
| Fryer | Burnt batch | 0.15, charged once as a burn |
| Salad | Wrong bin | 0.06 |
| Pass | Wrong item or early bell | 0.06 |
| Prep | Nothing can go wrong (any swap is legal) | always 1.0 |

  The big-button path can't miss, so it only loses points if food burns.
- **Grade.** The grade is the plain average of the six station scores (per station, never per reward record, so the fryer's and pass's two records don't double their weight), run through the existing `Shift.grade_for` thresholds: S ≥ 0.92, A ≥ 0.8, B ≥ 0.65, C ≥ 0.5.
  - A clean day is S. One burn plus a few slips is still A.
  - A station with no result (shortcut day, older save) counts as the old 0.86 fixture, so such a day stays A.
- **Pay** is `Shift.compute_pay(... "A" ...)`, so it's fixed at $72. Energy and rapport are unchanged.
- **Close card:** "Grade S (100%) | 8 station records", then the roughest station ("Roughest: Fryer (1 burnt, 2 slips).") or "Clean shift.", then "+$72 pay (fixed) | -20 energy | -5 rapport (late night)".
- **Saves.** Raw counts are saved (`results`) and scores are recomputed on load. Results for stations not yet finished in the replayed history, or with junk values or unknown ids, are ignored. After a reload at or past clock-out the grade is recomputed, because the history replay grades the close before the results load. The resume-parity route test caught that.
- **No double penalties.** A result is accepted once per station and only in its own phase. A new day or a replay clears them.
  - Known leniency: a cold restart mid-station starts that station's counters at 0, so slips made before the restart don't count. They can't count twice.
- **Tests.**
  - `test_full_day.gd`: +20 grading checks (182 total).
  - `test_pass.gd`: the pass files its real misses, and the summary names it.
  - `test_day_scene.gd`: a clean big-button day grades S from six stations with pay still $72.
  - Seen failing:
    - Letting pay follow the grade: 3 FAIL.
    - Charging a burn as a slip too: 1 FAIL.
    - No regrade after reload: 1 FAIL. The route parity test also failed without it.
- **Local results.**
  - Rendered: `test_pass` 88 at all three sizes; route 349 at 390×844 (close card screenshot `09-close`); dish pit 70.
  - Headless: route 165, pass 66, dish pit 45.

**Fix after the fresh-eyes BLOCK on `fdd9375`:**
- **Dish pit false slips.** A correct rinse (hold under the tap, then lift) and a plain tap on the plate during RACK were each counted as a slip. The fix only counts a pickup that began in RACK and moved more than 26 px (`rack_drag_from`, `rack_drag_far`). New checks: "lifting after a held rinse is not a slip", "a plain tap on the plate is not a slip" and "a real carry that misses the rack is one slip". All three failed on `fdd9375`.
- **Rejected resume.** A rejected resume now restores the live `station_results` and `shortcut`, like the interim counters. New check "a rejected save keeps the live results" failed on `fdd9375`.
- **Local:** rendered `test_dish_sink` 73 at all three sizes and route 323 at 390×844 (gameplay checks). Headless route 165, `test_full_day` 183.

**Station mistakes across Replay and reload (Vig's 19:01 flag, reproduced first):**
- **Replay carried penalties.** A station's `misses`/`burns` were never reset, so after a dirty day, Replay's dish pit and grill started with the old slips, misses and burns and graded the new day down.
- **Cold reload lost mistakes.** A cold reload mid-station came back with 0 mistakes, which graded the day too kindly.
- **The fix:** mistakes for the open station now live in the day loop as `station_marks`. They are kept on every checkpoint, step-away and background, saved as `marks` only while that station's phase is open, and loaded back into the station on open. `choose()` clears them when the phase moves on, so a new day or a Replay starts clean. Reset clears them, a rejected resume keeps the live ones, and tampered values are ignored or clamped to 0–99.
- **Checks:** `test_day_scene` "a replayed day opens the dish pit with no old slips", "a cold reload mid-station keeps the slips already made" and "a cold reload after backgrounding keeps grill misses and burns" all failed on `0812ec70`. `test_full_day` has 8 checks for the save rules; on `0812ec70` that test can't even load, because `record_station_marks` doesn't exist there.

**Blitzo's play review on `b89e231` (8/10):**
- **A dish-pit slip was counted but never shown** (the other stations already show a line on every counted mistake). Now a slip shows "Missed the rack: that's a slip. Drag it on." with a low clink. Checks:
  - "a counted slip says so on screen": failed first; it can't run against the old code because `SLIP_LINE` doesn't exist there.
  - "the slip line fits without clipping" and "the slip line fits in large text".
  - Renders: `docs/renders/full-day-preview/grading/dish-slip-line*.png`.
- **Prep can't lower the grade, on purpose.** The FIFO prep station is a swap puzzle: drag a tub onto another slot, or tap two tubs, to swap them. Every swap is allowed, so there is no wrong move to count; the only cost is time. Its score is always 1.0 (`MINOR_COST.prep` is 0). If prep ever gets real mistakes, give it a cost then.
- **Shortcut money:** `?station=X` starts a fresh day and plays every step before X through `choose()`. So `?station=evening` arrives after clock-out with $80 and 38 energy, the same as a real day at that point.
- **Checking a real grade in play without a full day:** use `?station=salad` or `?station=pass`, then make mistakes there. Stations skipped by the shortcut use the fixture score, so the close card names the station you played as "Roughest", with your counts.

**7 AM wake showed the night skyline (lane B found it, Dec 1):**
- **Cause:** `apartment_preview.gd` was written for the evening-only After Work preview. There, the only morning is the finished night, so it swapped to `morning_window` only when `state.finished` was true. The full day reuses it and starts at 7 AM, which isn't a finished night. This isn't a staged-vs-pinned difference: the staged copy matches the repo file.
- **Fix:** `apartment_preview.gd` gets an overridable `daylight()` that returns `state.finished`, so the After Work preview behaves exactly as before. `day_scene.gd` overrides it to `finished or phase in ["ready","travel"]`: morning light from waking until the bus, night after the late shift, and morning again the next day.
- **Checks in `test_day_scene`:**
  - "the 7 AM wake shows the morning window, not the night skyline": failed on `d41e90e7`.
  - "replay wakes to the morning window"
  - "after the late shift the window is night again"
  - "the next morning shows the morning window"
- **Renders:** `docs/renders/full-day-preview/wake/` (before and after, 390×844).

**Grade card evidence in the exported web build (real touches):**
- **How:** `web_grade_check.js` drives Chromium at 390×844 with CDP touch events only; no direct calls. Taps are scaled from the 540-wide UI canvas. The full step list is in the script header.
- **Results**, each from `?station=salad`:
  - **Clean:** "Grade A (91%) / Clean shift."
  - **3 wrong salad picks:** "Grade A (88%) / Roughest: Salad (3 slips)."
  - **8 wrong salad + 8 wrong pass picks:** "Grade B (76%) / Roughest: Salad (8 slips)."
  - Pay is $72 every time ($8 → $80).
- **Shots:** `docs/renders/full-day-preview/grade-web/`.
- **Why 3 slips is still an A:** with a shortcut, the 4 skipped stations score the 0.86 fixture, so going below A from `?station=salad` takes about 8 mistakes at both salad and pass. A full day from a fresh save has no fixtures.

**Blitzo's combined-head play (b2fbd4b, 6.5/10) — the fix batch:**
- **Getting out of the apartment (blocker).** After "get ready", the notice only said "Front door • Saved" and the door could be off-screen. Now:
  - The notice always opens with what's next (`GOALS`, e.g. "Next: Head to work: walk to the front door"); "Saved" no longer replaces it.
  - A gold arrow with the spot's name points at the next spot. It sits over the spot when it's on screen, or is pinned to the screen edge toward it when it isn't (`update_goal_guide`). It hides at the spot (its Use prompt takes over), in a station, a card or Settings.
  - Checks "after ready the notice says what's next", "an arrow shows the way to the Front door", "the arrow points toward…" and "…stay on screen", plus the same for the dish sink. All failed on `b2fbd4b`.
- **One tap on Use opens a station.** For prep, the dish pit, grill, fryer, salad and pass, Use opens the station directly (`ONE_TAP`). The confirm card stays only for actions with a cost or reward: get ready, travel, clock out, going home and bed. On desktop a single click already opened the card; the confusing part was the notice reading "• Saved".
- **Mid-station reload.**
  - A mistake is saved the moment it happens (`marks_changed()` → checkpoint), since a browser reload sends no background notice.
  - The save records which station was open (`Day.open_station`, saved as `open`, phase-gated). A reload reopens that station at its saved round, and the hint says "Picked up where you left off: 3 slips so far."
  - A half-built bowl or ticket restarts that round; finished rounds are kept.
  - Checks: each station test's "cold resume reopens the … where it left off", and for the fryer, salad and pass, "a cold reload keeps the … slips (and burns)" plus "the reopened station says what was kept". These failed when the mistake save or the reopen was removed (mutation run).
- **Text size and contrast are findable:** the top button is now "Settings" (it still pauses the shift), and the sheet reads "SHIFT ON HOLD • SETTINGS".
- **QA minors:**
  - "reset clears marks" now resets real marks first.
  - New loop checks cover the open station: saved, phase-gated, junk ignored, cleared on finish.
  - The APK artifact is now `wrr-full-day-preview-apk-<sha>` with `wrr-full-day-preview.apk`, and its INSTALL.txt says it's the whole-day preview. The package id is unchanged, so an earlier test install is replaced.
- **A fresh-save full day in the web build, real touches only:** `web_full_day_check.js` plays a whole day from a fresh save in Chromium at 390×844, with no shortcuts: get ready, travel, all six stations, clock out, home, bed, the next morning.
  - **Walks** replay `full_day_route.json`. `record_route.gd` records it in the staged preview using the route test's pathfinding with 20 cm of extra clearance, and it is excluded from the export.
  - **Steering:** each walk stops as soon as the "Use <spot>" prompt shows (its gold border, read from screenshot pixels). If the replay drifted, it steers toward the game's own guide arrow, then falls back to a small square search.
  - **Stations** open with one tap on Use, then the big button until done. Optional wrong picks at salad and pass show grading on a full day.

**Blitzo's play on combined 2f32163 (6/10): the flow batch.**
- **Walking on a slow device.** Godot runs at most 8 physics steps per drawn frame, so below ~7.5 fps both walking and the clock slowed down: about 60% speed at 3 fps for the stick and the keyboard alike. `day_scene._ready` raises `Engine.max_physics_steps_per_frame` to 30, which keeps real-time speed down to 2 fps. Check: "at 3 fps the stick/keyboard still walks at full speed", measured in wall time, headless (1.04 of 2.61 m before, 2.56 after).
- **Tap-to-walk.** Tapping the gold arrow or its name (`goal_tap`) walks you there: `walk_to` finds a path on a 20 cm grid with a cell of clearance, and `follow_walk` drives the stick along it. Any thumb on the stick, a key, a card or arriving stops it. Check: "tapping the Front door / Dish sink arrow walks there".
- **Every station reopens after a reload.** Opening a station now saves straight away, so a reload before any progress reopens it. Before, only progress or a mistake saved it, which is why the grill came back closed and prep didn't. Check: "a cold reload right after opening <station> reopens it" for all six.
- **No stale message line.** The last action's quip shows for 6 s, then the line says "Tap the gold arrow to walk there." A reload starts with that line. Check: "after a reload the message line says how to get there".
- **The first tap acts.** The station opens on the release of the Use tap, so the opening-tap shield only has to cover that same gesture. It is now 0.12 s of real time; before, it counted 0.3 s of physics time, which a slow device stretched over the player's first real tap.
- **Every counted mistake is visible.** A slips chip next to Settings shows "No slips yet", then "1 slip" or "1 burnt, 2 slips", and flashes on each new one at every graded station. It reads the station's own counter, so it covers every `misses += 1`. The pass and salad already said a line per wrong pick, but repeated lines were easy to miss. Checks in test_pass (wrong burger, a real tap) and test_salad.
- **Nits:** `record_route.gd` is excluded from the web preset too. The fryer-test APK's launcher label is "WRR Full Day Preview" (CI checks the badging); its package id is unchanged.

**Blitzo's play on ab6f6fa (7/10, his first full fresh-save day):**
- **Card and line agree on the grade.** The clock-out line was hard-coded "Clock out. Grade A…" from before grading existed, while the card showed S (96%). It's now `Day.close_line()`, built from `grade_summary()`, and resume rewrites it after the results load. Checks: the line names the card's grade (clean, 2-2 tie, rough B), and still does after a reload.
- **Per-station breakdown on the close card** (`Day.breakdown()`): e.g. "Salad 2 slips, Pass 2 slips, others clean." or "Fryer 3 burnt, 6 slips, …". A tie no longer reads as if one station was clean. Stations a review shortcut skipped aren't listed. The grade curve is unchanged (Duff's call): 4 slips is still S at 96%.
- **A reload mid-round says what was lost.** The reopened station says e.g. "Picked up where you left off (3 slips so far). The patty on the grill was lost; start this one again." (`LOST_ON_RELOAD`). Finished rounds and slips are kept; the cook step itself isn't saved (lead's call for this round).
- **Stale lines.**
  - After the pass, the notice says "Next: Clock out at the Pass" with the Use prompt.
  - The slips chip hides as soon as a station closes.
  - A finished round's quip ("Table 4 out…", "One shelf rotated…") shows for 2.5 s, then the next round's own hint returns (`QUIP_SECONDS` in prep, dish pit, fryer, salad and pass; the grill stays byte-identical to dfcc670 by gate, and its quip already ends with the next step's hint).
- **The web full-day check now also taps Replay day on the next-morning card.**

**Grade curve tightened (Duff's Dec 2 approval, via the studio board):**
- **Targets:** a clean day = S, 4 minor slips = A, 16 deliberate wrong picks = B or lower, and burns weigh more.
- **What changed** (`day.gd`):

| Constant | Before | Now |
|---|---|---|
| `MINOR_COST`, per slip | 0.06 (dish pit 0.05) | **0.13** (dish pit 0.10; prep still 0) |
| `BURN_COST` | 0.15 | **0.30** |
| `STATION_FLOOR` | 0.55 | **0.30** |

- **What stayed the same:** `Shift.grade_for`'s thresholds, which are shared with the main game (S ≥ .92, A ≥ .80, B ≥ .65, C ≥ .50); pay, fixed at $72; and the save format.
- **0.13, not 0.12:** at 0.12, 4 slips lands exactly on .92 and rounding decides between S and A.

| Example day (all six stations played) | Score | Grade |
|---|---|---|
| Clean | 100.0% | S |
| 1 slip | 97.8% | S |
| 4 slips (2 salad + 2 pass) | 91.3% | **A** |
| 4 slips at one station | 91.3% | A |
| 8 slips (4 + 4) | 82.7% | A |
| 16 wrong picks (8 salad + 8 pass) | 76.7% | **B** |
| 1 burn | 95.0% | S |
| 2 burns (grill + fryer) | 90.0% | A |
| Mixed: 2 burns, 3 salad slips, 2 dish-pit slips | 80.2% | A |

- **Checks:** `test_full_day` asserts each row through the real result path, plus "a burn costs more than a slip" and pay of $72 in every case. A shortcut day still scores skipped stations at the 0.86 fixture.

**The rest of this batch:**
- **Evening:** the line says "Next: Sleep at the bed when you're done", a gold arrow points to the Bed, and tap-to-walk takes you there. At the bed the line says "You're here: tap Use Bed". Checked in `test_day_scene`.
- **Close card:**
  - "6 stations graded" replaces "8 station records".
  - "-5 rapport (long shift)" replaces "(late night)" (the lead approved; it's 5:45 PM).
- **Slips chip:** in portrait it sits inside the opaque top bar, so it no longer covers the kitchen's "ORDER UP" sign. Checked in `test_pass`.
- **Feedback lines:** a station saying something new (`say()`, the dish-pit slip line) cancels the round-quip timer, so a slip or early-lift line is no longer replaced early. This was the fresh-eyes note.
- **Settings:** Text and Contrast each change only their own setting. Checked in `test_day_scene`.

**Grade on total mistakes, wherever they land.** This supersedes the table above; the lead picked option (b) from the fresh-eyes flag on 66d5b42.
- **The flaw:** averaging six station scores, each floored at 0.30, meant one station could cost the day at most 11.7%. Piling every mistake on one station never dropped the day below A (4 dish-pit slips = S; 16 picks at the salad = A).
- **Now:** `day = 1 - total mistake cost / DAY_SCALE (5)`, clamped to 0–1, with no day floor.
  - Costs: a slip is 0.13 (dish pit 0.11, prep 0); a burn is 0.30, charged once as a burn.
  - A station a review shortcut skipped adds the cost that makes a fully skipped day 0.86, as before.
  - `Shift.grade_for` thresholds are unchanged, and pay stays $72.
  - The close card still names the roughest station; `station_score`'s 0.30 floor is used only for that.

| Example day | Score | Grade |
|---|---|---|
| Clean | 100% | S |
| 1 slip | 97.4% | S |
| 4 slips spread (2 salad + 2 pass) | 89.6% | **A** |
| 4 slips at one station (salad or grill) | 89.6% | **A** |
| 4 dish-pit slips | 91.2% | **A** |
| 8 slips (4 + 4) | 79.2% | B |
| 16 wrong picks spread (8 + 8) | 58.4% | **C** |
| 16 wrong picks at one station (salad or pass) | 58.4% | **C** |
| 1 burn | 94.0% | S |
| 2 burns (grill + fryer) | 88.0% | A |
| 5 burns at the fryer | 70.0% | **B** |
| Mixed: 2 burns, 3 salad slips, 2 dish-pit slips | 75.8% | B |

- **Checks:** `test_full_day` asserts every row through the real result path, with pay $72 in each. It also checks that 4 mistakes at one station cost the same as 4 spread, and that a burn costs more than a slip.

**Post-phone-check batch** (local branch `post-phone-check-hc`; lands after Duff's phone check, together with lane B's pass high-contrast art):
- **Settings button and slips chip:** in high contrast both are black with a 3 px white border and white text. Blitzo found them dim at the pass. The chip text also grows with large text.
- **Evening bed card:** titled "Bed • sleep", not "Bed • clock out again".
- **Roughest station:** now the one whose mistakes cost the most (`station_cost`). The 0.30 `station_score` floor used to tie 16 slips with 30 and named the first. This was the fresh-eyes nit on e1f96ac.
- **Checks** (`test_day_scene` and `test_full_day`):
  - "high contrast: Settings button / slips chip is black with a white border and white text"
  - "evening: the bed card says sleep"
  - "the roughest station is the one that cost the most"

## 3D work at the stations (Dec 10, Fable pilot; branch `duff/eager-archimedes-no2d8x`)

Base: #263 (`14082b9f`) with the approved art lane #251 (`a4309dc6`) merged in (`39c3fd1d`; `build.yml` kept as on #263).

- **What it is:** Duff does each job at the real equipment in 3D while the station panel takes the taps.
  `work_cam.gd` only reads the six stations' public state (stage, cook, plated, misses, burns). It calls nothing in
  them and changes no rule, timing or touch target. `grill_station.gd` is the art lane's approved blob `c737e8e5`.
- **Work clips:** 18 clips authored in Blender on the shared 24-bone rig, original work
  (`art/work_clips/rigpose.py`, `work_clips.py`; baked to `work_clips.res` by `bake_work_clips.gd`):
  work_idle, grill_tend, grill_flip, plate_up, place_down, fry_lower, fry_wait, fry_lift, scrub, rinse, rack, stock,
  think, toss, bell, react_good, react_bad, wipe_brow. Rebuild:
  `blender -b --python tools/after_work/full_day/art/work_clips/work_clips.py -- spike_full3d/models/duff.glb <out>/work_clips.glb [<sheet dir>]`,
  copy the GLB into a staged project as `work_clips_src.glb`, import, then `godot --headless --path <staged> --script bake_work_clips.gd`.
- **Food and hand props:** modelled and painted by `art/food3d/make_food3d.py` (Blender, no downloads): raw, seared,
  done and burnt patties, bun halves, fries, plates (clean and dirty), fry basket, turner, bowl, greens, sponge.
  One 0.9 MB GLB, ten 256 px textures. Rebuild: `blender -b --python tools/after_work/full_day/art/food3d/make_food3d.py -- <out>.glb [<sheet>.png]`.
- **Stand-ins removed in staging** (`prepare_full_day.sh`, each an asserted exact match on the pinned
  `kitchen_preview.gd`): the two 38 cm cylinder patties, the fryer's fin-and-bar baskets with slab fries, the loose
  turner and the three floating bun halves on the grill. The modelled pieces take their places. Nothing else in the
  kitchen changes.
- **Finished work stays on the line:** plated burgers, fries, racked plates and salads stay out for the rest of the
  shift, survive a save and reload, and clear on a new day. They are drawn from the day's own history.
- **Kitchen cam (Settings):** a second camera on the work, shown beside the panel in the screen a phone has beyond
  16:9 (a band above the panel in portrait, a column left of it in landscape; none on a 16:9 screen). With it on,
  each panel is exactly its 16:9 size (516x748 portrait, 936x434 landscape) instead of filling a taller phone.
  **Off by default**, so every reviewed station rectangle is unchanged unless the owner turns it on. A build with the
  `workcam` feature starts with it on (`export_review_web.sh`). Whether it ships on is Duff's call after his S26 look.
- **Private review build:** `bash tools/after_work/full_day/export_review_web.sh <out dir>` writes
  `wrr-full-day-workcam-review-web.zip`, `SHA256SUMS` and `source-commit.txt`. Nothing is published.
- **Touch test:** `test_work.gd` plays the whole shift with real touch events (walk stick, Use, each station's
  buttons, Settings), Kitchen cam on, `clean` or `sloppy` (one patty left to burn, two wrong bins at the pass).
  It checks the default-off rectangles, the picture's placement, the clips each station drove, the food left on the
  line, save and reload mid-shift, the grade, the fixed $72 and the next morning.
