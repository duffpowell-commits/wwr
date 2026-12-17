#!/usr/bin/env bash
# Local unsigned candidate only. Use a disposable worktree, not a production checkout.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
if [ "$#" -ne 1 ]; then
  echo 'usage: tools/after_work/export_candidate.sh /absolute/path/preview.apk' >&2
  exit 2
fi
python3 - "$1" <<'PY'
from pathlib import Path
import subprocess, shutil, sys
out = Path(sys.argv[1])
if not out.is_absolute() or out.exists():
    raise SystemExit('Provide an absolute, unused output path')
p = Path('project.godot'); q = Path('export_presets.cfg')
original = p.read_bytes(); origq = q.read_bytes()
d = Path('after_work_candidate'); d.mkdir()
try:
    for name in ['evening.gd', 'preview.gd', 'preview.tscn']:
        shutil.copyfile(Path('tools/after_work') / name, d / name)
    scene = d / 'preview.tscn'
    scene.write_text(scene.read_text().replace('res://tools/after_work/', 'res://after_work_candidate/'))
    project = original.replace(b'res://branding/studio_boot.tscn', b'res://after_work_candidate/preview.tscn').replace(b'config/name="Wash, Rinse, Regret"', b'config/name="WRR After Work Preview"').replace(b'godot/app_userdata/Fork Around and Find Out', b'godot/app_userdata/WRR After Work Preview')
    presets = origq.replace(b'package/unique_name="com.duffpowell.duffquest"', b'package/unique_name="com.duffpowell.duffquest.afterworkpreview"').replace(b'package/signed=true', b'package/signed=false').replace(b'package/name="Wash, Rinse, Regret"', b'package/name="WRR After Work Preview"')
    if b'run/main_scene="res://after_work_candidate/preview.tscn"' not in project or b'config/custom_user_dir_name="godot/app_userdata/WRR After Work Preview"' not in project or b'package/unique_name="com.duffpowell.duffquest.afterworkpreview"' not in presets:
        raise SystemExit('Unexpected base configuration; no changes made')
    p.write_bytes(project); q.write_bytes(presets)
    subprocess.run(['godot','--headless','--path','.','--export-release','Android',str(out)],check=True,timeout=240)
finally:
    p.write_bytes(original); q.write_bytes(origq); shutil.rmtree(d)
PY
