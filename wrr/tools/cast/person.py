"""A person = a body, a head, and clothes laid over them in order. Each method adds a part (shape + weights + paint)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from kit import *
from body import Body
from head import Head, Hair, paint_hair, paint_buzz, INK
from sonny_paint import View, over, mixc, seg_dist

RIG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "rig.glb")
SKIN = {"pale": (.655, .490, .415), "fair": (.640, .455, .365), "warm": (.615, .425, .325), "tan": (.560, .375, .275), "olive": (.520, .365, .260),
        "brown": (.400, .255, .180), "deep": (.270, .170, .130), "ruddy": (.650, .420, .345), "orange": (.690, .350, .130), "grey": (.42, .42, .50)}
WHITE = (.60, .585, .57); BLACK = (.105, .095, .11)

def shade(c, k=.6, cool=.05): c = np.array(c, float) * k; return tuple(np.clip(c + np.array([-.01, -.005, .03]) * cool * 10 * (1 - k), 0, 1))
def lite(c, k=1.25): return tuple(np.clip(np.array(c, float) * k + .015, 0, 1))
def grain(p, seed=0, f=70): return noise(p * v(1, .35, 1), f, seed)

class Person:
    def __init__(self, name, sex="m", bones=None, skin="fair", body=None, head=None, seed=1):
        self.name = name; self.rig = Rig(RIG, bones); self.b = Body(self.rig, sex=sex, **(body or {})); self.h = Head(self.b, **(head or {}))
        self.skin = np.array(SKIN[skin] if isinstance(skin, str) else skin); self.parts = []; self.seed = seed; self.sleeve = 0.; self.J = self.rig.J
        self.leg_shown = None; b = self.b; self.waist = b.y0 + .235 * (b.y1 - b.y0); self.crotch = b.y0; self.shoulder = b.y1; self.neck_y = self.J["neck"][1]
        self.chest = b.y0 + .76 * (b.y1 - b.y0); self.neck_skin = .075
    def add(self, part): self.parts.append(part); return part
    def front(self, y, a=0.): return float(self.b.axis_z(y) + self.b.radius(np.array([y]), np.array([a]))[0] * np.cos(a))
    # ------------------------------------------------------------ skin
    def finish(self, q, p, n, col, allp):
        """Light painted into the texture, the way Duff's is: soft shade in the creases, a hard cool tone where
        things touch, a little sky from above, and brush grain so nothing is one flat colour."""
        o1 = 1 - np.clip(eval_sdf(allp, p + n * .016) / .016, 0, 1); o2 = 1 - np.clip(eval_sdf(allp, p + n * .045) / .045, 0, 1); o3 = 1 - np.clip(eval_sdf(allp, p + n * .11) / .11, 0, 1)
        soft = .30 * o1 + .34 * o2 + .30 * o3; hard = ss(.50, .60, np.maximum(o1, .92 * o2))
        k = (1 - .62 * soft) * (.955 + .075 * n[:, 1]) * (1 + .030 * grain(p, 11, 90) + .022 * grain(p, 12, 26))
        warm = np.array([1, .955, .975]); c = col * k[:, None] * (1 - (1 - warm) * soft[:, None])
        return c * (1 - hard[:, None] * (1 - np.array([.74, .69, .76])))
    def flesh(self, p, n, col=None):
        s = self.skin if col is None else np.array(col); c = np.tile(s, (len(p), 1)); return c * (1 + .03 * grain(p, 5, 40))[:, None]
    # ------------------------------------------------------------ face
    def head(self, eyes=None, brows=None, mouth="flat", lines=0., beard=None, lip=None, blush=.35, freckles=0, scar=None, extra=None, tris=2150, chest=None, tattoo=None):
        h, b = self.h, self.b; E = dict(open=1., tilt=0., iris=(.20, .13, .08), lash=.0 if b.sex == "m" else 1., shadow=None, style="normal", look=0.); E.update(eyes or {})
        W = dict(col=(.13, .085, .07), thick=1., angle=.35, arch=.3, y=0., length=1.); W.update(brows or {}); self.brow_col = W["col"]
        SK = self.skin; SD = np.array(shade(SK, .66)); S2 = np.array(shade(SK, .80)); V = View((-.10, -.18), (.10, .15)); V.S = 2600
        V = _face_view(); self._draw_face(V, E, W, mouth, lines, SD, lip); 
        if extra: extra(V, self)
        cs = self.neck_skin if chest is None else chest
        def paint(p, n):
            q = h.loc(p); x, y, z = q.T; ax = np.abs(x); c = self.flesh(p, n); P = h.P; face = ss(.0, .03, z) * ss(-.15, -.12, y)
            g = lambda cx, cy, sx, sy: np.exp(-(((ax - cx) / sx) ** 2 + ((y - cy) / sy) ** 2))
            red = np.array([.60, .27, .22]) * (SK.mean() / .46); 
            c = mixc(c, red, face * (g(.045, -.028, .018, .016) * blush * .55 + g(0, -.028, .014, .014) * blush * .55))
            sh = face * np.clip(g(.0315, .012, .020, .010) * .55 + g(.054, -.052 - P["jawlen"] * .5, .012, .022) * (.22 + .48 * (b.sex == "m")) + g(0, h.mouth_y() - .016, .016, .005) * .55 + g(.014, -.005, .006, .018) * .30 + g(.060, .040, .014, .025) * .25, 0, 1)
            c = mixc(c, SD, sh * .75); c = mixc(c, np.minimum(SK * 1.10, 1), face * (g(0, .060, .035, .016) * .5 + g(0, .0, .0055, .016) * .6 + g(.040, -.012, .012, .006) * .5))
            ear = ss(.0, .004, h.skull(p) - .003) * (ax > .06); c = mixc(c, red, ear * .35); inner = ear * ss(.004, -.004, np.linalg.norm((q[:, [1, 2]] - v(-.004, -.008)) / v(.017, .009), axis=1) * .010 - .010); c = mixc(c, SD * .8, inner * .8)
            if beard: c = beard(self, q, n, c)
            if freckles:
                r = np.random.default_rng(8)
                for _ in range(freckles): fx, fy = r.uniform(-.055, .055), r.uniform(-.040, -.008); c = mixc(c, SD, face * (np.hypot(x - fx, y - fy) < r.uniform(.0010, .0019)) * .7)
            if tattoo: c = tattoo(self, p, q, n, c)
            f = np.clip((n[:, 2] - .06) / .16, 0, 1) * (z > .015); c = over(c, V.sample(x, y), f)
            nk = ss(-.13, -.15, y - .4 * z); c = mixc(c, S2, nk * ss(.018, .002, np.abs(ax - .028 + (y + .16) * .25)) * (n[:, 2] > .2) * .5)
            return c
        return self.add(h.part(tris, paint, cs))
    def _draw_face(self, V, E, W, mouth, lines, SD, lip):
        h = self.h; fem = self.b.sex == "f"; ink = INK; my = h.mouth_y(); L = h.P["lips"]; o = E["open"]; ty = -.032 - .012 * (h.P["nose"][0] - 1); nw = h.P["nose"][1]
        wht = (.66, .645, .625)
        for s in (1, -1):
            K = (1.22 if not fem else 1.42) * E.get("size", 1.)
            def M(*a): return [(s * (.0320 + (x - .0315) * K), .0035 + (y - .0035) * K) if y > -.018 and .012 < x < .062 and y < .021 else (s * x, y) for x, y in a]
            t = E["tilt"] * .004; top = .0062 * o; bot = -.0046 * min(o, 1.15); ey = .0035
            if E["shadow"]: V.poly(M((.013, ey + .003), (.022, ey + .013), (.036, ey + .015), (.050, ey + .010 + t), (.0505, ey + .003 + t), (.036, ey + .004)), E["shadow"], .85)
            if E["style"] == "closed": V.line(M((.0175, ey), (.031, ey - .004), (.046, ey + t)), .0036)
            else:
                V.poly(M((.0165, ey - .001), (.022, ey + top * .75), (.031, ey + top), (.040, ey + top * .8 + t * .6), (.0470, ey + .0005 + t), (.040, ey + bot * .8 + t * .4), (.031, ey + bot), (.022, ey + bot * .6)), wht)
                ix = .0320 + s * E["look"] * .004; r = (.0062 if not fem else .0068) * K
                V.oval((s * ix, ey + .0004), r, r * 1.02, shade(E["iris"], .55)); V.oval((s * ix, ey + .0002), r * .80, r * .82, E["iris"]); V.oval((s * ix, ey + .0004), r * .46, r * .48, ink)
                V.dot((s * ix + .0024, ey + .0030), .0018, (.92, .92, .90))
                V.poly(M((.015, ey), (.021, ey + top * .74), (.031, ey + top * .98), (.041, ey + top * .74 + t * .7), (.0485, ey + t), (.0475, ey + top + .0055 + t), (.031, ey + top + .0075), (.0175, ey + top + .002)), SD, .95)
                V.line(M((.0155, ey - .001), (.0225, ey + top * .82), (.0325, ey + top), (.0415, ey + top * .72 + t * .7), (.0490, ey - .0005 + t)), .0044 if not fem else .0052)
                V.line(M((.021, ey + bot * .7), (.031, ey + bot - .0008), (.0445, ey + bot * .35 + t)), .0018, shade(SD, .7))
                if E["lash"]:
                    for a, c in (((.046, ey + .002 + t), (.0535, ey + .0065 + t)), ((.043, ey + top * .7 + t), (.0500, ey + top + .006 + t)), ((.0395, ey + top * .9 + t * .6), (.0440, ey + top + .0075 + t))): V.line(M(a, c), .0026 * E["lash"])
            a = W["angle"]; th = .0052 * W["thick"]; by = .0255 + W["y"]; ln = W["length"]
            x0, x1, x2 = .0115, .032, .032 + .023 * ln; y0, y1, y2 = by - .009 * a, by + .003 + .006 * W["arch"], by + .001 + .003 * a
            if W["thick"] > 0:
                V.poly(M((x0, y0 - th * .8), (x0 - .001, y0 + th * 1.0), (x1, y1 + th * 1.15), (x2, y2 + th * .25), (x2 + .002, y2 - .001), (x1, y1 - th * .75)), W["col"])
                V.line(M((x0 + .002, y0 + th * .2), (x1, y1 + th * .4), (x2, y2)), th * .5, shade(W["col"], .6))
            V.poly(M((.0055 * nw, ty - .0055), (.0125 * nw, ty - .0075), (.0145 * nw, ty - .0035), (.008 * nw, ty - .0025)), shade(SD, .35))
            V.line(M((.0185 * nw, ty + .006), (.0215 * nw, ty - .001), (.0185 * nw, ty - .0075)), .0020, shade(SD, .75))
            if lines > .1:
                V.line(M((.021 * nw, ty - .001), (.0330, ty - .017), (.0360, my - .010)), .0016 + .0014 * lines, shade(SD, .8)); 
                if lines > .3: V.line(M((.018, -.0125), (.031, -.0165), (.043, -.0125)), .0014 + .0010 * lines, SD); V.line(M((.052, .000), (.060, -.004)), .0014, SD); V.line(M((.052, .004), (.061, .004)), .0014, SD)
                if lines > .6: V.line(M((.036, my + .004), (.041, my - .010), (.038, my - .026)), .0020, SD)
            if a > .4: V.line(M((.0045, .020), (.0050, .034)), .0022, shade(SD, .8))
        if lines > .4:
            for yy, w in ((.056, .036), (.066, .030)): V.line([(-w, yy), (-w * .3, yy + .002), (w * .3, yy), (w, yy + .001)], .0018, SD)
        V.line([(.0085 * nw ** .5, .014), (.0100 * nw ** .5, -.004), (.0125 * nw ** .5, ty + .010)], .0016, SD)
        lc = lip or tuple(np.clip(self.skin * v(.94, .66, .64), 0, 1)); w = .0215 if not fem else .0205; up = .0052 * L; dn = .0070 * L; c = {"smirk": (.000, .0065), "frown": (-.006, -.006), "sneer": (-.004, .005), "grin": (.006, .006), "pout": (-.003, -.003), "flat": (-.001, -.001), "teeth": (-.002, -.002), "shout": (-.004, -.004)}[mouth]
        l, r = (-w, my + c[0]), (w, my + c[1])
        if mouth in ("grin", "teeth", "shout"):
            g = {"grin": .0095, "teeth": .0080, "shout": .0190}[mouth]; w2 = w * 1.12; l, r = (-w2, my + c[0]), (w2, my + c[1])
            V.poly([(l[0] - .002, l[1]), (-.010, my + .005 + up), (0, my + .0035 + up), (.010, my + .005 + up), (r[0] + .002, r[1]), (.012, my - g - dn * .7), (-.012, my - g - dn * .7)], lc)
            V.poly([l, (-.010, my + .0045), (.010, my + .0045), r, (.012, my - g), (-.012, my - g)], (.16, .06, .07)); tb = my - g if mouth != "shout" else my - .0025
            V.poly([(l[0] + .003, l[1] - .0008), (-.010, my + .0038), (.010, my + .0038), (r[0] - .003, r[1] - .0008), (.0115, max(tb, my - g) + .001), (-.0115, max(tb, my - g) + .001)], (.66, .65, .61))
            for x in (-.0125, -.0070, 0, .0070, .0125): V.line([(x, my + .0035), (x, max(tb, my - g) + .0015)], .0010, (.42, .39, .38), taper=False)
            if mouth != "shout": V.line([(l[0] + .003, my - g * .42), (0, my - g * .48), (r[0] - .003, my - g * .42)], .0012, (.35, .30, .30))
            V.line([l, (-.010, my + .0048), (.010, my + .0048), r], .0030)
        else:
            V.poly([l, (-.010, my + up * .9), (-.0035, my + up * 1.15), (0, my + up * .85), (.0035, my + up * 1.15), (.010, my + up * .9), r, (.010, my - dn), (-.010, my - dn)], lc, .92 if lip else .70)
            V.line([l, (-.010, my + .0004 + c[0] * .1), (0, my - .0006), (.010, my + .0004 + c[1] * .1), r], .0034)
            V.line([(-.009, my - dn - .002), (0, my - dn - .003), (.009, my - dn - .002)], .0018, SD)
        for s, e in ((-1, l), (1, r)): V.dot(e, .0017)
    # ------------------------------------------------------------ hair
    def hair(self, make, col, buzz=False, tris=1900, seed=2, shell=.010, texel=1.5, vox=.0042, name="hair", hairline=None, **k):
        """make(Hair) grows the clumps."""
        H = Hair(self.h, seed=seed, shell=shell, hairline=hairline); make(H); self.hairdo = H
        return self.add(H.part(paint_buzz(H, col, k.get("dark", shade(col, .55))) if buzz else paint_hair(H, col, **k), tris, vox, texel, name))
    # ------------------------------------------------------------ tops
    def _art(self, art, p, n, c, y=None):
        """art = {"front": View, "back": View}: flat drawings dropped onto the body."""
        for k, s in (("front", 1), ("back", -1)):
            if art and art.get(k) is not None: c = over(c, art[k].sample(p[:, 0], p[:, 1]), np.clip((n[:, 2] * s - .10) / .16, 0, 1))
        return c
    def top(self, col, sleeve=.45, hem=None, ease=.008, sease=.010, neck="crew", neck_drop=0., cuff=None, pattern=None, art=None, folds=1., tris=2200, trim=None, sleeve_col=None,
            tuck=False, flare=0., collar=None, name="top", loose=0., cut=None, puff=0., belt=None, sfold=1., vox=.0050, detail=None, texel=1.0, ribs=None, seam=True, hem_ink=True):
        """sleeve: 0 none, .45 short, 1.0 to the elbow, 2.0 to the wrist. neck: crew, v, scoop, collar, turtle, wide."""
        b, J = self.b, self.J; col = np.array(col, float); hem = (self.crotch + .02 if not tuck else self.waist - .035) if hem is None else hem
        l1, l2 = b.arm_len(); sl = sleeve * l1 if sleeve <= 1 else l1 + (sleeve - 1) * l2; ny = self.neck_y; Y0, Y1 = b.y0, b.y1
        F = Folds(); r = self.seed + 7
        if folds:
            A = .0055 * folds
            for s in (1, -1):
                F.add(self.chest + .010, s * 1.05, .75, -s * .055, .011, A * 1.1).add(self.chest - .050, s * 1.25, .70, -s * .075, .011, A).add(self.chest - .02, s * 2.35, .60, s * .060, .011, A)
            F.stack(max(hem + .03, self.waist - .02), self.waist + .11, 5, r, 1.0, .011, A, .035); 
            if hem < self.waist - .05: F.stack(hem + .02, self.waist - .02, 3, r + 1, .9, .012, A, .03)
        G = Folds()
        if sleeve and sfold:
            A = .0055 * sfold
            if sl > l1 * 1.1: G.stack(l1 - .075, l1 + .075, 5, r + 2, 1.2, .011, A * 1.15, .030).stack(l1 + l2 * .55, sl - .02, 4, r + 3, 1.3, .010, A, .018).stack(.09, l1 - .09, 2, r + 4, .8, .012, A, .05)
            else: G.stack(.07, sl - .015, 3, r + 2, 1.0, .011, A * .9, .03)
        def ez(y): return ease + loose * ss(self.chest, self.waist, y) + flare * ss(self.waist, hem, y) + (0 if tuck else .017 * ss(self.waist + .04, self.waist - .01, y))
        def trunk(p):
            q = p
            if hem < Y0 + .06: q = p.copy(); q[:, 1] = np.maximum(p[:, 1], Y0 + .06)
            d = b.torso(q); 
            if hem < Y0 + .06:
                for side in SIDES:
                    hh, k, ft = b.leg_pts(side); d = smin(d, cap(p, hh, k, b.rl[0] + .004, b.rl[1] + .004) + .12 * ss(Y0 + .05, Y0 + .15, p[:, 1]), .05)
                    if hem < k[1] - .02: d = smin(d, cap(p, k + v(0, 0, -.02), ft + v(0, 0, -.03), b.rl[1] + .012, b.rl[1] + .004), .09)     # floor-length: cloth hangs outside the shins too
            return d
        def slv(p, side, e=None):
            s, a, rad = b.along(p, b.arm_pts(side)); es = sease + puff * np.exp(-((s - .10) / .07) ** 2) + (cuff[1] if cuff else 0) * ss(sl - cuff[0] - .004, sl - cuff[0] + .004, s) if cuff else sease + puff * np.exp(-((s - .10) / .07) ** 2)
            return b.limb(p, b.arm_pts(side), [b.ra, b.rf], es) - G.height(s, a * SIDES[side]) * ss(.03, .08, s), s, a
        def neckhole(p):
            q = p - v(0, 0, float(b.axis_z(ny))); x, y, z = np.abs(p[:, 0]), p[:, 1], q[:, 2]; fr = ss(-.02, .06, z)
            if neck == "turtle": return y - (ny + .075 - .02 * fr)
            drop = {"crew": .012, "v": .012, "scoop": .040, "collar": .004, "wide": .030}[neck] + neck_drop; rr = {"crew": .078, "scoop": .092, "wide": .118, "collar": .074, "v": .076}[neck] * (b.rn / .058) ** .6
            line = ny + .020 - drop * fr - (.075 + neck_drop) * (neck == "v") * fr * ss(.075, 0, x) - .35 * np.maximum(rr - np.hypot(x, z), 0) * 0 + ss(rr * .8, rr * 1.7, np.hypot(x, z)) * .10
            return y - line
        def field(p):
            y, a, rad = b.polar(p); d = trunk(p) - ez(y) - F.height(y, a) * ss(.005, .05, y - hem); 
            if sleeve:
                for side in SIDES:
                    e, s, _ = slv(p, side); e = np.maximum(e, s - sl); d = smin(d, e, .035)
            else:
                for side, s in SIDES.items(): d = smax(d, ((p - J[side + "Arm"]) @ unit(v(s, .25, 0))) + (.030 if name == "vest" else 0.), .012)
            if neck == "turtle": d = smin(d, cap(p, J["neck"] + v(0, -.03, 0), J["Head"] + v(0, .045, .012), b.rn + .010, b.rn + .009) , .03)
            d = smax(d, neckhole(p), .006); d = smax(d, hem - y, .006)
            if ribs: d = d - .0
            if belt: d = d + 0
            if cut is not None: d = smax(d, cut(p), .006)
            if detail: d = detail(self, p, d)
            return d
        base = trunk
        def paint(p, n):
            y, a, rad = b.polar(p); c = np.tile(col, (len(p), 1)); td = base(p); arm = np.zeros(len(p))
            c = c * (1 + .045 * grain(p, 21, 55))[:, None]
            if pattern: c = pattern(self, p, n, a, y, c)
            for side, s in SIDES.items():
                if not sleeve: break
                st, sa, sr = b.along(p, b.arm_pts(side)); m = ss(.010, .030, td - ez(y)) * (p[:, 0] * s > 0) * (sr < .16)
                arm = np.maximum(arm, m)
                if sleeve_col is not None: c = mixc(c, sleeve_col, m)
                i, sh, li = G.ink(st, sa * s, .0030); c = mixc(c, np.array(shade(col if sleeve_col is None else sleeve_col, .62)), m * sh * .65); c = mixc(c, lite(col if sleeve_col is None else sleeve_col, 1.22), m * li * .45); c = mixc(c, INK, m * i * .80)
                if cuff: c = mixc(c, trim if trim is not None else col, m * ss(sl - cuff[0] - .001, sl - cuff[0] + .001, st)); c = mixc(c, INK, m * (np.abs(st - sl + cuff[0]) < .0022) * .85)
                elif hem_ink: c = mixc(c, INK, m * (np.abs(st - sl + .016) < .0014) * .55)
                c = mixc(c, shade(col, .35), m * ss(sl - .003, sl, st + 0) * (n @ unit(J[side + "Hand"] - J[side + "ForeArm"]) > .6))
                if seam: sp = (p - J[side + 'Arm']) @ unit(v(s, -.10, 0)) + .012 + .35 * np.maximum(J[side + 'Arm'][1] - .02 - y, 0); c = mixc(c, INK, (y > self.chest - .01) * ss(.0022, .0012, np.abs(sp)) * .5)
            i, sh, li = F.ink(y, a, .0032); t = (1 - arm); c = mixc(c, np.array(shade(col, .62)), t * sh * .65); c = mixc(c, lite(col, 1.22), t * li * .45); c = mixc(c, INK, t * i * .80)
            nh = neckhole(p); tc = trim if trim is not None and neck != "collar" else shade(col, .80)
            if neck in ("crew", "scoop", "wide", "v"): c = mixc(c, tc, (nh > -.016) * (1 - arm) * 1.); c = mixc(c, INK, (np.abs(nh + .0165) < .0014) * .7)
            c = mixc(c, shade(col, .33), (nh > -.003) * (n[:, 1] > .2) * .9)
            if hem_ink: c = mixc(c, INK, t * (np.abs(y - hem - .018) < .0014) * .6)
            c = mixc(c, shade(col, .30), (n[:, 1] < -.6) * (y < hem + .02))
            c = self._art(art, p, n, c); return c
        hi_y = ny + (.12 if neck == "turtle" else .06); A = J["LeftArm"]; W = J["LeftForeArm"] if sl <= l1 else J["LeftHand"]; ext = (max(A[0], W[0]) if sleeve else A[0]) + .10
        low = min(hem, (J["LeftForeArm"][1] if sl <= l1 else J["LeftHand"][1]) if sleeve else hem) - .02; dep = max(b.f.max(), b.b.max()) + ease + loose + flare + .07
        if sleeve <= .5: ext = min(ext, A[0] + .20)
        self.sleeve = max(self.sleeve, sl if sleeve else 0.)
        return self.add(Part(name, field, ((-ext, low, float(self.b.cz.min()) - dep), (ext, hi_y, float(self.b.cz.max()) + dep)), vox, tris, lambda p: b.w_trunk(p), paint, texel))
    def collar(self, col, spread=.0, h=.045, w=.050, open=28, name="collar", tris=420, both=None):
        """A folded shirt or jacket collar standing round the neck."""
        b = self.b; ny = self.neck_y; cz = float(b.axis_z(ny)); rn = b.rn; col = np.array(col, float)
        def field(p):
            q = p - v(0, 0, cz); r = np.hypot(q[:, 0], q[:, 2]); a = np.abs(np.arctan2(q[:, 0], q[:, 2])); top = ny + .030 + h * .55 - .030 * ss(1.9, .5, a)
            rin = rn + .008 + spread; out = rin + w * (1.0 + .35 * ss(1.5, .6, a)); slope = (p[:, 1] - (top - (r - rin) * 1.02)) * .70
            e = np.stack([rin - r, slope, p[:, 1] - top, r - out, -slope - .020, (np.radians(open) - a) * r], 1) + .004
            return np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - .004
        def paint(p, n):
            c = np.tile(col, (len(p), 1)); q = p - v(0, 0, cz); r = np.hypot(q[:, 0], q[:, 2]); a = np.abs(np.arctan2(q[:, 0], q[:, 2])); out = rn + .008 + spread + w * (1.0 + .35 * ss(1.5, .6, a))
            c = mixc(c, INK, (np.abs(r - out + .007) < .0012) * .5); return mixc(c, shade(col, .5), (n[:, 1] < -.3) * .8)
        R = rn + spread + w * 1.4 + .02; return self.add(Part(name, field, ((-R, ny - .05, cz - R), (R, ny + h + .05, cz + R)), .0034, tris, lambda p: b.table(["Spine", "neck"], [.75 + 0 * p[:, 0], .25 + 0 * p[:, 0]]), paint, 1.2, keep=60))
    # ------------------------------------------------------------ open coats
    def coat(self, col, gap=(.045, .035, .030, .045), hem=None, sleeve=2., ease=.022, sease=.018, lapel=None, lining=None, name="coat", tris=2700, folds=1., art=None, cuff=None, flare=.010, pattern=None, vox=.0050, stand=None, puffy=0, zip=None, detail=None, texel=1.0, sfold=1., cufft=None):
        """A jacket open down the front. gap = half width at the hem, waist, chest and neck. lapel = [(x, y above chest)...]."""
        b = self.b; hem = self.crotch - .02 if hem is None else hem; gy = [hem, self.waist, self.chest, self.neck_y]; col = np.array(col, float); lin = np.array(lining if lining is not None else shade(col, .45)); lap = lapel
        if lap == "notch": lap = [(.052, .150), (.092, .135), (.120, .085), (.100, .070), (.122, .055), (.085, -.040), (.034, -.115), (.030, -.05)]
        if lap == "shawl": lap = [(.050, .150), (.090, .125), (.104, .060), (.090, -.020), (.034, -.130), (.030, -.05)]
        if lap == "wide": lap = [(.050, .150), (.110, .140), (.146, .075), (.120, .055), (.150, .030), (.095, -.060), (.034, -.140), (.030, -.05)]
        def g(p): return np.abs(p[:, 0]) - np.interp(p[:, 1], gy, gap)
        def cut(p):
            z = p[:, 2] - b.axis_z(p[:, 1]); return -np.maximum(g(p), .01 - z)
        def det(self_, p, d):
            if puffy: y, a, _ = b.polar(p); d = d - puffy * (np.abs(np.sin((y - hem) * np.pi / .062)) ** .6 - .5) * ss(self.neck_y - .02, self.neck_y - .06, y)
            if lap is not None: d = d - .010 * pmask(np.abs(p[:, 0]), p[:, 1] - self.chest, lap) * ss(-.01, .03, p[:, 2] - b.axis_z(p[:, 1]))
            d = smax(d, -np.maximum(d + .013, p[:, 1] - (self.crotch + .10)), .004) if hem < self.crotch + .06 else d      # hollow below the hips
            return detail(self_, p, d) if detail else d
        def pat(self_, p, n, a, y, c):
            if pattern: c = pattern(self_, p, n, a, y, c)
            G = g(p); fr = (p[:, 2] > b.axis_z(y))
            if puffy: c = mixc(c, INK, ss(.18, .06, np.abs(np.sin((y - hem) * np.pi / .062))) * .75); c = mixc(c, lite(col, 1.2), ss(.75, 1, np.abs(np.sin((y - hem) * np.pi / .062))) * .30)
            if lap is not None:
                m = pmask(np.abs(p[:, 0]), y - self.chest, lap, .0012) * fr; c = mixc(c, shade(col, .90), m); L = np.array(lap[:7]); ln = seg_dist(np.abs(p[:, 0]), y - self.chest, L[: len(lap) - 1]); c = mixc(c, INK, fr * (n[:, 2] > .05) * ss(.0030, .0018, ln) * .9)
            if zip is not None: c = mixc(c, zip, fr * (G < .010) * (G > .003)); c = mixc(c, INK, fr * (np.abs(G - .0115) < .0013) * .7)
            c = mixc(c, INK, fr * (np.abs(G - .003) < .0016) * .7); return mixc(c, lin, fr * ((G < .0015) & (n[:, 2] < .55)) * 1.)
        return self.top(col, trim=cufft, sleeve=sleeve, hem=hem, ease=ease, sease=sease, neck="collar", neck_drop=.02, cuff=cuff, pattern=pat, art=art, folds=folds, tris=tris, flare=flare, name=name, cut=cut, vox=vox, detail=det, texel=texel, sfold=sfold, seam=True)
    # ------------------------------------------------------------ legs
    def pants(self, col, length=2., ease=.010, thigh=.006, hemw=.012, waist=None, folds=1., crease=False, cuff=None, belt=None, art=None, pattern=None, tris=1900, buckle=(.50, .45, .36), name="pants", stack=1., side_stripe=None, vox=.0055, pockets=True, fly=True):
        """length: 1 = knee, 2 = ankle."""
        b, J = self.b, self.J; col = np.array(col, float); l1, l2 = b.leg_len(); L = length * l1 if length <= 1 else l1 + (length - 1) * (l2 + .045); w = self.waist if waist is None else waist; F = Folds(); r = self.seed + 31; A = .0065 * folds
        if folds:
            F.stack(.03, .15, 3, r, .9, .013, A, .06, a=-.5, spread=.7)
            if length > 1: F.stack(l1 - .075, l1 + .085, 5, r + 1, 1.2, .012, A, .03)
            if length > 1.5 and stack: F.stack(L - .13, L - .012, 5, r + 2, 1.8, .012, A * 1.25 * stack, .015)
            elif length <= 1.2: F.stack(L - .12, L - .03, 2, r + 2, .8, .012, A, .05)
        def leg(p, side):
            s, a, rad = b.along(p, b.leg_pts(side)); e = ease + thigh * ss(.25, 0, s) + hemw * ss(l1 * .7, L, s) + (cuff[1] * ss(L - cuff[0] - .003, L - cuff[0] + .003, s) if cuff else 0); pts = b.leg_pts(side)
            q = p; d = b.limb(q, pts, [b.rl, b.rc], e, .035); return np.maximum(d - F.height(s, a * SIDES[side]), s - L), s, a
        def field(p):
            y = p[:, 1]; d = b.torso(p) - .006 + .012 * ss(w - .05, w + .03, y) * (belt is None); d = smax(d, y - w, .005); d = smax(d, self.crotch + .015 - y, .05)
            if belt is not None: d = d - .005 * ss(w - .036, w - .033, y)
            for side in SIDES: d = smin(d, leg(p, side)[0], .030)
            return smax(d, y - w, .005)
        def paint(p, n):
            y, a, _ = b.polar(p); c = np.tile(col, (len(p), 1)) * (1 + .05 * grain(p, 31, 48))[:, None]
            if pattern: c = pattern(self, p, n, a, y, c)
            for side, s in SIDES.items():
                m = (p[:, 0] * s > 0) * ss(self.crotch + .06, self.crotch + .02, y); st, sa, _ = b.along(p, b.leg_pts(side)); i, sh, li = F.ink(st, sa * s, .0036)
                c = mixc(c, shade(col, .60), m * sh * .65); c = mixc(c, lite(col, 1.2), m * li * .45); c = mixc(c, INK, m * i * .80)
                if crease: c = mixc(c, shade(col, .55), m * (np.abs(sa) < .045) * .8)
                if side_stripe is not None: c = mixc(c, side_stripe, (np.abs(np.abs(sa) - np.pi / 2) < .16) * m * (sa * 1 > 0))
                else: c = mixc(c, INK, m * (np.abs(np.abs(sa) - np.pi / 2) < .016) * .45)
                if cuff: c = mixc(c, INK, m * (np.abs(st - L + cuff[0]) < .0022) * .85)
                else: c = mixc(c, INK, m * (np.abs(st - L + .016) < .0015) * .55)
                c = mixc(c, shade(col, .28), m * (n[:, 1] < -.6) * (st > L - .01))
            fr = (n[:, 2] > .15)
            if fly: c = mixc(c, INK, fr * (np.abs(p[:, 0] - .004 - .010 * ss(w - .06, w - .12, y)) < .0016) * (y > w - .125) * (y < w - .03) * .8)
            if pockets:
                for s in (1, -1): c = mixc(c, INK, fr * (seg_dist(p[:, 0] * s, y, [(.062, w - .038), (.105, w - .095), (.150, w - .110)]) < .0017) * .8)
                bk = n[:, 2] < -.2
                for s in (1, -1): c = mixc(c, INK, bk * (seg_dist(p[:, 0] * s, y, [(.040, w - .075), (.118, w - .075), (.116, w - .150), (.079, w - .165), (.042, w - .150), (.040, w - .075)]) < .0016) * .7)
            if belt is not None:
                m = (y > w - .035) * 1.; c = mixc(c, belt, m); c = mixc(c, INK, (np.abs(y - w + .036) < .0018) * .9)
                if buckle is not None: bm = m * fr * (np.abs(p[:, 0]) < .023); c = mixc(c, buckle, bm); c = mixc(c, belt, bm * (np.abs(p[:, 0]) < .014) * (np.abs(y - w + .0175) < .010))
            else: c = mixc(c, INK, (np.abs(y - w + .032) < .0015) * .6)
            return self._art(art, p, n, c)
        low = J["LeftFoot"][1] if length > 1.2 else J["LeftLeg"][1]; ex = J["LeftFoot"][0] + .17 + b.fat * .05; self.leg_shown = L; zb = float(b.cz.min()); zf = float(max(b.cz.max(), J["LeftLeg"][2]))
        return self.add(Part(name, field, ((-ex, low - .09 if length > 1.2 else J["LeftLeg"][1] - .16 * max(0, length - .8) - .05, zb - .24 - b.fat * .05), (ex, w + .02, zf + .20 + b.belly * .05 + b.fat * .05)), vox, tris, b.w_legs, paint, .85))
    def skirt(self, col, length=.75, flare=.05, waist=None, pattern=None, pleats=0, art=None, tris=1500, name="skirt", folds=1., belt=None, ease=.010):
        """length 1 = knee, 2 = ankle."""
        b, J = self.b, self.J; col = np.array(col, float); l1, l2 = b.leg_len(); w = self.waist if waist is None else waist; hemy = J["LeftUpLeg"][1] - (length * l1 if length <= 1 else l1 + (length - 1) * l2); hip = self.crotch + .07
        lc = lambda y: np.interp(y, [J["LeftFoot"][1], J["LeftLeg"][1], J["LeftUpLeg"][1]], [J["LeftFoot"][0], J["LeftLeg"][0], J["LeftUpLeg"][0]]); zc = lambda y: np.interp(y, [J["LeftFoot"][1], J["LeftLeg"][1], hip], [J["LeftFoot"][2], J["LeftLeg"][2] - .01, float(b.axis_z(hip))])
        rh = float(b.radius(np.array([hip]), np.array([np.pi / 2]))[0]); rd = (float(np.interp(hip, b.ys, b.f)) + float(np.interp(hip, b.ys, b.b))) / 2 + .015; F = Folds()
        if folds: F.stack(hemy + .03, hip, 5, self.seed + 41, .6, .013, .005 * folds, .10)
        def tube(p):
            y = p[:, 1]; t = np.clip((hip - y) / (hip - hemy), 0, 1); rx = np.maximum(rh * (1 - .05 * t) + flare * t, lc(y) + .085 * (1 - .15 * t)) ; rz = rd * (1 - .10 * t) + flare * t; q = np.stack([p[:, 0] / rx, (p[:, 2] - zc(y)) / rz], 1); k = np.linalg.norm(q, axis=1) + 1e-6; a = np.arctan2(p[:, 0], p[:, 2] - zc(y)); r = np.hypot(p[:, 0], p[:, 2] - zc(y))
            return (r - r / k) * .92 - ease - (pleats and .006 * np.sin(a * pleats) * t), a, t
        def field(p):
            y = p[:, 1]; up = smax(b.torso(p) - ease, hip - .01 - y, .03); d, a, t = tube(p); d = smax(d - F.height(y, a), y - hip - .02, .03); d = smin(up, d, .035); d = smax(smax(d, y - w, .005), hemy - y, .005)
            return smax(d, -np.maximum(tube(p)[0] + ease + .012, y - hemy - .10), .004)
        def paint(p, n):
            y = p[:, 1]; _, a, t = tube(p); c = np.tile(col, (len(p), 1)) * (1 + .045 * grain(p, 33, 50))[:, None]
            if pattern: c = pattern(self, p, n, a, y, c)
            i, sh, li = F.ink(y, a, .0034); c = mixc(c, shade(col, .6), sh * .6); c = mixc(c, INK, i * .75)
            if pleats: c = mixc(c, shade(col, .5), ss(.2, .9, -np.sin(a * pleats)) * t * .7)
            c = mixc(c, INK, (np.abs(y - hemy - .016) < .0015) * .6); c = mixc(c, INK, (np.abs(y - w + .03) < .0015) * .6)
            if belt is not None: c = mixc(c, belt, (y > w - .03) * 1.)
            return self._art(art, p, n, mixc(c, shade(col, .25), (n[:, 1] < -.5) * (y < hemy + .03)))
        X = rh + flare + .10; self.leg_shown = None
        return self.add(Part(name, field, ((-X, hemy - .02, -X), (X, w + .02, X)), .0055, tris, b.w_legs, paint, .85))
    # ------------------------------------------------------------ hands, bare legs, shoes
    def hands(self, start=None, glove=None, hair=0., tattoo=None, nails=None, tris=900, thick=1., cuffg=None, watch=None):
        """The arm from just inside the sleeve down to the fingers."""
        b = self.b; l1, l2 = b.arm_len(); st = (self.sleeve - .035 if self.sleeve else -.02) if start is None else start
        for side, s in SIDES.items():
            def field(p, side=side):
                t, a, _ = b.along(p, b.arm_pts(side)); g = glove is not None; d = b.skin_arm(p, side) if not (g and thick != 1) else smin(b.arm(p, side), b.hand(p, side, thick), .022); 
                if st < 0:      # no sleeve: the shoulder is skin too, tucked under the shirt
                    sh = np.maximum(b.torso(p) + .002, np.maximum(.55 * self.J["LeftArm"][0] - p[:, 0] * SIDES[side], self.chest - .06 - p[:, 1])); d = smin(np.maximum(d, -.05 - t), sh, .035)
                else: d = smax(d, st - t, .004)
                if g: d = d - .0035 * ss(cuffg or l1 + l2 - .06, (cuffg or l1 + l2 - .06) + .004, t)
                if watch is not None and side == "Left": d = smin(d, np.maximum(np.abs(t - (l1 + l2 - .030)) - .009, b.arm(p, side) - .006), .003)
                return d
            def paint(p, n, side=side, s=s):
                t, a, _ = b.along(p, b.arm_pts(side)); c = self.flesh(p, n); SD = shade(self.skin, .66); w, h, tt, nn = b.hand_frame(side); q = p - w; u, k, m = q @ h / b.hs, q @ tt / b.hs, q @ nn / b.hs
                c = mixc(c, np.array([.60, .29, .24]) * self.skin.mean() / .46, ((u > .085) & (u < .108) & (m < .004)) * .40)
                for off in (.0232, .0003, -.0221): c = mixc(c, SD, ((u > .096) & (np.abs(k - off) < .0018)) * 1.)
                c = mixc(c, SD, ss(.010, .0, np.abs(np.abs(a) - 1.4) * .05) * (t > l1 * .3) * (t < l1 + .10) * .35)
                if hair:
                    r = np.random.default_rng(5)
                    for _ in range(int(60 * hair)): s0, a0 = r.uniform(l1 * .9, l1 + l2 * .85), r.uniform(-np.pi, np.pi); c = mixc(c, shade(self.brow_col, 1.), (np.abs(angdiff(a, a0 + (t - s0) * 3)) < .018) * (t > s0) * (t < s0 + .020) * .7)
                if tattoo: c = tattoo(self, side, t, a, n, c)
                if nails is not None:
                    for off, base, ln, r0 in b.FING: c = mixc(c, nails, ((np.abs(k - off * 1.1) < .009) & (m > .038) & (u > .10) & (u < .135)) * .9)
                if glove is not None:
                    g0 = cuffg or l1 + l2 - .06; c = mixc(c, glove, ss(g0, g0 + .002, t)); c = mixc(c, INK, (np.abs(t - g0 - .003) < .002) * .8)
                    for off in (.0232, .0003, -.0221): c = mixc(c, INK, ((u > .096) & (np.abs(k - off) < .0018)) * .9)
                if watch is not None and side == "Left": c = mixc(c, watch, (np.abs(t - (l1 + l2 - .030)) < .0095) * 1.)
                return c
            a, e, w = b.arm_pts(side); _, h, _, _ = b.hand_frame(side); pts = [w, w + h * .22 * b.hs]
            pts += [e] if st < l1 + .05 else [e + (w - e) * max(0, (st - l1 - .05) / l2)]
            if st < l1 - .02: pts.append(a + (e - a) * max(0, st / l1))
            if st < 0: pts += [v(.5 * a[0], self.chest - .02, a[2]), v(.5 * a[0], a[1] + .03, a[2])]
            r = max(b.ra) + .03 if st < l1 else .085
            self.add(Part("arm" + side, field, box_of(pts, r), .0038, tris if st > l1 * .8 else int(tris * 1.25), b.w_arm(side), paint, 1.25))
    def legs(self, start=0., sock=None, sock_h=.10, col=None, tris=700, pattern=None):
        """Bare legs (or tights) from `start` metres down from the hip."""
        b = self.b; l1, l2 = b.leg_len()
        for side, s in SIDES.items():
            def field(p, side=side):
                t, a, _ = b.along(p, b.leg_pts(side)); d = smax(b.leg(p, side), start - t, .004)
                return d - (.003 * ss(l1 + l2 - sock_h - .004, l1 + l2 - sock_h, t) if sock is not None else 0)
            def paint(p, n, side=side):
                t, a, _ = b.along(p, b.leg_pts(side)); c = self.flesh(p, n, col); SD = shade(self.skin if col is None else col, .66)
                if col is None or pattern is None: c = mixc(c, SD, np.exp(-((t - l1 - .045) / .012) ** 2) * (np.abs(a) < .9) * .5); c = mixc(c, SD, ss(.02, .0, np.abs(np.abs(a) - 2.5) * .05) * (t > l1 + .05) * .4)
                if pattern: c = pattern(self, p, n, a, t, c)
                if sock is not None: c = mixc(c, sock, ss(l1 + l2 - sock_h - .001, l1 + l2 - sock_h + .001, t)); c = mixc(c, INK, (np.abs(t - l1 - l2 + sock_h) < .0018) * .7)
                return c
            h, k, f = b.leg_pts(side); pts = [h + (k - h) * min(1, start / l1), k, f] if start < l1 else [k, f]
            self.add(Part("leg" + side, field, box_of(pts, max(b.rl) + .02), .005, tris, b.w_legs, paint, .8))
    def shoes(self, kind="sneaker", col=(.35, .10, .10), sole=(.52, .49, .46), lace=None, toe=None, tris=360, accent=None, sock=(.10, .09, .11)):
        b = self.b; col = np.array(col, float); sh = {"sneaker": .032, "boot": .040, "dress": .020, "heel": .018, "flat": .016, "sandal": .024, "slipper": .018, "clown": .030}.get(kind, .03)
        low = kind in ("dress", "heel", "flat", "slipper"); sk = self.skin * .96 if kind in ("heel", "flat") else np.array(sock, float)
        def ankle(p, side): a = self.J[side + "Foot"]; o, m = b.shoe_frame(side); return cap(p, o + m[:, 0] * .010 + v(0, .050, 0), v(a[0], a[1] + .035, a[2]), .034 * b.fs + .004 * b.fat, .037 * b.fs + .010 * b.fat)
        def shape(p, side): d = b.shoe(p, side, kind); return np.minimum(d, ankle(p, side)) if low else d
        for side, s in SIDES.items():
            def paint(p, n, side=side, s=s):
                q = b.shoe_local(p, side); x, y, z = q.T; z = z * s; c = np.tile(col, (len(p), 1)) * (1 + .05 * grain(p, 41, 60))[:, None]
                if low: an = b.shoe(p, side, kind) > .0035
                if kind == "sandal":
                    c = self.flesh(p, n); strap = (np.abs(x - .055) < .020) | (np.abs(x - .115) < .016) | ((np.abs(y - .085) < .010) & (x < .05)); c = np.where((strap & (y > .02))[:, None], col, c); c = mixc(c, INK, (y > .02) * (np.minimum(np.abs(np.abs(x - .055) - .020), np.abs(np.abs(x - .115) - .016)) < .0018) * .7)
                if toe is not None: c = mixc(c, toe, (x > .118) * (y > sh)); c = mixc(c, INK, (np.abs(x - .118) < .0018) * (y > sh) * .8)
                if accent is not None: c = mixc(c, accent, (np.abs(x - .035 - .25 * (y - .05)) < .013) * (np.abs(n[:, 1]) < .7) * (y > sh))
                hy = sh if kind != "heel" else sh + .055 * ss(.09, -.03, x); m = ss(hy + .001, hy - .001, y); c = mixc(c, sole, m); c = mixc(c, INK, (np.abs(y - hy) < .0020) * .9)
                if kind in ("sneaker", "boot", "clown"):
                    lc = lace if lace is not None else (.60, .58, .55); tp = (n[:, 1] + .6 * n[:, 0] * 0 > .35) & (x > .015) & (x < .110) & (np.abs(z) < .026) & (y > .05); c = mixc(c, lc, tp * (np.abs(((x - .015) / .021) % 1 - .5) < .20)); c = mixc(c, INK, (y > .05) * (np.abs(np.abs(z) - .028) < .0014) * (x > .01) * (x < .112) * (n[:, 1] > .25) * .6)
                if kind == "dress": c = mixc(c, lite(col, 1.9), (n[:, 1] > .72) * (x > .125) * .5); c = mixc(c, INK, (np.abs(x - .105 - .2 * np.abs(z)) < .0018) * (y > sh) * .8)
                if kind in ("heel", "flat"): c = mixc(c, self.skin * .96, (y > hy) * (n[:, 1] > .25) * (x > -.02) * (x < .105) * (np.abs(z) < .034) * 1.)
                if low: c = np.where(an[:, None], sk, c)
                return c
            o, m = b.shoe_frame(side); k = b.fs * (1.7 if kind == "clown" else 1.15); lo, hi = box_of([o - m[:, 0] * .11 * b.fs, o + m[:, 0] * .21 * k, o + v(0, (.25 if kind == "boot" else .19) * b.fs, 0)], .075); lo[1] = -.01
            self.add(Part("shoe" + side, lambda p, side=side: shape(p, side), (lo, hi), .0048, tris, b.w_shoe(side), paint, .9))
    # ------------------------------------------------------------ things
    def prop(self, name, field, box, bone, paint, tris=300, vox=.0036, texel=1.1, keep=40, solid=True):
        """Anything stiff (or a list weight function): glasses, a bag, a crown. `paint` is a colour or f(p, n)."""
        pf = paint if callable(paint) else (lambda p, n, c=np.array(paint, float): np.tile(c, (len(p), 1)))
        return self.add(Part(name, field, box, vox, tris, self.b.w_bone(bone) if isinstance(bone, str) else bone, pf, texel, keep, solid))
    def build(self, out, **k): return build(self.name, self.rig, self.parts, out, finish=self.finish, **k)

def _face_view():
    V = View((-.10, -.18), (.10, .15)); return V
def pmask(x, y, poly, soft=.004):
    """1 inside the polygon, 0 outside, soft edge."""
    from PIL import Image, ImageDraw
    s = 1200; pts = np.array(poly); lo, hi = pts.min(0) - .03, pts.max(0) + .03; w, h = ((hi - lo) * s).astype(int); im = Image.new("L", (int(w), int(h)), 0)
    ImageDraw.Draw(im).polygon([tuple((q - lo) * s) for q in pts], fill=255); a = ndimage.gaussian_filter(np.asarray(im, np.float32) / 255, max(.4, soft * s / 2)); return ndimage.map_coordinates(a, [(y - lo[1]) * s, (x - lo[0]) * s], order=1, mode="constant")
