"""Which bones each point of Octavia follows. Blender's bone heat gives the first answer; then her hair is found by
its painted colour and tied to her head (long hair lets go of it on the way down), and her face is made rigid."""
import numpy as np

import body
from body import ss

# chin = the lowest point of the face; hair_low = where her hair ends (nothing below it can be hair).
FACE = {"baby": {"chin": .325, "hair_low": .30}, "toddler": {"chin": .375, "hair_low": .30},
        "adolescent": {"chin": .485, "hair_low": .12}, "teen": {"chin": .525, "hair_low": .22}}


def weld(P, F):
    """The GLB splits points at texture seams, and each model was cut in two once; copies that sit together (within
    .0004) have to move as one, or a crack opens."""
    inv = np.arange(len(P))
    for i in range(0, len(P), 1000):
        d = ((P[i:i + 1000, None, :] - P[None, :, :]) ** 2).sum(2)
        inv[i:i + 1000] = np.minimum(inv[i:i + 1000], np.argmax(d < .0004 ** 2, 1))
    while (inv[inv] != inv).any():
        inv = inv[inv]
    first, inv = np.unique(inv, return_inverse=True)
    f = inv[F]
    ok = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])
    return P[first].astype(float), f[ok], inv, ok


def heat(V, f, J):
    """Bone heat, from Blender's own automatic weights."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("m")
    me.from_pydata(V.tolist(), [], f.tolist())
    ob = bpy.data.objects.new("m", me)
    arm = bpy.data.armatures.new("a")
    ao = bpy.data.objects.new("a", arm)
    for o in (ob, ao):
        bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    ends = {"Hips": J["Spine"], "Spine": J["Chest"], "Chest": J["Neck"], "Neck": J["Head"],
            "Head": J["Head"] + [0, .45, 0]}
    for s in body.SIDES:
        ends.update({s + "Shoulder": J[s + "Arm"], s + "Arm": J[s + "ForeArm"], s + "ForeArm": J[s + "Hand"],
                     s + "Hand": J[s + "Tip"], s + "UpLeg": J[s + "Leg"], s + "Leg": J[s + "Foot"],
                     s + "Foot": J[s + "Foot"] + [0, -.05, .12]})
    for k, e in ends.items():
        b = arm.edit_bones.new(k)
        b.head, b.tail = J[k], e
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.select_set(True)
    ao.select_set(True)
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    names = list(body.BONES)
    W = np.zeros((len(V), len(names)))
    for v in me.vertices:
        for g in v.groups:
            W[v.index, names.index(ob.vertex_groups[g.group].name)] = g.weight
    return W


def neighbours(V, f):
    """Each point's neighbours, both ways. Every model was once cut in two by a level plane (the baby's chest, the
    others' necks) and the halves only touch, so points along the cut also count the near ones across it. Also says
    how close each point is to that cut, 1 on it and 0 from .06 away."""
    e, c = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0, return_counts=True)
    rim = np.unique(e[c == 1])
    y = np.median(V[rim, 1])
    rim = rim[np.abs(V[rim, 1] - y) < .008]
    d = np.linalg.norm(V[rim, None] - V[None, rim], axis=2)
    i, k = np.nonzero(np.triu(d < .012, 1))
    e = np.concatenate([e, np.stack([rim[i], rim[k]], 1)])
    e = np.concatenate([e, e[:, ::-1]])
    cut = np.array([np.linalg.norm(V[rim] - v, axis=1).min() for v in V])
    return e, np.maximum(np.bincount(e[:, 0], minlength=len(V)), 1), 1 - ss(.0, .06, cut)


def spread(X, edges, deg, times, mask=1.0, rate=.6):
    """Average each point with its neighbours, `times` over, where `mask` lets it."""
    mask = np.broadcast_to(np.asarray(mask, float).reshape(-1, 1), (len(X), 1))
    for _ in range(times):
        near = np.zeros_like(X)
        np.add.at(near, edges[:, 0], X[edges[:, 1]])
        X = X + rate * mask * (near / deg[:, None] - X)
    return X


def hair(age, V, f, F, ok, UV, img):
    """0..1 per point: hair by the paint on the triangles round it."""
    h, w = img.shape[:2]
    c = np.zeros((len(f), 3))
    for a, b in ((1 / 3, 1 / 3), (.6, .2), (.2, .6), (.2, .2)):
        uv = UV[F[ok]]
        q = uv[:, 0] * a + uv[:, 1] * b + uv[:, 2] * (1 - a - b)
        c += img[np.clip((q[:, 1] % 1 * h).astype(int), 0, h - 1), np.clip((q[:, 0] % 1 * w).astype(int), 0, w - 1)] / 4.
    r, g, b = c.T
    value = c.max(1)
    if age == "teen":      # blonde into mint, on a coral shirt
        is_hair = ((g > r - 8) | ((value < 205) & (r - g < 75) & (g - b > 12)) | (value < 130)) & (r - g < 80)
    elif age == "adolescent":  # dark brown on a mint stripe
        is_hair = (r - b > 20) & (value < 190)
    else:
        is_hair = (r - b > 15) & (value < 175)
    is_hair &= V[f].mean(1)[:, 1] > body.AGES[age].get("hair_low", FACE[age]["hair_low"])
    top = V[f].mean(1)[:, 1] > FACE[age]["chin"] + .30      # above the brow everything rides on the head anyway
    x = np.zeros(len(V))
    n = np.zeros(len(V))
    for k in range(3):
        np.add.at(x, f[:, k], (is_hair | top).astype(float))
        np.add.at(n, f[:, k], 1)
    x = (x / np.maximum(n, 1))[:, None]
    e, deg, _ = neighbours(V, f)
    x = spread(x, e, deg, 4)
    return ss(.35, .65, x[:, 0])


def solve(age, P, F, UV, img):
    """(n, 4) joints, (n, 4) weights for the GLB's own points, and the joints' places."""
    names = list(body.BONES)
    at = {k: i for i, k in enumerate(names)}
    J = body.joints(age, P)
    V, f, inv, ok = weld(P, F)
    W = heat(V, f, J)
    e, deg, cut = neighbours(V, f)
    lost = W.sum(1) < .5                       # buttons and pins heat can't see: what the nearest cloth does
    for i in np.flatnonzero(lost):
        d = np.linalg.norm(V[~lost] - V[i], axis=1)
        W[i] = W[~lost][np.argmin(d)]
    W /= W.sum(1, keepdims=True)
    # her sides face her arms across the gap, and heat jumps it: skin that looks toward the arm is body, not arm,
    # or a raised arm pulls her ribs out like a wing
    n = np.zeros_like(V)
    c = np.cross(V[f[:, 1]] - V[f[:, 0]], V[f[:, 2]] - V[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], c)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    for s, m in body.SIDES.items():
        away, near = np.zeros(len(V)), np.full(len(V), 9.)
        for a, b in ((s + "Arm", s + "ForeArm"), (s + "ForeArm", s + "Hand"), (s + "Hand", s + "Tip")):
            t = np.clip((V - J[a]) @ (J[b] - J[a]) / np.dot(J[b] - J[a], J[b] - J[a]), 0, 1)
            d = V - J[a] - t[:, None] * (J[b] - J[a])
            r = np.linalg.norm(d, axis=1)
            away = np.where(r < near, (d * n).sum(1) / np.maximum(r, 1e-9), away)
            near = np.minimum(near, r)
        low = ss(.02, -.05, V[:, 1] - J[s + "Arm"][1])       # above the armpit the shoulder may do as it likes,
        low *= ss(J[s + "Hand"][1], J[s + "ForeArm"][1], V[:, 1])      # and fingers face each other
        keep = 1 - low * (1 - ss(-.25, .45, away))
        for k in ("Shoulder", "Arm", "ForeArm"):
            lose = W[:, at[s + k]] * (1 - keep)
            W[:, at[s + k]] -= lose
            W[:, at["Chest"]] += lose
    W = spread(W, e, deg, 3)
    h = hair(age, V, f, F, ok, UV, img)
    y, z = V[:, 1], V[:, 2]
    face = FACE[age]
    # the skin of the head: everything above a line from under the chin up to the nape
    back = J["Neck"][2]
    front = V[(np.abs(V[:, 0]) < .05) & (np.abs(y - face["chin"] - .05) < .03)][:, 2].max()
    line = face["chin"] + .055 * np.clip((front - z) / max(front - back, .01), 0, 1.3)
    head = ss(line - .055, line - .005, y)
    # hair below the head: long hair rests on neck and chest, short hair stays with the head
    g = body.AGES[age]["hair"]
    if g:
        a = ss(g[1], g[0], y)
        H = np.zeros_like(W)
        H[:, at["Head"]] = a
        neck = (1 - a) * ss(g[1] - .02, g[1] + .12, y) * .5
        H[:, at["Neck"]] = neck
        H[:, at["Chest"]] = 1 - a - neck
    else:
        H = np.zeros_like(W)
        H[:, at["Head"]] = 1
    # under the chin line only neck and trunk may answer for the throat, never the head's own heat
    T = W.copy()
    T[:, at["Neck"]] += T[:, at["Head"]]
    T[:, at["Head"]] = 0
    S = np.zeros_like(W)
    S[:, at["Head"]] = 1
    W = T * (1 - head[:, None]) + S * head[:, None]
    W = W * (1 - h[:, None]) + H * h[:, None]
    rigid = W[:, at["Head"]] > .995
    W = spread(W, e, deg, 4, ~rigid)
    W = spread(W, e, deg, 14, ~rigid * cut)      # the two halves have to agree all along the cut, or it opens
    # half the forearm's twist sits in its own bone, so a turned hand winds the whole forearm, not the wrist
    for s in body.SIDES:
        a, b = J[s + "ForeArm"], J[s + "Hand"]
        t = np.clip(((V - a) @ (b - a)) / np.dot(b - a, b - a), 0, 1)
        k = ss(.15, .85, t) * W[:, at[s + "ForeArm"]]
        W[:, at[s + "ForeTwist"]] += k
        W[:, at[s + "ForeArm"]] -= k
    order = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, order, 1)
    w /= w.sum(1, keepdims=True)
    q = np.floor(w * 255).astype(int)          # bytes that add up to exactly 255
    q[:, 0] += 255 - q.sum(1)
    order[q == 0] = 0
    return order[inv].astype("u1"), q[inv].astype("u1"), J, h[inv]
