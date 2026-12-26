# WRR — closed-test batch 1 build receipt

Dispatch: Torque, Dec 25–26 CT. Base: `562bd0b98c6760eab35ae1ab6f4da9b2bdf7e3d1` (restored approved content, after PR #69). Branch: `gpt/wrr-test-window-batch1`. Builder: GPT / Codex. Independent fresh GPT review and Torque final gate required.

## Change receipt

1. Grill: a 1.55 × 1.70 m gold floor outline uses the same rectangle as the input rule; all points in it select the grill, even while approaching from the left. Outside it, existing nearest-station selection applies; the fryer retains its working position.
2. Grill and fryer: crate grab → COOK PATTY/FRIES → disabled COOKING → TAKE COOKED PATTY/FRIES, or TAKE BURNT if missed. An accidental second press cannot remove the raw food mid-cook. Existing cooked and burnt items can be taken; no economic or cook-duration changes.
3. Both hot stations: enlarged station bar fills while cooking, then drains over the safe ready period; teal/green/red and explicit COOKING / READY / BURNS IN / BURNT captions. Last 3 s warn. Grill cooks at 6 s, burns at 15 s (9 s ready); fryer cooks at 5 s, burns at 13 s (8 s ready).
4. Home: E, touch USE and world tap call the same reachable action resolver. Bed, jar and door reach is 1.5 m measured to either the marked standing position or fixture; nearest active action wins. No new actions/slots.
5. Pause: window/application focus-loss notifications are no longer pause triggers. Deliberate pause button, P/Esc, phone back and actual native-mobile app suspension remain. Web portrait hold is unchanged.
6. Combat: nominal pad prompt 1.05 → 1.575 s; yellow-ring interval (including normal 0.35 s strike recovery) 0.90 → 1.35 s at the original starting ramp of .25. The full original yellow interval is multiplied by 1.5 only on days 1–2, so loss ease and other existing ramp behavior still apply. Day 3+ = exactly original formulas. Day 2's planned first Dine and Dash retains first three foes and both weapons; cached/default/later roster = five. No other fight changes.

## Evidence / limitations

- GitHub connector files were fetched from exact base; all 22 fetched originals' Git blob hashes matched the connector. Direct shell clone unavailable (authentication). The engine installed locally is Godot 4.8 stable; used a minimal isolated project containing the exact source rule files, not a complete imported game or an export.
- Baseline rule probe: at (1.86, -1.3) the chef selected crate_lettuce, not grill, while holding raw patty; after putting a raw patty on grill the displayed hint was TAKE RAW PATTY and pressing again removed it raw.
- New `tests/batch1_rules.gd` (called by the full rule suite): 47 checks passed locally. Nine grill samples including edges; both pans' state and pickup; exact day-1/2, day-3+ timings and roster isolation.
- Extracted existing pure-rule regressions: 90 checks passed, zero failed. Five bot shifts A+; coach-only seeds 3, 11, 29 served 12, 12, 11; existing station square-up, coach detours, names, pad and combat tests passed. These are script-driven rule tests, not a human or device playthrough.
- Added `seg_batch1` to existing real-screen autoplay: natural stick and touch USE burger sequence; cook/warning states/screenshots; E/USE/object tap at jar/door/bed; stick release + focus notifications on actual shift/fight; manual pause; Day 2 vs Day 3 real roster. Not executed locally because the full checkout/assets were unavailable. Run on the complete project:

  ```sh
  cd wrr
  tools/test.sh
  xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 -- --autoplay=/tmp/wrr-batch1 --segments=batch1
  ```

- Exact-head CI, full rendered screen regression and a fresh first-time-player test are outstanding. The release candidate/export files, approved art, dialogue assets and later batches are untouched.

## Handoff

Do not merge or publish. Check one-open-PR lane before opening; PR #63 and #64 were still open jam-only drafts when checked. Wait for Torque/Duff direction on whether those drafts are exempt/closed; never alter them here. Once permitted, open one draft PR, require exact-head CI and independent fresh GPT review, then Torque's final gate.
