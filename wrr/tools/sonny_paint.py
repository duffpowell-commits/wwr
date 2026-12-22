"""Paints Sonny's texture: every texel knows where it sits on the body in 3D, so the art is drawn as flat
front / back / side comic drawings (vector lines and shapes) and dropped onto the body from that side."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

SKIN = (.615, .400, .300); SKIN_D = (.44, .255, .19); INK = (.085, .06, .075)
HAIR = (.385, .375, .385); HAIR_D = (.215, .205, .22); STUB = (.515, .375, .305)
COAT = (.590, .575, .560); COAT_D = (.400, .385, .405)
TEE = (.400, .125, .115); TEE_D = (.260, .070, .075); PRINT = (.56, .41, .33)
PANTS = (.150, .135, .150); PANTS_D = (.085, .075, .088)
WRAP = (.610, .560, .455); WRAP_D = (.43, .385, .31)
SHOE = (.095, .088, .098); SOLE = (.20, .19, .20)

class View:
    """A drawing on a plane of the body. Coordinates in metres."""
    S = 2600
    def __init__(self, lo, hi):
        self.lo, self.hi = np.array(lo, float), np.array(hi, float)
        w, h = np.ceil((self.hi - self.lo) * self.S).astype(int)
        self.im = Image.new("RGBA", (int(w), int(h)), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
    def pt(self, p): return tuple((np.array(p, float) - self.lo) * self.S)
    def poly(self, pts, col, a=1.0):
        self.d.polygon([self.pt(p) for p in pts], fill=tuple(int(255 * c) for c in col) + (int(255 * a),))
    def line(self, pts, w=.004, col=INK, taper=True, smooth=True):
        """A brush stroke: swells in the middle, thins at the ends."""
        pts = np.array(pts, float)
        if smooth and len(pts) > 2:
            t = np.linspace(0, 1, len(pts)); u = np.linspace(0, 1, 60)
            k = min(3, len(pts) - 1)
            from scipy.interpolate import make_interp_spline
            pts = make_interp_spline(t, pts, k=k)(u)
        else:
            pts = np.stack([np.interp(np.linspace(0, len(pts) - 1, 60), np.arange(len(pts)), pts[:, i]) for i in (0, 1)], 1)
        c = tuple(int(255 * x) for x in col) + (255,)
        for i, p in enumerate(pts):
            f = np.sin(np.pi * (i + .5) / len(pts)) ** .6 if taper else 1
            r = w * .5 * (.25 + .75 * f)
            a, b = self.pt(p - r), self.pt(p + r)
            self.d.ellipse([a[0], a[1], b[0], b[1]], fill=c)
            if i:
                self.d.line([self.pt(pts[i - 1]), self.pt(p)], fill=c, width=max(1, int(2 * r * self.S)))
    def dot(self, p, r, col=INK):
        a, b = self.pt(np.array(p) - r), self.pt(np.array(p) + r)
        self.d.ellipse([a[0], a[1], b[0], b[1]], fill=tuple(int(255 * x) for x in col) + (255,))
    def oval(self, p, rx, ry, col=INK):
        r = np.array([rx, ry]); a, b = self.pt(np.array(p) - r), self.pt(np.array(p) + r)
        self.d.ellipse([a[0], a[1], b[0], b[1]], fill=tuple(int(255 * x) for x in col) + (255,))
    def sample(self, x, y):
        if not hasattr(self, "arr"):
            a = np.asarray(self.im, np.float32) / 255
            a = a.copy(); a[..., :3] *= a[..., 3:]
            self.arr = np.stack([ndimage.gaussian_filter(a[..., k], .8) for k in range(4)], -1)
        q = [(y - self.lo[1]) * self.S, (x - self.lo[0]) * self.S]
        return np.stack([ndimage.map_coordinates(self.arr[..., k], q, order=1, mode="constant") for k in range(4)], -1)

def over(col, art, mask):
    a = art * mask[:, None]
    return col * (1 - a[:, 3:]) + a[:, :3]

def mixc(col, c, m):
    return col * (1 - m[:, None]) + np.array(c) * m[:, None]

def mirror(pts): return [(-x, y) for x, y in pts]

# ------------------------------------------------------------------ the drawings
def face_front(B):
    y0 = B.HC[1]
    V = View((-.17, y0 - .20), (.17, y0 + .19))
    def P(*a): return [(x, y0 + y) for x, y in a]
    for s in (1, -1):
        def M(*a): return [(s * x, y0 + y) for x, y in a]
        V.poly(M((.0630, -.0040), (.052, .0050), (.034, .0056), (.0215, -.0020), (.034, -.0090), (.052, -.0085)), (.74, .70, .66))
        V.oval((s * .0400, y0 - .0008), .0075, .0086, (.17, .10, .07))
        V.oval((s * .0400, y0 - .0008), .0040, .0048, INK)
        V.dot((s * .0400 + .0028, y0 + .0022), .0017, (.90, .90, .90))
        V.poly(M((.0180, .0000), (.0300, .0046), (.0420, .0050), (.0540, .0042), (.0680, -.0055), (.0670, .0050), (.0540, .0170), (.0340, .0170), (.0200, .0080)), SKIN_D)   # hooded lid
        V.line(M((.0190, .0000), (.030, .0046), (.052, .0040), (.0655, -.0050)), .0056)               # lash line
        V.line(M((.024, -.0060), (.036, -.0104), (.052, -.0098), (.0620, -.0030)), .0026)              # lower lid
        V.line(M((.025, -.0190), (.037, -.0245), (.054, -.0215)), .0030, SKIN_D)                       # bag
        V.poly(M((.0070, .0110), (.030, .0215), (.060, .0330), (.0860, .0260), (.0850, .0340), (.062, .0510), (.030, .0425), (.0095, .0340)), (.115, .100, .110))
        V.line(M((.0480, -.0520), (.0545, -.063), (.0570, -.078), (.0545, -.0960)), .0030, (.27, .14, .12))             # cheek fold
        V.line(M((.0665, -.040), (.0745, -.062), (.0725, -.088)), .0028, SKIN_D)
        V.line(M((.0070, .038), (.0065, .054)), .0032)                                                 # frown lines
        V.poly(M((.012, -.0385), (.024, -.0425), (.027, -.0360), (.018, -.0330)), INK)                 # nostril
        V.line(M((.0420, -.0240), (.0465, -.0330), (.0420, -.0430)), .0026, SKIN_D)                            # nostril wing
        V.line(M((.074, -.010), (.084, -.016)), .0022, SKIN_D); V.line(M((.075, -.005), (.086, -.006)), .0022, SKIN_D)   # crow's feet
    V.line(P((-.044, .069), (-.020, .0725), (.010, .0700), (.040, .0735)), .0028, SKIN_D)
    V.line(P((-.034, .0835), (-.005, .0860), (.030, .0835)), .0024, SKIN_D)
    V.line(P((.0125, .024), (.0190, .010), (.0145, -.006)), .0030)                                       # nose: the crooked bridge
    V.line(P((-.0195, .0135), (-.0040, .0165), (.0130, .0125)), .0020, SKIN_D)
    V.line(P((-.013, -.0500), (0, -.0475), (.013, -.0500)), .0022, SKIN_D)
    V.line(P((-.0430, -.0930), (-.022, -.0830), (0, -.0820), (.022, -.0825), (.0430, -.0930)), .0054)    # the mouth, never impressed
    V.line(P((-.018, -.1025), (0, -.1050), (.018, -.1025)), .0032, SKIN_D)
    V.line(P((.0010, -.128), (0, -.142)), .0028, SKIN_D)                                                  # chin cleft
    V.line(P((-.068, .0260), (-.0580, .0480)), .0042, (.70, .50, .40), taper=False)                        # scar through the brow
    return V

def face_side(B, right):
    y0, z0 = B.HC[1], B.HC[2]
    V = View((z0 - .17, y0 - .20), (z0 + .18, y0 + .19))
    def P(*a): return [(z0 + z, y0 + y) for z, y in a]
    V.line(P((.036, -.034), (.030, -.060), (.018, -.085)), .0028, SKIN_D)
    if right:
        V.line(P((-.028, .020), (-.014, .012), (-.004, .022)), .0034); V.line(P((-.020, -.006), (-.006, -.002), (.004, .006)), .0030)
        V.line(P((-.018, -.022), (-.006, -.014), (.002, -.026)), .0030); V.line(P((-.030, .000), (-.026, -.012)), .0028)
    else:
        V.line(P((-.022, .024), (-.008, .028), (.004, .014), (-.004, -.004), (-.010, -.018)), .0036)
        V.line(P((-.016, .008), (-.006, .002), (-.008, -.010)), .0028)
    return V

def coat_front(B):
    V = View((-.36, .74), (.36, 1.46))
    g = lambda y: np.interp(y, B.GAP_Y, B.GAP_X)
    for s in (1, -1):
        def M(*a): return [(s * x, y) for x, y in a]
        L = B.LAPEL
        V.line(M(L[2], L[3], L[4]), .0042, taper=False, smooth=False)
        V.line(M(L[4], (.150, 1.195), L[5], L[6]), .0042, taper=False)
        V.line(M(L[1], (.150, 1.325), L[2]), .0050, taper=False)
        V.line(M((.092, 1.335), (.118, 1.318), (.150, 1.284)), .0045)                          # collar seam
        for i, y in enumerate((1.185, 1.080, .975, .870)):
            x = g(y) + (.082 if i == 0 else .056)
            V.dot((s * x, y), .0125); V.dot((s * x, y), .0085, (.36, .36, .38)); V.dot((s * x - .002, y + .002), .003, (.62, .62, .64))
        V.poly(M((.205, .985), (.176, .900), (.166, .800), (.188, .880)), COAT_D); V.line(M((.208, .990), (.184, .905), (.168, .800)), .0045)
        V.poly(M((.215, 1.130), (.188, 1.060), (.196, 1.035)), COAT_D); V.line(M((.218, 1.135), (.194, 1.065), (.202, 1.030)), .0042)
        V.line(M((.146, .860), (.138, .800)), .0040)
        V.line(M((.215, 1.215), (.196, 1.180), (.188, 1.140)), .0045)
    # his left chest pocket
    V.line([(.138, 1.178), (.200, 1.182)], .0042, taper=False); V.line([(.138, 1.160), (.200, 1.164)], .0030, taper=False)
    V.line([(.138, 1.178), (.140, 1.098), (.168, 1.084), (.197, 1.102), (.200, 1.182)], .0042, taper=False, smooth=False)
    return V

def coat_back(B):
    V = View((-.36, .74), (.36, 1.46))
    V.line([(-.185, 1.318), (-.09, 1.300), (0, 1.296), (.09, 1.300), (.185, 1.318)], .0045)        # yoke seam
    V.poly([(.080, 1.165), (.005, 1.030), (-.018, .985), (.030, 1.050)], COAT_D); V.line([(.084, 1.172), (.012, 1.040), (-.024, .978)], .0045)
    V.poly([(.150, .985), (.040, .925), (-.040, .915), (.050, .945)], COAT_D); V.line([(.154, .988), (.045, .932), (-.050, .914)], .0045)
    V.poly([(-.170, 1.010), (-.095, .945), (-.080, .940), (-.130, .985)], COAT_D); V.line([(-.174, 1.014), (-.105, .952), (-.072, .938)], .0045)
    V.line([(-.130, .880), (-.142, .800)], .0045); V.line([(.120, .870), (.128, .800)], .0045); V.line([(.010, .850), (.004, .792)], .0038)
    V.line([(.200, 1.190), (.172, 1.130), (.166, 1.085)], .0045); V.line([(-.200, 1.200), (-.176, 1.135), (-.172, 1.090)], .0045)
    return V

def pants_front(B, back=False):
    V = View((-.36, .02), (.36, 1.0))
    if not back:
        V.line([(0, .915), (.004, .850), (-.004, .790)], .0045)
        V.poly([(-.026, .958), (.026, .958), (.026, .926), (-.026, .926)], (.46, .42, .36)); V.poly([(-.015, .950), (.015, .950), (.015, .934), (-.015, .934)], (.12, .11, .12))
    for side, s in B.SIDES.items():
        h, k, f = B.leg_axis(side)
        def at(t, w):   # t: 0 hip .. 1 knee .. 2 ankle, w: across the leg
            q = h + (k - h) * t if t < 1 else k + (f - k) * (t - 1)
            return (q[0] + s * w, q[1])
        V.line([at(.15, .0), at(.5, .004), at(.88, .000)], .0032, PANTS_D)                      # the crease
        V.line([at(1.15, .0), at(1.4, .002), at(1.7, .0)], .0032, PANTS_D)
        for a, b, c in (((.02, -.085), (.12, -.030), (.24, .020)), ((.86, -.070), (.95, -.020), (1.02, .030)), ((1.02, .072), (1.08, .030), (1.13, -.010)),
                        ((1.62, .075), (1.70, .020), (1.76, -.030)), ((1.78, -.075), (1.86, -.020), (1.92, .035))):
            V.line([at(*a), at(*b), at(*c)], .0070, PANTS_D)
    return V

# ------------------------------------------------------------------ per part colour
def paint_head(B, p, n):
    x, y, z = (p - B.HC).T
    col = np.tile(np.array(SKIN), (len(p), 1))
    front = np.clip((n[:, 2] - .10) / .12, 0, 1) * (z > .0)
    # five o'clock shadow
    jaw = B.ss(-.040, -.052, y + .35 * np.abs(x) - .28 * (z < .06) * (.06 - z) * 0) * B.ss(-.165, -.140, y) * B.ss(.0, .02, z)
    side = B.ss(-.030, -.050, y) * B.ss(-.15, -.13, y) * B.ss(-.035, -.02, z) * (z <= .06)
    lips = (np.abs(x) < .034) & (y > -.098) & (y < -.070) & (z > .09)
    st = np.maximum(jaw, side) * (~lips)
    col = mixc(col, STUB, st * .85)
    from scipy.spatial import cKDTree
    def hairs(mask, count, seed, r, stretch, down):
        """Short pen strokes scattered over the skin, lying along `down`."""
        ids = np.flatnonzero(mask)
        if not len(ids): return np.zeros(len(p), bool)
        c = p[np.random.default_rng(seed).choice(ids, min(count, len(ids)), replace=False)]
        d = B.unit(np.array(down, float))
        def sq(a):   # squash space along the stroke
            t = a @ d
            return a - (t * (1 - 1 / stretch))[:, None] * d
        dist, _ = cKDTree(sq(c)).query(sq(p))
        return dist < r
    col = mixc(col, (.30, .215, .19), (st > .7) * hairs(st > .7, 420, 3, .00095, 2.2, (0, -1, .1)) * .75)
    col = mixc(col, (.52, .29, .235), lips * .55)
    col = mixc(col, (.70, .40, .30), np.exp(-(x ** 2 + (y + .028) ** 2) / .0004) * (z > .10) * .5)      # nose, a few rounds pinker
    h = B.hair_edge(p)
    ear = np.clip((B.skull(p) - .0045) / .002, 0, 1) * (np.abs(x) > .09) * (np.abs(y) < .060)
    hair = B.ss(-.0012, .0012, h) * (1 - ear) * (p[:, 1] > B.HC[1] - .10)
    col = mixc(col, HAIR, hair)
    col = mixc(col, HAIR_D, (hair > .9) * hairs(hair > .9, 1500, 5, .00125, 2.6, (0, -.75, -.65)) * .8)
    edge = np.exp(-(h / .0024) ** 2) * (hair > .02)
    col = mixc(col, HAIR_D, edge * .7)
    col = mixc(col, (.665, .350, .275), (ear * (x < 0)) * .8)
    col = over(col, B_ART["face"].sample(p[:, 0], p[:, 1]), front)
    for k, s in (("sideL", 1), ("sideR", -1)):
        m = np.clip((n[:, 0] * s - .25) / .2, 0, 1) * (x * s > .05)
        col = over(col, B_ART[k].sample(p[:, 2], p[:, 1]), m)
    return col

def paint_coat(B, p, n):
    col = np.tile(np.array(COAT), (len(p), 1))
    f = np.clip((n[:, 2] - .34) / .12, 0, 1)
    b = np.clip((-n[:, 2] - .30) / .12, 0, 1)
    body = B.torso(p) < .062
    col = over(col, B_ART["coatF"].sample(p[:, 0], p[:, 1]), f * body)
    col = over(col, B_ART["coatB"].sample(p[:, 0], p[:, 1]), b * body)
    for side, s in B.SIDES.items():
        a, e, d, l = B.arm_line(side)
        q = p - a
        t = q @ d / l
        rad = np.linalg.norm(q - (t * l)[:, None] * d, axis=1)
        near = (rad < .118) & (p[:, 0] * s > .15)
        ang = np.arctan2(q[:, 2], q @ B.unit(np.cross(d, B.v(0, 0, 1))))
        cuffm = near & (t > .60)
        for c, w in ((.615, .010), (.742, .010)):
            ln = np.abs(t - c - .008 * np.sin(ang * 2 + c * 9)) < w
            col = mixc(col, INK, (cuffm & ln & (rad > .078)) * .92)
        col = mixc(col, COAT_D, (cuffm & (np.abs(t - .775) < .018)) * .9)
        inner = near & (t > .86) & (n @ d > .55)
        col = mixc(col, (.26, .22, .23), inner * 1.0)
        # sleeve folds: strokes that wrap part-way round the arm
        for t0, a0, w0, sl in ((.50, 1.1, .7, .05), (.42, -1.4, .8, -.06), (.52, 2.7, .6, .05), (.30, .2, .55, .07), (.55, -.4, .6, -.04)):
            da = np.angle(np.exp(1j * (ang - a0)))
            c = t0 + sl * da
            th = .012 * np.clip(1 - np.abs(da) / w0, 0, 1) ** .6
            col = mixc(col, COAT_D, (near & (t - c > 0) & (t - c < th * 3.2) & (np.abs(da) < w0)) * .9)
            col = mixc(col, INK, (near & (np.abs(t - c) < th) & (np.abs(da) < w0)) * .92)
        seam = np.abs(B.torso(p) - B.cap(p, a, e, .088, .08) - .012)
        up = (p[:, 0] * s > .12) & (p[:, 1] > 1.12) & (t < .35)
        col = mixc(col, INK, up * B.ss(.0045, .0030, seam) * .85)
    # edges: hem and the open front
    g = B.gap(p)
    col = mixc(col, COAT_D, ((g < .002) & (n[:, 2] < .35) & (p[:, 2] > 0) & (np.abs(p[:, 0]) < .13)) * .85)
    hem = B.HEM + .012 * np.cos(p[:, 0] * 9)
    col = mixc(col, COAT_D, (np.abs(p[:, 1] - hem - .022) < .0022) * .9)
    col = mixc(col, (.24, .21, .23), (n[:, 1] < -.6) * (p[:, 1] < B.HEM + .02))
    return col

def paint_tee(B, p, n):
    col = np.tile(np.array(TEE), (len(p), 1))
    x, y = p[:, 0], p[:, 1]
    # the old gym print: a big worn 9 in a ring
    V = B_ART["print"]
    a = V.sample(x, y)
    q = np.floor(p * 300)
    nz = np.sin(x * 410 + 3 * np.sin(y * 170)) * np.sin(y * 330 + 2 * np.sin(x * 220)) + .6 * np.sin(x * 97 + y * 151)
    a = a * (nz > -.55)[:, None]
    col = over(col, a, np.ones(len(p)) * .85)
    nl = 1.318 - .045 * B.ss(.09, 0, np.abs(x))
    col = mixc(col, TEE_D, (y > nl - .014) * 1.0)
    for pts, w in ((((-.055, 1.02), (-.02, 1.005), (.02, 1.012)), .004), (((.06, .985), (.03, .97), (-.005, .968)), .004), (((.058, 1.075), (.04, 1.05)), .004)):
        d = seg_dist(x, y, pts); col = mixc(col, TEE_D, (d < w) * 1.0)
    return col

def seg_dist(x, y, pts):
    out = np.full(len(x), 9.0)
    q = np.stack([x, y], 1)
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = np.array(a), np.array(b)
        t = np.clip((q - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        out = np.minimum(out, np.linalg.norm(q - a - t[:, None] * (b - a), axis=1))
    return out

def paint_pants(B, p, n):
    col = np.tile(np.array(PANTS), (len(p), 1))
    f = np.clip((n[:, 2] - .12) / .15, 0, 1); b = np.clip((-n[:, 2] - .12) / .15, 0, 1)
    belt = (p[:, 1] > .919) & (p[:, 1] < .965)
    col = mixc(col, (.055, .045, .05), belt * 1.0)
    col = over(col, B_ART["pantsF"].sample(p[:, 0], p[:, 1]), f)
    col = over(col, B_ART["pantsB"].sample(p[:, 0], p[:, 1]), b)
    col = mixc(col, (.05, .04, .05), (n[:, 1] < -.7) * (p[:, 1] < .2))
    return col

def paint_arm(side):
    def f(B, p, n):
        col = np.tile(np.array(SKIN), (len(p), 1))
        e, w = B.J[side + "ForeArm"], B.J[side + "Hand"]
        d = B.unit(w - e); l = np.linalg.norm(w - e)
        _, h, t, nn = B.hand_frame(side)
        q = p - e
        s = q @ d / l
        ax = B.unit(np.cross(d, B.v(0, 0, 1)))
        ang = np.arctan2(q[:, 2], q @ ax)
        wr = B.wrapped(p, side) > .5
        # forearm: muscle line and a scatter of hair strokes on the outside
        out = (n[:, 0] * B.SIDES[side] > -.1) & ~wr & (s > .10) & (s < .80)
        for i in range(60):
            r = np.random.default_rng(i + 5)
            s0, a0 = r.uniform(.12, .66), r.uniform(-np.pi, np.pi)
            da = np.angle(np.exp(1j * (ang - a0 - (s - s0) * .9)))
            col = mixc(col, (.33, .20, .155), (out & (np.abs(da) < .016) & (s > s0) & (s < s0 + .085)) * .8)
        c = p - w
        u, k, m = c @ h / B.HS, c @ t / B.HS, c @ nn / B.HS
        col = mixc(col, (.70, .40, .31), (~wr & (u > .088) & (u < .108) & (m < .004)) * .55)        # knuckles
        for off in (.0232, .0003, -.0221):    # lines between fingers
            col = mixc(col, SKIN_D, (~wr & (u > .098) & (np.abs(k - off) < .0016)) * 1.0)
        col = mixc(col, WRAP, wr * 1.0)
        turn = (c @ (h + .42 * t))
        cross = (c @ (h - .75 * t))
        l1 = np.abs(((turn / .0215) % 1) - .5) * .0215
        l2 = np.abs(((cross / .044) % 1) - .5) * .044
        onhand = u > .018
        col = mixc(col, WRAP_D, (wr & (((turn / .0215) % 1) > .5) & (((turn / .0215) % 1) < .72)) * .8)
        col = mixc(col, INK, (wr & (l1 < .0012)) * .85)
        col = mixc(col, INK, (wr & onhand & (l2 < .0012)) * .85)
        edge = np.abs(B.wrapped(p, side) - .5) < .30
        col = mixc(col, INK, edge * .85)
        # nails
        return col
    return f

def paint_shoe(side):
    def f(B, p, n):
        o, m = B.shoe_frame(side)
        q = (p - o) @ m
        col = np.tile(np.array(SHOE), (len(p), 1))
        col = mixc(col, SOLE, (q[:, 1] < .024) * 1.0)
        col = mixc(col, INK, (np.abs(q[:, 1] - .025) < .0022) * 1.0)
        col = mixc(col, (.05, .045, .05), (np.abs(q[:, 0] - .100 - .25 * np.abs(q[:, 2])) < .0022) * (q[:, 1] > .025))
        col = mixc(col, (.16, .15, .165), (n[:, 1] > .6) * (q[:, 0] > .12) * .8)
        return col
    return f

B_ART = {}
def draw_all(B):
    B_ART["face"] = face_front(B)
    B_ART["sideL"], B_ART["sideR"] = face_side(B, False), face_side(B, True)
    B_ART["coatF"], B_ART["coatB"] = coat_front(B), coat_back(B)
    B_ART["pantsF"], B_ART["pantsB"] = pants_front(B), pants_front(B, True)
    V = View((-.13, .92), (.13, 1.34))
    c = np.array([0, 1.165])
    th = np.linspace(0, 2 * np.pi, 40)
    ring = np.stack([np.cos(th) * .060, np.sin(th) * .060], 1) + c
    V.line(ring, .0075, PRINT, taper=False)
    t9 = np.linspace(-.3, 2 * np.pi - .3, 30)
    V.line(np.stack([np.cos(t9) * .0185, np.sin(t9) * .0185 + .013], 1) + c, .0125, PRINT, taper=False)
    V.line(np.array([(.0190, .012), (.0185, -.006), (.010, -.024), (-.010, -.033)]) + c, .0125, PRINT, taper=False)
    B_ART["print"] = V

def texture(V, N, U, F, PID, names, size, B):
    draw_all(B)
    # rasterise: which triangle and where, per texel
    pos = np.zeros((size, size, 3), np.float32); nor = np.zeros((size, size, 3), np.float32)
    pid = np.full((size, size), -1, np.int16)
    uv = U * size
    for t in F:
        a, b, c = uv[t]
        lo = np.floor(np.minimum(np.minimum(a, b), c) - .5).astype(int); hi = np.ceil(np.maximum(np.maximum(a, b), c) + .5).astype(int)
        lo = np.maximum(lo, 0); hi = np.minimum(hi, size)
        if (hi <= lo).any(): continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9: continue
        w0 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / den
        w1 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / den
        w2 = 1 - w0 - w1
        eps = -.02
        m = (w0 >= eps) & (w1 >= eps) & (w2 >= eps)
        if not m.any(): continue
        iy, ix = Y[m].astype(int), X[m].astype(int)
        ww = np.stack([w0[m], w1[m], w2[m]], 1)
        pos[iy, ix] = ww @ V[t]; nor[iy, ix] = ww @ N[t]; pid[iy, ix] = PID[t[0]]
    B.log("texels", int((pid >= 0).sum()), "of", size * size)
    out = np.zeros((size, size, 3), np.float32)
    fn = {"head": paint_head, "jacket": paint_coat, "tee": paint_tee, "trousers": paint_pants}
    for s in B.SIDES:
        fn["arm" + s], fn["shoe" + s] = paint_arm(s), paint_shoe(s)
    for k, name in enumerate(names):
        m = pid == k
        p, n = pos[m].astype(float), nor[m].astype(float)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        col = fn[name](B, p, n)
        # contact shadow, drawn as one flat darker tone: under the jaw, the hem, the cuffs, the armpits
        h1, h2 = .022, .050
        occ = np.maximum(1 - np.clip(B.eval_sdf(B.everything, p + n * h1) / h1, 0, 1), .9 * (1 - np.clip(B.eval_sdf(B.everything, p + n * h2) / h2, 0, 1)))
        sh = B.ss(.50, .58, occ)
        cool = np.array([.66, .62, .70])
        col = col * (1 - sh[:, None] * (1 - cool))
        out[m] = col
    mask = pid >= 0
    idx = ndimage.distance_transform_edt(~mask, return_distances=False, return_indices=True)
    out = out[idx[0], idx[1]]
    B.log("painted")
    # colours above are linear-looking picks in sRGB already
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))
