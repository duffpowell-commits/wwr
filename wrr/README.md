# Shape Up, Line Cook

3i'd Fox Studios' small entry for AI Browser Game Jam 6. One dinner shift at The Ninth Round: three rounds of a sixty
second rush, a pad drill and a fight out back, and Duff straightens up as the night goes on. Then the man who calls the
tickets at a bigger place turns up, and Sonny gives the night a grade. About ten minutes. Godot 4.8, GDScript, browser.

This branch never merges. It was cut from `main` at **92cb98e** (the starting line) and shares nothing with the big game
once it runs: its own project name, save folder, save file and app id.

## New for the jam
- The night itself: `scripts/night.gd` (rounds, what each part is worth, Sonny's grade), `scripts/main.gd`, `scripts/game.gd`, one small save
- Duff shaping up: his back, his middle, his feet and his fists (`scripts/posture.gd`, `Night.SHAPES`, `scenes/shape.gd`)
- The Expo: rules (`scripts/expo_rules.gd`), his ticket (`scripts/order_slip.gd`), headset and tickets (`scripts/expo_gear.gd`), clothes (`tools/expo_skin.py`, painted over a body from the big game)
- His win pose (`scripts/arms_up.gd`)
- Title, shape and grade screens, the menu for each round, who's out back and how tough they are, every line in `data/lines.json`

## From the big game
- How cooking, the pads and the fights work, the buttons and the stick (`kitchen_rules.gd`, `drill_rules.gd`, `fight_rules.gd`)
- Duff, Sonny, the kitchen, the ring, the alley, and four of the guys out back
- Music and sounds
- RED RIGHT HAND, his finisher (`scripts/red_right_hand.gd`), from the big game's pull request 66 at 806129e
- `scripts/kept.gd` and the pause menu are copies from pull request 62 at 88b9ac4, which was still in review when this was cut
- `web/portrait_rotate.js` is from No One Owns Tomorrow: it turns the picture sideways on a phone held upright

## Borrowed
Sources and licences: `models/props/SOURCES.md`, `audio/SOURCES.md`. Fonts: Baloo 2 and Nunito, SIL Open Font License.

## Check it
- Rules: `tools/test.sh` -> `TESTS PASS`
- The night, played by a bot with pictures: `SEGMENTS=night,lose,resume,pause,cards,punch tools/autoplay.sh out` -> `AUTOPLAY PASS`
- How hard it is, for five kinds of player: `godot --headless --path . --script tools/balance.gd -- 60`
- A real browser, killed on the K.O. card: `tools/web_save_check.mjs` -> `WEB SAVE PASS`
