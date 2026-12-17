#!/usr/bin/env bash
# Create a fresh disposable test project. No production seed switch or URL parameter.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
bash tools/wrr_month/runtime/prepare.sh "${1:?new absolute QA project directory required}"
python3 - "$1" <<'PY'
from pathlib import Path
import sys
project = Path(sys.argv[1])
script = project / 'tools/wrr_month/runtime/morning.gd'
s = script.read_text()
old = 'Month.new_run(data, randi())'
assert s.count(old) == 1
script.write_text(s.replace(old, 'Month.new_run(data, 2)'))
cfg = project / 'project.godot'
lines = cfg.read_text().splitlines()
assert sum(line.startswith("config/custom_user_dir_name=") for line in lines) == 1
for i, line in enumerate(lines):
    if line.startswith('config/custom_user_dir_name='):
        lines[i] = 'config/custom_user_dir_name="wrr_wallet_choice_qa"'
cfg.write_text('\n'.join(lines) + '\n')
PY
