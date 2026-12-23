# WRR web builds for itch, Dec 23, 2026

**`wrr-242697e-web.zip` is today's complete build. It isn't cleared yet:** it goes up only after Vig passes it and Duff says yes to it by name. `wrr-b5821ab-web.zip` is the fallback, which Vig passed at 12:27 PM CT.

## The complete build: `242697e7767cfcc9d629048464a62f240de10baa`, PR #60
| File | Bytes | SHA-256 |
|---|---|---|
| `wrr-242697e-web.zip` | 104,009,900 | `b6f324c1be77cbc3fabfc99f7f4bdc71b17d5eb04e37cdb7efc6f007ba9f6949` |
| `index.pck` (inside) | 94,588,676 | `b3df57107cc167cab9702e8b486974c087d4b9e93c6c4224cb11a395e36a3069` |
| `index.wasm` (inside) | 32,012,415 | `ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0` |

Same recipe as below. What it adds for players, on top of `b5821ab`:
- Fights happen where the story says: the Landlord's lobby and lawyers, the store and daycare parking lots, the attic, the Strip, the bus, the cook-off, the garage sale and the kitchen.
- A painted town map, and a picture behind every quest page and card.
- Octavia moves: she waves, poses for photos and hugs both parents at college.
- 214 new story lines.
- Fridge photos at $10,000 and $25,000, the food truck's name, and commas in big money.
- Closing the game on the way to work keeps the training and the fight that were coming.
- A real app icon and the studio's fox when the game opens.

`play-check/complete-build/load-save.html` has six ready-made saves for it.

---

# Earlier today: the two smaller builds

**Two files, one goes up.** `wrr-b5821ab-web.zip` has the four portraits and is the pick if its review is in by 1:00 PM CT. `wrr-7c39110-web.zip` is reviewed already and is the pick otherwise. Everything below describes `7c39110`; what `b5821ab` adds is at the end.

For Torque's upload to 3-eyedfox.itch.io/duff-quest. **It goes up only on Duff's own yes to this exact build.** Nothing here has been uploaded or published. `web-export/` must never reach `main`: this branch only carries the file.

## Source
- Repo `duffpowell-commits/wwr`, commit `7c39110c2c061bae4e52bf8a5c8f3eec604d8785`: PR #59, which holds PR #58 (`4c9a9e8`) and `main` (`383429a`).
- Reviews of the exact heads, Dec 23: #58 https://github.com/duffpowell-commits/wwr/pull/58#issuecomment-7999988958 and #59 https://github.com/duffpowell-commits/wwr/pull/59#issuecomment-7999989371 (source PASS, browser smoke PASS, overall play PARTIAL). That smoke ran on CI's own export of the same commit, not on this file.

## Build
- Godot `4.8.stable.official.6b1d9928d`, `web_nothreads_release` template.
- `godot --headless --path wrr --export-release "Web" <out>/index.html`, preset unchanged. Same recipe as Dec 19.

## File
| File | Bytes | SHA-256 |
|---|---|---|
| `wrr-7c39110-web.zip` | 97,626,389 | `9c205c472d2d88cba66f4ff4b88d11d9320aa544f57962173ea2d20b9815f748` |
| `index.pck` (inside) | 89,284,068 | `320404e002fa07ce649e282ab3f70ebd73ceebc166f664536fde2f5d2fbe68a2` |
| `index.wasm` (inside) | 32,012,415 | `ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0` |

`index.html` is at the zip root. The biggest file is under itch's 200 MB limit.

## What's new for players
The page plays the old 2D game today, so this is a different game:
- Fork Around and Find Out's street is gone. This is Wash, Rinse, Regret, in 3D from the first screen.
- Each day has a morning, a shift, an evening and a night, and what you pick at home helps you the next day.
- Cooking shifts at The Ninth Round, with tickets, a grill, a fryer and a pass.
- Street fights with clear health bars, and new moves that Sonny teaches.
- Fourteen quests around the city, a college fund, and an ending on Octavia's first day of college.
- A phone in the game with messages.
- It saves in the browser. Saves from the 2D game don't carry over and don't get in the way.

## Checked on these exact files
In a frame like itch's, by touch, in headless Chrome: title, new game, first morning, gym bag, a full shift, a fight to the end (lost), save and Continue after closing the browser, upright and sideways, and a browser that held a 2D-game save. 0 page errors. Details: https://github.com/duffpowell-commits/wwr/pull/59#issuecomment-7999966181

## Pictures for the page
`page-pictures/`: six 1280x720 screens of this same code (`3d6f22b`, the head before a one-line `.uid` file), played by the test bot, and a 630x500 cover made from the title picture. They replace the 2D game's pictures.

## Known gaps
- Nobody has won a fight or served a dish by hand in a browser yet. A bot wins two in the film in `wrr/docs/renders/fight_film/`.
- Not tried: itch's own page, a real phone, Safari, sound, or anything past day 1 in a browser.
- NEW GAME wipes a save with one tap. A burnt patty, a missed pad, a blocked punch and a breaking weapon are silent. Both fixes are ready for the next version.
- Sonny, Madison, Brittany and Octavia have no portraits, and most lines are first drafts.

## The second file: `b5821abf7a6541daa715ef4119d3ffe845c11618`
| File | Bytes | SHA-256 |
|---|---|---|
| `wrr-b5821ab-web.zip` | 97,999,302 | `4c86065bd942070f2161b6f47cfc44864d009f9a668173f22474ffedb043d041` |
| `index.pck` (inside) | 89,660,580 | `450c7ad02193aa001165e8b0a8a8f5454ff0e9c560703314abc207dd6bf4dcae` |
| `index.wasm` (inside) | 32,012,415 | `ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0` |

Same recipe. It adds, on top of `7c39110`:
- Portraits of Sonny, Madison, Brittany and Octavia (four ages) beside what they say.
- NEW GAME and NEW GAME+ ask before they wipe a save.
- The missing sound for a burnt patty, a missed pad, a blocked punch and a breaking weapon.
