#!/usr/bin/env python3
"""The Expo's clothes, painted over a body from the big game: white chef's shirt, black trousers, orange belt and boots.
    python3 tools/expo_skin.py body.glb skin.jpg     (needs numpy and pillow). His headset and tickets: scripts/expo_gear.gd"""
import io, json, struct, sys
import numpy as np
from PIL import Image, ImageFilter

def dress(im):
    a = np.asarray(im.convert("RGB")).astype(float) / 255
    soft = np.asarray(im.convert("RGB").filter(ImageFilter.GaussianBlur(5))).astype(float) / 255  # what cloth it is, without the seams and the picture's own blocks
    hi, lo = a.max(2), a.min(2); sat = (hi - lo) / np.maximum(hi, 1e-3)
    cool = soft[..., 2] - soft[..., 0]; share = cool / np.maximum(soft.max(2), 1e-3)
    blue = share > .10
    shirt = np.clip((share - .232) / .03, 0, 1) * blue
    trousers = blue * (1 - shirt)
    leather = (a[..., 0] > a[..., 2] * 2.2) & (hi < .52) & (sat > .62) & (a[..., 0] - a[..., 1] > .08)
    out = a.copy()
    def mix(m, c): nonlocal out; out = out * (1 - m[..., None]) + c * m[..., None]
    mix(shirt, np.clip((hi / .47)[..., None] * np.array([.60, .585, .55]), 0, .66))
    mix(trousers, hi[..., None] * np.array([.44, .42, .47]))
    mix(leather * 1., hi[..., None] * np.array([1.25, .50, .12]))
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))

def main(glb, skin):
    b = open(glb, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n]); bin_ = b[28 + n:]
    v = j["bufferViews"][j["images"][0]["bufferView"]]
    assert v["byteOffset"] + v["byteLength"] >= len(bin_) - 8, "the picture is the last thing in the file"
    out = io.BytesIO(); dress(Image.open(skin)).save(out, "JPEG", quality=90); pic = out.getvalue()
    v["byteLength"] = len(pic); bin_ = bin_[:v["byteOffset"]] + pic; bin_ += b"\0" * (-len(bin_) % 4)
    j["buffers"][0]["byteLength"] = len(bin_)
    for k in ("nodes", "meshes", "materials"):
        for x in j[k]:
            if x.get("name") == "the_super": x["name"] = "the_expo"
    js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    open("models/cast/the_expo.glb", "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(bin_)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bin_), 0x004E4942) + bin_)

main(*sys.argv[1:3])
