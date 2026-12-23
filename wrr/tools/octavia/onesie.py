#!/usr/bin/env python3
"""Paints baby Octavia's onesie mint (Duff's pick, Dec 23, 2026): the first paint was so close to her skin that she looked
undressed in a small picture. Only the cloth changes: her skin, face and hair keep every pixel they had, give or take the
JPEG. Run once, on the pink original: python3 tools/octavia/onesie.py models/octavia/octavia_baby.glb
Then: godot --headless --path . --import"""
import io, json, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

MINT = np.array([126., 214., 184.])   # what a flat, lit bit of cloth becomes
path = sys.argv[1]
b = open(path, "rb").read()
n = struct.unpack("<I", b[12:16])[0]
doc = json.loads(b[20:20 + n])
blob = bytearray(b[28 + n:])
KIND = {5126: "f4", 5123: "u2", 5125: "u4", 5121: "u1"}
def read(i):
    a = doc["accessors"][i]; v = doc["bufferViews"][a["bufferView"]]
    w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    assert "byteStride" not in v or v["byteStride"] == w * np.dtype(KIND[a["componentType"]]).itemsize
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bytes(blob), KIND[a["componentType"]], a["count"] * w, at).reshape(-1, w)
prim = doc["meshes"][0]["primitives"][0]
at = prim["attributes"]
uv, idx = read(at["TEXCOORD_0"]), read(prim["indices"]).reshape(-1, 3)
joints, weights = read(at["JOINTS_0"]), read(at["WEIGHTS_0"])
names = [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]]
main = np.array([names[j] for j in joints[np.arange(len(joints)), weights.argmax(1)]])
bare = np.isin(main, ["Head", "Neck", "LeftHand", "RightHand", "LeftFoot", "RightFoot", "LeftLeg", "RightLeg", "LeftForeArm", "RightForeArm", "LeftForeTwist", "RightForeTwist"])
view = doc["bufferViews"][doc["images"][0]["bufferView"]]
start = view.get("byteOffset", 0)
pic = Image.open(io.BytesIO(bytes(blob[start:start + view["byteLength"]]))).convert("RGB")
px = np.asarray(pic).astype(float)
S = pic.size[0]
r, g, bl = px[..., 0], px[..., 1], px[..., 2]
cloth = np.clip((bl / np.maximum(g, 1) - .735) / .045, 0, 1) * (r > 60)          # pink cloth: blue as strong as green; skin: blue far weaker
area = Image.new("L", pic.size, 0)
draw = ImageDraw.Draw(area)
keep = Image.new("L", pic.size, 0)                                              # face, hands, feet: never touched
for t in idx[bare[idx].all(1)]:
    ImageDraw.Draw(keep).polygon([tuple(q * S) for q in uv[t]], fill=255)
count = 0
for t in idx:
    if bare[t].all():
        continue
    p = uv[t] * S
    lo, hi = np.floor(p.min(0)).astype(int), np.ceil(p.max(0)).astype(int) + 1
    c = p.mean(0).astype(int)
    if cloth[max(0, c[1] - 1):c[1] + 2, max(0, c[0] - 1):c[0] + 2].mean() > .5:  # a triangle of cloth
        draw.polygon([tuple(q) for q in p], fill=255)
        count += 1
grown = (np.asarray(area.filter(ImageFilter.MaxFilter(25))) > 0) & (np.asarray(keep.filter(ImageFilter.MaxFilter(5))) == 0)                    # the paint bleeds a little past each piece
inside = np.clip((bl / np.maximum(g, 1) - .69) / .03, 0, 1) * (np.asarray(area) > 0)   # the shaded folds, where the pink goes brown
part = np.maximum(cloth, inside) * grown
lum = px @ np.array([.30, .59, .11])
flat = np.median(lum[(np.asarray(area) > 0) & (cloth > .9)])
new = MINT * (lum / flat)[..., None] ** 1.05
out = Image.fromarray(np.clip(px * (1 - part[..., None]) + new * part[..., None], 0, 255).astype("uint8"))
buf = io.BytesIO(); out.save(buf, "JPEG", quality=88)
print("cloth triangles", count, "of", len(idx), "| flat cloth", round(float(flat)), "| jpeg", view["byteLength"], "->", len(buf.getvalue()))
end = start + view["byteLength"]
raw = buf.getvalue()
shift = 0
views = doc["bufferViews"]
later = [v for v in views if v.get("byteOffset", 0) >= end]
pad = raw + b"\0" * (-len(raw) % 4)
nxt = min([v.get("byteOffset", 0) for v in later], default=len(blob))
blob[start:nxt] = pad
for v in later:
    v["byteOffset"] += len(pad) - (nxt - start)
view["byteLength"] = len(raw)
doc["buffers"][0]["byteLength"] = len(blob)
j = json.dumps(doc, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
blob += b"\0" * (-len(blob) % 4)
doc_len = 12 + 8 + len(j) + 8 + len(blob)
open(path, "wb").write(b[:8] + struct.pack("<I", doc_len) + struct.pack("<I", len(j)) + b"JSON" + j + struct.pack("<I", len(blob)) + b"BIN\0" + bytes(blob))
out.save("/tmp/bt_new.png")
