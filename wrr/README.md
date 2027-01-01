# Wash, Rinse, Regret

3i'd Fox Studios. A life sim inside a 3D street brawler: Duff works the line at The Ninth Round,
raises Octavia with Madison, and saves every dollar he can for her college fund, in a city where
almost everyone has joined fight club. Godot 4.8, GDScript, Compatibility renderer (phone + web).

Scope: `/mnt/project-files/wrr/scope-v1.html` and the interview log `interview.md` (Duff's answers win).
This folder is a new standalone project; the other folders in this repo (`town_3d`, `neighborhood_3d`, ...)
are the imported Duff Quest work and are untouched.

## What Milestone 1 plays

One full in-game day, start to finish, then day 2:

1. **Morning** at the apartment: walk around, pick ONE activity (feed Octavia, shadowbox, coffee with
   Madison), then the door to work. The bus costs $2.50 until the bus pass perk.
2. **Shift** at The Ninth Round (Sonny Dutton's place): an Overcooked-style kitchen. Crates, grill,
   fryer, chopping board, two plate spots, the pass, the trash. Tickets arrive on a rail and walk out if
   you're slow; food burns if you leave it. Grade A+ to F sets the tips. Pay = $11/h x 6 h + tips.
3. **Walk home**: the customer who sent his burger back waits at the bus stop with two friends. Street
   fight: light combo (3rd hit knocks down), heavy, dodge roll with i-frames, grab the trash can lid
   (hits harder, breaks after 5 hits), heat meter -> FINISH. Foes telegraph with a red ring and only two
   swing at once. A win gives +1 Strength. A loss costs a quarter of
   the cash on him (`Tune.LOSS_TAKES`), or nothing while he's behind on bills. Never the jar or the job.
4. **Evening**: one activity, plus the college-fund jar on the fridge (any slot, free). SPARE deposits
   everything except tonight's bills and the next bus.
5. **$100 milestone**: family moment, a real photo of the scene saved and hung on the fridge, a perk
   (monthly bus pass: free bus), and a story unlock stub (quest "Brittany's Big Idea", opens later).
6. **Night**: one last activity or sleep. Bills come out ($35/day; short = owed, carried over),
   calendar moves to day 2 (Tue, Mar 2). Save/load covers day, slot, money, fund, stats, perks, quests,
   milestones and photos.

## Milestone 2: brawler depth

- Fights raise Strength; Sonny Dutton teaches moves in a pad drill at The Ninth Round (the gym bag by
  the door is the morning activity): COUNTER PUNCH, HAYMAKER, STREET SWEEPER (`scripts/moves.gd`).
- Weapons: trash can lid, frying pan, folding chair, baby monitor (`Tune.WEAPONS`). Six finishers.
- Groups up to five; Madison tags in at home (TAG meter, once a fight). Fights come from the morning
  bus, the alley after the shift and the doorstep (`scripts/encounters.gd`).

## Milestone 3: calendar and family

- Each played day is a day in one month of Octavia's life: day 1 is March, Year 1, she's 6 months, and
  she starts college on day 211 (`scripts/cal.gd`), about 20 hours at ~6 minutes a day.
- She grows: baby, toddler, kid, big kid, teen. The crib becomes a play corner, family time changes
  with her age, and her line of the bills grows (`Tune.STAGE_BILLS`).
- Family events with choices (`data/family.json`): birthdays, first steps, first word, holidays, date
  night (bond 3), kindergarten, the tooth, science fair, permit, prom. Some end in a fridge photo, a real
  capture of the moment; the fridge shows up to nine.
- Random days (`data/days.json`): from day 3 a twist a day drawn from the run's seed (big tippers,
  sales, rent hikes, rushes, dead nights, critics, a full moon with an extra fight).

## Milestone 4: quests, batch 1, and Eastside

- Evenings: the door says GO OUT once a quest is open and leads to the city map (`scenes/city.gd`).
  Picking a quest step spends the evening; Eastside is a bus ride.
- Quests are data (`data/quests.json`), run by `scripts/quests.gd` and `scenes/quest.gd`: pages, a
  choice (some cost money, some roll an outcome), a fight, rewards (cash, jar, Strength, perks, flags,
  districts). A lost quest fight can be retried the next day; losing it costs what any lost fight does.
- Brittany's Big Idea (from $100, downtown): four schemes, food truck to the "honest scam".
- $500 opens Eastside: The League (ranks 10, 7, 3, then the title fight only on Octavia's birthday,
  Brittany in your corner), Coupon Wars (two grocery fights and the Coupon Queen), Daycare Waitlist
  (before kindergarten: the tour, the other parents, Ms. Prim's interview; daycare = Madison's shift
  pay each morning, a little more in the bills).
- Bosses don't get knocked down by everything; perks: Sonny's wraps ($500), good shoes ($1,000), the
  belt, the Coupon Queen's binder, daycare.

## Milestone 5: quests, batch 2, endings and credits

- All 14 quests (`data/quests.json`): plus No Sleep (day 2, while she's little; the Sandman), The Rival (a
  real kitchen cook-off judged by the neighborhood, then the brawl; Grandma's recipe bumps the grade),
  Grandma's Recipe, The Inspector (pay or refuse), The Debt (opens day 12; clears what's owed), Gentrified
  (up Flambé Nation's ladder to Blaze Bellamy in the walk-in; sell or keep the block), Cutest Baby Pageant,
  The Landlord (lobby, floor 20, the roof; keep your building or give the town to the tenants), Garage Sale
  Gauntlet, Gig Night. Districts: Uptown ($1,000), Old Town ($2,500), The Strip ($5,000).
- Six endings from the choices (`data/endings.json`), plus what the jar covers, shown on Octavia's first
  day of college (day 211). Then the credits, and the calendar keeps going.

## Milestone 6: replay and polish

- New Game+ (title, after the credits): a fresh calendar and jar, the moves and Strength kept, foes +35%.
- Random days per run plus each run's own prices (up to 12% either way); fights from the run's seed.
- Balance toward about 20 hours (`docs/BALANCE.md`): foes toughen over the calendar, Strength's damage
  caps at 30, punches are single-target, jabs don't cancel an incoming swing.
- Phones: SETTINGS (music, sound, LITE). LITE drops prop outlines, shadows and lamp shadows; it turns
  itself on when a 3D screen runs under 40 FPS for its first seconds.
- Art pass list: `docs/ART_PASS.md` (every placeholder slot).

## Controls

Landscape (a brawler needs two thumbs). Left thumb: stick. Right thumb: USE (home, kitchen) or
LIGHT / HEAVY / DODGE / GRAB / FINISH (street). The buttons take any finger, so the stick can stay held.
Keyboard for web: WASD/arrows, E use/grab, J light, K heavy, Space dodge, F finish.

## Run the checks

```sh
godot --headless --path . --import
tools/test.sh        # rule tests -> TESTS PASS
tools/autoplay.sh    # the whole day through the real screens -> AUTOPLAY PASS (+ screenshots, play_log.txt)
tools/export.sh      # web zip + debug APK
```

## Layout

- `scripts/` rules with no nodes: `kitchen_rules.gd`, `fight_rules.gd`, `economy.gd`, `cal.gd`,
  `tune.gd` (every gameplay number). `game.gd` is the autoload: state, save, sound, lines.
  `look.gd` cel shading + ink outlines + props, `ui.gd` comic UI, `stick.gd`, `pad_button.gd`.
- `scenes/` each screen, built in code: `title`, `home`, `story` (cards), `kitchen`, `street`, `milestone`.
- `data/lines.json` all player-facing lines (placeholder writing, see below).
- `models/` Duff, Madison, Brittany, Sonny and Octavia; `models/cast/` the 75 hand-built foes and bosses
  (`tools/cast/`), all on `cast_clips.res`; `models/surfaces/` painted tiles (`tools/places/`).
  `rig_actor.gd`, `shaders/ink_outline.gdshader`: copied unchanged from `neighborhood_3d/`.
  `audio/` copied clips, see `audio/SOURCES.md`.
- `tests/run_tests.gd`, `tools/` bots, autoplay, export, script check. `tools/` and `tests/` don't ship.

## Calls made for M1 (Duff can change any of them)

- Landscape, 960x540 base, stretches to any phone shape.
- One played day = one month of Octavia's life (M3), so the story reaches college in about 20 hours.
- The jar starts at $62 so a decent first day can reach the $100 milestone.
- Shift is 150 seconds; first ticket is always a Knockout Burger.
- Brittany appears
  as a text in the evening and in the quest unlock; her model is already here for later.
- All writing is placeholder by Claude (`data/lines.json`) for the WRR writing pass. Lines with Madison
  need Duff's OK before any build leaves the studio.
- The real restaurant and chef names never appear; a test scans every file for them.
- APKs from `tools/export.sh` are signed with Godot's auto-generated debug key, package
  `com.duffpowell.wrr`. Nothing here touches the studio keystone.
