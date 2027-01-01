# WRR variety: the seven ideas, on one build

Base: the private variety build `44031556` (on main `44b8a0f2`), then this branch's own commits, joined with PR #71 at `c4687c9e`, which merges first.
Plan: Duff's "Break the Monotony" doc (Dec 26, all seven approved). Rules tests: `tests/variety_rules.gd`. Real screens:
`SEGMENTS=variety tools/autoplay.sh`. Film: `--segments=variety_film` with `--write-movie`.

| Idea | What plays | Where | From |
|---|---|---|---|
| 1 Shift incidents | One shift a week: staff callout, catering rush, or the grill or fryer needs a reset | `KitchenRules.scheduled_incident` | private build |
| 2 Stations | One shift a week: prep, grill, expo or closing, each with its own goal; NORMAL SHIFT is always there | `scheduled_duty` | private build |
| 3 Regulars | Sir Sends-It-Back's Knockout Burger, first ticket, with his last six visits | `scheduled_regular`, `Game.regular_history` | private build |
| 4 Days off | Rest, family or work, one weekday a week with nobody due that evening | `Game.take_day_off` | private build. Here it gives +2, not +1, neither a fight on the bus he won't take nor being short on tonight's bills hides it: the card says how short, and it carries over |
| 5 Neighborhood | Summer bench, winter puddles downtown | `Places.street_dressing` | private build |
| 6 Other conflicts | Leave the bus stop brawl by the crosswalk (private build). TALK IT OUT and WALK THE INTERN OUT (new) | `Encounters.vary`, `FightRules.mode` | both |
| 7 Career | First service and trust (private build), then TRAINER: a new cook; SHIFT LEAD: the pace of a quiet shift (new) | `Career`, `Game.career_progress` | both |

## Rules that hold
- Days 1 and 2 are untouched. Walk-home kinds start on day 5. One kitchen change a day at most.
- A talk or a walk settles under the same id as the brawl it stands in for (`fight:bus_stop`, `fight:dine_dash`), so the save, Continue
  and #71's rotation don't know the difference. A lost one costs a quarter of his cash like any fight (Jan 1, 2027).
- A shift is paid once: `get_paid` with a service count returns nothing the second time.
- Save version stays 7. New fields: `career_progress`, `regular_history`, `cook_trained`. A file without them opens with all three at rest.
- **The walk-home words** are under `drafts` in `data/lines.json`, all eleven OK'd by Duff on Dec 29. With `ok` set to false the screens use plain words.
- No new art. The new cook is The Intern (`cast/the_intern`), who is already two other people's intern. Duff said yes to that on Dec 29.

## Known gaps
- Shift goals pay nothing. The plan allows an optional bonus; that's Duff's call.
- Four shifts in ten have something different in the kitchen. A denser week was tried and set aside.
- On story cards the picture is the stock one for the place.
- Not run on a phone. Frame rate with one more person on the street isn't measured there.

## PR #71 is joined in
#71's own code is unchanged. Both sides had added to the same places, and both were kept: the end of `lines.json` (`evening_alt` and
`drafts`), the end of `encounters.gd`, `game.gd` beside `line()` (`draft` and `home_line`) and in `get_paid` (#71's `round_money` around
this branch's sums), `home.gd` `_activity_line`, and the test list. #71's test compares a whole save with an old file, so it allows for
the three new fields at their starting values. The walk home checks in `tests/variety_rules.gd` switch themselves on when #71 is there.
