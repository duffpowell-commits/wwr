"""Octavia's bones: where the joints sit in each of her four models, and which bones each point follows.
Units are the GLB's own (she is about 1.9 tall in there), +Y up, +Z front, +X her left. Used by rig.py."""
import numpy as np

SIDES = {"Left": 1.0, "Right": -1.0}
# child -> parent, in the order they are written. Every bone's rest is unrotated, so a pose reads in plain axes.
BONES = {"Hips": None, "Spine": "Hips", "Chest": "Spine", "Neck": "Chest", "Head": "Neck"}
for _s in SIDES:
    BONES.update({_s + "Shoulder": "Chest", _s + "Arm": _s + "Shoulder", _s + "ForeArm": _s + "Arm",
                  _s + "ForeTwist": _s + "ForeArm", _s + "Hand": _s + "ForeTwist",
                  _s + "UpLeg": "Hips", _s + "Leg": _s + "UpLeg", _s + "Foot": _s + "Leg"})

# Read off front renders of each model (x, y on her left side); the depth comes from the mesh itself.
# `hang` is hair longer than the head: from its `y` down it lets go of the head and rests on neck and chest.
AGES = {
    "baby": {"hips": -.36, "spine": -.17, "chest": .06, "neck": .33, "head": .41, "collar": (.07, .27),
             "arm": (.215, .235), "elbow": (.335, .02), "wrist": (.408, -.195), "tip": (.44, -.34),
             "hip": (.125, -.40), "knee": (.160, -.60), "ankle": (.185, -.865), "hair": None, "belly": (-.10, .20)},
    "toddler": {"hips": -.27, "spine": -.12, "chest": .08, "neck": .335, "head": .42, "collar": (.07, .27),
                "arm": (.215, .235), "elbow": (.315, .0), "wrist": (.425, -.20), "tip": (.49, -.33),
                "hip": (.125, -.31), "knee": (.150, -.555), "ankle": (.170, -.845), "hair": (.42, .33)},
    "adolescent": {"hips": -.13, "spine": .03, "chest": .22, "neck": .475, "head": .555, "collar": (.055, .42),
                   "arm": (.160, .39), "elbow": (.262, .145), "wrist": (.390, -.105), "tip": (.475, -.27),
                   "hip": (.100, -.17), "knee": (.118, -.50), "ankle": (.148, -.86), "hair": (.60, .30)},
    "teen": {"hips": -.07, "spine": .08, "chest": .27, "neck": .53, "head": .605, "collar": (.05, .475),
             "arm": (.160, .435), "elbow": (.262, .175), "wrist": (.378, -.07), "tip": (.44, -.21),
             "hip": (.100, -.10), "knee": (.115, -.485), "ankle": (.140, -.865), "hair": (.66, .36)},
}


def unit(a):
    return a / np.linalg.norm(a)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def joints(age, P):
    """name -> position. Depth: the middle of the limb (or trunk) where the joint is."""
    g = AGES[age]

    def mid(x, y, r):
        near = np.hypot(P[:, 0] - x, P[:, 1] - y) < r
        z = P[near, 2]
        return float((np.percentile(z, 4) + np.percentile(z, 96)) / 2)

    trunk = float(np.mean([mid(0, g["spine"], .07), mid(0, (g["chest"] + g["spine"]) / 2, .07)]))
    J = {"Hips": (0, g["hips"], trunk), "Spine": (0, g["spine"], trunk - .01), "Chest": (0, g["chest"], trunk - .02)}
    neckz = mid(.215 if age in ("baby", "toddler") else .16, g["arm"][1], .05)
    J["Neck"] = (0, g["neck"], neckz)
    J["Head"] = (0, g["head"], neckz + .02)
    for s, m in SIDES.items():
        q = {k: (g[k][0] * m, g[k][1]) for k in ("arm", "elbow", "wrist", "tip", "hip", "knee", "ankle", "collar")}
        J[s + "Arm"] = (*q["arm"], mid(*q["arm"], .05))
        J[s + "Shoulder"] = (*q["collar"], J[s + "Arm"][2])
        J[s + "ForeArm"] = (*q["elbow"], mid(*q["elbow"], .05))
        J[s + "Hand"] = (*q["wrist"], mid(*q["wrist"], .04))
        J[s + "ForeTwist"] = tuple(.5 * np.array(J[s + "ForeArm"]) + .5 * np.array(J[s + "Hand"]))
        J[s + "UpLeg"] = (*q["hip"], mid(*q["hip"], .06))
        J[s + "Leg"] = (*q["knee"], mid(*q["knee"], .05))
        J[s + "Foot"] = (*q["ankle"], mid(q["ankle"][0], q["ankle"][1] + .05, .04))
        J[s + "Tip"] = (*q["tip"], mid(*q["tip"], .06))     # the fingertips: no bone, only a direction
    return {k: np.array(v, float) for k, v in J.items()}
