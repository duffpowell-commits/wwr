# WRR after work: walkable 3D apartment

**Latest candidate:** [0.3.0 visual polish and separate debug APK](POLISH.md). The earlier unsigned 0.2.0 details below are historical.

Local continuation of `preview/after-work-loop` at `325bdd4f`. No production integration, no kitchen/neighborhood/branding merge and no publication.

## Launch

The 3D apartment and existing life-system code live in separate Godot projects in this repository. Rather than duplicate or rewrite `Shift`, `Life`, `Daily`, `SaveGame`, the approved apartment builder, materials or character rig, the build helper stages their **unchanged source** into a disposable standalone preview. The root project and porch project remain untouched. From the repository root:

```sh
bash tools/after_work/prepare_3d.sh /absolute/new/preview-project
godot --headless --path /absolute/new/preview-project --import
godot --path /absolute/new/preview-project
```

On a phone-size window, drag the lower-left thumbstick. Keyboard: WASD/arrows move, E opens the nearby prompt, Escape cancels. Walk to the fridge, couch, bill tray on the coffee table, laundry basket, front door or bed. A gold ring and contextual Use button appear nearby. Confirm or cancel after reading the exact time, cash and energy/rapport effect. Door coffee is a short fictional visit resolved at the door; it does not load the neighborhood branch. Bed ends the evening and displays the journal. No permanent action grid. Save/Reset at top right; reset requires confirmation, morning Replay starts a new fictional shift.

The scene reuses `zone_apartment.gd`, `porch_kit.gd`, `porch_art.gd`, `rig_actor.gd`, the existing kit textures and the canonical Duff GLB, texture, skeleton and animation library unchanged. The preview omits the other actors and replaces the play-mat corner with a simple bed using the same sculpture convention; a paper bill tray is added to the existing coffee table. This is new preview scenery only. Room collisions use the apartment's original colliders and the additional bed collider. The HUD uses the established fonts and charcoal/gold skin. Morning changes the room lighting and lists tangible consequences, with no morality score.

## State and clock

Existing starting receipt and action effect calculations are unchanged. The clock advances one fictional minute every four real seconds while the evening is active, including while reading a confirmation. Choice eligibility is recalculated as time changes, and 9 PM automatically ends the evening. Action costs advance the same clock, not another clock. Time spent walking can affect morning recovery. The original three routes still produce the original outcomes if no extra minutes have elapsed; the model tests also compare routes with elapsed minutes before each action.

The isolated runtime uses `user://after_work_preview.json` in **WRR After Work 3D Preview**'s separate custom user directory. Test saves use `user://after_work_preview_test.json`. `evening.gd` now saves an ordered history of actions and elapsed minutes (schema 2), the safe room position and fractional minute. It replays from the deterministic receipt once rather than adding shift pay to already-loaded cash. Schema 1 choice-only saves are still accepted, and invalid duplicate actions are rejected without modifying state. Save after every minute, committed action, stick release, manual Save and application pause/close. On resume, a collision query validates the saved position before it is restored. Reset erases only the specified isolated path.

## Test commands

```sh
# Root, existing project:
godot --headless --path . --script tools/after_work/test_loop.gd
bash tools/test.sh
godot --headless --path spike_full3d --script smoke.gd
# Staged preview:
godot --headless --path /absolute/new/preview-project --resolution 844x390 --script test_3d.gd
godot --path /absolute/new/preview-project --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script test_3d.gd -- /absolute/capture-directory
```

The scene test creates a collision-query navigation lattice, then follows all paths with injected touch press/drag/release events through the actual joystick and character physics. It taps native UI buttons and tests all six interactions, wall collision, disabled affordability/time options, all three mornings, reset, saved/resumed room position, and continuous time through idle and confirmation. It takes independent actual window captures, then resizes to 915×412 and taps the context again. For outcome comparisons, the scene test holds the ambient clock slow, then exercises actual elapsed-time behavior separately; the model test compares uninterrupted and split/reloaded runs with elapsed time before each action. No physical device performance or usability is inferred.

## Export

With matching Godot 4.7.2 export templates and Android SDK/JDK configured in Editor Settings:

```sh
godot --headless --path /absolute/new/preview-project --export-release Android /absolute/preview-unsigned.apk
godot --headless --path /absolute/new/preview-project --export-release Linux /absolute/preview.x86_64
```

Android package is `com.duffpowell.duffquest.afterwork3dpreview`, version 0.2.0, unsigned by design. No existing keystone is opened or replaced. Linux is a standalone embedded-pack build. Neither build connects production progression or migrates live saves. Real Android installation/touch/thermal verification and owner review remain open. The preview's camera and simple bed are not final production staging, and the door is a contextual visit rather than a walkable exterior. No merge or publication.

## Verified results (local candidate)

- 36 model assertions passed, including same receipt/effects with uninterrupted versus saved/resumed histories, legacy schema 1 and rejecting duplicate saved actions.
- Mobile graphical integration: 64 checks passed, including actual game-window captures and real injected touch navigation at 844×390 and 915×412. The three result snapshots reproduce the prior $2/97/45, $60/80/65 and $72/99/45 routes (cash/energy/rapport) with the ambient clock held slow. Actual roaming/confirmation minute advancement was tested separately.
- Headless navigation/clock integration: 52 PASS, including the automatic 9 PM transition to the morning journal exactly once.
- Root regression: 609 PASS. Porch regression: 159 PASS. Existing shutdown resource warnings were observed, with zero script errors or failed assertions.
- Software OpenGL 60-frame sample at 844×390: mean 31.52 ms, 64 draw calls. Not an Android benchmark.
- Android unsigned export and Linux embedded-pack export both exited 0. Linux executable launched with the same scene in graphical smoke before the final bed-prompt text adjustment, and the final executable headless startup passed. Android zip integrity, alignment and independent package ID checked; no physical device connected.
- 32-second 844×390 gameplay recording captured actual joystick navigation and contextual interactions (recorded before the final bed prompt gained its explicit $0/remaining-time line); final individual mobile screenshots include this line. No fabricated or composited game scenes.
