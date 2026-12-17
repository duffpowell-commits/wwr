# WRR kitchen challenge progression (design only, WRR-ART-002 side task)

Status: **DRAFT, not approved, not implemented.** Owner: Duff. Drafted Dec 2, 2026 by Claude (lane B) on the
lead's and Vig's recommendation: plan now, build only after the baseline full day passes independent full-day review
(Blitzo) and the art corrections are verified on Duff's phone. Built as its own batch so it never muddies the
baseline's scores.

## What stays fixed

- Six stations, same order, same controls, same tap-only accessible path with no timing.
- Pay stays **$72 a shift, fixed**. Difficulty never touches money.
- Grading stays `day = clamp(1 - total mistake cost / 5)` with the shared `Shift.grade_for` thresholds. A harder day
  does not lower the bar; it gives more chances to slip, and a clean hard day still earns S.
- Saves: progression state is one integer, `day_index` (already implied by the day count). No new save fields beyond
  what the day count gives; a save-format change would need its own approval.
- Large text and high contrast work on every new element (tickets, timers, callouts).

## The idea in one line

Week 1 teaches each station alone. Week 2 overlaps tickets. Week 3 adds volume. Week 4 throws one complication a day.
Every rule is shown on a card before it applies, and every complication has a tap-only answer.

## Month curve (28 shifts, four weeks)

| Week | Name | Tickets | Overlap | Complication | Target clean-day rate (playtest) |
|---|---|---|---|---|---|
| 1 | Training | Today's counts (2 per station) | none | none | 80%+ |
| 2 | Lunch rush | +1 ticket at salad and pass | a second ticket arrives while the first is open (salad, pass) | none | 60-70% |
| 3 | Busy line | +1 at prep (third shelf), +1 basket at fryer | overlap at grill and fryer too | none | 50-60% |
| 4 | Short-staffed | as week 3 | as week 3 | one per shift, from the table below | 40-50% |

Days 7, 14, 21 and 28 are lighter "breather" shifts (week 1 load) so a bad streak can't snowball.

## Overlapping tickets (week 2+)

- A ticket rail at the top of salad and pass shows up to two tickets. The second slides in after a short delay
  (tuned per station, TUNE slider, default 20 s of station time, paused with the game).
- The player works either ticket in any order. The gold highlight shows which ticket a tap goes to; tapping a ticket
  switches. The big tap-only button always finishes the oldest ticket first, so the accessible path never has to choose.
- A wrong item is a slip as today. There is no penalty for which ticket you work first.

## Escalating workload (week 3+)

- Counts go up by one round at a time, never two stations in the same step.
- Station time limits do not shrink. Workload grows by rounds, not by speed, so the tap-only path stays untimed.

## Complications (week 4, one per shift, announced on the shift card)

| Complication | What happens | Answer (always tap-only) | Cost if ignored |
|---|---|---|---|
| 86'd item | One salad topping runs out mid-shift; its bin greys out | Pick the sub shown on the ticket | slip |
| Rush ticket | One pass ticket is marked RUSH | Ring it before the other | slip if late (no timer on the accessible path: RUSH just jumps the queue) |
| Allergy flag | A ticket says NO CHEDDAR (or NO TOMATO) | Leave that item off | slip |
| Slow dish machine | Dish pit needs one extra sanitize step | Follow the new step card | slip |
| Fryer temp drop | Gold band narrows for one basket | Wait for the light | burn (already a burn today) |

Complications reuse existing slip/burn costs. They never add a new cost type, so the grade table stays valid.
The allergy flag is why tomato and cheddar have to read without labels: it's the first rule that asks the player to
spot them in a bowl.

## Feedback

- Shift card before clocking in: "Week 2: tickets overlap at salad and pass." One line, dismissable.
- Close card adds one line: "Hardest part today: Pass, 2 tickets at once." No new screens.
- First time each complication appears, its card shows a one-image how-to.

## Measures before it ships (playtest gates)

1. Baseline full day accepted by Blitzo (independent full-day play) and Duff's phone check, with the current fixed
   difficulty. **Nothing here starts before that.**
2. Prototype behind a dev flag. Independent full-month play (or a scripted month plus one real played week per tier).
3. Clean-day rates per week land inside the table's targets. If week 4 is below 40%, cut a complication, don't
   loosen the grade.
4. Tap-only path finishes every week-4 shift with zero timing input.
5. Frame time on the S26 with two tickets on screen stays within the current station budget.

## Out of scope

Pay changes, new stations, new save fields, timers on the accessible path, release, main merge.

## Open questions for Duff

1. Four-week month with breather days, or a flat ramp?
2. Which complications fit the restaurant? (Cut any that don't.)
3. Should a bad day carry anything into the next (rapport hit, chef's mood), or stay self-contained? Today it's
   self-contained.
