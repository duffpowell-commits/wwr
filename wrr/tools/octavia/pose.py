"""Posing Octavia in plain directions. Every bone rests unrotated, so a turn in her local frame is a turn about the
model's own axes (+X her left, +Y up, +Z front). Arms are aimed by where upper arm, forearm and hand point (written
for her left; mirrored for her right); standing legs are solved from planted feet, so nothing slides."""
import numpy as np

import body


def unit(a):
    a = np.asarray(a, float)
    return a / np.linalg.norm(a)


def about(axis, deg):
    x, y, z = unit(axis)
    a = np.radians(deg)
    c, s, C = np.cos(a), np.sin(a), 1 - np.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def turn(e):
    """(nod, look, tilt) in degrees: nod + looks down, look + to her left, tilt + leans to her right."""
    return about((0, 1, 0), e[1]) @ about((1, 0, 0), e[0]) @ about((0, 0, 1), e[2])


def aim(a, b):
    """The shortest turn that takes direction a to direction b."""
    a, b = unit(a), unit(b)
    c = np.cross(a, b)
    s = np.linalg.norm(c)
    return np.eye(3) if s < 1e-7 else about(c, np.degrees(np.arctan2(s, a @ b)))


def quat(m):
    """Unit quaternion (x, y, z, w)."""
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                  [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]]) / 3
    v = np.linalg.eigh(k)[1][:, 3]
    return v if v[3] >= 0 else -v


def curve(keys, length=None):
    """Keys [(time, value...)] -> f(t): smooth, no overshoot (monotone cubic). With `length` it goes round and round."""
    T = np.array([k[0] for k in keys], float)
    X = np.array([np.atleast_1d(np.asarray(k[1], float)) for k in keys])
    if length:
        T = np.concatenate([T - length, T, T + length])
        X = np.concatenate([X, X, X])
    d = np.diff(X, axis=0) / np.diff(T)[:, None]
    m = np.zeros_like(X)
    a, b = d[:-1], d[1:]
    same = a * b > 0
    m[1:-1][same] = 2 * a[same] * b[same] / (a[same] + b[same])

    def f(t):
        if length:
            t = t % length
        t = np.clip(t, T[0], T[-1])
        i = min(np.searchsorted(T, t, "right") - 1, len(T) - 2)
        h = T[i + 1] - T[i]
        s = (t - T[i]) / h
        v = ((1 + 2 * s) * (1 - s) ** 2 * X[i] + s * (1 - s) ** 2 * h * m[i] + s * s * (3 - 2 * s) * X[i + 1]
             + s * s * (s - 1) * h * m[i + 1])
        return v if len(v) > 1 else float(v[0])
    return f


class Skeleton:
    def __init__(self, J, P):
        self.J = J
        self.sole = {}          # heel and toe of each shoe, from its ankle: a tipped foot rides up on them
        for s, m in body.SIDES.items():
            q = P[(P[:, 0] * m > 0) & (P[:, 1] < P[:, 1].min() + .03)] - J[s + "Foot"]
            self.sole[s] = [np.array([0, q[:, 1].min(), q[:, 2].min()]), np.array([0, q[:, 1].min(), q[:, 2].max()])]
        self.parent = body.BONES
        self.local = {k: J[k] - (J[p] if p else 0) for k, p in body.BONES.items()}

    def solve(self, p):
        """p -> (turns, places): every bone's own local rotation and translation.
        keys: hips (x, y, z), pelvis/spine/chest/neck/head (nod, look, tilt), breath,
        Left/Right + Arm: 11 numbers (upper xyz, fore xyz, hand xyz, roll of upper arm, roll of forearm+hand),
        Left/Right + Shrug (nod, look, tilt), Left/Right + Foot (x, sole above floor, z, nod, look) from where it rests,
        or Left/Right + Limb (thigh xyz, shin xyz, foot nod) for a leg in the air."""
        J, R, G, at = self.J, {}, {}, {}
        pos = {k: v.copy() for k, v in self.local.items()}
        pos["Hips"] = J["Hips"] + np.asarray(p.get("hips", (0, 0, 0)), float)
        b = p.get("breath", 0.0)
        pos["Spine"][2] += b * .45
        pos["Chest"][2] += b * .55
        for k in ("Neck", "LeftShoulder", "RightShoulder"):
            pos[k][2] -= b * .8
        R["Hips"] = turn(p.get("pelvis", (0, 0, 0)))
        for k in ("Spine", "Chest", "Neck", "Head"):
            R[k] = turn(p.get(k.lower(), (0, 0, 0)))
        G["Hips"], at["Hips"] = R["Hips"], pos["Hips"]

        def carry(k):
            q = self.parent[k]
            G[k] = G[q] @ R[k]
            at[k] = at[q] + G[q] @ pos[k]
        for k in ("Spine", "Chest", "Neck", "Head"):
            carry(k)
        for s, m in body.SIDES.items():
            flip = np.array([m, 1, 1])
            e = np.asarray(p.get(s + "Shrug", (0, 0, 0)), float) * [1, m, m]
            R[s + "Shoulder"] = turn(e)
            carry(s + "Shoulder")
            u0, f0, h0 = J[s + "ForeArm"] - J[s + "Arm"], J[s + "Hand"] - J[s + "ForeArm"], J[s + "Tip"] - J[s + "Hand"]
            q = np.asarray(p[s + "Arm"], float)
            u, f, h = unit(q[0:3] * flip), unit(q[3:6] * flip), unit(q[6:9] * flip)
            up = about(u, q[9] * m) @ aim(u0, u)
            R[s + "Arm"] = R[s + "Shoulder"].T @ up          # aimed in the chest's frame, whatever the shoulder does
            carry(s + "Arm")
            lo = aim(up @ f0, f) @ up
            R[s + "ForeArm"] = up.T @ lo
            carry(s + "ForeArm")
            tw = about(f, q[10] * m) @ lo
            R[s + "ForeTwist"] = lo.T @ tw
            carry(s + "ForeTwist")
            R[s + "Hand"] = tw.T @ aim(tw @ h0, h) @ tw
            carry(s + "Hand")
            t0, c0 = J[s + "Leg"] - J[s + "UpLeg"], J[s + "Foot"] - J[s + "Leg"]
            if s + "Limb" in p:                               # a leg in the air, aimed like an arm
                q = np.asarray(p[s + "Limb"], float)
                a, c = unit(q[0:3] * flip), unit(q[3:6] * flip)
                th = aim(t0, a)
                sh = aim(th @ c0, c) @ th
                ft = sh @ turn((q[6], 0, 0))
                th, sh, ft = (G["Hips"] @ x for x in (th, sh, ft))
            else:
                q = np.asarray(p.get(s + "Foot", (0, 0, 0, 0, 0)), float)
                goal = J[s + "Foot"] + q[0:3] * flip
                ft = turn((q[3], q[4] * m, 0))
                sole = self.sole[s]
                goal[1] += sole[0][1] - min((ft @ c)[1] for c in sole)
                hip = at["Hips"] + G["Hips"] @ pos[s + "UpLeg"]
                L, S = np.linalg.norm(t0), np.linalg.norm(c0)
                d = goal - hip
                D = min(np.linalg.norm(d), (L + S) * .99995)
                self.reach = max(getattr(self, "reach", 0), np.linalg.norm(d) / (L + S))
                d = unit(d)
                fwd = G["Hips"] @ np.array([.10 * m, 0, 1.0]) + .5 * (ft @ [0, 0, 1])
                fwd = unit(fwd - d * (fwd @ d))
                x = (L * L - S * S + D * D) / (2 * D)
                knee = hip + d * x + fwd * np.sqrt(max(L * L - x * x, 0))
                th = aim(G["Hips"] @ t0, knee - hip) @ G["Hips"]
                sh = aim(th @ c0, hip + d * D - knee) @ th
            R[s + "UpLeg"] = G["Hips"].T @ th
            carry(s + "UpLeg")
            R[s + "Leg"] = th.T @ sh
            carry(s + "Leg")
            R[s + "Foot"] = sh.T @ ft
            carry(s + "Foot")
        self.G, self.at = G, at
        return R, pos

    def skin(self, P, joints, weights, p):
        """Where the points end up, the way the engine does it."""
        self.solve(p)
        M = np.stack([self.G[k] for k in body.BONES])
        t = np.stack([self.at[k] - self.G[k] @ self.J[k] for k in body.BONES])
        w = weights / 255.
        out = np.zeros_like(P, float)
        for i in range(4):
            out += w[:, i:i + 1] * (np.einsum("nij,nj->ni", M[joints[:, i]], P) + t[joints[:, i]])
        return out
