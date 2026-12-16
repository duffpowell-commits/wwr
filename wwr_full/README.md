# Wash, Rinse, Regret • Codex blind candidate

3i’d Fox Studios. A new Godot 4.8 project under this folder, based only on Duff's scope and interview. Nothing in the imported projects is used or changed. This private comparison candidate is not a release.

Start at the Ninth Ward. One household activity per calendar slot; travel and isolated street bouts do not advance the life calendar. Work the cook's shift, save for Octavia, and discover stories through bus stops. Street fights award experience and moves, not money or life penalties. Shortcuts to venues are in the city menu; **Walk the block** gives a free-roam look. The free-roam model and set pieces are deliberately simple placeholders.

All fourteen story lines have authored stages and tracked decisions. Their core activities are shared systems: timed kitchen stations, 3D arenas, family scenes or life errands. Story choices feed the college day scene, and the endless calendar and New Game+ continue independently. The 20-hour first-run target has **not** been measured. The 78-day calendar and quest cadence are tuning defaults, not duration evidence. Art replacements are documented in [ART.md](docs/ART.md).

## Reviewer priorities
1. Use only an authorized studio-signed WRR Private build in portrait on Android; test simultaneous stick and attack taps, a loss, and resume.
2. Complete a normal shift with a missed ticket and another without misses. Confirm base pay once and that tips change.
3. Move between districts, reach a college-fund milestone, test one later quest and a life activity after credits. Check pacing for repetition and inspect placeholder readability.
4. Verify the web export on a physical Android browser and Safari. Run duration and touch performance still need hands-on evidence.

## Local checks
Use official Godot 4.8 editor and matching templates. Start commands from this project directory:
```sh
godot --headless --editor --import --quit
godot --headless --script res://tests/check_milestones.gd
godot --headless --script res://tests/playthrough.gd
```
The automated playthrough drives connected UI button signals and clocks, not a touchscreen or a human session. For Android use only the opt-in [private profile](docs/PRIVATE-ANDROID.md) with the existing authorized studio signer. See the [continuation notes](docs/DEPTH.md) for limits on the evidence.
