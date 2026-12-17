#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
bash tools/after_work/prepare_full_day.sh "${1:?new absolute staging directory required}"
cp -R tools/wrr_month "$1/tools/"
python3 - "$1/project.godot" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
old = 'run/main_scene="res://day_scene.tscn"'
assert s.count(old) == 1
p.write_text(s.replace(old, 'run/main_scene="res://tools/wrr_month/runtime/morning.tscn"'))
PY
