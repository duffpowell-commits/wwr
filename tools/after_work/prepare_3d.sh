#!/usr/bin/env bash
# Build an isolated project from the two existing projects; never modify production files.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
if [ "$#" -ne 1 ] || [[ "$1" != /* ]] || [ -e "$1" ]; then echo 'usage: prepare_3d.sh /absolute/new/project-directory' >&2; exit 2; fi
mkdir -p "$1"
cp -a assets scripts data "$1/"
cp -a spike_full3d/models spike_full3d/fonts "$1/"
cp -a spike_full3d/{zone_apartment,porch_art,porch_kit,rig_actor}.gd spike_full3d/porch_surface.gdshader "$1/"
# The original apartment creates two family rigs then the preview immediately removes them.
# Skip just that call on the disposable copy to avoid unnecessary model load/animation setup.
python3 - "$1/zone_apartment.gd" <<'PY_STAGE'
from pathlib import Path
import sys
p = Path(sys.argv[1]); s = p.read_text(); old = "\t_family(zones, root)\n"
if s.count(old) != 1: raise SystemExit("Unexpected canonical apartment builder; staging stopped")
p.write_text(s.replace(old, "\t# Solo preview: no family rig allocation.\n"))
PY_STAGE
mkdir -p "$1/tools/after_work"
cp -a tools/after_work/evening.gd "$1/tools/after_work/"
cp -a tools/after_work/three_d/. "$1/"
rm -f "$1/.gdignore"
