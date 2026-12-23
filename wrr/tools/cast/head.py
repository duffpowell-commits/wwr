"""Heads: one skull shaped by numbers, hair grown as clumps from the scalp, and a face painted like Duff's:
hard dark brows, painted eyes, soft shade under the bones."""
from kit import *
from scipy.spatial import cKDTree

INK = (.075, .052, .065)

class Head:
    def __init__(self, b, size=1., w=1., jaw=1., jawlen=0., chin=1., cheek=1., brow=1., nose=(1., 1., 0., 0.), lips=1., eye=1., ear=1.,
                 fat=0., age=0., hairline=0., square=0.):
        self.b = b; J = b.J; self.s = 1.18 * size * (.965 if b.sex == "f" else 1.0)
        self.c = J["Head"] + v(0, .146, .046); self.P = dict(w=w, jaw=jaw, jawlen=jawlen, chin=chin, cheek=cheek, brow=brow, nose=nose, lips=lips,
                 eye=eye, ear=ear, fat=fat, age=age, square=square)
        self.hairline = hairline
    def loc(self, p): return (p - self.c) / self.s
    def world(self, q): return np.asarray(q) * self.s + self.c
    # ---- skull, in its own space: eyes near y=.006, crown .135, chin -.128, face toward +z
    def skull_l(self, q):
        P = self.P; f = self.b.sex == "f"; w = P["w"]; m = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1)
        d = ell(q, v(0, .036, -.022), (.080 * w, .098, .101))
        d = smin(d, rbox(q, v(0, .018, .040), v(.063 * w, .052, .044), .034), .030)                                   # forehead and temples
        jw = (.040 if f else .048) * P["jaw"] * w; jy = -.082 - P["jawlen"]
        d = smin(d, rbox(q, v(0, -.052, .028), v(.053 * w * (P["jaw"] * .5 + .5), .052, .056), .036), .032)
        d = smin(d, rbox(q, v(0, jy, .034), v(jw, .030 + .012 * P["square"], .050), .026 - .010 * P["square"]), .030)      # jaw
        d = smin(d, ell(m, v(jw * .95, jy + .012, .006), (.013, .022, .028)), .024)
        d = smin(d, ell(q, v(0, jy - .030, .078), (.024 * P["chin"] * (.85 if f else 1.1), .017, .018)), .018)               # chin
        d = smin(d, ell(m, v(.051 * w, -.022, .064), (.022, .017, .020) * np.array([1, 1, P["cheek"]])), .022)          # cheekbones
        if P["fat"] > 0:
            g = P["fat"]; d = smin(d, ell(m, v(.044 * w, -.058, .048), (.030 + .012 * g, .034, .028 + .010 * g)), .03)
            d = smin(d, ell(q, v(0, jy - .022, .030), (.046 + .022 * g, .026 + .012 * g, .046)), .03)
        br = (.0085 if f else .0125) * P["brow"]
        d = smin(d, cap(m, v(.010, .024, .090), v(.052 * w, .030, .070), br, br * .8), .014)
        d = smax(d, -ell(m, v(.0315, .004, .104), (.0225, .0130, .021)), .010)                                       # eye sockets
        d = smin(d, ell(m, v(.0315, .004, .0745), (.0165, .0132 * P["eye"], .0145)), .004)
        d = smin(d, cap(m, v(.0175, .0128 * P["eye"], .0880), v(.0475, .0120 * P["eye"], .0800), .0050), .005)           # upper lid
        if P["age"] > .3: d = smin(d, cap(m, v(.020, -.0125, .0860), v(.044, -.0125, .0790), .0045 * P["age"]), .008)
        ln, wd, bump, tip = P["nose"]; ty = -.032 - .012 * (ln - 1); tz = .106 + .012 * (ln - 1) * 1.0
        d = smin(d, cap(q, v(0, .022, .088), v(0, -.004, .098 + .008 * bump), .0085 * wd ** .5, (.0100 + .003 * bump) * wd ** .5), .012)
        d = smin(d, cap(q, v(0, -.004, .098 + .008 * bump), v(0, ty + .004 * tip, tz), (.0100 + .002 * bump) * wd ** .5, .0128 * wd ** .7), .008)
        d = smin(d, ell(m, v(.0125 * wd, ty - .001, tz - .013), (.0098 * wd, .0085, .0105)), .006)
        d = smin(d, ell(q, v(0, -.066 - .4 * P["jawlen"], .071), (.036, .024, .024)), .020)                              # muzzle
        my = self.mouth_y(); L = P["lips"]
        d = smin(d, cap(m, v(0, my + .0052, .0935), v(.0200, my + .0030, .0855), .0042 * L, .0028 * L), .006)
        d = smin(d, cap(m, v(0, my - .0062, .0925), v(.0165, my - .0050, .0855), .0056 * L, .0034 * L), .006)
        d = smax(d, -cap(m, v(0, my, .1010), v(.0260, my - .001, .0870), .0030, .0020), .004)
        return d
    def mouth_y(self): return -.0665 - .55 * self.P["jawlen"]
    def ear_l(self, q):
        E = self.P["ear"]; m = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1); w = self.P["w"]
        e = v(.080 * w + .004, -.004, -.012); T = rot(y=28).T; g = (m - e) @ T.T
        d = ell(m, e, v(.0085, .029, .0185) * E, T.T)
        rim = np.abs(np.linalg.norm(g[:, [1, 2]] / v(.026, .0165) / E, axis=1) - 1) * .020
        return smin(d, np.hypot(rim, g[:, 0] - .0065) - .0042, .004)
    def skull(self, p): return self.skull_l(self.loc(p)) * self.s
    def neck_line(self, p):
        b = self.b; n, h = b.J["neck"], b.J["Head"]
        d = cap(p, n + v(0, -.05, -.002), h + v(0, .055, .018), b.rn, b.rn * .92)
        m = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1); r = .012 + .006 * b.muscle
        d = smin(d, cap(m, h + v(.050, .055, .010), n + v(.014, -.035, .050), r, r * .9), .022)
        if b.sex == "m": d = smin(d, ell(p, (n + h) / 2 + v(0, .018, b.rn + .004), (.010, .014, .010)), .012)
        return d
    def field(self, p, chest=None):
        """Head, ears, neck and whatever bit of chest an open collar shows (`chest` = how far down, metres)."""
        q = self.loc(p); d = smin(self.skull_l(q), self.ear_l(q), .004) * self.s
        n = self.neck_line(p); y = self.b.J["neck"][1]; dn = .075 if chest is None else chest
        body = np.maximum(self.b.torso(p) + .002 + .03 * ss(.060, .115, np.abs(p[:, 0])), np.maximum(y - dn - p[:, 1], np.abs(p[:, 0]) - .13))
        return smin(d, smin(n, body, .030), .020)
    def part(self, tris=2600, paint=None, chest=None, vox=.0034):
        lo = v(-.15, self.b.J["neck"][1] - (.075 if chest is None else chest) - .01, -.21); hi = v(.15, self.c[1] + .16 * self.s, self.c[2] + .15 * self.s)
        return Part("head", lambda p: self.field(p, chest), (lo, hi), vox, tris, self.b.w_head, paint, 2.5)

# ------------------------------------------------------------------ hair
class Hair:
    """Clumps of hair: each is a string of balls along a curve. The scalp shell fills the gaps between them."""
    def __init__(self, head, seed=1, shell=.010, hairline=None):
        self.h = head; self.r = np.random.default_rng(seed); self.C, self.R, self.I, self.T = [], [], [], []; self.n = 0; self.shell = shell
        self.line = hairline or (lambda q: self.scalp(q)); self.boxpad = .02; self.cut = None
    def scalp(self, q, front=0., side=0., nape=0.):
        """> 0 where hair grows: forehead line, sideburns in front of the ear, nape."""
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; f = self.h.hairline
        line = np.interp(z, [-.12, -.06, -.030, -.024, .004, .012, .040, .052, .075, .11], [-.062 + nape, -.058 + nape, -.030, -.022, -.022 + side, .010 + side, .030, .052, .078 + front, .086 + front])
        return y - line - f * ss(.02, .06, z) - .010 * ss(.040, 0, x) * ss(.05, .08, z)
    def lock(self, pts, r0, r1=.002, bulge=.35):
        """pts in head space."""
        pts = np.array(pts, float); from_t = np.linspace(0, 1, len(pts)); ln = np.linalg.norm(np.diff(pts, axis=0), axis=1).sum()
        n = max(4, int(ln / .0038)); t = np.linspace(0, 1, n)
        if len(pts) > 2:
            from scipy.interpolate import make_interp_spline
            c = make_interp_spline(from_t, pts, k=min(3, len(pts) - 1))(t)
        else: c = pts[0] + (pts[1] - pts[0]) * t[:, None]
        r = (r0 * (1 - t) + r1 * t) + r0 * bulge * np.sin(np.pi * np.clip(t * 1.2, 0, 1))
        self.C.append(c); self.R.append(r); self.I.append(np.full(n, self.n)); self.T.append(t); self.n += 1; return self
    def surf(self, d, off=0.):
        """Point on the head in direction d (from the middle of the cranium), `off` above the skin."""
        o = v(0, .020, -.012); d = np.atleast_2d(d); d = d / np.linalg.norm(d, axis=1, keepdims=True); lo, hi = np.full(len(d), .03), np.full(len(d), .20)
        for _ in range(22):
            mid = (lo + hi) / 2; ins = self.h.skull_l(o + d * mid[:, None]) < off; lo, hi = np.where(ins, mid, lo), np.where(ins, hi, mid)
        return o + d * lo[:, None]
    def roots(self, n, where=None):
        """n evenly spread points on the scalp."""
        i = np.arange(n * 3) + .5; ph = np.arccos(1 - 2 * i / (n * 3)); th = np.pi * (1 + 5 ** .5) * i
        d = np.stack([np.sin(ph) * np.cos(th), np.cos(ph), np.sin(ph) * np.sin(th)], 1); p = self.surf(d); ok = self.line(p) > .002
        if where is not None: ok &= where(p)
        p = p[ok]; return p
    def grow(self, roots, flow, length, r=.012, lift=.006, steps=6, tip=.002, jitter=.18, gravity=0., curl=0., hug=True):
        """From each root follow flow(q) -> direction, staying on the head until gravity takes over."""
        R = self.r; q = roots.copy(); L = length(roots) if callable(length) else np.full(len(roots), length); L = L * R.uniform(.8, 1.15, len(q))
        pts = [q.copy()]; w = R.normal(size=q.shape) * jitter; ph = R.uniform(0, 6.28, len(q))
        for k in range(steps):
            t = (k + 1) / steps; g = flow(q); g = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)
            g = g + w; g[:, 1] -= gravity * t
            if curl: g[:, 0] += curl * np.sin(ph + t * 9); g[:, 2] += curl * np.cos(ph + t * 9)
            g /= np.linalg.norm(g, axis=1, keepdims=True); q = q + g * (L / steps)[:, None]
            if hug:
                want = lift * (.4 + .6 * t)
                for _ in range(3):
                    d = np.minimum(self.h.skull_l(q), 9); e = .003; G = np.stack([self.h.skull_l(q + v(*(e if i == a else 0 for i in range(3)))) - d for a in range(3)], 1) / e
                    push = np.clip(want - d, 0, .02) - np.clip(d - want - .008, 0, .012) * ss(-.070, -.030, q[:, 1]) * .8; q = q + G * push[:, None]
                nb = self.h.world(q); b = self.h.b; dn = np.minimum(self.h.neck_line(nb), b.torso(nb) - .012); low = dn < .010
                if low.any(): q[low] += (np.stack([q[low, 0], 0 * q[low, 0], q[low, 2] + .01], 1) / np.maximum(np.hypot(q[low, 0], q[low, 2] + .01), .01)[:, None]) * (.012 - dn[low])[:, None]
            pts.append(q.copy())
        P = np.stack(pts, 1); rr = r * R.uniform(.8, 1.2, len(P))
        for a, b_ in zip(P, rr): self.lock(a, b_, tip)
        return self
    def ready(self):
        if not hasattr(self, "tree"):
            if self.C: self.cc, self.rr, self.ii, self.tt = map(np.concatenate, (self.C, self.R, self.I, self.T)); self.tree = cKDTree(self.cc)
            else: self.tree = None
        return self
    def shell_l(self, q):
        d = np.maximum(self.h.skull_l(q) - self.shell, -self.line(q) * .8)
        return d if self.shell > 0 else np.full(len(q), 1.)
    def locks_l(self, q, k=10):
        """(distance, clump number, how far down the clump, distance to the next clump)."""
        self.ready(); d, i = self.tree.query(q, k=min(k, len(self.cc)), workers=2); e = d - self.rr[i]
        o = np.argmin(e, 1); r = np.arange(len(q)); best = e[r, o]; who = self.ii[i[r, o]]
        other = np.where(self.ii[i] == who[:, None], 9., e).min(1); return best, who, self.tt[i[r, o]], other - best
    def field(self, p):
        q = self.h.loc(p); d = self.shell_l(q)
        if self.C: d = smin(d, self.locks_l(q)[0], .004)
        if self.cut is not None: d = np.maximum(d, self.cut(q))
        return d * self.h.s
    def bounds(self):
        self.ready(); lo, hi = v(-.105, -.09, -.145), v(.105, .165, .115)
        if self.C: lo = np.minimum(lo, (self.cc - self.rr[:, None]).min(0)); hi = np.maximum(hi, (self.cc + self.rr[:, None]).max(0))
        return self.h.world(lo - .006), self.h.world(hi + .006)
    def w_hair(self, p):
        b = self.h.b; low = ss(b.J["Head"][1] + .03, b.J["neck"][1] - .04, p[:, 1]); return b.table(["Head", "Spine"], [1 - .75 * low, .75 * low])
    def part(self, paint, tris=2200, vox=.0042, texel=1.5, name="hair"): return Part(name, self.field, self.bounds(), vox, tris, self.w_hair, paint, texel, keep=60)
    # ---- ready-made cuts
    def swept(self, length=.10, r=.012, lift=.020, back=1., up=.3, side=0., n=110, **k):
        """Combed back off the forehead."""
        n, length, k = int(n * .74), length * 1.35, {"steps": 8, **k}      # fewer, longer clumps: they read as combed hair, not braids
        def flow(q): return np.stack([side + q[:, 0] * 1.2, up * ss(.0, .09, q[:, 2]) - 2.6 * ss(.0, -.08, q[:, 2]) - .8 * ss(.03, -.03, q[:, 1]), -back * ss(-.10, .02, q[:, 2]) - .15], 1)
        return self.grow(self.roots(n), flow, length, r, lift, **k)
    def parted(self, length=.10, r=.012, lift=.012, part=.025, n=110, fall=1.2, fwd=.25, **k):
        """A parting at x = part; hair falls to either side."""
        k = {"steps": 9, **k}
        def flow(q):
            s = np.where(q[:, 0] > part, 1., -1.); return np.stack([s * ss(-.02, .10, q[:, 1]) * 1.2 + s * .10, -fall * (.25 + ss(.10, .02, q[:, 1])), fwd * ss(.02, .07, q[:, 2]) - .35 * ss(.02, -.05, q[:, 2])], 1)
        return self.grow(self.roots(n), flow, length, r, lift, **k)
    def fringe(self, length=.055, r=.010, n=16, side=.4, lift=.010, y=.070, width=.055, **k):
        R = self.r; x = np.linspace(-width, width, n); d = np.stack([x, np.full(n, y + .02), np.full(n, .085)], 1) - v(0, .020, -.012); p = self.surf(d)
        def flow(q): return np.stack([np.full(len(q), side) + q[:, 0] * 2, np.full(len(q), -1.), np.full(len(q), .30)], 1)
        return self.grow(p, flow, length, r, lift, **k)
    def curls(self, n=150, r=.017, out=.020, spread=.012, where=None, big=.3):
        """Tight curls or an afro: balls and short commas standing off the scalp."""
        R = self.r; q = self.roots(n, where); e = .003; d = self.h.skull_l(q); G = np.stack([self.h.skull_l(q + v(*(e if i == a else 0 for i in range(3)))) - d for a in range(3)], 1) / e
        for a, g in zip(q, G):
            c = a + g * (r * .5 + R.uniform(0, out)); t1 = unit(np.cross(g, R.normal(size=3))); t2 = np.cross(g, t1); rr = r * R.uniform(1 - big, 1 + big); an = R.uniform(0, 6.28); L = rr * 1.1
            self.lock([c + t1 * L * np.cos(an + u) + t2 * L * np.sin(an + u) + g * spread * i / 3 for i, u in enumerate((0, 1.3, 2.6, 3.9))], rr * .72, rr * .5, .2)
        return self
    def bun(self, c=(0, .135, -.070), r=.042, wraps=9):
        c = v(*c); R = self.r
        for i in range(wraps):
            ax = unit(R.normal(size=3) + v(0, .6, -.3)); a = unit(np.cross(ax, v(1, .2, .1))); b = np.cross(ax, a); o = R.uniform(0, 6.28)
            self.lock([c + (a * np.cos(o + u) + b * np.sin(o + u)) * r * .62 + ax * r * .15 * np.sin(u) for u in np.linspace(0, 4.2, 6)], r * .42, r * .30, .15)
        return self
    def tail(self, base=(0, .085, -.115), length=.20, n=9, r=.014, back=.5):
        b = v(*base); R = self.r
        for i in range(n):
            o = R.normal(size=3) * .010; e = R.normal(size=3) * .018
            self.lock([b + o * .4, b + v(0, .012, -.035 * back - .02) + o, b + v(0, -length * .45, -.05 * back - .025) + o + e * .6, b + v(0, -length, -.02 * back - .015) + e], r, .003, .5)
        return self

def paint_hair(hair, col, dark=None, light=None, streak=None, root=None, seed=3):
    """Duff's hair recipe: each clump its own shade, ink in the gaps, fine strands along the clump."""
    col = np.array(col); dark = col * .42 if dark is None else np.array(dark); light = np.minimum(col * 1.28 + .03, 1) if light is None else np.array(light)
    R = np.random.default_rng(seed); tone = R.uniform(.84, 1.13, max(hair.n, 1) + 1)
    def f(p, n):
        q = hair.h.loc(p); c = np.tile(col, (len(p), 1)); dl = np.full(len(p), 9.)
        if hair.C:
            dl, who, t, gap = hair.locks_l(q); on = ss(.004, .001, dl - np.minimum(hair.shell_l(q), 0) * 0)[:, None]; k = tone[who][:, None]
            c = c * (1 - on) * .80 + on * c * k
            mid = np.clip(1 - np.abs(t - .38) / .30, 0, 1); c = c + on * (light - c) * (ss(.15, .9, mid) * ss(-.1, .6, n[:, 1] * .7 + n[:, 2] * .4) * .55)[:, None]
            st = np.sin(noise(q, 60, seed) * 5 + t * 3 + who * 1.7 + (q[:, 0] * 520 + q[:, 2] * 300)); c = c + on * (dark - c) * (ss(.72, 1., st) * .28)[:, None]
            if root is not None: c = c + (np.array(root) * k - c) * (on[:, 0] * ss(.45, .05, t))[:, None]
            if streak is not None: c = np.where((who % 5 == 0)[:, None] & (on > .5), np.array(streak) * k, c)
            c = c + (dark - c) * (ss(.0050, .0004, gap) * on[:, 0])[:, None] * .80
        else:
            st = np.sin(q[:, 0] * 900 + 4 * np.sin(q[:, 1] * 200)) * np.sin(q[:, 1] * 500 + q[:, 2] * 640); c = c + (dark - c) * (ss(.55, .9, st) * .6)[:, None]
        return c
    return f
def paint_buzz(hair, col, dark):
    def f(p, n):
        q = hair.h.loc(p); r = np.random.default_rng(4); c = np.tile(np.array(col), (len(p), 1)); ids = r.choice(len(p), min(1700, len(p)), replace=False)
        a = q * v(1, .5, .6); d, _ = cKDTree(a[ids]).query(a); c = np.where((d < .0011)[:, None], np.array(dark), c); e = np.exp(-(hair.line(q) / .0035) ** 2)[:, None]
        return c * (1 - .5 * e) + np.array(dark) * .5 * e
    return f
