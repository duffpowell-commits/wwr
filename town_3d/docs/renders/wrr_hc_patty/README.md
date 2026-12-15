# High-contrast grill patty: proposal, not applied (Dec 3)

**Status: ready, waiting on one owner decision.** Blitzo (3b65145 review): in High Contrast the grill patty is grey
"stone/granite" raw and after the flip, so food identity is lost. The fix is draw-only, but it has to change
`tools/after_work/full_day/grill_station.gd`. On `integration/wrr-consolidation` (#253) and on this retest branch,
CI requires that file to stay byte-identical to `dfcc670` (the grill byte gate in `build.yml`). This branch keeps that
gate, so the change is kept here as a patch with evidence and is **not** in the game files.

## What the patch does (High Contrast only; the normal look and all grill logic stay the same)
- Food keeps its own colour on the black panel, pushed brighter (`hc_food`), not converted to grey.
- **Raw, with a non-colour cue:** a wet shine (a white gloss arc and three glints) whenever the raw face is up: on the
  tray, side 1, and the old face mid-flip.
- **Cooked, with a non-colour cue:** near-black grill bars (they were white) and char flecks (they used to be hidden in
  HC). There is no shine, so a colour-blind player can tell raw from cooked by shine vs. bars.
- The plated patty and the waiting tray patties use the same colours.

## Evidence (scratch project staged by `prepare_full_day.sh` from this branch, patch applied)
- `grill_patty_hc_before.png` / `grill_patty_hc_after.png`: tray, side 1 heating, side 1 in the flip band and side 2
  seared, 390x844 (top of each frame cropped). `grill_patty_before.png` / `grill_patty_after.png`: the same in normal
  contrast. Those differ only by run-to-run render noise (mean |diff| <= 0.2/255; two renders of the unchanged build
  differ by the same amount).
- `test_grill.gd` on the patched project: 52 PASS, 0 FAIL (same count as #253).
- `hc_patty_shots.gd.txt`: the capture script (rename to `.gd` and copy it into a staged project to run it):
  `xvfb-run -a godot --path <staged> --rendering-driver opengl3 --audio-driver Dummy --resolution 390x844 --script hc_patty_shots.gd -- <out> <tag>`

## To apply it (only after the owner's OK)
`git apply docs/renders/wrr_hc_patty/grill_station_hc_patty.diff`, then repoint the byte gate's `grill_sha` in
`build.yml` at the commit that applies it. That gate also guards the dish-pit/grill touch geometry, which the patch
doesn't touch (draw code only), so the geometry dumps should still match.
