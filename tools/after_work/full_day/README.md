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
