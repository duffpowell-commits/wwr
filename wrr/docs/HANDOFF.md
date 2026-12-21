# WRR handoff

**State (Dec 16, 2026):** M1-M6 built on branch `claude/project-thread-m0z93o`, draft PR #2 (one
stacked PR: this session could push only to that branch). Not merged. Review route: Codex watches
GitHub (label `needs-codex-review`). Per-milestone heads and builds are listed in the PR body and in
`/mnt/project-files/wrr/m1` ... `m6`. See `../README.md` for what plays.

## Octavia's models (Dec 20, 2026, branch `claude/octavia-wire`, draft)
Duff approved the four Meshy ages and said "wire her into the game". `models/octavia/octavia_<age>.glb`
(10k tris each; masters, renders and RESULT.md on branch `claude/octavia-ladder`, not for main).
`data/art.json` `characters.octavia` maps the six calendar stages onto the four models and sets each
stage's height; `Look.octavia_model` scales, grounds (or lays the baby on her back), turns her to face -Z
like the cast and skins her with the cast's toon + ink. `Look.baby` / `Look.kid` use it, so home,
milestone and credits all show her; the primitives stay as the fallback if a model is missing.
Home turns her 200 degrees to face the room. Stills: `tools/octavia_stills.tscn` (see its header).
Tests: `test_octavia_models` (13 checks); autoplay `Octavia's baby model lies in the crib on day 1`.
Placement fix (Codex fix list, PR #43): crib and $100 bouncer built by `scripts/nursery.gd`. Crib: baby on the mattress top (.58, was .55). Bouncer: backrest reclined 35 degrees, head end up, face to camera, whole back on the slab, rear post. `test_octavia_placement` (10 checks: crib parent, contact, containment, face up; bouncer support, head raised, facing, no dip into base); autoplay day-1 crib-parent check. Tint is still Duff's call.

## Early round end (Dec 18, 2026, branch `claude/wrr-early-round-end`, draft)
Duff's Round 9 playtest call: once every customer is served (none walked, none waiting, past the
last-ticket time) the shift ends at once, the clock stops, and each whole second left pays
`Tune.TIME_BONUS_PER_SECOND` ($0.50), capped at `Tune.TIME_BONUS_CAP` ($10). Duff's ruling, Dec 18:
the bonus goes straight into Octavia's jar (`Game.deposit_gift`, milestones still fire), not cash;
the grade card always shows the row `Wage + tips + time bonus = total`, $0 included. Cook-off rounds end early too but pay no money (they never did). Awaits Codex review and Torque.

## Next
- Duff's phone check (S26) of the M6 APK, then the art pass (`docs/ART_PASS.md`): Meshy for 3D
  characters/props/places, Foxboard for 2D portraits, fridge photo frames, UI and the title card.
- Writing pass: everything in `data/*.json` is placeholder; Madison's lines were OK'd by Duff on Dec 21, 2026 (written to her voice profile; `test_madison_lines_cleared` keeps the old marker off screen). Any new Madison line still needs his OK.
- Real-device performance (LITE thresholds), and a real human difficulty check of the bosses.

## Gotchas
- `class_name` scripts need `godot --headless --path . --import` once after a fresh clone (tools/test.sh does it).
- Headless runs can't read pixels back, so photos are skipped there (no crash).
- Autoplay touch helpers convert canvas points to window pixels; segments: `SEGMENTS=day,family,quests,endgame,replay tools/autoplay.sh`.
- Exports must go outside the project folder, or Godot imports the exported files.
- `main.goto` removes the old screen at once so the new one can reuse its node name (tests wait on names).
