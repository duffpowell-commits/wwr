# WRR: After work — isolated preview

**Current preview: [walkable 3D apartment](three_d/README.md).** The 2D menu below is retained only as the previous verified fixture and regression harness; it is not the current candidate entry point.

This is a playable 2D, menu-driven prototype on `preview/after-work-loop`, based on WRR branding draft commit `a2a7dcba0a663eefd737e59dffcfce4949f0ddb4`. The prior branding worktree has uncommitted work and was deliberately left intact. The kitchen immersive PR #233 (`24499b58`) and neighborhood foundation PR #231 (`c310fe61`) handoffs were read at their exact heads; neither was merged or modified. Main was inspected at `e64f9c55`. No separately named “Regret Engine” design document was found in those refs. The existing life-system code and neighborhood future-integration contract were used instead.

## Play

From the root repository, using Godot 4.7.2:

```sh
godot --headless --path . --import
godot --path . res://tools/after_work/preview.tscn
```

Clock out with the fictional Grade A full-shift receipt, $72 pay, $80 total cash, 38 energy and 45 neighbor rapport. Allocate a 6–9 PM window to a meal, rest, shoes, coffee or laundry/dishes. Each action is once per night, displays its time and cash requirement and energy/rapport effects, and disables itself if it no longer fits. Sleep early to recover additional energy. No moral score; money, energy, rapport and today's obligations remain separate. The 7 AM receipt shows what actually changed and what still needs attention. Replay resets only the preview.

The prototype delegates full-shift pay and fatigue constants to `Shift`, the daily pay multiplier to `Daily`, the shoe obligation amount to `Life.EVENTS.work_shoes`, and serialization to `SaveGame`. It intentionally does not call `Main.apply_shift_result`/`_wake` or change live day, quests, rent, happiness, relationship, or save state. Fixture action effects and recovery are deliberately local tuning proposals, not a replacement production engine. Save replay reconstructs the exact state from a versioned ordered action list; invalid paths and impossible or duplicate actions are rejected. No real names, partner dialogue or personal data are added. Uses canonical `duff_home`, `bg_living_night`, `bg_bedroom`, `bg_symphony_street`, and the existing UiStyle fonts/colors. No new art or paid assets.

| Example route | Morning cash | Energy | Neighbor rapport | Outstanding |
|---|---:|---:|---:|---|
| Pay shoes, eat, rest | $2 | 97 | 45 | Laundry |
| Coffee, chores, eat | $60 | 80 | 65 | Shoes $70 |
| Rest, eat, end early | $72 | 99 | 45 | Shoes $70 and laundry |

## Verification and artifacts

```sh
godot --headless --path . --script tools/after_work/test_loop.gd
godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 --script tools/after_work/test_ui.gd -- /absolute/output/folder
bash tools/test.sh
godot --headless --path spike_full3d --import
godot --headless --path spike_full3d --script smoke.gd
```

The graphical test runs real `InputEventScreenTouch` press/release pairs, checks disabled buttons, genuine scene re-instantiation/resume, nonoverlapping touch targets of at least 44 logical pixels (at least 44 rendered pixels at the current integer 1× phone scale), and captures actual engine windows at 1280×720 and 844×390. This is a desktop software-renderer simulation, not physical-device evidence. Captures: 01-arrival, 02-bill-first-evening, 03-bill-first-morning, 04-social-morning, 05-rest-morning, 06-phone-arrival, 07-neighbor-coffee.

- Model tests: 17 PASS, including deterministic fixture, invalid actions, affordability/time, morning idempotence, three outcomes, save/resume/reset and production-path guard.
- Graphical integration: 19 PASS including captures, simulated touch, replay and fresh-scene resume.
- Software OpenGL sample: 60 frames, mean 8.59 ms, 42 draw calls. No Android performance claim.
- Root regressions: 609 PASS, zero failed (same as baseline). Porch regressions: 159 PASS, zero failed. Existing ObjectDB/resource shutdown diagnostics remain.
- An unsigned APK candidate was exported successfully with a unique `com.duffpowell.duffquest.afterworkpreview` package ID, dedicated custom user directory and preview-only startup; APK integrity and alignment checked. Not signed, installed or published.

To reproduce the unsigned APK, use a **disposable isolated checkout** with Android SDK/JDK 21 configured in Godot Editor Settings and the official matching Godot export templates installed. The helper temporarily substitutes preview startup, package and save directory and restores both config files in `finally`; the normal repository remains unchanged. Never run it concurrently with editing the same checkout.

```sh
bash tools/after_work/export_candidate.sh /absolute/unused/path/wrr-after-work-preview-unsigned.apk
```

Production progression remains disconnected. A later implementation needs the Regret Engine design (if stored elsewhere), explicit agreement on evening tuning and the production state contract, a 3D apartment/neighborhood interaction pass if desired, signed-device install/resume checks and physical touch/thermal performance. No player rating, production approval, PR publication or device FPS is inferred.
