#!/usr/bin/env python3
"""Builds the hand-made WRR cast into models/cast/. No Meshy, no outside assets.

    pip install bpy scikit-image xatlas pillow scipy
    python3 build.py [-o dir] [name ...]        # no names = everybody

Who they are: people_day.py (everyday fights), people_quests.py (quest fights), people_bosses.py (the nine bosses).
Prints one line of JSON per body; data/art.json's "height" is that line's height_param (keeps Duff's scale)."""
import json, os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)

def registry():
    import importlib
    out = {}
    for m in ("people_day", "people_quests", "people_bosses"):
        if os.path.exists(os.path.join(HERE, m + ".py")): out.update(importlib.import_module(m).CAST)
    return out

def main():
    a = sys.argv[1:]; out = os.path.join(HERE, "../../models/cast")
    if "-o" in a: i = a.index("-o"); out = a[i + 1]; del a[i:i + 2]
    one = "--one" in a; a = [x for x in a if x != "--one"]; os.makedirs(out, exist_ok=True); names = a or list(registry())
    if one or len(names) == 1:
        for n in names:
            P = registry()[n](); r = P.build(os.path.join(out, n + ".glb"), tex=getattr(P, "tex", 1024)); print(json.dumps({"name": n, **r}), flush=True)
        return
    jobs = []; bad = 0       # one process per body, three at a time
    def wait(n):
        nonlocal bad
        while len(jobs) > n:
            name, p = jobs.pop(0); o = p.communicate()[0]; tail = [l for l in o.splitlines() if l.startswith("{")]
            print(tail[-1] if tail else "FAIL %s\n%s" % (name, o[-900:]), flush=True); bad += not tail
    for n in names:
        wait(2); jobs.append((n, subprocess.Popen([sys.executable, "-W", "ignore", __file__, "-o", out, "--one", n], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env={**os.environ, "OMP_NUM_THREADS": "1", "OPENBLAS_NUM_THREADS": "1"})))
    wait(0); print("CAST PASS %d" % len(names) if not bad else "CAST FAIL %d" % bad)

if __name__ == "__main__": main()
