# #253 retest evidence (Dec 3-4): Text/Contrast reset, full day, pass reload

All runs: headless Chromium (Playwright, SwiftShader), 390x844 portrait, real CDP touch events, a fresh browser
profile per run. Builds:
- **1455**: CI artifact 15688373873, source-commit b2b9ef0a, SHA256SUMS OK (the build Blitzo reproduced on).
- **c98514c**: local `--export-release Web` of the fix commit (same game files as the head).
- **7f80869** (head of #254): CI push run 1459 web artifact 15791285184, source-commit 7f80869b, SHA256SUMS OK.

## Settings reset: cause and proof (`settings_race_1455_vs_fix.png`, `race_repeats.txt`)
Toggle Contrast, then Text, in Settings, then load `index.html?station=<id>` and open Settings.
Panels, left to right: 1455 instant navigation, fix instant, 1455 at 6x CPU throttle (1.5 s wait), fix at 6x.
- 1455: the last-tapped setting (Text) reset in 4/4 instant runs and 1/1 throttled run. Contrast, tapped 1.5 s
  earlier, survived. That's the async IndexedDB flush: the file hadn't reached storage yet when the page navigated.
- Fix (localStorage mirror, newer copy wins): both survived in 4/4 instant runs and 1/1 throttled run.
- Script: `web_settings_race.js <url> <out> <station> <tag> <delayMs> <cpuThrottle>`.

## Full fresh day on 7f80869 (`fullday_hud_per_leg_7f80869.png`, `fullday_grade_settings_7f80869.png`)
`web_full_day_settings.js` = the repo's `web_full_day_check.js` (route replay, no shortcuts, no wrong picks) plus a
settings tail. Every leg was reached (tap-to-walk), about 28 fps.
- HUD after each leg: 7:30 -> 11:45 -> 12:45 -> 1:30 -> 2:30 -> 3:30 -> 4:15 -> 5:45 PM; clock-out $8 -> $80;
  home 6:00 PM; next morning 7:00 AM; Replay -> fresh 7:00 AM, $8, Energy 58, Rapport 50.
- Clock-out card: **Grade S (100%), 6 stations graded, Clean shift, +$72 pay (fixed), -20 energy, -5 rapport.**
- After Replay: Settings -> Contrast high + Text large, then a **page reload: both kept** (last panel).
- Not shown: the HUD Reset. My tap opened "Restart preview?" and the script didn't confirm it.
- A first attempt that turned Text large on *before* the day is not evidence: large text moved the travel card's
  Confirm button, so the scripted taps missed and the day stalled at the dish pit. That's a script limitation;
  real taps aren't affected.

## Unfinished pass ticket + reload on 7f80869 (`pass_reload_no_slip_7f80869.png`)
`web_reload_check.js <url> <out> pass 0`: `?station=pass`, one tap opens it, 3 big-button taps, reload.
Before and after: "No slips yet"; after the reload the hint says the half-plated ticket was cleared. The strict
half-plated case (one item on the plate, then a cold reload) is covered headless in `test_pass.gd` (4 checks;
a mutation that adds a slip on reopen fails 3 of them).

## Not covered here
- Android: the `.retest253` test APK from run 1459 (artifact 15790418080) is signed (v2/v3 verify) and labelled
  "WRR 253 Retest", but there was no device in this sandbox, so it is not play-tested.
- An independent review: this is the builder's own evidence, not acceptance.
