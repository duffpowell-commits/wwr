# WRR handoff

**State (Dec 16, 2026):** Milestone 1 built on branch `claude/project-thread-m0z93o`, draft PR, not merged,
waiting on a different-model review (Codex) and Duff's phone check. See `../README.md` for what plays.

## Next: Milestone 2 (brawler depth), from the scope doc
- Move unlocks paid for with Strength; more environment weapons (pans, chairs, baby monitor);
  finisher variety; Madison tag-in with her own moves; Sonny's training sessions.
- Groups of 4-5; foe types with their own tells.
- Real models: Sonny Dutton, Octavia (baby, then older), more crowd.
- Writing pass replaces `data/lines.json` (Claude drafts, Torque or Blitzo reviews).

## Gotchas
- `class_name` scripts need `godot --headless --path . --import` once after a fresh clone.
- Headless runs can't read pixels back, so the milestone photo is skipped there (no crash).
- Autoplay's touch helpers convert canvas points to window pixels (`get_final_transform()`); without
  that, taps miss at any window size other than 960x540.
- Exports must go outside the project folder, or Godot imports the exported files.
