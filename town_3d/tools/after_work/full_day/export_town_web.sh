#!/usr/bin/env bash
# Private review build of the three-zone town preview for the browser. Godot 4.8 only; nothing is published.
#   bash tools/after_work/full_day/export_town_web.sh <out dir>
# Needs Godot 4.8 stable with web_nothreads_release.zip under ~/.local/share/godot/export_templates/4.8.stable.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
godot --version | grep -q '^4\.8\.stable' || { echo "Godot 4.8 stable required, got $(godot --version)" >&2; exit 1; }
out="$(mkdir -p "$1" && cd "$1" && pwd)"
test -z "$(git status --porcelain -- tools/after_work spike_full3d)" || { echo "uncommitted changes under the staged sources" >&2; exit 1; }
work="$(mktemp -d)"; preview="$work/project"
bash tools/after_work/full_day/prepare_town.sh "$preview" > "$out/stage.log" 2>&1
python3 - "$preview/export_presets.cfg" tools/after_work/full_day/web_preview_preset.cfg <<'PY'
import sys
open(sys.argv[1], 'a').write(open(sys.argv[2]).read())
PY
timeout 900 godot --headless --path "$preview" --import > "$out/import.log" 2>&1 || test -d "$preview/.godot/imported"
if grep -E "SCRIPT ERROR|Parse Error" "$out/import.log"; then exit 1; fi
mkdir -p "$out/site"
godot --headless --path "$preview" --export-release Web "$out/site/index.html" > "$out/export.log" 2>&1
if grep -E "SCRIPT ERROR|Parse Error|Export failed" "$out/export.log"; then exit 1; fi
for f in index.html index.js index.wasm index.pck; do test -s "$out/site/$f"; done
(cd "$out/site" && zip -qr ../wrr-town-review-web.zip .)
git rev-parse HEAD > "$out/source-commit.txt"
grep -h 'config/features' "$preview/project.godot" > "$out/engine-features.txt"; godot --version > "$out/engine-version.txt"
(cd "$out" && sha256sum wrr-town-review-web.zip > SHA256SUMS && stat -c '%s %n' wrr-town-review-web.zip >> SHA256SUMS)
echo "TOWN_WEB $(cat "$out/source-commit.txt") $(cat "$out/SHA256SUMS")"
