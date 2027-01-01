# WRR handoff

**State (Dec 16, 2026):** M1-M6 built on branch `claude/project-thread-m0z93o`, draft PR #2 (one
stacked PR: this session could push only to that branch). Not merged. Review route: Codex watches
GitHub (label `needs-codex-review`). Per-milestone heads and builds are listed in the PR body and in
`/mnt/project-files/wrr/m1` ... `m6`. See `../README.md` for what plays.

## A lost fight costs cash (Jan 1, 2027)
Duff: "losing fights in wrr should make you lose money on hand", then "A quarter is right", then "Skip it when behind". This replaces the old pillar that fights leave money alone.
- `Game.fight_over()` takes `Tune.LOSS_TAKES` (.25) of `cash` on any loss, in the same save as the result, and returns what it took.
  While he owes on bills (`owed` > 0) a loss takes nothing. Every street fight
  goes through it: brawls, walks home that THEY GOT THROUGH, talks, quest fights. A quest's own `lose` reward still comes after it. Octavia's jar, what
  he owes, his job and his wage are never touched. A cook-off lost on the cooking isn't a fight and costs nothing.
- The card: `FightWords.purse()`, over the line `FightWords.lost()` picks: `fight_lose`, `fight_lose_broke` or `fight_lose_behind`. No new save fields.
- Tests: `test_losing_costs_cash`, `test_losing_often_gets_by`; on the real screens `check_lost_walk_home` (`SEGMENTS=resume tools/autoplay.sh`).
- What it does to the money: `BALANCE.md`.

## The Android app updates itself (Jan 1, 2027)
Duff: "Make that a standard too please...the update", "For games I mean". Every build of main goes to the public download page (Releases, "dev":
`wrr-<build>.apk` and `version.json`), and the app on a phone offers it on the title screen. SETTINGS names the build and has UPDATE.
- `scripts/updater.gd` (autoload `Updater`), taken from Total Foxup's. It only speaks while `title.gd` says `on_title()`: no card open, nothing
  being played. It opens nothing whose SHA-256 isn't the page's. On only when `build_code.txt` is in the app, which CI's Android job alone writes,
  so the web build, the Play bundle and `tools/export.sh` never look.
- `build.yml`: the version code is the run number now, for the "Android" preset only (the 10 in `export_presets.cfg` is the last one set by hand).
  `publish` runs on main only, after android, web and updater. `tools/put_up.py` does the writing: what the page advertises is never touched, so
  starting a run again changes nothing, and it keeps the build before for a phone that was just told about it (`tools/put_up_tests.py`).
- An offer whose file is gone reads the page again and fetches what it names now. Requests stay off threads: calling one off waited for the thread,
  and on a dead signal that froze the game.
- `tests/updater_tests.gd` (add `-- <folder>` under xvfb for the real title, with pictures). `tools/check_update_apk.sh` reads a finished APK.
- `tools/update_on_android.sh` is an update on a real Android, in CI's emulator: start "build" by hand on main, or with `from_run`. No phone needed.
- Changing the save file, the package name or the signing key breaks this for everybody who has the app.

## Every combat move, looked at (Dec 30, 2026)
Duff: "Do a combat animation review of wrr ... fix as needed, add them where needed". `tools/fight_moves.tscn` films every move in the real street, one at
a time, and writes where every hand and foot was (`-- --out=dir [--only=jab,guard] [--close]`, with `--write-movie x.avi --fixed-fps 60`).
- `tools/fight/moves.json`: the moves nobody had a clip for, written like `cast.json`: Duff's dodge, STREET SWEEPER, haymaker, pick-up, two ways of talking,
  three ways of winning; the cast's duck, overhead, shove, slap, headbutt. `tools/fight/mover.gd` makes more out of what there is: the other hand's
  punch, Duff's kick on anybody, a guard that walks, a side-step. Then `godot --headless --path . --script tools/bake_fight.gd` -> `models/fight/*_moves.res`.
- `rig_actor.gd` `learn()` gives an actor those (street and Sonny's drill). A clip there wins over one with the same name in `rig/`. `move_by()` picks
  walk, backwards or side-step from which way he's really going, `cover()` is fists up.
- `data/fight_styles.json`: two swings each for everybody who fights. A new foe needs a line. The ring says when it lands, whichever it is.
- `street.gd`: `_blow()` and `_foe_swings()` run a clip so it's there when the rules land it (`lands` in the baked file). `_lean()` takes a body up to .5 m
  closer for the blow, in the drawing only.
- The blow that ends a fight is left alone for `LAST_BLOW` (.35 s) before anybody celebrates or gloats (`_sync()`, `since_over`). A new finisher: add it to
  `last_blows()` in `tests/moves_rules.gd`.
- `_in_his_way()`: when somebody on his feet stands between Duff and the camera, it lifts from `CAM_AT` to `CAM_OVER` to look over him, and settles
  slowly back. `in_sight()` and `over_the_set()` in the tests: he's in sight in whole fights, and nothing in any place hangs in front of the high view.
- Vig's build 213 had the alley's floor drawn over the fighters for 1.5 s, in a browser. The floor was two triangles 44 m long, and with the camera
  1.3 m back from the middle their near corners were level with it. `SetKit.floor_()` lays floors in 2 m squares now, and `past_the_camera()` checks
  every place: nothing you can see may reach back past the camera. Mind that with any long box or sheet on the near side.
- Nothing here is told to the rules. `tests/moves_rules.gd` plays six whole fights twice, drawn and not drawn, and wants the same numbers.

## Food in his hands, and nobody's hands on their crotch (Dec 30, 2026)
Duff: "Duff needs to hold the ingredients in front of him", and on his idle: "It looks like he's covering his crotch".
- `tools/held/carry.json`: where his hands go on each food, `tools/held/carrier.gd` how he carries (both hands under its sides, in front of his chest).
  `tools/bake_held.gd` bakes them to `models/held/carry_<food>.res` with the weapons. New food needs a line there and in `KitchenRules.ITEM_NAMES`.
- `kitchen.gd` `_sync_held()` hangs it from his right hand with `arm()`, and slides it off the station while his arms come up (`LIFT`).
- His home and kitchen idle (`models/ordinary/duff.tres`) keeps its stance. `tools/idles/easy.json` says where the hands are, `tools/bake_easy.gd` writes them in.
- `tests/hands_rules.gd` looks at every idle from the cameras that show it, with the hand's real shape. 26 more had a hand there and moved (`cast.json`).
  List them: `godot --headless --path . --script tools/idle_hands.gd`.
- `tests/carry_rules.gd` works a real shift. Look: `tools/carry_lab.tscn`, film: `tools/carry_film.tscn` (`-- --idle`, `--wide`).

## The Android app is a release build (Dec 30, 2026)
Duff: "make WRR's APK a release build". CI exports the "Android" preset with `--export-release`, signed with the same studio key, and fails if
the APK is debuggable. `version/code` was 10 here; CI puts the run number in since Jan 1 (above). The web build and `tools/export.sh` are still debug exports.

## The Android app runs on 32-bit phones too (Dec 30, 2026)
Duff: "Yes, add 32-bit". `architectures/armeabi-v7a=true` in the "Android" preset, so one APK holds both and grows from about 125 to 154 MB. Same
package, version code and signing key, so it installs over the one people have. Android 7 and up, OpenGL ES 3.0. Never run on a real 32-bit phone yet.

## What he picks up is in his hands (Dec 30, 2026)
Vig on #74: the chair hung edge-on through Duff's body and his hands came off it in the swing. Everything he picked up floated beside him like that.
- `tools/held/held.json`: for the chair, lid, pan and baby monitor, how he stands with it, a `swing` (LIGHT) and a `smash` (HEAVY and the finisher).
  The thing is what's posed, and `tools/held/holder.gd` takes his hands to its grips. Then `godot --headless --path . --script tools/bake_held.gd`
  writes `models/held/<thing>.res`, with a walk and a run too.
- `rig_actor.gd` `arm(kind, thing)` hangs it from his right hand and swaps those clips in, `arm("")` gives him his own back. The rules land the hit
  when they always did (`SWING_LANDS`, `SMASH_LANDS` in street.gd). The chair folds up in his hands (`chair_folded`).
- `tests/held_rules.gd`: hands on it, never through him. Look: `tools/held_lab.tscn -- --kind=lid`. Real buttons: `SEGMENTS=held tools/autoplay.sh`.
- Also: when it's The Intern who goes down on a walk home, Duff stays on his feet.

## Everybody has an idle of their own (Dec 30, 2026)
Duff: "We still need individualized idles for each character". Before, Duff, Madison, Sonny and Brittany each had one in one place and
everybody else shared a single clip. Now all 80 (everyone in `data/art.json` but Octavia, who has her own clips per age) stand their own way,
in fights and out of them.
- `tools/idles/cast.json` is the whole thing: one line each, with `why` they stand like that, the pose, what they do and when (`does`), and
  what rocks (`rocks`: what, how far, times a loop, where it starts). `tools/idles/poser.gd` explains the numbers.
- Change a line, then `godot --headless --path . --script tools/bake_idles.gd [-- --only=mr_silk]`. It works the arms and legs out on that
  body and writes `models/idles/<who>.res`: an idle, and for everybody on the shared cast clips a walk (their legs from the cast walk, the
  rest from how they stand, hips and leg sockets fitted to their body like the shared clips in `rig_actor.gd` `_fitted`). A test fails if you
  forget to bake.
- They're plain clips, played like the old one, so a crowd costs the phone nothing extra. `Art.actor` hands them out (`use_manner`). The
  approved home, kitchen and corner idles still win in those places (`ORDINARY_SCENES`). Guard, hits and timing didn't change.
- Look at them: `tools/idle_lab.tscn -- --who=a,b --at=2.4 --out=x.png`, or film them all with `tools/idle_film.tscn` (`--page=all`, `0` to `9`).
- Somebody new in `art.json` needs a line and a bake, `tests/idle_rules.gd` says so. It also checks feet, loops, and that no two stand alike.
- Stepping in to counter, Duff now swings round to his man instead of snapping.

## Bodies react to hits (Dec 30, 2026)
Duff: "Wrr needs combat reactions too". Before, everybody had one hit move, one knockout and a hunch for a knockdown, whatever hit them.
- `scripts/reaction.gd` (`actor.react`): springs on top of the clip. `jolt(way, power, spin, low)`; stances `stumble`, `winded`, `cower`.
- `scripts/fight_reactions.gd`: the street reads it the rules' events and it moves the bodies (how hard by punch, which way by side, blocked,
  missed, guard broken, knocked down, K.O., people near it flinch, The Intern covers up). It never writes to `FightRules`: `SEGMENTS=reactions` checks.
- `scripts/get_up.gd`: the cast's get-up, four poses made into a clip when a body is fitted. A knockdown is `flyup`, flat, `getup`, inside the rules' own time.
- Bodies slide to where a knockback puts them (`place`), and a jab's or haymaker's fist now arrives when the rules land it (`JAB_LANDS`, `HOOK_LANDS`).
  No damage, range or timing changed. A hit stands the fight still for a moment (`hitstop` in street.gd), so that goes by damage alone, never by
  how the hit looks: `tests/street_rules.gd` counts the ticks on the real street.
- Who hit him with what is `by` and `kind`, set from each batch of events (`fresh`): Duff's `swing` is stale during a finisher, and what he's
  holding was never Madison's.
- Look at them: `tools/reaction_lab.tscn`, `tools/clip_lab.tscn`. Film every one: `--segments=react_film`, `--part=1/4` to split it.

## The counter reaches (Dec 30, 2026, on #72)
Duff: "when you dodge you're too far away for counter attack to work". He was right: a roll back or sideways ended 2 to 3.2 m off and
LIGHT reaches 1.4, so COUNTER missed every time unless he rolled past the man.
- Slip a swing (`FightRules._slip`: it missed him while he rolled, or while COUNTER was lit) and COUNTER steps in to that man first
  (`_step_in`, `COUNTER_STEP*`), from as far as holding the stick away can take him. Nobody can hit him until it lands, and not a moment
  longer (`covered`). A roll nobody swung at earns nothing: the button stays a plain LIGHT, however near a man is (`_counter_lands`).
- `COUNTER_DMG` went from 20 to 13 to keep whole fights as hard: 2,160 fights a player before and after, average 89.9% -> 90.0% won,
  good 99.3% -> 99.3%, sloppy 24.2% -> 26.4%. The dodge itself is untouched.
- It always reaches: Duff's call, Dec 30, "Always for wrr" (it replaces the 4.5 m he'd picked earlier that day). `COUNTER_STEP` is 6 m and
  the longest way back in tests needs 5.8. He aims `COUNTER_LEAD` long, stops early, and stays on his man till the punch lands.
- Tests: `tests/counter_rules.gd` (every foe in every fight, five ways to roll). Real buttons: `SEGMENTS=counter tools/autoplay.sh`.

## Falcor's Fleas (#33) and Bus Pass Math (#34), on the live build (Dec 23, 2026, on #61)
- **Falcor's Fleas** is fought in its own pet store (`scripts/places_pets.gd`, set `pet_store`), not in Price Pharaoh's with another sign. Its third foe is
  **A Very Large Cat** (`models/cast/large_cat.glb`, `large_cat()` in `tools/cast/people_quests.py`), the 76th body. Look: `set_audit.tscn -- --only=pets`.
- **Bus Pass Math** (#34) is fought on the 7:10 itself (set `bus`). It opens with the bus pass, not on a date.
- Their loss cards have their own lines. The autoplay map and picture checks count quests and steps from the data now.
- **Backdrops** weigh 2.99 of the 3.0 MB the test allows: the next picture needs a smaller one somewhere, or a new limit.

## After the jam: the pause button and the small breaks (Dec 23, 2026, on #61)
- **Pause** (`scripts/pause_menu.gd`, a layer of its own in `main.gd`): a screen that can be paused has `can_pause()` and `quit_note()` (street, kitchen,
  training). The button sits at `PauseMenu.spot()`, which the foes' bars keep off. Esc or P, a phone's back button (project setting `quit_on_go_back` is off,
  so the back button is ours everywhere: it quits from any other screen, as before) and leaving the app (phone and browser builds) pause too.
  QUIT goes to the title without saving. The menu says what that costs here (`quit_note()`): a shift or a commute fight starts over, a quest waits for
  another night. Check: `SEGMENTS=pause`.
- **Who holds the game still:** `Game.hold(who, on)`. The pause menu and "turn your phone" each let go of their own hold only. Never set `paused` yourself.
- **A quest's result is saved the moment its fight ends** (`Quests.settle`, called from `scenes/street.gd`), before a word of it is shown. It used to be saved
  after the last page, so closing the game on the K.O. card or a page after it lost the step and its reward, in every quest. Check: `SEGMENTS=resume`.
- **LANDLORD NOTE** days stop once the fight on his roof is won (`Game.today`, `LANDLORD_BEATEN`).
- **A choice's fight** (three of Brittany's schemes, the inspector's shakedown) says how it went: `won` and `lost` pages beside its `fight` in
  `quests.json` (`Quests.fight_pages`). The eight lines are Claude's and wait on Vig's read.
- The cook-off's button says START COOKING. People who leave are "Walked" on every screen.
- **Still open from the Dec 23 count** (`/mnt/project-files/wrr/next-version.md`): boss music, thumb buttons over fighters at 320x180, the second half.

## Today's combined jam build (Dec 23, 2026, on #60)
Duff: "I wanted wrr complete". On top of the match pass:
- **The way to work** (`main.way_to_work`): closing the game on the bus keeps the commute's fight and Sonny's pads (`done_today` "to_gym", "trained"). Check: `SEGMENTS=resume`.
- **Big money has commas** (`Economy.money`).
- **#52** (the truck's name, the carts' noses) and **#36** ($10,000 and $25,000 fridge photos, `SEGMENTS=big_jar`). `backdrops` with the truck were rendered again.
- **The script:** the 214 lines Vig passed on Dec 23 (`/mnt/project-files/wrr/script/`). 40 more wait for Vig's pass. Script notes that need code (landlord notes after he's beaten, one fare line) aren't in yet.
- Not in: #33, #34, boss music.

## Match pass: fights where the story says, screens in the game's look, Octavia moves (Dec 23, 2026, draft)
Duff asked for "the wrong places" fixed and "everything matched". Set dressing and pictures only: no fight, kitchen, money or quest rule changed.
- **Places:** `places_tower.gd` (lobby, lawyers), `places_lots.gd` (store lot, daycare lot, a reusable `car()` and `cart()`), `places_strip.gd`,
  `places_attic.gd`, `places_kitchen.gd` (the inspector), `places_events.gd` (the 7:05 bus, Vic's street, the cook-off, the garage sale with and
  without the crib). `Places.dress` builds them and `Places.light` lights them. `Encounters` says which fight goes where. `Places.W` is 22 now and
  floors run to z 9, so the camera never sees past an edge.
- **Rule that guards it:** `test_story_places` (the `STORY` table): each fight is in its place, and the thing its story talks about is really built
  (`SetKit.mark`) and in the opening shot. `tools/place_cost.gd` prints surfaces, triangles and build time per place. Heaviest: the daycare lot (46,800
  triangles, 297,000 drawn a frame with the cast) and the store lot (39,000; 301,000). The lunch-rush kitchen draws 290,000. Quick test look: `run_tests.gd -- --only=test_places,test_story_places`.
- **Pictures behind cards:** `scripts/backdrops.gd` + `models/backdrops/` (48 stills and the city map). CHANGED A PLACE OR A MODEL? Run
  `tools/backdrop_art.sh` (all, about a minute) or `tools/backdrop_art.sh id,id`. `Ui.card` dims less over them (`root` meta `dim`).
- **City map:** `scenes/city.gd` over a still of `tools/town_model.gd`. Tap a district's sign, its quests open in the drawer. The bots use `pick_quest(id)`.
- **Icon and opening screen:** `models/icon/`, made by the backdrop tool from Duff's own model; the studio's fox badge, unaltered, is the boot image.
- **Octavia:** 21 bones per age (`tools/octavia/rig.py`), clips idle, wave, bounce, pose, hug, walk; `scripts/octavia_moves.gd` plays them at home, in photos
  and in the college scene, where she hugs both parents. Shape and paint are byte-for-byte the approved models (a test holds
  their hashes), but for one thing Duff picked on Dec 23: the baby's onesie is mint (`tools/octavia/onesie.py`), because the pink was so near her skin.
- `tools/whole_run.sh` stalled on day 3 since Duffphone: the bot pressed the PHONE button under Madison's heart card. The bot skips it now.
- **After a choice** the picture is the fight's, if the choice turned into one (`Backdrops.for_outcome`), on its page and on the way home. Short on fare,
  the way to work is ON FOOT past the bus stop, and the 7:10 line stays off the card (`Backdrops.for_commute`).
- **Looked at:** `docs/renders/match_pass/`: before and after, and every new place with the HUD on and with Duff at the left end, the right end and the front,
  seen by a builder who made none of it. The prop test can't tell when a fighter or a button covers something; those pictures are the check for that.
- **Known gaps:** no phone run yet (frame rate in the two lots first).
  A morning he walks can still bring the fight on the bus. Her face and fingers don't move.

## Portraits and small breaks (Dec 23, 2026, on #59 after its review)
- **Portraits** (Duff: "Yes, use them"): Sonny, Madison, Brittany, and Octavia at four ages, beside the words on every card where they talk
  (`Ui.card`'s `who`, or worked out by `Art.speaker`). Rebuild: `tools/portraits.tscn`, then `tools/portrait_tiles.py`. Checks: `test_portraits`, `SEGMENTS=faces`.
- **NEW GAME and NEW GAME+ ask first** when there's a save (`title.gd` `_start_over`). Check: `SEGMENTS=title`.
- **`bonk.wav` was never copied in**, so a burnt patty, a missed pad, a blocked punch and a breaking weapon were silent. `test_sounds_exist`
  fails if a scene asks for a sound or song that isn't in `audio/`.

## Duffphone (Dec 22, 2026, branch `duff/project-thread-81vhw4-duffphone`, draft, on top of #58)
Duff: "Yes, add Duffphone" (Messages and Glitch only), "Use the fox" (Glitch's face).
- **PHONE** at home, under the top bar, from the first evening on. It spends no slot and no money, and the room holds still while it's out.
- **Messages** (`scripts/texts.gd`): Brittany's text, the reply and her answer. `Game.texts` keeps the day and the reply's number.
- **Glitch** (`scripts/glitch.gd`): only lines that are true in the save, never the same twice running, no quest named. Words are in
  `data/lines.json` "glitch" (Duff, Dec 22: "Keep Glitch's lines"). Pay is what the shift paid (`Game.last_pay`), not today's wage.
- A text that comes while the phone is out lands in it, is saved at once, and pops up after if he didn't look.
- While the phone, a card or the jar is up, the stick and USE take no fingers (`blocked`), held ones included.
- Screen: `scripts/duffphone.gd`, drawn in code. Face: `models/phone/glitch.png` (see PROVENANCE.md). Look: panel C of the approved board.
- Not in: Banking, Calendar, Maps and the rest of the old design.
- Checks: `test_duffphone`, `SEGMENTS=phone,text`.

## The town gets harder (Dec 22, 2026, branch `duff/project-thread-81vhw4-harder`, draft, on top of #57)
Duff: "Wrr is too easy all around", "All equally", "Dont over do it, no dark souls".
- **The climb:** `Tune.ramp(day)`, 0 for the first three days (fights and shifts now start higher, see below), half by about day 30, 1 at day 113. Every number is in `tune.gd`.
- **Fights** (`fight_rules.gd`, `help.ramp`): foes block after a jab (HEAVY, a counter, a weapon or FINISH breaks it), swing twice,
  step in as they swing, keep their feet after getting up, and come three at a time from a crowd. Strength climbs slowly
  instead of peaking by day 10, a weapon multiplies the swing but not Strength, and one swing hits a crowd for less.
- **Shifts** (`kitchen_rules.gd`, `ramp`): tickets closer together, less patient, more Main Events.
- **Money** (`economy.gd`, `Game.bill_lines`): rent climbs, groceries arrive, Octavia costs more, and the building has upkeep.
- **Falling behind:** `Game.losses` and `bad_shifts` ease the next one, up to three steps, until the first good one: softer hits, less health,
  two at a time and then one. An F every single day still covers the bills to day 211 (`test_town_gets_harder`).
- Look: a blue ring and raised fists = blocking. `rig_actor.hold()` freezes a clip for it. Stills: `tools/guard_stills.tscn`.
- **Whose bar is whose** (`foe_bars.gd`): a bar keeps off faces, and off other men's bodies when there's room (`ON_BODY`). A moved one has a line with a pin on his head.
- **City map**: the top bar gets its own row when it's too long for the title's (late in the game on 16:9).
- **Tests never touch the player's files**: `tools/own_files.gd` lists them before and after. `Game.try_path` is TRY DAY 30's save.
- Balance: `tools/difficulty.gd` (days across the calendar, with and without home buffs), `tools/whole_run.sh`.

### After Duff played it ("Still too easy", on day 1 to 3)
- **Fights start part way up the climb:** `Tune.fight_ramp(day)` is 0.25 on day 1, `Tune.shift_ramp(day)` 0.3. Money still starts at 0.
- **Foes keep up with him:** Duff's punches double in two weeks, so `Tune.tough(day)` adds health early (up to 60%), and `FOE_TOUGH` 20% to all.
- **Crowds take turns:** `gate` in `fight_rules.gd` spaces the swings out (`TURN_GAP`, `RAMP_GAP`), and a hit gives Duff `HURT_SAFE` seconds.
- **Rings say everything:** growing red = a swing, still blue = blocking, wide yellow = he missed, hit him now (`OPEN_DMG`), shrinking
  white = he pulled it and the real one is coming (from about day 15, `FAKE_FROM`). Stills: `tools/guard_stills.tscn`.
- **No one-button wins:** a second HEAVY running gets ducked, and hitting a man on the floor doesn't keep him there.
- **Shifts:** one rush a shift (`SQUEEZE`), two tickets at once.
- **TRY DAY 30** on the title, only in app files exported with the `test_build` feature. Its own save (`Game.start_try`), segment `try`.
- **Brittany's text** waits for a reply (`home.gd _phone_buzz`, `lines.json` "brittany_replies", `Game.texts`), segment `text`.
- Made-up players: `masher`, `kicker`, `sloppy`, `average`, `good` (`tools/bots.gd`). `tools/difficulty.gd -- --only=fights --bare`.

## Every time slot gives a buff, home's the strongest (Dec 22, 2026, branch `duff/project-thread-81vhw4-madison`, draft, on top of #56)
Duff: "there should be a bonus for spending time with Madison", "every time slot taken provides a buff, madison doesnt, home
buffs should be the strongest".
- **Rules:** `scripts/buffs.gd`, numbers in `tune.gd`. A morning's pick helps that day, an evening's or night's helps the next.
  The same buff twice for one day is one buff. `Game.buffs` holds buff id -> days; older saves have none and open fine.
- **Madison's hearts** come from `bond`, which every save already had. Each heart starts her TAG fuller and adds to her hits.
  `Encounters.HEARTS_TO_JOIN` says which fights she joins at how many.
- **Screens:** `scripts/picker.gd` in the apartment (chips, hearts, what's on), the DAY card, the shift card, the fight card.
- **Placeholder text:** labels only, no new lines for Madison or anyone else.
- `family` (time with Octavia) is still not read by anything else. Her buff is the first thing it does.
- Checks: `test_slot_buffs`, `test_madison_hearts`, `SEGMENTS=picks`. Balance: `tools/slot_value.gd`, and
  `tools/whole_run.sh log sloppy bag|mix|madison|octavia`. Stills: `tools/home_stills.tscn`.

## Fewer names, clearer people (Dec 22, 2026, branch `duff/project-thread-81vhw4-vig`, draft, on top of #55 and #54)
From Vig's look review: "Muddy character details at distance and too many kitchen labels."
- **Station names.** The first shift ever shows all eleven. After that `KitchenCoach.names(k)` picks the ones to show: the
  one he can use, the next step's, and a pan about to burn. About one at a time, four at most. Names fade in and leave at
  once, and none shows before a later shift starts. "Next step" = a finished plate first, whoever ordered it, then the oldest ticket.
- **Foes' health bars.** `FoeBars.step()` lays them out every frame. A bar hangs over its man at standing height. When a face,
  another bar or the HUD is in the way it moves to the nearest clear spot, with a line to his head so nobody has to guess whose
  it is. It slides there, or fades over if a face is in between, and stays put for a second. No clear spot = no bar that frame.
  Checks: `test_foe_bars`, `test_foe_bars_moving` (60 steps a second), and `HEADLESS=1 FPS=60 SEGMENTS=bars tools/autoplay.sh`.
- **Ink by screen share.** `ink_outline.gdshader` widths are pixels of a 1080-high screen and scale with it. In plain
  pixels a small screen had ink nearly three times as heavy, which filled in faces. On a 1080-high phone nothing changed.
- **Sharper skins.** `Look.SKIN_SHARP` reads people's textures sharper. Their scraps are packed edge to edge, so the blurred
  copies used far away bled hair colour onto Duff's shirt as scratches.
  `tools/shimmer.tscn` (`-- --ink` for outlines on) measures shimmer in motion: 1.5 shimmers less than none. Not checked on a phone.
- **Clearer faces for everyone** (Duff, Dec 22: "Yeah clear up the faces"). `Look.INK_BEHIND` is `.06`: ink stays on the
  silhouette, out of eyes, noses and hair. Props keep their full outline. Check: `test_octavia_ink`.
- Stills: `tools/distance_stills.tscn`, at 2340x1080. **Judge people at that size: 844x390 stills made them look worse than a
  phone does.** Checks: `test_station_names`, `SEGMENTS=names`.

## Stations face the cook (Dec 22, 2026, branch `duff/project-thread-81vhw4-stations`, draft, on top of #54)
Duff, after playing build 65 on his phone: "twist the kitchen props to face Duff when he's using them".
- `KitchenRules.front(id)` is the way a station looks: at the spot he works from. `kitchen.gd` turns each station's
  `Body` (model, toppings, food) by it. The name and the cook bar hang on the unturned parent, so they still face us.
- Off the stick he turns to the station he could use. After USE he steps the last bit over, square in front of it. Any
  push on the stick wins. Reach and use spots are unchanged.
- Drawers now face the room, so `Rooms.counter_panels` colours the counters' backs and sides.
- Checks: `test_square_to_stations`, `SEGMENTS=stations`. Stills: `tools/station_stills.tscn`.

## Ending and late game (Dec 22, 2026, branch `duff/project-thread-81vhw4-ending`, draft, on top of #53)
- **Ending cards.** `credits.gd` keeps Duff, Octavia and Madison in the left of the screen and every word in the right,
  on any sideways shape. Check: `SEGMENTS=ending` (six shapes).
- **Octavia's face.** The ink outline filled the creases of small faces (a black moustache at the ending).
  `ink_outline.gdshader` `behind` sets the ink back behind the skin so only the silhouette is drawn. On for Octavia only;
  using it for everyone is Duff's call.
- **Players.** `tools/whole_run.sh <log> machine|average|sloppy` plays the whole game as each. `tools/late_game.gd`
  measures the same three in the kitchen and the everyday fights. No balance has been changed.

## First-time player fixes (Dec 22, 2026, branch `duff/project-thread-81vhw4`, draft, on top of #51)
From Blitzo's playtest of main 38dd32f (sideways PASS, upright FAIL, days 1 and 2 only).
- **Sideways only.** The app is locked by `window/handheld/orientation=4`. A browser page usually can't lock an iPhone,
  so `scripts/turn_phone.gd` covers an upright page with TURN YOUR PHONE SIDEWAYS and pauses the game until it's turned.
  It uses #51's upright title picture, so #51 merges first.
- **Sonny first.** On day 1 of a first game Duff starts by the gym bag: arrow, glowing button, hint. Heading for work
  untrained asks once (TRAIN FIRST / SKIP IT). `home.gd` `first_morning()`.
- **Kitchen pointer.** `scripts/kitchen_coach.gd` (pure rules) says which station is next for the oldest ticket. First
  shift only; each kind of step goes quiet after the player has done it a few times. `scripts/coach_mark.gd` draws it.
- **Easier to see.** Pickups in fights get a pale floor ring and the pan is bright steel. The nightmare foes get a
  moonlit edge (`Look.back_light`), and Closet Shadow is lifted by `"gain"` on its row in `data/art.json`.
- **Cost.** `tools/fight_cost.tscn` prints what each part of a fight costs. Ink outlines were drawn again in the shadow
  pass; `depth_draw_never` in `ink_outline.gdshader` stops that. Shadows are still the dearest thing left.
- Checks: `SEGMENTS=first_time` and `SEGMENTS=week` (days 3 to 5 with no jumps), `test_kitchen_coach`, `test_sideways`.
- **Whole game, no jumps:** `tools/whole_run.sh` plays day 1 to the credits headless (about ten minutes, no pictures) and
  prints money, strength and quests each morning. The bot is a near-perfect player, so read its totals as a ceiling.
- Stills: `docs/renders/playtest_fixes/`.
- The autoplay kitchen bot now decides 60 times a game second (`kitchen.gd` `bot`), so a slow test machine plays the
  same shift as a fast one. The old "run `day` alone" trap is gone.

## Full art pass (Dec 21, 2026, merged in #50)
Duff asked for a full art pass based on his own model, with a new body for every NPC that doesn't match it. Built by
hand in code, no Meshy. 75 bodies cover 110 named foes: some roles share a body across fights (Stage Mom is Cousin
Dale's wife), never inside one fight except the league twins. The CC0 gym, burger and fries pieces from #42 stay. Stacked on #42, #48 (fryer), #49 (Sonny) and #47 (Madison's lines).
- **Kept:** Duff, Sonny, Madison, Brittany and Octavia are untouched.
- **Cast:** `tools/cast/` (signed-distance bodies, painted skins, Duff's proportions and ink weight, 24 shared bones).
  `python3 tools/cast/build.py [name ...]` writes `models/cast/<name>.glb`, then run `tools/cast/imports.sh`. A new
  person is one function in `people_day.py`, `people_quests.py` or `people_bosses.py`, a row in `data/art.json` and
  their id as `model` in `scripts/encounters.gd`. All use `models/cast_clips.res`, fitted to each hip height.
- **Places:** `scripts/places.gd` (12 fight places), `scripts/rooms.gd` (kitchen, home, gym, photo wall, college),
  built with `scripts/set_kit.gd` and `scripts/prop_shapes.gd` from tiles painted by `tools/places/surfaces.py`.
  Set dressing only: FightRules and KitchenRules read none of it. The Kenney street and furniture packs are removed.
- **Rules that guard it** (`test_cast_bodies`): no two foes in one fight resolve to the same GLB (`TWINS` names the one
  exception), 24 bones, fight clips, 15,500 triangles at most over all surfaces, every joint and weight on every surface
  real, and nothing standing in `Tune.ARENA`. `_cast_checks_catch_breaks` feeds the checks broken data on purpose.
- **Look tools:** `tools/cast_audit`, `cast_close`, `cast_lab`, `cast_lineup`, `cast_motion` (people; the last plays whole clips at the fight camera) and `set_audit` (every place at the game camera).
- **Title:** two pictures from `tools/title_art.tscn` (`--shot=wide` and `--shot=tall`), which also saves where Duff and
  the signs landed to `data/title_marks.json`. `scenes/title.gd` lays the words out round those marks. Re-render both
  shots after changing either. Check: `SEGMENTS=title tools/autoplay.sh` (nine screen shapes).
- `docs/` is out of the game build now (`docs/.gdignore`). Stills: `docs/renders/full_art_pass/`.
- Not checked on a phone: frame rate, memory and how dark the night fights read outdoors.

## Street buildings (Dec 21, 2026, merged in #45; replaced by the full art pass above)
Duff asked for the street pieces loaded into WRR. The bus stop street (day and night), the alley behind
The Ninth Round and the apartment doorstep are dressed with Kenney City Kit pieces (Commercial 2.1,
Suburban 2.0, Roads 2.2; CC0, from Duff's Drive; `models/street/SOURCES.md`). `scripts/street_sets.gd`
places them, `scripts/city_kit.gd` loads a piece, centres its footprint and puts it on the toon + ink look
with the pack's WRR-recoloured atlas (`tools/recolor_city.py` writes `Textures/colormap_wrr.png`) times a
per-shop tint. Street: five shopfronts replace the painted boxes, two lamps, dumpster, stop sign, traffic
light. Alley: two dumpsters at the ends, two wall lamps, cones. Doorstep: picket fence with a gap at the
steps, three trees, two planters, two lamps. The Ninth Round's door, signs, bus shelter, crates, stroller
and the night lights are still the old blocks. Set dressing only: nothing is read by FightRules and
`test_city_kit_sets` fails if a piece stands in `Tune.ARENA`; the old dumpsters that poked into the arena
moved out to the set ends. Stills: `tools/street_stills.tscn` (see its header), landscape only like the game: `docs/renders/street_kit/compare_play_844x390.png` is the fight with the HUD on. Night shop windows no
longer glow (the old painted panes did): a follow-up if Duff wants it. Stays clear of PR #42 (it adds
`Look.model`; CityKit keeps its own loader so the two PRs don't touch the same lines; fold them later).

## Celebrations (Dec 31, 2026, branch `duff/wrr-variety-fo43i8`)
Duff: "Need more celebration animations for these milestones". All seven college-fund milestones used to be one standing pose. Now each amount
has its own, with all three in it: $100 count it twice and throw it, $500 high fives, $1,000 the framed receipt, $2,500 up on his shoulders with
Madison shaking the jar, $5,000 the kitchen dance, $10,000 tears and a group hug, $25,000 mortarboards. The family's photo days borrow them
(`Party.MOMENTS`). What changes with her age: `aloft` (a baby stays in his hands), `champ`, `fives_big` and `tears_big` (big kid and teen).
`scripts/party.gd` picks one, plays the three clips together and looks after what flies; `scenes/milestone.gd` lets it play about five seconds,
takes the fridge photo at its best moment (`peak`) and only then brings the cards up. It goes on behind them.
To change one: edit `tools/party/moves.json` (Duff and Madison in cm and degrees, Octavia in arm's and leg's lengths, `tools/party/kid_poser.gd`), then
`godot --headless --path . --script tools/bake_party.gd` (writes `models/party/*.res`). See it: `tools/party_film.tscn` (header says how;
`--only=2500:kid,10000:teen`). Checks: `tests/party_rules.gd` plays every amount at every age: baked from what's written, nobody still for 0.9 s,
all three facing us and in frame for the photo, no hand over a face, no feet through the floor.
Duff smiles in them (his pick, same day): `python3 tools/paint_smile.py` paints a grin and raised brows over his own face seen straight on and writes
`models/duff_smile.png`, a see-through patch in his texture's layout; `shaders/toon.gdshader` lays it over his skin (`over`, `over_in`) and
`Party.smiling()` says when: from the start, or from a show's `smile` second (he keeps a straight face to count money, and to not cry).
Madison says something of her own at each (`milestone_opens` in `data/lines.json`, OK'd by Duff Dec 31).
Same PR, Duff: "It shouldn't read work 24/7, maybe just town?": the door sign says TOWN all day; the "TODAY" lines sit clear of PHONE;
the evening tip says the jar's on the counter, where it is.

## Octavia's models (Dec 20, 2026, branch `claude/octavia-wire`, draft)
Duff approved the four Meshy ages and said "wire her into the game". `models/octavia/octavia_<age>.glb`
(10k tris each; masters, renders and RESULT.md on branch `claude/octavia-ladder`, not for main).
`data/art.json` `characters.octavia` maps the six calendar stages onto the four models and sets each
stage's height; `Look.octavia_model` scales, grounds (or lays the baby on her back), turns her to face -Z
like the cast and skins her with the cast's toon + ink. `Look.baby` / `Look.kid` use it, so home,
milestone and credits all show her; the primitives stay as the fallback if a model is missing.
Home turns her 200 degrees to face the room. Stills: `tools/octavia_stills.tscn` (see its header).
Tests: `test_octavia_models` (13 checks); autoplay `Octavia's baby model lies in the crib on day 1`.
**She moves (Dec 23, 2026, branch `wrr-mp-octavia`).** `python3 tools/octavia/rig.py` adds 21 bones, weights and clips to the
four GLBs (then `--import`); points, normals, UVs, triangles and texture stay byte for byte (`test_octavia_rig` holds their SHA-256).
`body.py` = joints per age, `weights.py` = bone heat, hair by its paint, face rigid, `pose.py` + `clips.py` = the movements
(baby idle; toddler idle/wave/bounce; adolescent idle/wave/pose; teen idle/wave/pose/hug/hug_right/walk).
Game side: `scripts/octavia_moves.gd`, given to every Octavia by `Look.octavia_model` as her child `Moves` (`Look.OctaviaMoves.on(kid)`):
`at_home(who)` waves or bounces now and then and when `who` walks up, `goodbye(madison, duff)`
is the college hugs. The cast has no hug clip, so `HugBack` (a SkeletonModifier3D) lays the parents' arms round her over their idle.
Boxes and `_box_in` measure her at rest: a skinned mesh's box doesn't follow its bones. Each model came with a level cut
(baby's chest, the others' neck) whose halves only touch: weights must agree across it or it opens.
Look: `tools/octavia_motion.tscn` (clips and real scenes), sheets with `tools/octavia/sheet.py`. Checks: `test_octavia_rig`,
`test_octavia_clips`, `test_octavia_scenes` (runs that tool with `--check` in a game of its own).
Placement fix (Codex fix list, PR #43): crib and $100 bouncer built by `scripts/nursery.gd`. Crib: baby on the mattress top (.58, was .55). Bouncer: backrest reclined 35 degrees, head end up, face to camera, whole back on the slab, rear post. `test_octavia_placement` (10 checks: crib parent, contact, containment, face up; bouncer support, head raised, facing, no dip into base); autoplay day-1 crib-parent check. Tint is still Duff's call.

## Sonny's own body (Dec 21, 2026, branch `claude/wrr-sonny-3d-e7ht8c`, draft)
Duff asked for Sonny modelled and rigged without Meshy, and OK'd the look and this PR. `models/sonny.glb`
(14,260 triangles, one 2048 texture) replaces the repainted Marketplace Mike in `data/art.json`; nothing in
the scenes changed. `tools/build_sonny.py` + `tools/sonny_paint.py` rebuild it from `models/sendback.glb`'s
skeleton (Blender's Python module; command in the file's header). `tools/sonny_clips.gd` copies sendback's
clips: same 24 bones and same rest rotations, so nothing is retargeted. Loose coat rule: the coat's skirt and
the trousers must share the same hip weights, or a thigh comes through the hem. A GLB needs at least one clip
or Godot makes no AnimationPlayer and `rig_actor.gd` fails, hence the one-pose `rest` clip. Test:
`test_sonny_model`. Views: `tools/sonny_view.tscn` (turnaround, bends, bones, clips), `tools/sonny_stills.tscn`
(kitchen and gym, `--old` for the repaint). `models/sonny_skin.jpg` is now only used by `--old`. Stills:
`docs/renders/sonny/`. Not checked on a phone.

## Early round end (Dec 18, 2026, branch `claude/wrr-early-round-end`, draft)
Duff's Round 9 playtest call: once every customer is served (none walked, none waiting, past the
last-ticket time) the shift ends at once, the clock stops, and each whole second left pays
`Tune.TIME_BONUS_PER_SECOND` ($0.50), capped at `Tune.TIME_BONUS_CAP` ($10). Duff's ruling, Dec 18:
the bonus goes straight into Octavia's jar (`Game.deposit_gift`, milestones still fire), not cash;
the grade card always shows the row `Wage + tips + time bonus = total`, $0 included. Cook-off rounds end early too but pay no money (they never did). Awaits Codex review and Torque.

## Next
- Duff's phone check (S26) of the M6 APK, then the art pass (`docs/ART_PASS.md`): Meshy for 3D
  characters/props/places, Foxboard for 2D portraits, fridge photo frames, UI and the title card.
- Writing pass: everything in `data/*.json` is placeholder; Madison's lines were OK'd by Duff on Dec 21, 2026, and cleared for release on Dec 23 (written to her voice profile; `test_madison_lines_cleared` keeps the old marker off screen). Any new Madison line still needs his OK.
- Real-device performance (LITE thresholds), and a real human difficulty check of the bosses.

## Gotchas
- `class_name` scripts need `godot --headless --path . --import` once after a fresh clone (tools/test.sh does it).
- Headless runs can't read pixels back, so photos are skipped there (no crash).
- Autoplay touch helpers convert canvas points to window pixels; segments: `SEGMENTS=day,family,quests,endgame,replay tools/autoplay.sh`.
- Exports must go outside the project folder, or Godot imports the exported files.
- `main.goto` removes the old screen at once so the new one can reuse its node name (tests wait on names).
