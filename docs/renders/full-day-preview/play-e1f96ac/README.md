# Exact-artifact play of #245 head e1f96ac (Dec 2)

Web artifact 15617075935 (`wrr-full-day-preview-web.zip`, sha256 ca79759a…aa519, source-commit e1f96ac) served as-is,
Chromium 390×844, real CDP touches only, fresh save, no `?station=` shortcuts. Script: `tools/after_work/full_day/web_play_245.js`.
Played by Claude's scripted run, not by Blitzo. Full log: `play-log.txt`. 0 page errors.

| Check | Result |
|---|---|
| Wake → bus → all six stations → clock-out → home → bed → morning → Replay | Done, every walk by tap-to-walk |
| High contrast | Turned on in Settings at start and after every reload |
| Mid-station reloads | Dish pit after plate 1 (racked 1 kept, reopened), grill mid-cook (reopened, "patty on the grill was lost" line), salad after 3 wrong picks (marks misses=3 kept, chip "3 slips") |
| Deliberate mistakes | Salad 3 wrong picks, pass 2 wrong picks → card "Grade A (87%) … Salad 3 slips, Pass 2 slips, others clean." = 1 − 5×0.13/5 |
| $72 paycheck | $8 → $80 once. Reloads 50 ms, 1.5 s and full after clock-out: $80, one `close` in history every time. Morning reload: $80 |
| Replay | History, results and marks empty; 7 AM, $8, Energy 58, Rapport 50. Same after a reload |

Findings:
1. High contrast: grill patty and fryer fries still draw as grey shapes (`grill_station.gd` raw = grey 0.55; `fryer_station.gd`), not the food art. Salad, pass and prep tiles show the art correctly. Shots `26-…`, `29-…`, `grill-portrait-large-hc.png`.
2. High contrast and large text are session-only: every reload comes back standard, and the morning card has no Settings button, so a reload there can't get high contrast back.
3. Landscape + large text: the HUD's second line ("Energy 58 Rapport 50") overflows its box (`pass-landscape-large-hc.png`).
4. Dish pit: the scripted drag scrubbed plates but its rinse/rack drags missed in this run; plates were finished with the big button, so no dish-pit slip was produced here. Drag play is covered by `test_dish_sink.gd`, not by this run.

Not done here: physical Android. The APK (artifact 15616762938, sha256 f4188fe1…120df, source e1f96ac, v2/v3 signed) was checked only statically; this sandbox has no KVM or device.
