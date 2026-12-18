# WRR handoff

**State (Dec 16, 2026):** M1-M6 built on branch `claude/project-thread-m0z93o`, draft PR #2 (one
stacked PR: this session could push only to that branch). Not merged. Review route: Codex watches
GitHub (label `needs-codex-review`). Per-milestone heads and builds are listed in the PR body and in
`/mnt/project-files/wrr/m1` ... `m6`. See `../README.md` for what plays.

## Early round end (Dec 18, 2026, branch `claude/wrr-early-round-end`, draft)
Duff's Round 9 playtest call: once every customer is served (none walked, none waiting, past the
last-ticket time) the shift ends at once, the clock stops, and each whole second left pays
`Tune.TIME_BONUS_PER_SECOND` ($0.50), capped at `Tune.TIME_BONUS_CAP` ($10). Duff's ruling, Dec 18:
the bonus goes straight into Octavia's jar (`Game.deposit_gift`, milestones still fire), not cash;
the grade card always shows the row `Wage + tips + time bonus = total`, $0 included. Cook-off rounds end early too but pay no money (they never did). Awaits Codex review and Torque.

## Next
- Duff's phone check (S26) of the M6 APK, then the art pass (`docs/ART_PASS.md`): Meshy for 3D
  characters/props/places, Foxboard for 2D portraits, fridge photo frames, UI and the title card.
- Writing pass: everything in `data/*.json` is placeholder; Madison lines are marked [needs Duff's OK].
- Real-device performance (LITE thresholds), and a real human difficulty check of the bosses.

## Gotchas
- `class_name` scripts need `godot --headless --path . --import` once after a fresh clone (tools/test.sh does it).
- Headless runs can't read pixels back, so photos are skipped there (no crash).
- Autoplay touch helpers convert canvas points to window pixels; segments: `SEGMENTS=day,family,quests,endgame,replay tools/autoplay.sh`.
- Exports must go outside the project folder, or Godot imports the exported files.
- `main.goto` removes the old screen at once so the new one can reuse its node name (tests wait on names).
