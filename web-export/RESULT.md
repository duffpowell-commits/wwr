# WRR web export for itch

Requested by Torque on Dec 19, 2026, under Duff's call that the current merged build of `main` goes on the public itch page as it is. Claude did the build. Nothing has been uploaded or published. Torque handles the upload.

## Source

- Repo `duffpowell-commits/wwr`, branch `main`, head `bfa14494d0fa8445701fa010d4a422bd7d666eda` (merge of PR #39, `claude/wrr-early-round-end`).
- No draft or expansion PRs were pulled in. The game files in this commit are identical to that head. The only additions are the files under `web-export/`.

## Build

- Engine: Godot `4.8.stable.official.6b1d9928d` (Linux editor), with the `web_nothreads_release` template from the official 4.8-stable export templates.
- Command: `godot --headless --path wrr --export-release "Web" <out>/index.html`
- Preset: the existing `Web` preset in `wrr/export_presets.cfg` (preset.0, thread support off, so itch needs no SharedArrayBuffer headers). No preset or project settings were changed.
- This is a **release** export, as with the No One Owns Tomorrow itch export. The CI `web` job and `wrr/tools/export.sh` make debug exports. No game script checks `OS.is_debug_build()`, so gameplay should be the same.
- Import and export both finished without errors.

## Output

| File | Bytes | SHA-256 |
|---|---|---|
| `wrr-bfa1449-web.zip` | 68,166,547 | `5d99a5a0d0ee92b2dabd80a6867cc50e4dd7887dad4c597db2cb9e2671de0fa1` |
| `index.pck` (inside the zip) | 60,478,776 | `dedf20f489bc35f3c4beae51ce73a672de91f8951c36e50234e43076f9b1d412` |
| `index.wasm` (inside the zip) | 32,012,415 | `ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0` |

- `index.html` is at the root of the zip, which is the layout itch's HTML5 embed expects.
- The largest file is `index.pck` at about 60.5 MB, well under itch's 200 MB per-file limit.
- `SHA256SUMS` holds the hash of the zip. `sha256sum -c SHA256SUMS` passed before the commit.

## Checks run

- `wrr/tools/test.sh` on this head ended with `ALL PASS (0 failed)` and `TESTS PASS`.
- Smoke test: the export was served locally and opened in headless Chrome (SwiftShader WebGL 2) in a 540x960 viewport. After 60 s it was on the title screen (WASH, RINSE, REGRET with the NEW GAME button), with 0 page errors. The game log showed `Screen: title`. The only console warnings were the usual AudioContext-before-gesture message and SwiftShader ReadPixels stall messages.

## Not checked

- The itch embed itself, iPhone Safari, Android Chrome, touch input, and audio after the first tap.
- Anything after the title screen. NEW GAME was never pressed in the browser.
- `wrr/tools/autoplay.sh` was not run for this export.

## Before any merge

`web-export/` (this zip included) must not reach `main`. This branch only carries the build.
