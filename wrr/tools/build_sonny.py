#!/usr/bin/env python3
"""Builds Sonny Dutton (Wash, Rinse, Regret) from code: shapes, skeleton, weights, texture and GLB.
No Meshy, no paid tools. Look reference: the studio's Sonny turnaround draft (prompt A4).

    pip install bpy scikit-image xatlas pillow scipy
    python3 build_sonny.py <path to wrr/models/sendback.glb> <out.glb> [texture size]

The skeleton is the cast's shared 24-bone rig (sendback's rest pose with wider shoulders and hips),
so every clip in the game plays on him. Each body part is a signed distance field that gets meshed,
thinned out in Blender, given smooth normals from the field, weighted by hand-written rules and painted.
Units: metres, +Y up, +Z front, +X his left.
"""
import io, json, struct, sys, time
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

T0 = time.time()
def log(*a): print("[%5.1fs]" % (time.time() - T0), *a, flush=True)

# ------------------------------------------------------------------ skeleton (from the cast rig)
WIDEN = {"LeftArm": 1.16, "RightArm": 1.16, "LeftUpLeg": 1.10, "RightUpLeg": 1.10, "LeftHand": 1.06, "RightHand": 1.06,
         "neck": .85, "Head": .72}   # a boxer has no neck

def q2m(q):
    x, y, z, w = q
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                     [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])

def load_rig(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20+n])
    nodes = j["nodes"]
    for x in nodes:
        if x["name"] in WIDEN:
            x["translation"] = [v * WIDEN[x["name"]] for v in x["translation"]]
    world = {}
    def go(i, m):
        x = nodes[i]
        l = np.eye(4)
        l[:3, :3] = q2m(x.get("rotation", [0, 0, 0, 1])) * np.array(x.get("scale", [1, 1, 1]))
        l[:3, 3] = x.get("translation", [0, 0, 0])
        world[i] = m @ l
        for c in x.get("children", []):
            go(c, world[i])
    root = next(i for i, x in enumerate(nodes) if x["name"] == "Armature")
    go(root, np.eye(4))
    joints = j["skins"][0]["joints"]
    return nodes, root, joints, world

NODES, ROOT, JOINTS, WORLD = load_rig(sys.argv[1])
BONE = {NODES[i]["name"]: k for k, i in enumerate(JOINTS)}
J = {NODES[i]["name"]: WORLD[i][:3, 3] for i in WORLD}
AX = {NODES[i]["name"]: WORLD[i][:3, :3] / np.linalg.norm(WORLD[i][:3, :3], axis=0) for i in WORLD}
TEX = int(sys.argv[3]) if len(sys.argv) > 3 else 2048

# ------------------------------------------------------------------ field helpers
def v(*a): return np.array(a, float)
def unit(a): return a / np.linalg.norm(a)
def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25
def smax(a, b, k): return -smin(-a, -b, k)
def union(k, *ds):
    d = ds[0]
    for e in ds[1:]:
        d = smin(d, e, k)
    return d
def cap(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    ab = b - a
    t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)
def ell(p, c, r, m=None):
    q = p - c
    if m is not None:
        q = q @ m   # columns of m = the ellipsoid's own axes
    r = np.asarray(r, float)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1) + 1e-9
    return k0 * (k0 - 1) / k1
def rbox(p, c, h, r, m=None):
    q = p - c
    if m is not None:
        q = q @ m
    q = np.abs(q) - (np.asarray(h, float) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
def lerp_table(y, ys, xs): return np.interp(y, ys, xs)

SIDES = {"Left": 1.0, "Right": -1.0}

# ------------------------------------------------------------------ body fields
def torso(p):
    d = union(.07,
        ell(p, v(0, 1.205, -.040), (.212, .165, .145)),
        ell(p, v(0, 1.030, -.018), (.196, .165, .158)),
        ell(p, v(0, .880, -.030), (.194, .13, .142)))
    d = smin(d, cap(p, v(-.19, 1.283, -.062), v(.19, 1.283, -.062), .072), .06)
    for s in (1, -1):
        d = smin(d, cap(p, v(s*.03, 1.375, -.074), v(s*.225, 1.312, -.068), .056, .050), .04)
        d = smin(d, ell(p, v(s*.085, 1.215, .055), (.085, .062, .055)), .05)   # chest
    return d

def arm_line(side):
    a, b = J[side + "Arm"], J[side + "ForeArm"]
    return a, b, unit(b - a), np.linalg.norm(b - a)

def sleeve(p, side):
    a, b, d, l = arm_line(side)
    body = cap(p, a, a + d * l * .74, .091, .080)
    s = (p - a) @ d / l
    ang = np.arctan2((p - a) @ v(0, 0, 1), (p - a) @ unit(np.cross(d, v(0, 0, 1))))
    body = body - .0045 * np.sin(s * 30 + 1.6 * np.sin(ang + .6)) * ss(.28, .45, s)
    return body

def cuff(p, side):
    a, b, d, l = arm_line(side)
    q = p - a
    s = q @ d
    r = np.linalg.norm(q - s[:, None] * d, axis=1)
    out = None
    for lo, hi, rad in ((.60, .755, .094), (.725, .875, .099)):   # two fat turns of rolled cloth
        mid, half = (lo + hi) / 2 * l, (hi - lo) / 2 * l
        e = np.stack([np.abs(s - mid) - half + .014, r - rad + .014], 1)
        t = np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - .014
        out = t if out is None else np.minimum(out, t)
    return out

GAP_Y = [.76, .90, 1.05, 1.20, 1.30, 1.36, 1.45]
GAP_X = [.110, .092, .078, .070, .078, .086, .090]
HEM = .775
def gap(p): return np.abs(p[:, 0] + .004 * np.sin(p[:, 1] * 19)) - lerp_table(p[:, 1], GAP_Y, GAP_X)

LAPEL = [(.070, 1.335), (.128, 1.352), (.166, 1.300), (.150, 1.284), (.176, 1.268), (.120, 1.120), (.073, 1.040)]
def poly_mask(x, y, poly, soft=.004):
    """1 inside the polygon, 0 outside, soft edge (metres)."""
    s = 1500
    pts = np.array(poly)
    lo, hi = pts.min(0) - .03, pts.max(0) + .03
    w, h = ((hi - lo) * s).astype(int)
    im = Image.new("L", (int(w), int(h)), 0)
    ImageDraw.Draw(im).polygon([tuple((q - lo) * s) for q in pts], fill=255)
    a = ndimage.gaussian_filter(np.asarray(im, np.float32) / 255, soft * s / 2)
    return ndimage.map_coordinates(a, [(y - lo[1]) * s, (x - lo[0]) * s], order=1, mode="constant")

def collar(p):
    """Open shirt collar: a band round the neck that folds over and lies on the shoulders."""
    q = p - v(0, 0, -.066)
    r = np.hypot(q[:, 0] * .97, q[:, 2] * 1.05)
    ang = np.abs(np.arctan2(q[:, 0], q[:, 2]))
    top = 1.418 - .030 * ss(1.9, .75, ang)
    slope = (p[:, 1] - (top - .010 - (r - .102) * 1.05)) * .69
    e = np.stack([.099 - r, slope, p[:, 1] - top, r - .143 - .010 * ss(1.4, .8, ang), 1.315 - p[:, 1], (np.radians(36) - ang) * r], 1) + .006
    return np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - .006

def jacket(p):
    y = p[:, 1]
    drop = p.copy(); drop[:, 1] = np.maximum(y, .905)          # below the hips the cloth hangs straight down
    core = torso(drop)
    for side in SIDES:                                          # and it clears the thighs
        h, k, _ = leg_axis(side)
        core = smin(core, cap(p, h + v(0, .03, .004), k, .114, .100) + .15 * ss(.86, .97, y), .05)
    off = .020 + .012 * ss(1.04, .78, y)
    fold = .004 * np.sin(p[:, 0] * 38 + 4 * np.sin(y * 9)) * ss(1.0, .84, y)
    d = core - off - fold
    front = ss(-.01, .02, p[:, 2])
    lap = poly_mask(np.abs(p[:, 0]), y, LAPEL) * front
    d = d - .011 * lap
    for side in SIDES:
        d = smin(d, sleeve(p, side), .035)
    # neck hole and the open front, cut down to just under the shirt
    d = smax(d, -np.maximum(cap(p, v(0, 1.30, -.060), v(0, 1.5, -.066), .099), -1), .008)
    slot = np.maximum(np.maximum(gap(p), -p[:, 2] + .0), -(core + .012 + .3 * ss(1.262, 1.300, y)))
    d = smax(d, -slot, .006)
    inside = np.maximum(core + .001, y - .945)          # hollow below the waist, so the coat hangs and swings
    d = smax(d, -inside, .006)
    d = smin(d, collar(p), .005)
    for side in SIDES:
        d = np.minimum(d, cuff(p, side))
    d = smax(d, HEM + .012 * np.cos(p[:, 0] * 9) - y - .010, .010)
    return d

def tee(p):
    y = p[:, 1]
    d = torso(p) - .003
    neckline = 1.318 - .045 * ss(.09, 0, np.abs(p[:, 0]))
    d = smax(d, y - neckline, .008)
    return np.maximum(np.maximum(d, .93 - y), np.maximum(gap(p) - .02, .0 - p[:, 2]))

def leg_axis(side):
    return J[side + "UpLeg"], J[side + "Leg"], J[side + "Foot"]

def trousers(p):
    y = p[:, 1]
    hidden = np.maximum(ss(.03, -.01, p[:, 2]), ss(.02, .05, gap(p)))      # tucked in where the coat covers it
    d = smax(torso(p) - .006 + .016 * hidden * ss(.88, .92, y), y - .968, .008)
    d = smax(d, .80 - y, .05)
    belt = ss(.915, .922, y) * ss(.968, .961, y)
    d = d - .007 * belt * (1 - hidden)
    for side, s in SIDES.items():
        h, k, f = leg_axis(side)
        top = h + v(s * .002, .03, .004)
        thigh = cap(p, top, k, .114, .090)
        foot = f + v(0, -.045, .012)
        shin = cap(p, k, foot, .090, .086)
        leg = smin(thigh, shin, .03)
        t = (p - k) @ unit(f - k)
        a = np.arctan2(p[:, 2] - k[2], (p[:, 0] - k[0]) * s)
        leg = leg - .0055 * np.sin(t * 62 + 1.5 * np.sin(a * 2)) * ss(.13, .22, t)       # cloth stacking on the shoe
        leg = leg - .0045 * np.sin(t * 55 + 2.0 * np.sin(a)) * ss(-.10, -.02, t) * ss(.10, .02, t)
        leg = smax(leg, .062 - y + .010 * np.cos(a), .012)
        d = smin(d, leg, .035)
    return d

def shoe_frame(side):
    f = J[side + "ToeBase"] - J[side + "Foot"]
    f = unit(v(f[0], 0, f[2]))
    a = J[side + "Foot"]
    o = v(a[0], 0, a[2])
    return o, np.stack([f, v(0, 1, 0), np.cross(f, v(0, 1, 0))], 1)

def shoe(p, side):
    o, m = shoe_frame(side)
    q = (p - o) @ m
    up = union(.03, ell(q, v(-.018, .060, 0), (.082, .066, .058)), ell(q, v(.085, .045, 0), (.098, .050, .062)),
               ell(q, v(.140, .044, 0), (.066, .046, .061)))
    up = smin(up, cap(q, v(-.01, .06, 0), v(-.006, .14, 0), .056), .02)
    out = np.linalg.norm(np.maximum(np.abs((q[:, [0, 2]] - v(.055, 0)) / 1.0) - v(.100, .012), 0), axis=1) - .058
    e = np.stack([out, np.abs(q[:, 1] - .016) - .016], 1) + .008
    sole = np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - .008
    d = smin(np.maximum(up, .012 - q[:, 1]), sole, .008)
    return d

# ---- arms and hands
def hand_frame(side):
    h = AX[side + "Hand"][:, 1]
    t = unit(v(0, 0, 1) - h * h[2])
    n = np.cross(h, t)
    if n[0] * SIDES[side] > 0:
        n = -n
    return J[side + "Hand"], h, t, n

HS = 1.16   # comic-size boxer's hands
def fingers(p, side):
    w, h, t, n = hand_frame(side)
    out = None
    for off, base, ln, r in ((.0345, .094, 1.0, .0152), (.0118, .100, 1.08, .0158), (-.0112, .096, 1.0, .0152), (-.0330, .086, .82, .0138)):
        a = w + HS * (h * base + t * off)
        ang = 0
        for i, (seg, curl) in enumerate(((.036, 24), (.029, 44), (.023, 34))):
            ang += np.radians(curl)
            spread = t * off * .9 * (1 if i == 0 else 0)
            b = a + HS * seg * ln * unit(h * np.cos(ang) + n * np.sin(ang) + spread)
            e = cap(p, a, b, HS * r * (1 - .06 * i), HS * r * (.95 - .07 * i))
            out = e if out is None else smin(out, e, .004)
            a = b
    a = w + HS * (h * .022 + t * .030 + n * .006)
    b = a + HS * .040 * unit(h * .62 + t * .62 + n * .30)
    c = b + HS * .034 * unit(h * .88 + t * .25 + n * .38)
    d = c + HS * .024 * unit(h * .90 + t * .02 + n * .48)
    th = union(.008, cap(p, a, b, HS * .021, HS * .0185), cap(p, b, c, HS * .0180, HS * .0165), cap(p, c, d, HS * .0165, HS * .0145))
    return smin(out, th, .006)

def palm(p, side):
    w, h, t, n = hand_frame(side)
    m = np.stack([h, t, n], 1)
    d = rbox(p, w + HS * h * .052, HS * v(.050, .046, .0225), HS * .019, m)
    d = smin(d, ell(p, w + HS * (h * .045 + t * .020 + n * .016), HS * v(.040, .028, .018), m), .012)
    for off in (.0345, .0118, -.0112, -.0330):
        d = smin(d, ell(p, w + HS * (h * .096 + t * off - n * .006), HS * v(.014, .0125, .0145), m), .008)
    return d

def forearm(p, side):
    e, w = J[side + "ForeArm"], J[side + "Hand"]
    d = unit(w - e)
    up = unit(J[side + "Arm"] - e)
    l = np.linalg.norm(w - e)
    f = union(.03, cap(p, e, e + d * l * .30, .060, .073), cap(p, e + d * l * .30, e + d * l * .72, .073, .052),
              cap(p, e + d * l * .72, w + d * .01, .052, .046))
    f = smin(f, cap(p, e, e + up * .10, .058, .058), .03)
    return f

def wrapped(p, side):
    """0..1: how much of the hand wrap covers this point (wrist to knuckles, plus the thumb's root)."""
    e, w = J[side + "ForeArm"], J[side + "Hand"]
    _, h, t, n = hand_frame(side)
    d = unit(w - e)
    s0 = (p - w) @ d
    s1 = (p - w) @ h
    ed = .003 * np.sin((p @ t) * 160)
    thumb = (p - w) @ t - HS * .058 + ((p - w) @ h - HS * .05) * .35
    return ss(-.062, -.059, s0 + ed) * ss(HS * .092, HS * .089, s1 + ed) * ss(.004, .001, thumb)

def arm(p, side):
    d = smin(forearm(p, side), palm(p, side), .025)
    d = smin(d, fingers(p, side), .007)
    _, h, t, n = hand_frame(side)
    ridge = .0011 * np.sin(((p - J[side + "Hand"]) @ (h + .35 * t)) * 300)
    return d - (.0052 + ridge) * wrapped(p, side)

# ---- head
HC = v(0, 1.568, -.020)     # middle of the head, eye line
def hair_edge(p):
    """> 0 where the buzz cut grows: square hairline, short sideburns, tight nape."""
    x, y, z = p[:, 0], p[:, 1] - HC[1], p[:, 2] - HC[2]
    ax = np.abs(x)
    wob = .0025 * np.sin(x * 130) + .002 * np.sin(z * 170 + y * 90)
    line = np.interp(z, [-.10, -.055, -.030, -.024, .012, .018, .046, .052, .064, .150],
                        [-.078, -.070, -.040, -.036, -.034, .012, .020, .052, .070, .074])   # lowest hair at this depth, seen from the side
    line = line + .012 * ss(.052, .0, ax) * ss(.05, .08, z)
    return (y - line) * .8 + wob

def skull(p, q=None):
    q = p - HC
    ax = np.abs(q[:, 0])
    m = np.stack([ax, q[:, 1], q[:, 2]], 1)      # mirrored copy
    d = ell(q, v(0, .030, -.024), (.106, .110, .130))
    d = smin(d, rbox(q, v(0, .062, -.020), v(.093, .062, .104), .042), .025)          # flat-top skull
    d = smin(d, rbox(q, v(0, -.064, .016), v(.098, .078, .094), .040), .040)          # square jaw
    d = smin(d, ell(m, v(.086, -.088, .000), (.028, .040, .046)), .028)               # jaw corners
    d = smin(d, rbox(q, v(0, -.128, .080), v(.050, .026, .034), .022), .022)          # chin
    d = smin(d, ell(m, v(.064, -.020, .076), (.032, .020, .030)), .026)               # cheekbones
    d = smin(d, cap(m, v(.012, .027, .112), v(.080, .034, .078), .0195, .0155), .016) # brow
    d = smax(d, -ell(m, v(.041, .004, .126), (.028, .0150, .026)), .012)              # eye sockets
    d = smin(d, ell(m, v(.041, .002, .088), (.021, .016, .0175)), .004)               # eyeballs
    d = smin(d, cap(m, v(.022, .0130, .1080), v(.064, .0130, .0920), .0078), .006)    # heavy upper lids
    d = smin(d, cap(m, v(.026, -.0145, .103), v(.058, -.0145, .091), .0062), .009)    # bags
    bend = v(.0065, .010, .126)                                                         # broken twice, set once
    d = smin(d, cap(q, v(0, .034, .110), bend, .0155, .0185), .014)
    d = smin(d, cap(q, bend, v(-.003, -.024, .137), .0185, .0205), .010)
    d = smin(d, ell(q, v(-.002, -.031, .131), (.033, .0175, .021)), .010)             # flattened tip
    d = smin(d, ell(m, v(.030, -.034, .113), (.0155, .0140, .017)), .008)             # nostrils
    d = smin(d, ell(q, v(0, -.080, .088), (.052, .032, .028)), .022)                  # muzzle
    d = smin(d, cap(m, v(0, -.0745, .1185), v(.030, -.0790, .106), .0058, .004), .007)  # lips
    d = smin(d, cap(m, v(0, -.0890, .1170), v(.022, -.0890, .109), .0072, .005), .007)
    d = smax(d, -cap(m, v(0, -.0815, .126), v(.039, -.0875, .105), .0040, .003), .004)  # mouth line
    return d - .0045 * ss(-.004, .004, hair_edge(p))

def ears(p):
    """His left ear is a normal ear, the right one is cauliflower."""
    q = p - HC
    e = v(.114, -.004, -.006)
    tilt = np.array([[.93, 0, .36], [0, 1, 0], [-.36, 0, .93]])
    g = (q - e) @ tilt
    ear = ell(q, e, (.014, .040, .027), tilt)
    rim = np.abs(np.linalg.norm(g[:, [1, 2]] / v(.035, .023), axis=1) - 1) * .027
    ear = smin(ear, np.hypot(rim, g[:, 0] - .011) - .0068, .005)
    f = v(-.113, -.002, -.006)
    lump = ell(q, f, (.016, .040, .028))
    for c, r in (((-.010, .026, .006), .0180), ((-.013, .010, -.013), .0170), ((-.012, .004, .012), .0140),
                 ((-.010, -.018, -.004), .0175), ((-.008, -.034, .008), .0135), ((-.009, .030, -.013), .0145)):
        lump = smin(lump, np.linalg.norm(q - f - np.array(c), axis=1) - r, .0045)
    return np.minimum(ear, lump)

def head(p):
    d = skull(p)
    n = cap(p, v(0, 1.28, -.064), v(0, 1.49, -.046), .087, .084)
    m = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)
    n = smin(n, cap(m, v(.072, 1.47, -.022), v(.018, 1.312, .016), .022, .020), .035)
    n = smin(n, ell(p, v(0, 1.268, -.02), (.14, .05, .095)), .05)
    chest = np.maximum(np.maximum(torso(p) + .0005, np.abs(p[:, 0]) - .118), np.maximum(1.235 - p[:, 1], -p[:, 2]))
    n = smin(n, chest, .02)
    return smin(smin(d, n, .024), ears(p), .006)

# ------------------------------------------------------------------ weights
def table(names, ws):
    w = np.zeros((len(ws[0]), 24))
    for n, x in zip(names, ws):
        w[:, BONE[n]] += np.maximum(x, 0)
    return w / w.sum(1, keepdims=True)

def four(w):
    """Up to 4 bones a vertex, summing to 1."""
    idx = np.argsort(-w, 1)[:, :4]
    val = np.take_along_axis(w, idx, 1)
    val = val / val.sum(1, keepdims=True)
    idx[val == 0] = 0
    return idx.astype(np.uint8), val.astype(np.float32)

def spine(y):
    a = ss(.90, 1.03, y); b = ss(1.02, 1.15, y); c = ss(1.14, 1.27, y)
    return ["Hips", "Spine02", "Spine01", "Spine"], [1 - a, a * (1 - b), a * b * (1 - c), a * b * c]

def w_torso(p):
    y = p[:, 1]
    names, ws = spine(y)
    core = torso(p)
    ax = np.abs(p[:, 0])
    keep = np.ones(len(p))
    extra = []
    for side, s in SIDES.items():
        a, b, d, l = arm_line(side)
        da = cap(p, a, b, .088, .08)
        wa = ss(-.028, .058, core - da) * (p[:, 0] * s > 0)
        sh = (1 - wa) * ss(.06, .20, ax) * ss(1.12, 1.28, y) * .75 * (p[:, 0] * s > 0)
        extra += [(side + "Arm", wa), (side + "Shoulder", sh)]
        keep -= wa + sh
        # the coat's skirt follows each thigh exactly as the trousers under it do, so nothing pokes through
        extra.append((side + "UpLeg", thigh_pull(p, side) * ss(.935, .895, y)))
    ws = [w * keep for w in ws]
    leg = sum(w for n, w in extra if n.endswith("UpLeg"))
    ws[0] = np.maximum(ws[0] - leg, 0)
    return table(names + [n for n, _ in extra], ws + [w for _, w in extra])

def thigh_pull(p, side):
    h, k, _ = leg_axis(side)
    return ss(-.07, .085, (p - h) @ unit(k - h)) * ss(-.030, .030, p[:, 0] * SIDES[side])

def w_trousers(p):
    names, ws = [], []
    hips = np.ones(len(p))
    for side, s in SIDES.items():
        h, k, f = leg_axis(side)
        up = thigh_pull(p, side)
        n1, n2 = unit(k - h), unit(f - k)
        kn = ss(-.055, .055, (p - k) @ unit(n1 + n2))
        names += [side + "UpLeg", side + "Leg"]
        ws += [up * (1 - kn), up * kn]
        hips = hips - up
    sp, sw = spine(p[:, 1])                                   # the waistband bends with the coat over it
    return table(names + sp, ws + [w * hips for w in sw])

def w_arm(side):
    def f(p):
        e, w = J[side + "ForeArm"], J[side + "Hand"]
        up, d = unit(e - J[side + "Arm"]), unit(w - e)
        _, h, _, _ = hand_frame(side)
        el = ss(-.045, .045, (p - e) @ unit(up + d))
        wr = ss(-.030, .024, (p - w) @ unit(d + h))
        return table([side + "Arm", side + "ForeArm", side + "Hand"], [1 - el, el * (1 - wr), el * wr])
    return f

def w_shoe(side):
    def f(p):
        o, m = shoe_frame(side)
        t = ss(.085, .135, ((p - o) @ m)[:, 0])
        return table([side + "Foot", side + "ToeBase"], [1 - t, t])
    return f

def w_head(p):
    y = p[:, 1] + .55 * np.maximum(p[:, 2] - .02, 0)
    a = ss(1.285, 1.350, y); b = ss(1.345, 1.425, y)
    t = ss(1.305, 1.265, p[:, 1])[:, None]                    # the bit of chest in the open collar moves with the shirt
    return w_torso(p) * t + table(["Spine", "neck", "Head"], [1 - a, a * (1 - b), a * b]) * (1 - t)

# ------------------------------------------------------------------ meshing
def eval_sdf(f, p, chunk=200000):
    parts = [p[i:i + chunk] for i in range(0, len(p), chunk)]
    with ThreadPoolExecutor(4) as ex:
        return np.concatenate(list(ex.map(f, parts)))

def grad(f, p, h=.0015):
    out = np.zeros_like(p)
    for a in range(3):
        e = np.zeros(3); e[a] = h
        out[:, a] = eval_sdf(f, p + e) - eval_sdf(f, p - e)
    g = out / (2 * h)
    return g

def mesh_part(name, f, lo, hi, vox, tris):
    from skimage.measure import marching_cubes
    lo, hi = np.array(lo, float), np.array(hi, float)
    n = np.ceil((hi - lo) / vox).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[a] + np.arange(n[a]) * vox for a in range(3)], indexing="ij"), -1).reshape(-1, 3)
    d = eval_sdf(f, g).reshape(n)
    pv, fa, _, _ = marching_cubes(d.astype(np.float32), 0.0, spacing=(vox,) * 3)
    pv = pv + lo
    fa = fa[:, ::-1]
    # keep real pieces, drop specks
    import scipy.sparse as sp
    from scipy.sparse.csgraph import connected_components
    e = np.concatenate([fa[:, :2], fa[:, 1:]])
    k, lab = connected_components(sp.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(pv),) * 2), directed=False)
    big = np.bincount(lab) > 400
    fa = fa[big[lab[fa[:, 0]]]]
    pv, fa = decimate(name, pv, fa, tris)
    for _ in range(2):   # sit the corners back on the field
        g = grad(f, pv)
        dd = eval_sdf(f, pv)
        step = (dd / np.maximum((g * g).sum(1), .2))[:, None] * g
        ln = np.linalg.norm(step, axis=1, keepdims=True)
        pv = pv - step * np.minimum(1, .003 / np.maximum(ln, 1e-9))
    nn = grad(f, pv, .003)
    nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    # winding: outward
    fn = np.cross(pv[fa[:, 1]] - pv[fa[:, 0]], pv[fa[:, 2]] - pv[fa[:, 0]])
    if (fn * nn[fa].mean(1)).sum() < 0:
        fa = fa[:, ::-1]
    log("%-10s %6d tris %6d verts" % (name, len(fa), len(pv)))
    return pv, nn, fa

def decimate(name, pv, fa, tris):
    import bpy
    me = bpy.data.meshes.new(name)
    me.from_pydata(pv.tolist(), [], fa.tolist())
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("thin", "DECIMATE")
    mod.ratio = min(1.0, tris / len(fa))
    mod.use_collapse_triangulate = True
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m2 = ev.to_mesh()
    a = np.empty(len(m2.vertices) * 3); m2.vertices.foreach_get("co", a)
    m2.calc_loop_triangles()
    t = np.empty(len(m2.loop_triangles) * 3, np.int32); m2.loop_triangles.foreach_get("vertices", t)
    return a.reshape(-1, 3), t.reshape(-1, 3)

def box_of(pts, pad):
    pts = np.array(pts)
    return pts.min(0) - pad, pts.max(0) + pad

PARTS = []   # name, field, box, voxel, triangles, weights, texel weight
PARTS.append(("head", head, ((-.165, 1.225, -.185), (.165, 1.745, .150)), .0032, 3900, w_head, 2.3))
PARTS.append(("jacket", jacket, ((-.52, .74, -.24), (.52, 1.45, .21)), .0045, 4000, w_torso, 1.0))
PARTS.append(("tee", tee, ((-.13, .92, -.005), (.13, 1.34, .16)), .0045, 220, w_torso, 1.25))
PARTS.append(("trousers", trousers, ((-.34, .03, -.21), (.34, .985, .17)), .0055, 2300, w_trousers, .8))
for side in SIDES:
    e, w = J[side + "ForeArm"], J[side + "Hand"]
    _, h, t, n = hand_frame(side)
    lo, hi = box_of([e, w, w + h * .24, J[side + "Arm"] * .35 + e * .65], .085)
    PARTS.append(("arm" + side, (lambda s: lambda p: arm(p, s))(side), (lo, hi), .0034, 1500, w_arm(side), 1.35))
    o, m = shoe_frame(side)
    lo, hi = box_of([o - m[:, 0] * .12, o + m[:, 0] * .23, o + v(0, .19, 0)], .075)
    lo[1] = -.01
    PARTS.append(("shoe" + side, (lambda s: lambda p: shoe(p, s))(side), (lo, hi), .0045, 420, w_shoe(side), .9))

def everything(p):
    d = np.full(len(p), 9.0)
    for name, f, (lo, hi), *_ in PARTS:
        near = np.all((p > np.array(lo) - .05) & (p < np.array(hi) + .05), 1)
        if near.any():
            d[near] = np.minimum(d[near], f(p[near]))
    return d

import sonny_paint as paint

def main():
    import bpy, xatlas
    bpy.ops.wm.read_factory_settings(use_empty=True)
    meshes = [mesh_part(n, f, lo, hi, vox, tr) for n, f, (lo, hi), vox, tr, _, _ in PARTS]
    atlas = xatlas.Atlas()
    for (pv, nn, fa), part in zip(meshes, PARTS):
        atlas.add_mesh((pv * part[6]).astype(np.float32), fa.astype(np.uint32), nn.astype(np.float32))
    co = xatlas.ChartOptions(); co.max_cost = 6.0; co.normal_seam_weight = 1.0
    po = xatlas.PackOptions(); po.padding = 5 if TEX > 1024 else 3; po.resolution = TEX; po.bruteForce = False
    atlas.generate(co, po)
    log("atlas", atlas.width, atlas.height, "charts", atlas.chart_count, "use %.2f" % atlas.utilization)
    V, N, U, F, JN, WT, PID = [], [], [], [], [], [], []
    base = 0
    for k, ((pv, nn, fa), part) in enumerate(zip(meshes, PARTS)):
        vm, ix, uv = atlas[k]
        V.append(pv[vm]); N.append(nn[vm]); U.append(uv); F.append(ix.astype(np.int64) + base)
        a, b = four(part[5](pv[vm])); JN.append(a); WT.append(b)
        PID.append(np.full(len(vm), k)); base += len(vm)
    V, N, U, F, JN, WT, PID = map(np.concatenate, (V, N, U, F, JN, WT, PID))
    log("total", len(F), "tris", len(V), "verts")
    sz = max(atlas.width, atlas.height)
    img = paint.texture(V, N, U, F, PID, [p[0] for p in PARTS], TEX, sys.modules[__name__])
    buf = io.BytesIO(); img.save(buf, "JPEG", quality=92, subsampling=0)
    if len(sys.argv) > 4:
        img.save(sys.argv[4])
    write_glb(sys.argv[2], V, N, U, F, JN, WT, buf.getvalue())

def write_glb(path, V, N, U, F, JN, WT, jpg):
    blob = bytearray(); views, accs = [], []
    def add(a, target=None, typ=None, ct=5126, mm=False, normalized=False):
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, **({"target": target} if target else {})})
        blob.extend(a.tobytes())
        acc = {"bufferView": len(views) - 1, "componentType": ct, "count": len(a), "type": typ}
        if mm: acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        accs.append(acc); return len(accs) - 1
    at = {"POSITION": add(V.astype("<f4"), 34962, "VEC3", mm=True), "NORMAL": add(N.astype("<f4"), 34962, "VEC3"),
          "TEXCOORD_0": add(U.astype("<f4"), 34962, "VEC2"), "JOINTS_0": add(JN.astype("u1"), 34962, "VEC4", 5121),
          "WEIGHTS_0": add(WT.astype("<f4"), 34962, "VEC4")}
    idx = add(F.reshape(-1).astype("<u2"), 34963, "SCALAR", 5123)
    ibm = np.stack([np.linalg.inv(WORLD[i]).T for i in JOINTS]).astype("<f4").reshape(-1, 16)
    ibm = add(ibm, None, "MAT4")
    # a one-pose "rest" clip: Godot only makes the AnimationPlayer the game expects when the file has a clip
    tm = add(np.array([0, 1 / 30], "<f4"), None, "SCALAR"); accs[tm].update(min=[0.0], max=[1 / 30])
    sam, chan = [], []
    for i in JOINTS:
        x = NODES[i]
        for prop, val, typ in (("translation", x["translation"], "VEC3"), ("rotation", x["rotation"], "VEC4")):
            k = add(np.array([val, val], "<f4"), None, typ)
            sam.append({"input": tm, "output": k, "interpolation": "LINEAR"})
            chan.append({"sampler": len(sam) - 1, "target": {"node": i, "path": prop}})
    while len(blob) % 4: blob.append(0)
    views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(jpg)}); blob.extend(jpg)
    while len(blob) % 4: blob.append(0)
    mesh_node = next(i for i, x in enumerate(NODES) if "mesh" in x)
    NODES[mesh_node] = {"mesh": 0, "skin": 0, "name": "sonny"}
    g = {"asset": {"version": "2.0", "generator": "3i'd Fox Studios build_sonny.py"}, "scene": 0, "scenes": [{"nodes": [ROOT]}],
         "nodes": NODES, "meshes": [{"name": "sonny", "primitives": [{"attributes": at, "indices": idx, "material": 0}]}],
         "skins": [{"joints": JOINTS, "inverseBindMatrices": ibm, "name": "Armature"}],
         "animations": [{"name": "rest", "samplers": sam, "channels": chan}],
         "materials": [{"name": "sonny", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 1.0}}],
         "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987}],
         "images": [{"bufferView": len(views) - 1, "mimeType": "image/jpeg", "name": "sonny"}],
         "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(g, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)))
        f.write(struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    log("wrote", path, 28 + len(js) + len(blob), "bytes")

if __name__ == "__main__":
    main()
