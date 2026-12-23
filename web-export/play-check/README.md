# A lighter way into the WRR play check

For the exact itch file `wrr-b5821ab-web.zip` (SHA-256 `4c86065bd942070f2161b6f47cfc44864d009f9a668173f22474ffedb043d041`). Nothing in the game changes. `load-save.html` only writes a save into the browser profile it's opened in, so use a throwaway one.

## With your own browser tool
1. Unzip the itch file. Put `load-save.html` beside its `index.html`, and serve the folder on localhost.
2. Open `load-save.html?save=fight-strong`. It writes the save and moves on to the game. CONTINUE opens right before the bus stop fight.
3. Use a 320x180 window. Here the title runs at 61 frames a second and a fight at 7 to 8, in software graphics on 4 cores.

| Save | What it is |
|---|---|
| `fight-strong` | Made up: day 1 after the shift, Strength 12, all three moves, three losses in a row so the game goes easier |
| `fight-day1` | The same spot as a new player has it: Strength 1, no moves |
| `ngplus` | `fight-day1`, plus a finished game on record, so the title shows NEW GAME+ |

All three start with LITE on and music and sound off.

## With the script
`npm i playwright`, then, from a folder with the unzipped game in `game/`:

- `node play.js game 320x180 fight-strong < steps-win-a-fight.txt`
- `node play.js game 320x180 fight-day1 < steps-save.txt`: asks, BACK, cold restart, CONTINUE, cold restart, START OVER, Sonny
- `node play.js game 320x180 ngplus < steps-new-game-plus.txt`

Leave off the `<` part to type your own steps. `CHROME=/path` uses your browser, `GPU=1` a graphics chip, `SHOW=1` a window you can see.

## Where things are at 320x180
NEW GAME 33,115. CONTINUE 77,115. With NEW GAME+ on the title: 27,109, then 62,109, then 98,109. START OVER 132,109. BACK 194,109. FIGHT 160,127. PUT 'EM UP 160,164 (160,153 with no moves). LIGHT 281,141. HEAVY 234,152. DODGE 288,92. FINISH 200,133. Thumbstick 56,127.
