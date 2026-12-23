#!/usr/bin/env python3
"""Gives Octavia's four approved models bones and movement. Run: python3 tools/octavia/rig.py [age ...] [--check]
then `godot --headless --path . --import`.
It never touches what she looks like: points, normals, UVs, triangles, material and painted texture are carried over
byte for byte. It only adds a skeleton (body.py), weights (weights.py) and clips (clips.py, posed by pose.py) to the
GLB, so it can be run again on its own output. --check reports without writing. Needs numpy, Pillow and bpy."""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import body      # noqa: E402
import clips     # noqa: E402
import pose      # noqa: E402
import weights   # noqa: E402

HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FPS = 30
CLOSE = np.radians(.12)      # a key goes if the ones round it say the same within this


def read(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


def data(j, blob, i):
    a, v = j["accessors"][i], j["bufferViews"][j["accessors"][i]["bufferView"]]
    c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
    return np.frombuffer(blob, {5126: "<f4", 5123: "<u2"}[a["componentType"]], a["count"] * c, v.get("byteOffset", 0)).reshape(-1, c)


def thin(T, X, turns):
    """Fewest keys that still play back the same with straight-line blending."""
    keep = {0, len(T) - 1}
    todo = [(0, len(T) - 1)]
    while todo:
        a, b = todo.pop()
        if b - a < 2:
            continue
        s = ((T[a + 1:b] - T[a]) / (T[b] - T[a]))[:, None]
        g = X[a] * (1 - s) + X[b] * s
        if turns:
            g /= np.linalg.norm(g, axis=1, keepdims=True)
            e = 2 * np.arccos(np.clip(np.abs((g * X[a + 1:b]).sum(1)), 0, 1)) / CLOSE
        else:
            e = np.linalg.norm(g - X[a + 1:b], axis=1) / .0006
        k = int(np.argmax(e))
        if e[k] > 1:
            keep.add(a + 1 + k)
            todo += [(a, a + 1 + k), (a + 1 + k, b)]
    return sorted(keep)


class Glb:
    def __init__(self, j, blob):
        """Only the mesh and its picture; whatever bones an earlier run left are dropped."""
        p = j["meshes"][0]["primitives"][0]
        old, self.blob = j, bytearray()
        self.j = {k: j[k] for k in ("asset", "scene", "materials", "textures", "samplers")}
        self.j.update({"scenes": [{"name": "Scene", "nodes": [0]}], "nodes": [{"mesh": 0, "name": "lo"}], "accessors": [], "bufferViews": []})
        at = {}
        for k in ("POSITION", "NORMAL", "TEXCOORD_0"):
            at[k] = self.copy(old, blob, p["attributes"][k])
        idx = self.copy(old, blob, p["indices"])
        self.j["meshes"] = [{"name": j["meshes"][0]["name"], "primitives": [{"attributes": at, "indices": idx, "material": 0}]}]
        im = dict(j["images"][0])
        v = old["bufferViews"][im["bufferView"]]
        im["bufferView"] = self.view(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])
        self.j["images"] = [im]

    def view(self, raw, target=None):
        while len(self.blob) % 4:
            self.blob.append(0)
        v = {"buffer": 0, "byteLength": len(raw), "byteOffset": len(self.blob)}
        if target:
            v["target"] = target
        self.blob += raw
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def copy(self, old, blob, i):
        a = dict(old["accessors"][i])
        v = old["bufferViews"][a["bufferView"]]
        a["bufferView"] = self.view(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]], v.get("target"))
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def add(self, X, kind, comp, target=None, **more):
        self.j["accessors"].append({"bufferView": self.view(X.tobytes(), target), "componentType": comp, "count": len(X), "type": kind, **more})
        return len(self.j["accessors"]) - 1

    def save(self, path):
        while len(self.blob) % 4:
            self.blob.append(0)
        self.j["buffers"] = [{"byteLength": len(self.blob)}]
        t = json.dumps(self.j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(self.blob)))
            f.write(struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(self.blob), b"BIN\0") + self.blob)


def cut_line(P, F):
    """The points along the level cut each model came with, and the pairs that touch across it."""
    V, f, inv, _ = weights.weld(P, F)
    _, first = np.unique(inv, return_index=True)
    c, n = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0, return_counts=True)
    rim = np.unique(c[n == 1])
    rim = rim[np.abs(V[rim, 1] - np.median(V[rim, 1])) < .008]
    d0 = np.linalg.norm(V[rim, None] - V[None, rim], axis=2)
    a, b = np.nonzero(np.triu(d0 < .008, 1))
    return first, rim, a, b, d0


def report(name, L, fn, sk, P, F, jn, w, seam):
    """Stretch, floor and travel over the whole clip, in her own units (about 1.9 tall)."""
    e = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
    e = np.unique(np.sort(e, 1), axis=0)
    l0 = np.linalg.norm(P[e[:, 0]] - P[e[:, 1]], axis=1)
    e, l0 = e[l0 > .004], l0[l0 > .004]
    worst, low, high, most, where = 0, 9, -9, 0, None
    sk.reach = 0
    feet = P[:, 1] < P[:, 1].min() + .03
    for t in np.arange(0, L, 1 / 15):
        Q = sk.skin(P, jn, w, fn(t))
        gain = np.linalg.norm(Q[e[:, 0]] - Q[e[:, 1]], axis=1) - l0
        k = np.argmax(gain)
        if gain[k] > worst:
            worst, where = gain[k], (round(float(t), 2), P[e[k, 0]].round(2).tolist(), round(float(l0[k]), 3))
        low = min(low, Q[:, 1].min() - P[:, 1].min())
        high = max(high, Q[feet][:, 1].min() - P[:, 1].min())
        most = max(most, np.linalg.norm(Q - P, axis=1).max())
    first, rim, a, b, d0 = seam
    gap = 0
    for t in np.arange(0, L, .2):
        Q = sk.skin(P, jn, w, fn(t))[first][rim]
        gap = max(gap, np.percentile(np.linalg.norm(Q[a] - Q[b], axis=1) - d0[a, b], 99.5))
    print("  %-6s %.2fs the cut opens %.4f | edge grows %.3f at %s | lowest %+.3f, soles up to %+.3f | farthest move %.2f | leg reach %.4f" % (name, L, gap, worst, where, low, high, most, sk.reach))


def rig(age, write=True):
    path = os.path.join(HERE, "models/octavia/octavia_%s.glb" % age)
    j, blob = read(path)
    before = os.path.getsize(path)
    p = j["meshes"][0]["primitives"][0]
    P, UV = data(j, blob, p["attributes"]["POSITION"]), data(j, blob, p["attributes"]["TEXCOORD_0"])
    F = data(j, blob, p["indices"]).reshape(-1, 3).astype(int)
    v = j["bufferViews"][j["images"][0]["bufferView"]]
    img = np.asarray(Image.open(io.BytesIO(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")).astype(float)
    jn, w, J, _ = weights.solve(age, P, F, UV, img)
    sk = pose.Skeleton(J, P)
    seam = cut_line(P, F)
    print(age)
    out = Glb(j, blob)
    names = list(body.BONES)
    prim = out.j["meshes"][0]["primitives"][0]["attributes"]
    prim["JOINTS_0"] = out.add(jn, "VEC4", 5121, 34962)
    prim["WEIGHTS_0"] = out.add(w, "VEC4", 5121, 34962, normalized=True)
    nodes = out.j["nodes"]
    for k in names:
        nodes.append({"name": k, "translation": [round(float(x), 6) for x in sk.local[k]]})
    for k, q in body.BONES.items():
        if q:
            nodes[1 + names.index(q)].setdefault("children", []).append(1 + names.index(k))
    out.j["scenes"][0]["nodes"].append(1)
    inv = np.tile(np.eye(4), (len(names), 1, 1))
    inv[:, 3, :3] = -np.stack([J[k] for k in names])          # column-major
    out.j["skins"] = [{"joints": list(range(1, 1 + len(names))), "skeleton": 1, "inverseBindMatrices": out.add(inv.astype("<f4"), "MAT4", 5126)}]
    nodes[0]["skin"] = 0
    out.j["animations"] = []
    for name, (L, fn) in clips.clips(age).items():
        report(name, L, fn, sk, P, F, jn, w, seam)
        T = np.linspace(0, L, int(round(L * FPS)) + 1)
        R, X = {k: [] for k in names}, {k: [] for k in names}
        for t in T:
            r, x = sk.solve(fn(t))
            for k in names:
                q = pose.quat(r[k])
                R[k].append(-q if R[k] and R[k][-1] @ q < 0 else q)
                X[k].append(x[k])
        an = {"name": name, "samplers": [], "channels": []}

        def track(k, what, V):
            keep = thin(T, V, what == "rotation")
            t = T[keep].astype("<f4")
            tk = out.add(t, "SCALAR", 5126, min=[float(t[0])], max=[float(t[-1])])
            if what == "rotation":
                o = out.add(np.round(V[keep] * 32767).astype("<i2"), "VEC4", 5122, normalized=True)
            else:
                o = out.add(V[keep].astype("<f4"), "VEC3", 5126)
            an["samplers"].append({"input": tk, "output": o, "interpolation": "LINEAR"})
            an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": 1 + names.index(k), "path": what}})
        for k in names:
            track(k, "rotation", np.array(R[k]))
            if k in ("Hips", "Spine", "Chest", "Neck", "LeftShoulder", "RightShoulder"):
                track(k, "translation", np.array(X[k]))
        out.j["animations"].append(an)
    if write:
        out.save(path)
        print("  %d bones, %d clips, %d -> %d bytes" % (len(names), len(out.j["animations"]), before, os.path.getsize(path)))


if __name__ == "__main__":
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    for a in only or body.AGES:
        rig(a, "--check" not in sys.argv)
