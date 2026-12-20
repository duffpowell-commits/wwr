# WRR web export for itch (gym-bag fix)

This export is for Torque's itch upload to 3-eyedfox.itch.io/duff-quest after PR #41 merged on Dec 19, 2026. Claude built it. Nothing has been uploaded or published from this branch. Torque does the upload.

## Source

- Repo `duffpowell-commits/wwr`, branch `main`, head `2b862b113d5021317eb8801e19b13b4db9b06707`, the squash merge of PR #41 (the gym-bag fix).
- That main tree is identical to the Codex-passed PR head `f9eb6b531276f7d73133b0efd3801a50e3c77883` (both trees are `1fcf9427b10a93dc40913e2eb34618478ce23e3f`).
- On this branch, `main` was merged in (no force-push), and the earlier `wrr-bfa1449-web.zip` was removed from the tree. It is still in history at `ea9b250`. Every game file here matches `main`. The only additions are under `web-export/`.

## Build

- Engine: Godot `4.8.stable.official.6b1d9928d` (Linux editor), with the `web_nothreads_release` template from the official 4.8-stable export templates.
- Command: `godot --headless --path wrr --export-release "Web" <out>/index.html`
- Preset: the existing `Web` preset in `wrr/export_presets.cfg`, unchanged (thread support off).
- Release export, same recipe as the `bfa1449` export. Import and export both finished without errors.

## Output

| File | Bytes | SHA-256 |
|---|---|---|
| `wrr-2b862b1-web.zip` | 68,169,165 | `986b7d5da2fd33627ee771829b3da3c21eb4b5438d4caa6fe47c2d403eb362b1` |
| `index.pck` (inside the zip) | 60,481,432 | `9fe649f750dade4feba6cd0ddbcfe5fd8ae9f1a111c3deb11efba6bbf3d095f0` |
| `index.wasm` (inside the zip) | 32,012,415 | `ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0` |

- `index.html` is at the zip root. The largest file, `index.pck` (about 60.5 MB), is under itch's 200 MB per-file limit.
- `SHA256SUMS` holds the hash of the zip. `sha256sum -c SHA256SUMS` passed before the commit.

## Browser check on this exact export

The build was served locally and opened in headless Chrome (SwiftShader WebGL 2) at 960x540, the 16:9 canvas where the gym bag sits inside the stick zone. Input was a synthetic mouse press and release at a single point, which the project turns into a touch. There were 0 page errors in all three runs.

1. Title: WASH, RINSE, REGRET, with NEW GAME and SETTINGS. Log: `Screen: title`.
2. NEW GAME opened the first morning: `DAY 1 · Mon Mar, Year 1 · MORNING  CASH $25  JAR $62`, with the hint "Pick ONE thing this morning (the black gym bag by the door = train with Sonny)...". Log: `New game. Day 1, Mon Mar, Year 1. Cash $25, fund $62.`
3. One tap on the black gym bag by the door at (264,244), with no stick input. Within 1.5 s THE BUS card showed "Early bus to The Ninth Round. Sonny's already in the ring...", fare $2.50. Log: `Leaves early to train with Sonny.` appeared exactly once, then `Bus fare $2.50.` and `Screen: story`.
4. NEXT opened SONNY'S GYM (`Screen: training`, DAY 1 SHIFT, CASH $22.50, JAR $62).

## Not checked

- The itch embed itself, iPhone Safari, Android Chrome, real touch hardware, and audio.
- Anything after the training intro card.
- Known cosmetic issue: at 960 px wide, the morning hint runs past the right edge of the screen ("...then head out the door." is cut off). It fits on wider phone-shaped screens. Not fixed in this export.

## Before any merge

`web-export/` must not reach `main`. This branch only carries the build.
