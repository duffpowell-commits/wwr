# Wash, Rinse, Regret (Milestone 1)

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
   swing at once. Win or lose, money and the job are untouched (pillar). A win gives +1 Strength.
4. **Evening**: one activity, plus the college-fund jar on the fridge (any slot, free). SPARE deposits
   everything except tonight's bills and the next bus.
5. **$100 milestone**: family moment, a real photo of the scene saved and hung on the fridge, a perk
   (monthly bus pass: free bus), and a story unlock stub (quest "Brittany's Big Idea", opens later).
6. **Night**: one last activity or sleep. Bills come out ($35/day; short = owed, carried over),
   calendar moves to day 2 (Tue, Mar 2). Save/load covers day, slot, money, fund, stats, perks, quests,
   milestones and photos.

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
- `models/` Duff, Madison, Brittany and the crowd (sendback, coupon, camper, mike) with their clips,
  `rig_actor.gd`, `shaders/ink_outline.gdshader`: copied unchanged from `neighborhood_3d/`.
  `audio/` copied clips, see `audio/SOURCES.md`.
- `tests/run_tests.gd`, `tools/` bots, autoplay, export, script check. `tools/` and `tests/` don't ship.

## Calls made for M1 (Duff can change any of them)

- Landscape, 960x540 base, stretches to any phone shape.
- Day 1 is Mon, Mar 1; Octavia starts at 6 months and gains a month every 30 days (growth itself is M3).
- The jar starts at $62 so a decent first day can reach the $100 milestone.
- Shift is 150 seconds; first ticket is always a Knockout Burger.
- Sonny Dutton has no model yet (lines only). Octavia is a placeholder primitive baby. Brittany appears
  as a text in the evening and in the quest unlock; her model is already here for later.
- All writing is placeholder by Claude (`data/lines.json`) for the WRR writing pass. Lines with Madison
  need Duff's OK before any build leaves the studio.
- The real restaurant and chef names never appear; a test scans every file for them.
- APKs from `tools/export.sh` are signed with Godot's auto-generated debug key, package
  `com.duffpowell.wrr`. Nothing here touches the studio keystone.
