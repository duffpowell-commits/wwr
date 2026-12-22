"""Cast kit: the parts every hand-built WRR character shares. Skeleton, distance-field helpers, folds,
meshing, thinning, UVs, texel rasteriser and the GLB writer. Grown from tools/build_sonny.py.

Units: metres, +Y up, +Z front, +X the character's left. Everything is measured from the skeleton's joints,
so a body with longer legs or narrower shoulders carries its clothes with it.
"""
import io, json, struct, time
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy import ndimage

T0 = time.time()
QUIET = False
def log(*a):
    if not QUIET: print("[%5.1fs]" % (time.time() - T0), *a, flush=True)

SIDES = {"Left": 1.0, "Right": -1.0}

# ------------------------------------------------------------------ small maths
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
    for e in ds[1:]: d = smin(d, e, k)
    return d
def angdiff(a, b): return np.angle(np.exp(1j * (a - b)))

# ------------------------------------------------------------------ distance fields
def cap(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    ab = b - a
    t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)
def ell(p, c, r, m=None):
    q = p - c
    if m is not None: q = q @ m
    r = np.asarray(r, float)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1) + 1e-9
    return k0 * (k0 - 1) / k1
def rbox(p, c, h, r, m=None):
    q = p - c
    if m is not None: q = q @ m
    q = np.abs(q) - (np.asarray(h, float) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
def torus(p, c, ax, R, r):
    q = p - c; h = q @ ax
    return np.hypot(np.linalg.norm(q - h[:, None] * ax, axis=1) - R, h) - r
def disc(p, c, ax, R, h, r=.004):
    """A coin: radius R, half thickness h, along ax."""
    q = p - c; t = np.abs(q @ ax); rad = np.linalg.norm(q - (q @ ax)[:, None] * ax, axis=1)
    e = np.stack([rad - R + r, t - h + r], 1)
    return np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - r
def rot(x=0, y=0, z=0):
    """Rotation matrix from degrees; its columns are the shape's own axes."""
    a, b, c = np.radians([x, y, z])
    X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return Y @ X @ Z

def noise(p, f, seed=0):
    """Cheap smooth noise, about -1..1, from a few rotated sines."""
    r = np.random.default_rng(seed); out = np.zeros(len(p))
    for i in range(5):
        d = r.normal(size=3); d /= np.linalg.norm(d)
        e = r.normal(size=3); e /= np.linalg.norm(e)
        out += np.sin(p @ d * f * (1 + .35 * i) + 1.7 * np.sin(p @ e * f * .6 + r.uniform(0, 6)) + r.uniform(0, 6))
    return out / 3.2

class Folds:
    """Cloth folds on anything with a length `s` (metres) and an angle `a` round it. Each fold is a curved
    ridge that wraps part-way round. The same curves push the shape out and draw the ink, so they agree."""
    def __init__(self): self.f = []
    def add(self, s0, a0, span, slope=0., w=.010, amp=.006, bow=0.):
        self.f.append((s0, a0, span, slope, w, amp, bow)); return self
    def stack(self, s0, s1, n, seed, span=1.1, w=.010, amp=.006, slope=.02, a=None, spread=np.pi):
        """n folds between s0 and s1; around angle `a` if given, else all the way round."""
        r = np.random.default_rng(seed)
        for i in range(n):
            s = s0 + (s1 - s0) * (i + .5 + r.uniform(-.25, .25)) / n
            c = (r.uniform(-np.pi, np.pi) if a is None else a + r.uniform(-spread, spread))
            self.add(s, c, span * r.uniform(.7, 1.25), slope * r.uniform(-1.3, 1.3), w * r.uniform(.8, 1.3), amp * r.uniform(.7, 1.2), r.uniform(-.012, .012))
        return self
    def height(self, s, a):
        h = np.zeros(len(s))
        for s0, a0, span, slope, w, amp, bow in self.f:
            da = angdiff(a, a0); x = da / span
            win = np.clip(1 - x * x, 0, 1)
            c = s0 + slope * da + bow * (1 - x * x)
            u = (s - c) / w
            h += amp * win * np.exp(-u * u)
        return h
    def ink(self, s, a, thick=.0035, sign=-1):
        """(ink 0..1, soft shade 0..1, light 0..1): a brush line under each ridge, shade below it, light on top."""
        ink = np.zeros(len(s)); sh = np.zeros(len(s)); li = np.zeros(len(s))
        for s0, a0, span, slope, w, amp, bow in self.f:
            da = angdiff(a, a0); x = da / span
            win = np.clip(1 - x * x, 0, 1)
            c = s0 + slope * da + bow * (1 - x * x) + sign * w * .95
            k = min(1.5, amp / .006)
            th = thick * k * win ** .7
            d = (s - c)
            ink = np.maximum(ink, (win > .04) * ss(th, th * .55, np.abs(d)))
            sh = np.maximum(sh, win ** .5 * ss(w * 2.2, w * .2, np.abs(d - sign * w * .7)) * min(1, k))
            li = np.maximum(li, win * np.exp(-((s - c + sign * w * 1.1) / (w * .6)) ** 2) * min(1, k))
        return ink, sh, li

# ------------------------------------------------------------------ skeleton
def q2m(q):
    x, y, z, w = q
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                     [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])

class Rig:
    """The cast's 24 bones. `lengths` scales a bone's distance from its parent; feet stay on the floor."""
    def __init__(self, path, lengths=None):
        b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20+n]); self.nodes = self.j["nodes"]
        by = {x["name"]: x for x in self.nodes}
        L = dict(lengths or {})
        for k in list(L):   # "Arm" means both arms
            if k in ("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase"):
                s = L.pop(k)
                for side in SIDES: L.setdefault(side + k, s)
        self.root = next(i for i, x in enumerate(self.nodes) if x["name"] == "Armature")
        self._pose(); foot0 = self.J["LeftFoot"][1]; self.hips0 = self.J["Hips"][1]
        for k, s in L.items(): by[k]["translation"] = [t * s for t in by[k]["translation"]]
        self._pose()
        by["Hips"]["translation"][1] += (foot0 * L.get("LeftToeBase", 1) - self.J["LeftFoot"][1]) * 100
        self._pose()
        self.joints = self.j["skins"][0]["joints"]
        self.BONE = {self.nodes[i]["name"]: k for k, i in enumerate(self.joints)}
    def _pose(self):
        W = {}
        def go(i, m):
            x = self.nodes[i]; l = np.eye(4)
            l[:3, :3] = q2m(x.get("rotation", [0, 0, 0, 1])) * np.array(x.get("scale", [1, 1, 1]))
            l[:3, 3] = x.get("translation", [0, 0, 0]); W[i] = m @ l
            for c in x.get("children", []): go(c, W[i])
        go(self.root, np.eye(4)); self.world = W
        self.J = {self.nodes[i]["name"]: W[i][:3, 3] for i in W}
        self.AX = {self.nodes[i]["name"]: W[i][:3, :3] / np.linalg.norm(W[i][:3, :3], axis=0) for i in W}

# ------------------------------------------------------------------ evaluating and meshing
def eval_sdf(f, p, chunk=120000):
    if len(p) <= chunk: return f(p)
    parts = [p[i:i + chunk] for i in range(0, len(p), chunk)]
    with ThreadPoolExecutor(2) as ex: return np.concatenate(list(ex.map(f, parts)))
def grad(f, p, h=.0015):
    out = np.zeros_like(p)
    for a in range(3):
        e = np.zeros(3); e[a] = h
        out[:, a] = eval_sdf(f, p + e) - eval_sdf(f, p - e)
    return out / (2 * h)

def mesh_part(name, f, lo, hi, vox, tris, keep=250):
    from skimage.measure import marching_cubes
    lo, hi = np.array(lo, float), np.array(hi, float)
    # coarse pass first: only blocks near the surface get the fine grid
    n = np.ceil((hi - lo) / vox).astype(int) + 1
    B = 6
    nc = np.ceil(n / B).astype(int) + 1
    gc = np.stack(np.meshgrid(*[lo[a] + np.arange(nc[a]) * vox * B for a in range(3)], indexing="ij"), -1)
    dc = eval_sdf(f, gc.reshape(-1, 3)).reshape(nc)
    d = np.repeat(np.repeat(np.repeat(dc, B, 0), B, 1), B, 2)[:n[0], :n[1], :n[2]].astype(np.float32)
    near = np.abs(dc) < vox * B * 2.3
    m = np.repeat(np.repeat(np.repeat(near, B, 0), B, 1), B, 2)[:n[0], :n[1], :n[2]]
    ix = np.argwhere(m)
    d[m] = eval_sdf(f, lo + ix * vox)
    d[0], d[-1], d[:, 0], d[:, -1], d[:, :, 0], d[:, :, -1] = [np.maximum(x, vox) for x in (d[0], d[-1], d[:, 0], d[:, -1], d[:, :, 0], d[:, :, -1])]
    pv, fa, _, _ = marching_cubes(d, 0.0, spacing=(vox,) * 3)
    pv = pv + lo; fa = fa[:, ::-1]
    import scipy.sparse as sp
    from scipy.sparse.csgraph import connected_components
    e = np.concatenate([fa[:, :2], fa[:, 1:]])
    k, lab = connected_components(sp.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(pv),) * 2), directed=False)
    fa = fa[(np.bincount(lab) > keep)[lab[fa[:, 0]]]]
    if len(fa) == 0: raise RuntimeError("part %s came out empty" % name)
    full = pv[np.unique(fa)]
    for more in (1, 1.2, 1.5, 2):     # Blender's thinning can swallow a whole sleeve when it runs out of easy edges
        a, b_ = decimate(name, pv, fa, tris * more); got = a[np.unique(b_)]
        if (np.abs(got.min(0) - full.min(0)) < .022).all() and (np.abs(got.max(0) - full.max(0)) < .022).all(): break
    pv, fa = a, b_
    for _ in range(2):   # sit the corners back on the field
        g = grad(f, pv); dd = eval_sdf(f, pv)
        step = (dd / np.maximum((g * g).sum(1), .2))[:, None] * g
        step = np.where(np.isfinite(step), step, 0.); ln = np.linalg.norm(step, axis=1, keepdims=True)
        pv = pv - step * np.minimum(1, .003 / np.maximum(ln, 1e-9))
    nn = grad(f, pv, .003); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    fn = np.cross(pv[fa[:, 1]] - pv[fa[:, 0]], pv[fa[:, 2]] - pv[fa[:, 0]])
    if (fn * nn[fa].mean(1)).sum() < 0: fa = fa[:, ::-1]
    if not np.isfinite(pv).all(): raise RuntimeError("part %s has a hole in its maths (NaN)" % name)
    log("%-10s %5d tris" % (name, len(fa)))
    return pv, nn, fa

def clean(pv, fa, eps=2e-4):
    """Weld marching cubes' slivers."""
    k = np.round(pv / eps).astype(np.int64); _, i, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); f = inv.reshape(-1)[fa]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]; return pv[i], f

def decimate(name, pv, fa, tris):
    import bpy
    pv, fa = clean(pv, fa)
    me = bpy.data.meshes.new(name); me.from_pydata(pv.tolist(), [], fa.tolist())
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("thin", "DECIMATE"); mod.ratio = min(1.0, tris / len(fa)); mod.use_collapse_triangulate = True
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); m2 = ev.to_mesh()
    a = np.empty(len(m2.vertices) * 3); m2.vertices.foreach_get("co", a); m2.calc_loop_triangles()
    t = np.empty(len(m2.loop_triangles) * 3, np.int32); m2.loop_triangles.foreach_get("vertices", t)
    out = a.reshape(-1, 3).copy(), t.reshape(-1, 3).copy()
    bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
    return out

def four(w):
    idx = np.argsort(-w, 1)[:, :4]; val = np.take_along_axis(w, idx, 1)
    val = val / val.sum(1, keepdims=True)
    b = np.round(val * 255).astype(int); b[:, 0] += 255 - b.sum(1)     # bytes that add up to exactly 1
    idx = idx.copy(); idx[b == 0] = 0
    return idx.astype(np.uint8), b.astype(np.uint8)

def box_of(pts, pad):
    pts = np.array(pts); return pts.min(0) - pad, pts.max(0) + pad

class Part:
    """One closed shape: a field, the box to look for it in, how finely, how many triangles, who moves it,
    how it's painted and how much texture it gets."""
    def __init__(self, name, field, box, vox, tris, weights, paint, texel=1.0, keep=250, solid=True):
        self.name, self.field, self.box, self.vox, self.tris = name, field, (np.array(box[0], float), np.array(box[1], float)), vox, tris
        self.weights, self.paint, self.texel, self.keep, self.solid = weights, paint, texel, keep, solid

def everything(parts):
    def f(p):
        d = np.full(len(p), .5)
        for q in parts:
            if not q.solid: continue
            near = np.all((p > q.box[0] - .06) & (p < q.box[1] + .06), 1)
            if near.any(): d[near] = np.minimum(d[near], q.field(p[near]))
        return d
    return f

# ------------------------------------------------------------------ build
def rasterise(V, N, U, F, PID, size):
    pos = np.zeros((size, size, 3), np.float32); nor = np.zeros((size, size, 3), np.float32)
    pid = np.full((size, size), -1, np.int16); uv = U * size
    for t in F:
        a, b, c = uv[t]
        lo = np.maximum(np.floor(np.minimum(np.minimum(a, b), c) - .5).astype(int), 0)
        hi = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c) + .5).astype(int), size)
        if (hi <= lo).any(): continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9: continue
        w0 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / den
        w1 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / den
        w2 = 1 - w0 - w1
        m = (w0 >= -.02) & (w1 >= -.02) & (w2 >= -.02)
        if not m.any(): continue
        iy, ix = Y[m].astype(int), X[m].astype(int); ww = np.stack([w0[m], w1[m], w2[m]], 1)
        pos[iy, ix] = ww @ V[t]; nor[iy, ix] = ww @ N[t]; pid[iy, ix] = PID[t[0]]
    return pos, nor, pid

def build(name, rig, parts, out, tex=1024, png=None, quality=90, finish=None):
    import bpy, xatlas
    from PIL import Image
    bpy.ops.wm.read_factory_settings(use_empty=True)
    meshes = [mesh_part(q.name, q.field, *q.box, q.vox, q.tris, q.keep) for q in parts]
    atlas = xatlas.Atlas()
    for (pv, nn, fa), q in zip(meshes, parts):
        atlas.add_mesh((pv * q.texel).astype(np.float32), fa.astype(np.uint32), nn.astype(np.float32))
    co = xatlas.ChartOptions(); co.max_cost = 7.0; co.normal_seam_weight = 1.0
    po = xatlas.PackOptions(); po.padding = 3; po.resolution = tex; po.bruteForce = False
    atlas.generate(co, po)
    V, N, U, F, JN, WT, PID = [], [], [], [], [], [], []; base = 0
    for k, ((pv, nn, fa), q) in enumerate(zip(meshes, parts)):
        vm, ix, uv = atlas[k]
        V.append(pv[vm]); N.append(nn[vm]); U.append(uv); F.append(ix.astype(np.int64) + base)
        a, b = four(q.weights(pv[vm])); JN.append(a); WT.append(b); PID.append(np.full(len(vm), k)); base += len(vm)
    V, N, U, F, JN, WT, PID = map(np.concatenate, (V, N, U, F, JN, WT, PID))
    log(name, len(F), "tris", len(V), "verts, atlas use %.2f" % atlas.utilization)
    pos, nor, pid = rasterise(V, N, U, F, PID, tex)
    img = np.zeros((tex, tex, 3), np.float32)
    allp = everything(parts)
    for k, q in enumerate(parts):
        m = pid == k
        p, n = pos[m].astype(float), nor[m].astype(float)
        if not len(p): continue
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        col = q.paint(p, n)
        img[m] = finish(q, p, n, col, allp) if finish else col
    idx = ndimage.distance_transform_edt(pid < 0, return_distances=False, return_indices=True)
    im = Image.fromarray((np.clip(img[idx[0], idx[1]], 0, 1) * 255).astype(np.uint8))
    log("painted")
    if png: im.save(png)
    buf = io.BytesIO(); im.save(buf, "JPEG", quality=quality, subsampling=0)
    write_glb(name, out, rig, V, N, U, F, JN, WT, buf.getvalue())
    return {"tris": int(len(F)), "verts": int(len(V)), "bytes": len(open(out, "rb").read()),
            "height_param": round(float((rig.J["Head"][1] + .14) * 1.125), 3)}

def write_glb(name, path, rig, V, N, U, F, JN, WT, jpg):
    blob = bytearray(); views, accs = [], []; nodes = [dict(x) for x in rig.nodes]
    def add(a, target=None, typ=None, ct=5126, mm=False, norm=False):
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, **({"target": target} if target else {})})
        blob.extend(a.tobytes())
        acc = {"bufferView": len(views) - 1, "componentType": ct, "count": len(a), "type": typ}
        if norm: acc["normalized"] = True
        if mm: acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        accs.append(acc); return len(accs) - 1
    at = {"POSITION": add(V.astype("<f4"), 34962, "VEC3", mm=True), "NORMAL": add(N.astype("<f4"), 34962, "VEC3"),
          "TEXCOORD_0": add(U.astype("<f4"), 34962, "VEC2"), "JOINTS_0": add(JN.astype("u1"), 34962, "VEC4", 5121),
          "WEIGHTS_0": add(WT.astype("u1"), 34962, "VEC4", 5121, norm=True)}
    idx = add(F.reshape(-1).astype("<u2"), 34963, "SCALAR", 5123)
    ibm = add(np.stack([np.linalg.inv(rig.world[i]).T for i in rig.joints]).astype("<f4").reshape(-1, 16), None, "MAT4")
    tm = add(np.array([0, 1 / 30], "<f4"), None, "SCALAR"); accs[tm].update(min=[0.0], max=[1 / 30])
    sam, chan = [], []     # a one-pose "rest" clip: Godot only makes an AnimationPlayer when the file has a clip
    for i in rig.joints:
        x = nodes[i]
        for prop, val, typ in (("translation", x["translation"], "VEC3"), ("rotation", x["rotation"], "VEC4")):
            k = add(np.array([val, val], "<f4"), None, typ)
            sam.append({"input": tm, "output": k, "interpolation": "LINEAR"})
            chan.append({"sampler": len(sam) - 1, "target": {"node": i, "path": prop}})
    while len(blob) % 4: blob.append(0)
    views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(jpg)}); blob.extend(jpg)
    while len(blob) % 4: blob.append(0)
    nodes[next(i for i, x in enumerate(nodes) if "mesh" in x)] = {"mesh": 0, "skin": 0, "name": name}
    g = {"asset": {"version": "2.0", "generator": "3i'd Fox Studios wrr/tools/cast"}, "scene": 0, "scenes": [{"nodes": [rig.root]}],
         "nodes": nodes, "meshes": [{"name": name, "primitives": [{"attributes": at, "indices": idx, "material": 0}]}],
         "skins": [{"joints": rig.joints, "inverseBindMatrices": ibm, "name": "Armature"}],
         "animations": [{"name": "rest", "samplers": sam, "channels": chan}],
         "materials": [{"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 1.0}}],
         "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987}],
         "images": [{"bufferView": len(views) - 1, "mimeType": "image/jpeg", "name": "skin"}],
         "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(g, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)))
        f.write(struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
