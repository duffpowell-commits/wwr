#!/usr/bin/env bash
# Private review build of the full-day preview for the browser, with Kitchen cam on by default.
#   bash tools/after_work/full_day/export_review_web.sh <out dir>
# Same steps as CI's full-day web export (stock non-threaded web template, Compatibility), plus the
# "workcam" feature on the staged preset. Nothing is published: the zip is written to <out dir> only.
# Needs Godot 4.7.2 with web_nothreads_release.zip under ~/.local/share/godot/export_templates/4.7.2.stable.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
test -z "$(git status --porcelain -- tools/after_work spike_full3d)" || { echo "uncommitted changes under the staged sources" >&2; exit 1; }
work="$(mktemp -d)"; preview="$work/project"
bash tools/after_work/prepare_full_day.sh "$preview" > "$out/stage.log" 2>&1
python3 - "$preview/export_presets.cfg" tools/after_work/full_day/web_preview_preset.cfg <<'PY'
import sys
preset = open(sys.argv[2]).read()
assert preset.count('custom_features=""') == 1
open(sys.argv[1], 'a').write(preset.replace('custom_features=""', 'custom_features="workcam"'))
PY
timeout 600 godot --headless --path "$preview" --import > "$out/import.log" 2>&1 || test -d "$preview/.godot/imported"
if grep -E "SCRIPT ERROR|Parse Error" "$out/import.log"; then exit 1; fi
mkdir -p "$out/site"
godot --headless --path "$preview" --export-release Web "$out/site/index.html" > "$out/export.log" 2>&1
if grep -E "SCRIPT ERROR|Parse Error|Export failed" "$out/export.log"; then exit 1; fi
for f in index.html index.js index.wasm index.pck; do test -s "$out/site/$f"; done
(cd "$out/site" && zip -qr ../wrr-full-day-workcam-review-web.zip .)
git rev-parse HEAD > "$out/source-commit.txt"
(cd "$out" && sha256sum wrr-full-day-workcam-review-web.zip > SHA256SUMS)
rm -rf "$work"
echo "REVIEW_WEB $(cat "$out/source-commit.txt") $(cat "$out/SHA256SUMS")"
