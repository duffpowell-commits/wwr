# WRR month prototype (WRR-MONTH-PROTO-001)

A 30-day November of day-to-day events for WRR, built as pure functions. **Prototype only:** not wired into the
game, its scenes or its save. The legacy `scripts/daily.gd`, `data/calendar.json`, `data/daily_events.json`
and `scripts/mornings.gd` are untouched.

- Code: `tools/wrr_month/wrr_month.gd` (state is one plain Dictionary; `to_save` / `from_save` survive JSON).
- Data: `tools/wrr_month/november.json` (fictional neighbours and places, explicit `tone`, no partner lines).
- Tests: `godot --headless --path . --script tools/wrr_month/test_wrr_month.gd [-- seeds]`, which should end with
  `WRR MONTH: 38 passed, 0 failed`. Each criterion was seen failing by breaking the rule it checks.

## Rules
- One headline a day: authored day > random event > bill notice. A bill waits at most one day, then takes the
  next day without an authored headline (no random event that day). Every bill is paid exactly once.
- A day's pick rolls once from (seed, day) and is stored; effects apply once. Reloading a morning never rerolls
  or charges twice. Seeds are held to 31 bits at `new_run` (`SEED_MASK`), so a save's seed survives JSON exactly
  (a seed above 2^53 used to round and change day 1).
- Quiet days about a third: a quiet day has no headline at all (a bill notice counts as a headline). Measured
  31.7% over 1000 seeds at `event_chance` 0.55 (band 25-40%). Dec 5: the first build counted bill days as
  quiet and reported 32.8% when the real figure was 19.4% (Codex review of 078f26b); fixed and retuned. Each month has a positive (day 6
  block party) and a negative (day 15 boiler) authored day, so both tones always happen; random events have no
  forced order. No random event repeats within 5 days.
- Weekly themes (settling in, money, people, pressure) double the weight of matching events.
- Choices can set a flag and a callback that fires days later (`vendor_short` -> `vendor_returns`).
- Pay: the main shift is a fixed $72 on every workday, events included. Optional extra shifts are their own
  income line (`income_lines.extra_shift`), $60 each, max 2 a week, cost energy. Extra-shift pay is a
  prototype number, not an approved balance change.
- Day 30 is the gala. `ending()` reports financial / relationship / fulfillment and the all-three epilogue;
  a generous route with 4 extra shifts reaches all three, doing nothing does not. `fresh_run()` starts over;
  after the final evening, repeated actions preserve the ending through JSON reload.

## Not done (needs a separate approved step)
Runtime integration (WRR day scene, save key, UI), gala/epilogue screens, real event writing, any partner line
(Duff approves those line by line), and any change to pay or the six stations.
