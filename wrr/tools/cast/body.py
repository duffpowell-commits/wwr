"""The bodies: one torso, arms, hands, legs and head that every cast member is cut from, by numbers.
Proportions follow Duff's in-game model: about seven heads tall, real hands, small hard-edged face."""
from kit import *

# half width, front, back at each height of the torso (0 = crotch, 1 = top of the shoulders, 1.12 = neck)
M_ROWS = [(-.10, .120, .070, .085), (.02, .158, .090, .108), (.16, .170, .106, .122), (.34, .152, .106, .096), (.55, .163, .116, .100),
          (.76, .182, .126, .116), (.90, .176, .108, .116), (1.0, .120, .074, .090), (1.12, .066, .056, .064)]
F_ROWS = [(-.10, .125, .070, .090), (.02, .170, .090, .118), (.16, .178, .098, .126), (.36, .136, .090, .084), (.55, .142, .098, .088),
          (.76, .156, .106, .100), (.90, .146, .088, .096), (1.0, .100, .062, .076), (1.12, .052, .048, .054)]

class Body:
    """b = Body(rig, sex="m", fat=0..1, belly=0..1, muscle=0..1, bust=0..1, ...). Fields take points (N, 3)."""
    def __init__(self, rig, sex="m", fat=0., belly=0., muscle=0., bust=None, butt=0., neck=1., arm=1., leg=1., hand=1., foot=1., slim=0.):
        self.rig, self.J, self.AX, self.sex = rig, rig.J, rig.AX, sex
        J = self.J; self.fat, self.belly, self.muscle, self.slim = fat, belly, muscle, slim
        self.bust = (.5 if sex == "f" else 0.) if bust is None else bust
        self.butt = butt; self.hs = hand * (.90 if sex == "f" else 1.0) * (1 + .10 * muscle + .08 * fat); self.fs = foot * (.88 if sex == "f" else 1.0)
        rows = np.array(F_ROWS if sex == "f" else M_ROWS)
        self.y0 = J["LeftUpLeg"][1] - .035; self.y1 = J["LeftArm"][1] + .035
        self.ys = self.y0 + rows[:, 0] * (self.y1 - self.y0)
        u = rows[:, 0]
        w, f, b = rows[:, 1].copy(), rows[:, 2].copy(), rows[:, 3].copy()
        mid = np.exp(-((u - .30) / .28) ** 2); low = np.exp(-((u - .12) / .22) ** 2); up = np.exp(-((u - .78) / .20) ** 2)
        w += fat * (.060 * mid + .038 * low + .030 * up) - slim * (.022 * mid + .016 * up + .014 * low)
        f += fat * (.050 * mid + .020 * low + .026 * up) - slim * (.018 * mid + .014 * up) + belly * .085 * np.exp(-((u - .34) / .24) ** 2)
        b += fat * (.034 * mid + .026 * low + .022 * up) - slim * (.014 * mid + .014 * up)
        w += muscle * (.026 * up + .004 * mid); f += muscle * .020 * up; b += muscle * .020 * up
        w *= 1.0; self.w, self.f, self.b = w, f, b
        k = np.array([J["Hips"], J["Spine02"], J["Spine01"], J["Spine"], J["neck"]])
        self.cy, self.cz = k[:, 1], k[:, 2] + .010
        af = fat * .022 + muscle * .016 - slim * .010 + (-.012 if sex == "f" else 0)
        self.ra = [(.062 + af) * arm, (.057 + af) * arm, (.049 + af * .7) * arm]          # shoulder, biceps, elbow
        self.rf = [(.051 + af * .7) * arm, (.054 + af * .8) * arm, (.034 + af * .25) * arm]   # below elbow, forearm, wrist
        lf = fat * .030 + muscle * .012 - slim * .014 + (.004 if sex == "f" else 0)
        self.rl = [(.096 + lf) * leg, (.086 + lf) * leg, (.060 + lf * .6) * leg]
        self.rc = [(.058 + lf * .5) * leg, (.062 + lf * .6) * leg, (.040 + lf * .3) * leg]
        self.rn = (.058 + .016 * fat + .016 * muscle - (.010 if sex == "f" else 0) - .004 * slim) * neck
    # ---- torso
    def axis_z(self, y): return np.interp(y, self.cy, self.cz)
    def polar(self, p):
        """(height, angle round the body, distance from its middle line); angle 0 = front, + = his left."""
        z = p[:, 2] - self.axis_z(p[:, 1]); return p[:, 1], np.arctan2(p[:, 0], z), np.hypot(p[:, 0], z)
    def radius(self, y, a, ease=0.):
        """Torso radius at a height and angle: a rounded box, wider than deep."""
        from scipy.interpolate import PchipInterpolator
        if not hasattr(self, "_i"): self._i = [PchipInterpolator(self.ys, q, extrapolate=False) for q in (self.w, self.f, self.b)]
        yy = np.clip(y, self.ys[0], self.ys[-1]); w, f, b = [q(yy) + ease for q in self._i]
        s, c = np.abs(np.sin(a)), np.cos(a); d = np.where(c > 0, f, b)
        n = 2.35
        return ((s / w) ** n + (np.abs(c) / d) ** n) ** (-1 / n)
    def trunk(self, p, ease=0.):
        y, a, r = self.polar(p); R = self.radius(y, a, ease)
        slope = np.clip(1 - .28 * np.abs(np.cos(a)) * 0, .6, 1)
        d = (r - R) * .93 * slope
        return smax(np.maximum(d, self.ys[0] - y), y - self.ys[-1], .03)
    def torso(self, p, ease=0.):
        """Trunk plus shoulders, chest or bust, and seat."""
        J = self.J; d = self.trunk(p, ease); q = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)
        a = J["LeftArm"]; n = J["neck"]
        d = smin(d, cap(q, v(.02, n[1] + .015, n[2] - .012), v(a[0] - .012, a[1] - .004, a[2]), .046 + .016 * self.muscle + .010 * self.fat + ease, self.ra[0] * .86 + ease), .050)
        cy = self.y0 + .76 * (self.y1 - self.y0); fz = float(self.axis_z(cy)) + float(np.interp(cy, self.ys, self.f))
        if self.bust > 0:
            k = .75 + .5 * self.bust; d = smin(d, ell(q, v(.066, cy - .022, fz - .024), (.058 * k + ease, .058 * k + ease, (.034 + .050 * self.bust) * k + ease)), .040)
        elif self.muscle > .15:
            d = smin(d, ell(q, v(.078, cy + .004, fz - .030), (.076 + ease, .056 + ease, .040 + .012 * self.muscle + ease)), .025)
        if self.butt > 0 or self.sex == "f":
            hy = self.y0 + .10 * (self.y1 - self.y0); bz = float(self.axis_z(hy)) - float(np.interp(hy, self.ys, self.b))
            d = smin(d, ell(q, v(.075, hy, bz + .050), (.080 + ease, .080 + ease, .062 + .03 * self.butt + ease)), .05)
        return d
    # ---- limbs
    def limb(self, p, pts, radii, ease=0., k=.028):
        """Joined tapered capsules; `radii` = per piece [start, bulge, end]. ease may vary per point."""
        d = None
        for (a, b), (r0, rm, r1) in zip(zip(pts[:-1], pts[1:]), radii):
            ab = b - a; l2 = ab @ ab; t = np.clip((p - a) @ ab / l2, 0, 1)
            r = r0 * (1 - t) + r1 * t + (rm - (r0 + r1) / 2) * np.sin(np.pi * np.clip(t * 1.08, 0, 1)) ** 1.0
            e = np.linalg.norm(p - a - t[:, None] * ab, axis=1) - r - ease
            d = e if d is None else smin(d, e, k)
        return d
    def arm_pts(self, side): return [self.J[side + "Arm"], self.J[side + "ForeArm"], self.J[side + "Hand"]]
    def leg_pts(self, side): return [self.J[side + "UpLeg"] + v(0, .015, .002), self.J[side + "Leg"], self.J[side + "Foot"] + v(0, .0, .004)]
    def arm(self, p, side, ease=0.): return self.limb(p, self.arm_pts(side), [self.ra, self.rf], ease)
    def leg(self, p, side, ease=0.):
        d = self.limb(p, self.leg_pts(side), [self.rl, self.rc], ease)
        k, f = self.J[side + "Leg"], self.J[side + "Foot"]
        return smin(d, ell(p, k + (f - k) * .30 + v(0, 0, -.020), (self.rc[1] * .82 + 0 * .01, .085, self.rc[1] * .80)), .03) if np.isscalar(ease) and ease == 0 else d
    def along(self, p, pts):
        """(metres down a two-piece limb, angle round it, distance out). Angle 0 = front, + = away from the body."""
        a, m, e = pts; l1 = np.linalg.norm(m - a); d1, d2 = unit(m - a), unit(e - m)
        side = np.sign(a[0]) or 1.
        n = unit(d1 + d2); lower = (p - m) @ n > 0
        out = []
        for o, d, base in ((a, d1, 0.), (m, d2, l1)):
            q = p - o; t = q @ d; q = q - t[:, None] * d
            fz = unit(v(0, 0, 1) - d * d[2]); fx = np.cross(d, fz); fx = fx * (1 if fx[0] * side > 0 else -1)
            out.append((t + base, np.arctan2(q @ fx, q @ fz), np.linalg.norm(q, axis=1)))
        return [np.where(lower, y, x) for x, y in zip(*out)]
    def arm_len(self, side="Left"): a, m, e = self.arm_pts(side); return np.linalg.norm(m - a), np.linalg.norm(e - m)
    def leg_len(self, side="Left"): a, m, e = self.leg_pts(side); return np.linalg.norm(m - a), np.linalg.norm(e - m)
    # ---- hands: loose fists, like the rest of the cast (no finger bones)
    def hand_frame(self, side):
        h = self.AX[side + "Hand"][:, 1]; t = unit(v(0, 0, 1) - h * h[2]); n = np.cross(h, t)
        if n[0] * SIDES[side] > 0: n = -n
        return self.J[side + "Hand"], h, t, n
    FING = ((.0345, .094, 1.0, .0152), (.0118, .100, 1.08, .0158), (-.0112, .096, 1.0, .0152), (-.0330, .086, .82, .0138))
    def hand(self, p, side, thick=1., curl=1.):
        w, h, t, n = self.hand_frame(side); S = self.hs; m = np.stack([h, t, n], 1)
        d = rbox(p, w + S * h * .052, S * v(.050, .046, .0225 * thick), S * .019, m)
        d = smin(d, ell(p, w + S * (h * .045 + t * .020 + n * .016), S * v(.040, .028, .018), m), .012)
        fing = None
        for off, base, ln, r in self.FING:
            r = r * thick * (.88 if self.sex == "f" else 1)
            d = smin(d, ell(p, w + S * (h * .096 + t * off - n * .006), S * v(.014, .0125, .0145), m), .008)
            a = w + S * (h * base + t * off); ang = 0
            for i, (seg, cu) in enumerate(((.036, 24), (.029, 44), (.023, 34))):
                ang += np.radians(cu * curl); b = a + S * seg * ln * unit(h * np.cos(ang) + n * np.sin(ang) + t * off * .9 * (i == 0))
                e = cap(p, a, b, S * r * (1 - .06 * i), S * r * (.95 - .07 * i)); fing = e if fing is None else smin(fing, e, .004); a = b
        a = w + S * (h * .022 + t * .030 + n * .006); b = a + S * .040 * unit(h * .62 + t * .62 + n * .30)
        c = b + S * .034 * unit(h * .88 + t * .25 + n * .38); e = c + S * .024 * unit(h * .90 + t * .02 + n * .48)
        th = union(.008, cap(p, a, b, S * .021, S * .0185), cap(p, b, c, S * .0180, S * .0165), cap(p, c, e, S * .0165, S * .0145))
        return smin(smin(d, fing, .007), th, .006)
    def skin_arm(self, p, side): return smin(self.arm(p, side), self.hand(p, side), .022)
    # ---- shoes and feet
    def shoe_frame(self, side):
        f = self.J[side + "ToeBase"] - self.J[side + "Foot"]; f = unit(v(f[0], 0, f[2])); a = self.J[side + "Foot"]
        return v(a[0], 0, a[2]), np.stack([f, v(0, 1, 0), np.cross(f, v(0, 1, 0))], 1)
    def shoe_local(self, p, side): o, m = self.shoe_frame(side); return ((p - o) @ m) / self.fs
    def shoe(self, p, side, kind="sneaker"):
        q = self.shoe_local(p, side); S = self.fs
        sole_h = {"sneaker": .032, "boot": .040, "dress": .020, "heel": .018, "flat": .016, "sandal": .024, "slipper": .018, "clown": .030}.get(kind, .03)
        ln = {"clown": 1.75, "dress": 1.10}.get(kind, 1.0)
        X = q.copy(); X[:, 0] = np.where(q[:, 0] > 0, q[:, 0] / ln, q[:, 0])
        lift = 0.
        if kind == "heel": lift = .055 * ss(.09, -.03, X[:, 0]); X[:, 1] = X[:, 1] - lift
        slim = {"dress": .90, "heel": .80, "flat": .84, "clown": 1.35, "boot": 1.06, "sandal": .92, "slipper": 1.0}.get(kind, 1.0)
        up = union(.03, ell(X, v(-.018, .060, 0), (.080, .062, .056 * slim)), ell(X, v(.085, .045, 0), (.098, .048, .058 * slim)),
                   ell(X, v(.145, .042 if kind != "clown" else .052, 0), (.062, .044 if kind != "clown" else .056, .056 * slim)))
        if kind in ("sneaker", "boot", "clown"): up = smin(up, cap(X, v(-.012, .06, 0), v(-.008, .112 if kind != "boot" else .19, 0), .054), .02)
        out = np.linalg.norm(np.maximum(np.abs(X[:, [0, 2]] - v(.055, 0)) - v(.100, .012), 0), axis=1) - .056 * slim
        e = np.stack([out, np.abs(X[:, 1] - sole_h / 2) - sole_h / 2], 1) + .006
        sole = np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - .006
        top = .145 if kind == "boot" else (.118 if kind in ("sneaker", "clown") else .072)
        if kind in ("heel", "flat", "slipper", "dress"):   # low cut: the foot shows, or the trouser covers it
            top = .070 - .012 * ss(.0, .08, X[:, 0])
        up = smax(up, X[:, 1] - top, .008)
        if kind == "sandal":
            foot = union(.02, ell(X, v(-.018, .052, 0), (.070, .040, .040)), ell(X, v(.090, .040, 0), (.095, .026, .048)))
            for i, o in enumerate((.034, .015, -.004, -.021, -.036)): foot = smin(foot, ell(X, v(.172 - .010 * i, .034, o), (.026, .012, .0105 - .001 * i)), .006)
            up = smin(foot, cap(X, v(-.012, .05, 0), v(-.006, .14, 0), .042), .02)
        d = smin(np.maximum(up, sole_h * .4 - X[:, 1]), sole, .006)
        if kind == "heel": d = np.minimum(d, cap(q, v(-.050, .004, 0), v(-.045, .060, 0), .010, .017))
        return d * S * (1 / max(1, ln * .8))
    # ---- weights
    def table(self, names, ws):
        w = np.zeros((len(ws[0]), 24))
        for n, x in zip(names, ws): w[:, self.rig.BONE[n]] += np.maximum(x, 0)
        s = w.sum(1, keepdims=True); w[s[:, 0] < 1e-6, self.rig.BONE["Hips"]] = 1
        return w / np.maximum(w.sum(1, keepdims=True), 1e-9)
    def spine(self, y):
        J = self.J; h, a, b, c = [J[k][1] for k in ("Hips", "Spine02", "Spine01", "Spine")]
        g = lambda y0, w=.062: ss(y0 - w, y0 + w, y)
        A = g(a + .02); B = g(b + .03); C = g(c - .02)
        return ["Hips", "Spine02", "Spine01", "Spine"], [1 - A, A * (1 - B), A * B * (1 - C), A * B * C]
    def thigh(self, p, side):
        h, k, _ = self.leg_pts(side); return ss(-.055, .095, (p - h) @ unit(k - h)) * ss(-.030, .030, p[:, 0] * SIDES[side])
    def w_trunk(self, p, legs=True, arms=True, knees=True):
        """Shirts, coats, dresses: spine, shoulders, the sleeve if there is one, and the skirt follows the thighs."""
        y = p[:, 1]; names, ws = self.spine(y); keep = np.ones(len(p)); extra = []
        core = self.torso(p); ax = np.abs(p[:, 0])
        for side, s in SIDES.items():
            a, e, w = self.arm_pts(side); mine = p[:, 0] * s > 0
            if arms:
                da = self.limb(p, [a, e, w], [self.ra, self.rf], .012)
                wa = ss(-.030, .055, core - da) * mine
                n1, n2 = unit(e - a), unit(w - e); el = ss(-.045, .045, (p - e) @ unit(n1 + n2)) * wa
                sh = (1 - wa) * ss(.05, .85 * a[0], ax) * ss(a[1] - .17, a[1] - .01, y) * .75 * mine
                extra += [(side + "Arm", wa - el), (side + "ForeArm", el), (side + "Shoulder", sh)]; keep = keep - wa - sh
            if legs:
                h, k, f = self.leg_pts(side); up = self.thigh(p, side) * ss(self.y0 + .150, self.y0 + .105, y)
                kn = ss(-.055, .055, (p - k) @ unit(unit(k - h) + unit(f - k))) * up if knees else 0 * up
                extra += [(side + "UpLeg", up - kn), (side + "Leg", kn)]
        ws = [w * np.maximum(keep, 0) for w in ws]
        leg = sum([w for n, w in extra if n.endswith("Leg")] or [0 * y]); ws[0] = np.maximum(ws[0] - leg, 0)
        return self.table(names + [n for n, _ in extra], ws + [w for _, w in extra])
    def w_legs(self, p):
        names, ws = [], []; hips = np.ones(len(p))
        for side in SIDES:
            h, k, f = self.leg_pts(side); up = self.thigh(p, side); kn = ss(-.055, .055, (p - k) @ unit(unit(k - h) + unit(f - k)))
            names += [side + "UpLeg", side + "Leg"]; ws += [up * (1 - kn), up * kn]; hips = hips - up
        sp, sw = self.spine(p[:, 1]); return self.table(names + sp, ws + [w * np.maximum(hips, 0) for w in sw])
    def w_arm(self, side):
        def f(p):
            a, e, w = self.arm_pts(side); up, d = unit(e - a), unit(w - e); h = self.hand_frame(side)[1]
            el = ss(-.045, .045, (p - e) @ unit(up + d)); wr = ss(-.030, .024, (p - w) @ unit(d + h))
            top = self.w_trunk(p, legs=False); t = ss(-.01, .07, (p - a) @ up)[:, None]
            return top * (1 - t) + self.table([side + "Arm", side + "ForeArm", side + "Hand"], [1 - el, el * (1 - wr), el * wr]) * t
        return f
    def w_shoe(self, side):
        def f(p):
            q = self.shoe_local(p, side); t = ss(.085, .135, q[:, 0]); leg = ss(.13, .19, q[:, 1])
            return self.table([side + "Foot", side + "ToeBase", side + "Leg"], [(1 - t) * (1 - leg), t * (1 - leg), leg])
        return f
    def w_bone(self, bone): return lambda p: self.table([bone], [np.ones(len(p))])
    def w_head(self, p):
        n, h = self.J["neck"], self.J["Head"]; y = p[:, 1] + .45 * np.maximum(p[:, 2] - h[2] - .05, 0)
        a = ss(n[1] - .055, n[1] + .010, y); b = ss(h[1] - .060, h[1] + .020, y); t = ss(n[1] - .035, n[1] - .075, p[:, 1])[:, None]
        return self.w_trunk(p, legs=False) * t + self.table(["Spine", "neck", "Head"], [1 - a, a * (1 - b), a * b]) * (1 - t)
