"""Things people wear and carry: glasses, hats, hoods, ties, straps, aprons, bags. All in the head's own space or laid on the torso."""
from person import *

def _head_part(P, name, f_l, lo, hi, paint, tris=360, vox=.0036, texel=1.3, keep=40, solid=True, extra=None):
    """A stiff thing on the head; f_l takes head-space points. paint = colour or f(q, n) in head space."""
    h = P.h; pf = (lambda p, n: paint(h.loc(p), n)) if callable(paint) else paint
    lo, hi = h.world(v(*lo)), h.world(v(*hi)); return P.prop(name, lambda p: f_l(h.loc(p)) * h.s, (lo, hi), "Head", pf, tris, vox, texel, keep, solid)

def glasses(P, col=(.10, .08, .10), kind="round", lens=None, size=1., y=.002, up=0., tris=420, thick=.0030):
    """kind: round, square, cat, aviator, wrap. lens = colour for sunglasses. up > 0 pushes them onto the hair."""
    w = P.h.P["w"]; X = .0335 * max(1, w * .96); rx, ry = {"round": (.0215, .0200), "square": (.0235, .0165), "cat": (.0240, .0170), "aviator": (.0245, .0215), "wrap": (.0300, .0145), "half": (.0215, .0115)}[kind]; rx, ry = rx * size, ry * size
    p4 = {"round": 2., "square": 4.5, "cat": 3., "aviator": 2.6, "wrap": 3.4, "half": 3.}[kind]; T = rot(x=-62 * up) if up else None
    def f(q):
        if T is not None: q = (q - v(0, .012, 0)) @ T
        m = np.stack([np.abs(q[:, 0]), q[:, 1] - y, q[:, 2]], 1); u = m[:, 0] - X; yy = m[:, 1] - (.35 * np.maximum(u, 0) if kind == "cat" else 0) + (.12 * u if kind == "aviator" else 0) * -1
        z = m[:, 2] - (.1075 - .28 * np.maximum(u + .012, 0) ** 1.0 - .02 * (kind == "wrap") * 0); k = (np.abs(u / rx) ** p4 + np.abs(yy / ry) ** p4) ** (1 / p4); rho = (k - 1) * min(rx, ry) * 1.05
        rim = np.hypot(rho, z) - thick; d = rim
        if lens is not None: d = np.minimum(d, np.maximum(rho, np.abs(z) - .0016))
        d = np.minimum(d, cap(m, v(0, .0045, .1115), v(X - rx + .002, .0025, .1085), thick * .9))
        return np.minimum(d, cap(m, v(X + rx - .001, .004, .1025 - .28 * rx), v(.087 * w + .003, .004, -.010), thick * .85))
    def paint(q, n):
        c = np.tile(np.array(col, float), (len(q), 1))
        if lens is not None:
            if T is not None: q = (q - v(0, .012, 0)) @ T
            u = np.abs(q[:, 0]) - X; yy = q[:, 1] - y - (.35 * np.maximum(u, 0) if kind == "cat" else 0); k = (np.abs(u / rx) ** p4 + np.abs(yy / ry) ** p4) ** (1 / p4); m = ss(.93, .88, k) * (q[:, 2] > .06 if not up else 1.); c = mixc(c, lens, m); c = mixc(c, lite(lens, 2.2), m * ss(.0035, .0015, np.abs(u + yy * .8 + .004)) * .75)
        return c
    hi = .125 if not up else .13; return _head_part(P, "glasses", f, (-.13, -.05, -.05 if not up else -.03), (.13, .05 if not up else .19, hi + .01), paint, tris, .0026, 1.5, 30)

# ------------------------------------------------------------------ hats
def _crown(P, lift, line, k=.012):
    h = P.h
    def f(q): return smax(h.skull_l(q) - lift, line(q), k)
    return f
def ballcap(P, col, brim=None, logo=None, back=False, mesh=None, y=.050, tris=620, visor=False, lift=.020):
    brim = col if brim is None else brim; sg = -1. if back else 1.
    line = lambda q: y - .10 * q[:, 2] * sg * .35 - q[:, 1]
    cr = _crown(P, lift, line)
    def f(q):
        d = cr(q)
        if visor: d = np.maximum(d, q[:, 1] - y - .038 - .02 * (q[:, 2] > .05))
        x, z = q[:, 0], q[:, 2] * sg; r = np.hypot(x / 1.0, (z - .058) / 1.18); bz = y - .006 - .32 * np.maximum(z - .085, 0) - 3.2 * x * x
        e = np.stack([r - .074, np.abs(q[:, 1] - bz) - .0035, .050 - z], 1) + .003; b = np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - .003
        d = smin(d, b, .006)
        return d if visor else np.minimum(d, ell(q, v(0, .1555 * 1 + lift - .018, -.022), (.008, .005, .008)))
    def paint(q, n):
        c = np.tile(np.array(col, float), (len(q), 1)); z = q[:, 2] * sg; a = np.arctan2(q[:, 0], q[:, 2] + .02); br = (z > .082) & (q[:, 1] < y + .012) | (n[:, 1] < -.5)
        if mesh is not None: m = (z < .030) * 1.; c = mixc(c, mesh, m); c = mixc(c, shade(mesh, .6), m * (np.sin(q[:, 1] * 900) * np.sin(a * 60) > .35) * .7)
        c = mixc(c, INK, (~br) * ss(.0016, .0008, np.abs(angdiff(a * 3, np.pi * 0)) / 3 * .09) * .45 * (z < .03) if True else 0); c = mixc(c, brim, br * 1.); c = mixc(c, INK, (np.abs(q[:, 1] - y - .006) < .0014) * (~br) * .6)
        if back: c = mixc(c, INK, ss(.030, .028, np.hypot(q[:, 0], (q[:, 1] - y - .002) * 1.15)) * (q[:, 2] > 0) * 1.)
        if logo is not None: c = over(c, logo.sample(q[:, 0], q[:, 1]), np.clip((n[:, 2] * sg - .2) / .2, 0, 1) * (~br))
        return c
    return _head_part(P, "cap", f, (-.125, .0, -.16 if not back else -.21), (.125, .195, .165), paint, tris, .0040, 1.2)
def bucket(P, col, y=.045, flare=.045, tris=520, band=None):
    def f(q):
        d = smax(P.h.skull_l(q) - .020, y - q[:, 1], .01); d = smax(d, q[:, 1] - .150, .02); r = np.hypot(q[:, 0], (q[:, 2] + .012) * .86); t = np.clip((y + .012 - q[:, 1]) / .052, 0, 1); b = np.maximum(np.abs(r - .098 - flare * t) - .0045, np.maximum(y - .040 - q[:, 1], q[:, 1] - y - .014)); return smin(d, b * .8, .012)
    def paint(q, n): c = np.tile(np.array(col, float), (len(q), 1)); c = mixc(c, band if band is not None else shade(col, .8), (np.abs(q[:, 1] - y - .018) < .010) * 1.); c = mixc(c, INK, (np.abs(np.abs(q[:, 1] - y - .018) - .010) < .0012) * .6); return mixc(c, INK, (np.abs(q[:, 1] - y + .012) < .0012) * .4 + (np.abs(q[:, 1] - y + .024) < .0012) * .4)
    return _head_part(P, "hat", f, (-.17, -.01, -.19), (.17, .19, .17), paint, tris, .0042, 1.1)
def brimhat(P, col, band=(.08, .06, .07), y=.055, tall=.085, brim=.060, dent=1., curl=.012, tris=700, tilt=0.):
    """Fedora / bowler / cowboy by numbers."""
    T = rot(x=-tilt)
    def f(q):
        q = (q - v(0, y, 0)) @ T + v(0, y, 0); r = np.hypot(q[:, 0], (q[:, 2] + .014) * .88); t = np.clip((q[:, 1] - y) / tall, 0, 1); d = np.maximum(r - .097 + .018 * t ** 2, np.maximum(q[:, 1] - y - tall, y - q[:, 1])); d = smax(d, r - .097 + .018 * t ** 2, .02); d = smax(d, -(ell(q, v(0, y + tall + .012, -.012), (.022, .028, .075))) if dent else d - 9, .012)
        b = np.stack([r - .097 - brim, np.abs(q[:, 1] - y - .004 - curl * ss(.0, brim, r - .097) * np.abs(q[:, 0]) / .12 + curl * .6 * ss(0, brim, r - .097) * (q[:, 2] > 0)) - .0040], 1) + .003; b = np.linalg.norm(np.maximum(b, 0), axis=1) + np.minimum(b.max(1), 0) - .003; return smin(d, b, .010)
    def paint(q, n): q = (q - v(0, y, 0)) @ T + v(0, y, 0); r = np.hypot(q[:, 0], (q[:, 2] + .014) * .88); c = np.tile(np.array(col, float), (len(q), 1)) * (1 + .05 * grain(q * 1., 7, 90))[:, None]; m = (q[:, 1] > y + .008) & (q[:, 1] < y + .030) & (r < .112); c = mixc(c, band, m * 1.); return mixc(c, INK, (np.abs(q[:, 1] - y - .030) < .0014) * (r < .112) * .7)
    X = .10 + brim + .02; return _head_part(P, "hat", f, (-X, y - .05, -X - .03), (X, y + tall + .04, X), paint, tris, .0044, 1.1)
def beanie(P, col, y=.040, tris=520, fold=.030, pom=None, slouch=0.):
    def f(q):
        q2 = q - v(0, 0, -.35 * slouch) * np.clip((q[:, 1] - .08) / .08, 0, 1)[:, None]; d = smax(P.h.skull_l(q2) - .015 - .010 * slouch, y - q[:, 1] + .12 * q[:, 2], .006); d = np.minimum(d, np.maximum(np.maximum(P.h.skull_l(q) - .022, y - q[:, 1] + .12 * q[:, 2]), q[:, 1] - .12 * q[:, 2] - y - fold)); d = smin(d, d, .004)
        if pom is not None: d = np.minimum(d, np.linalg.norm(q - v(0, .175, -.03), axis=1) - .026 - .003 * np.sin(q[:, 0] * 300) * np.sin(q[:, 1] * 300))
        return d
    def paint(q, n): a = np.arctan2(q[:, 0], q[:, 2] + .02); c = np.tile(np.array(col, float), (len(q), 1)); c = mixc(c, shade(col, .55), ss(.3, .9, np.sin(a * 46)) * .7); e = q[:, 1] - .12 * q[:, 2] - y - fold; c = mixc(c, INK, (np.abs(e) < .0018) * .8); return c if pom is None else mixc(c, pom, (q[:, 1] > .152) * 1.)
    return _head_part(P, "hat", f, (-.125, -.01, -.17), (.125, .21, .14), paint, tris, .0040, 1.2)
def cone(P, col, spots=None, h=.13, r=.042, at=(0, .135, -.01), tilt=(-8, 0, 12), pom=(.62, .52, .15), tris=260):
    T = rot(*tilt); o = v(*at)
    def f(q): u = (q - o) @ T; rr = np.hypot(u[:, 0], u[:, 2]); t = np.clip(u[:, 1] / h, 0, 1); d = np.maximum((rr - r * (1 - t) - .002) * .94, np.maximum(-u[:, 1], u[:, 1] - h)); return np.minimum(d, np.linalg.norm(u - v(0, h, 0), axis=1) - .014)
    def paint(q, n):
        u = (q - o) @ T; a = np.arctan2(u[:, 0], u[:, 2]); c = np.tile(np.array(col, float), (len(q), 1)); st = (np.sin(a * 1 + u[:, 1] * 95) > .45); c = np.where(st[:, None], np.array(spots if spots is not None else WHITE), c); return mixc(c, pom, (u[:, 1] > h - .013) * 1.)
    return _head_part(P, "hat", f, (at[0] - .10, at[1] - .02, at[2] - .10), (at[0] + .10, at[1] + h + .04, at[2] + .10), paint, tris, .0036, 1.2)
def toque(P, col=WHITE, h=.13, y=.060, puff=.022, tris=560):
    def f(q):
        r = np.hypot(q[:, 0], (q[:, 2] + .012) * .90); a = np.arctan2(q[:, 0], q[:, 2] + .012); t = (q[:, 1] - y) / h; band = np.maximum(np.abs(r - .096) - .006, np.maximum(y - .004 - q[:, 1], q[:, 1] - y - .042)); band = np.maximum(r - .101, np.maximum(y - .004 - q[:, 1], q[:, 1] - y - .042))
        top = ell(q, v(0, y + .042 + h * .42, -.014), (.098 + puff, h * .50, .108 + puff)) - .004 * np.sin(a * 11) * ss(.9, .3, t); return smin(band, top, .010)
    def paint(q, n): a = np.arctan2(q[:, 0], q[:, 2] + .012); c = np.tile(np.array(col, float), (len(q), 1)); m = q[:, 1] > y + .045; c = mixc(c, shade(col, .6), m * ss(.55, .95, -np.sin(a * 11)) * .8); return mixc(c, INK, (np.abs(q[:, 1] - y - .044) < .0016) * .8)
    return _head_part(P, "hat", f, (-.14, y - .02, -.17), (.14, y + h + .08, .14), paint, tris, .0044, 1.1)
def hairnet(P, col=(.55, .53, .52), y=.040, tris=420, lift=.016, puff=.012, band=None):
    f = lambda q: smax(P.h.skull_l(q) - lift - puff * ss(.05, .12, q[:, 1]) - .003 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 13) * ss(.09, .05, q[:, 1]), y - .25 * (.05 - q[:, 2]) * 0 - q[:, 1] + .30 * q[:, 2], .006)
    def paint(q, n): a = np.arctan2(q[:, 0], q[:, 2] + .02); c = np.tile(np.array(col, float), (len(q), 1)); g = np.minimum(np.abs((a * 7 + q[:, 1] * 70) % 1 - .5), np.abs((a * 7 - q[:, 1] * 70) % 1 - .5)); c = mixc(c, shade(col, .45), (g < .07) * .8); return mixc(c, band if band is not None else shade(col, .7), (q[:, 1] - .30 * q[:, 2] < y + .009) * 1.)
    return _head_part(P, "hat", f, (-.125, -.02, -.17), (.125, .19, .13), paint, tris, .0040, 1.2)
def headband(P, col, y=.058, h=.022, tris=300): return _head_part(P, "band", lambda q: np.maximum(P.h.skull_l(q) - .013, np.abs(q[:, 1] - y + .10 * q[:, 2]) - h / 2), (-.11, .0, -.16), (.11, .11, .125), col, tris, .0036, 1.2)
def bandana(P, col, y=.045, tris=520, spots=True):
    def f(q): d = smax(P.h.skull_l(q) - .014, y - q[:, 1] + .15 * q[:, 2], .006); return np.minimum(np.minimum(smin(d, ell(q, v(.012, .030, -.135), (.020, .016, .016)), .008), cap(q, v(.012, .030, -.138), v(.035, -.045, -.150), .010, .004)), cap(q, v(.012, .030, -.138), v(-.020, -.055, -.150), .010, .004))
    def paint(q, n): c = np.tile(np.array(col, float), (len(q), 1)); g = v(.021, .021, .021); u = (q / g) % 1 - .5; c = mixc(c, WHITE, (np.linalg.norm(u, axis=1) < .24) * .9 * spots); return mixc(c, INK, (np.abs(q[:, 1] - .15 * q[:, 2] - y - .008) < .0014) * .5)
    return _head_part(P, "hat", f, (-.12, -.07, -.18), (.12, .17, .13), paint, tris, .0038, 1.2)
def hood(P, col, lining=None, tris=1100, open=(.066, .098), lift=.026, peak=.018):
    """A hood worn up; pair it with a top of the same colour."""
    b, h = P.b, P.h; ny = b.J["neck"][1]; lin = shade(col, .4) if lining is None else lining
    def shell(p):
        q = h.loc(p); d = (h.skull_l(q) - lift - peak * np.exp(-((q[:, 1] - .10) / .05) ** 2 - ((q[:, 2] + .09) / .06) ** 2)) * h.s
        n = cap(p, v(0, ny - .035, float(b.axis_z(ny)) - .004), b.J["Head"] + v(0, .06, .0), .118, .098); return smin(d, n, .05)
    def face(p): q = h.loc(p); k = np.hypot(q[:, 0] / open[0], (q[:, 1] + .012) / open[1]); return np.maximum((k - 1) * open[0], .028 - q[:, 2])
    def f(p):
        d = shell(p); fc = face(p); d = d - .0055 * np.exp(-((fc - .006) / .007) ** 2) * (h.loc(p)[:, 2] > .02); inner = np.minimum(h.skull_l(h.loc(p)) * h.s - .004, 9); d = smax(d, -fc, .006); d = np.maximum(d, -np.minimum(np.maximum(h.skull_l(h.loc(p)) * h.s - .012, -(p[:, 1] - ny - .06)), 9)); return np.maximum(d, ny - .04 - p[:, 1])
    def paint(p, n):
        q = h.loc(p); fc = face(p); c = np.tile(np.array(col, float), (len(p), 1)) * (1 + .05 * grain(p, 3, 60))[:, None]; c = mixc(c, lin, (fc < .002) * 1.); c = mixc(c, INK, (np.abs(fc - .013) < .0015) * (q[:, 2] > .02) * .8); c = mixc(c, INK, (np.abs(q[:, 0]) < .0013) * (q[:, 2] < .05) * .6)
        for y0, sl in ((-.06, .5), (.02, .8), (.07, -.5)): c = mixc(c, shade(col, .6), (np.abs(q[:, 1] - y0 - sl * (q[:, 2] + .05) - 2 * (q[:, 2] + .05) ** 2) < .0035) * (q[:, 2] < .03) * (np.abs(n[:, 0]) > .4) * .7)
        return c
    c = h.c; return P.add(Part("hood", f, ((-.17, ny - .06, c[2] - .24), (.17, c[1] + .22, c[2] + .17)), .0046, tris, b.w_head, paint, 1.0))
def hood_down(P, col, tris=420, r=.040):
    b = P.b; ny = b.J["neck"][1]; cz = float(b.axis_z(ny))
    def f(p):
        q = p - v(0, ny + .012, cz - .010); a = np.abs(np.arctan2(q[:, 0], -q[:, 2])); R = .088 + .018 * np.cos(a); y = q[:, 1] + .030 * np.cos(a) - .020 * ss(1.2, 2.6, a) * -1; rr = r * (.45 + .55 * ss(2.7, .6, a)); return np.maximum(np.hypot(np.hypot(q[:, 0], q[:, 2]) - R, y * .85) - rr, a - 2.62) * .9
    def paint(p, n): c = np.tile(np.array(col, float), (len(p), 1)); return mixc(c, shade(col, .45), (n[:, 1] > .55) * (np.hypot(p[:, 0], p[:, 2] - cz + .01) < .092) * .9)
    return P.add(Part("hood", f, ((-.20, ny - .11, cz - .22), (.20, ny + .10, cz + .15)), .0050, tris, lambda p: b.table(["Spine"], [np.ones(len(p))]), paint, .9))

# ------------------------------------------------------------------ on the body
def overlay(P, name, mask, off=.012, thick=.004, paint=(.5, .1, .1), tris=300, side="front", vox=.0036, box=None, arms=False, texel=1.1, legs=True):
    """Cloth lying on the torso wherever mask(p) < 0 (metres to its edge): ties, straps, sashes, apron bibs."""
    b = P.b; pf = paint if callable(paint) else (lambda p, n, c=np.array(paint, float): np.tile(c, (len(p), 1)))
    def f(p):
        t = b.torso(p) - off; d = np.maximum(np.abs(t - thick / 2) - thick / 2, mask(p)); z = p[:, 2] - b.axis_z(p[:, 1])
        return d if side == "all" else np.maximum(d, -z if side == "front" else z)
    if box is None: Z = max(b.f.max(), b.b.max()) + off + .06; box = ((-.24 - b.fat * .06, P.crotch - .10, -.05 - Z), (.24 + b.fat * .06, P.neck_y + .06, Z))
    return P.add(Part(name, f, box, vox, tris, lambda p: b.w_trunk(p, arms=arms, legs=legs), pf, texel, keep=60))
def polymask(pts, sym=False):
    """Signed distance (metres) to a flat polygon seen from the front."""
    pts = np.array(pts, float)
    def f(p):
        x = np.abs(p[:, 0]) if sym else p[:, 0]; q = np.stack([x, p[:, 1]], 1); d = np.full(len(p), 9.); ins = np.zeros(len(p), bool)
        for a, c in zip(pts, np.roll(pts, -1, 0)):
            e = c - a; w = q - a; t = np.clip(w @ e / (e @ e), 0, 1); d = np.minimum(d, np.linalg.norm(w - t[:, None] * e, axis=1)); cr = (a[1] > q[:, 1]) != (c[1] > q[:, 1]); ins ^= cr & (q[:, 0] < (c[0] - a[0]) * (q[:, 1] - a[1]) / (c[1] - a[1] + 1e-12) + a[0])
        return np.where(ins, -d, d)
    return f
def tie(P, col, stripe=None, length=None, w=.030, off=.014, loose=0., tris=260, pattern=None):
    y0 = P.neck_y + .004 - loose; y1 = P.waist + .01 if length is None else y0 - length; k = .020
    m = polymask([(-k, y0), (k, y0), (.012, y0 - .038), (w, y1 + .035), (0, y1), (-w, y1 + .035), (-.012, y0 - .038)])
    def paint(p, n):
        c = np.tile(np.array(col, float), (len(p), 1))
        if stripe is not None: c = mixc(c, stripe, (((p[:, 1] + p[:, 0] * .8) / .030) % 1 < .30) * 1.)
        if pattern: c = pattern(p, c)
        c = mixc(c, INK, (np.abs(p[:, 1] - y0 + .038) < .0018) * .9); return mixc(c, shade(col, .55), (p[:, 1] < y0 - .038) * (p[:, 1] > y0 - .050) * .7)
    return overlay(P, "tie", m, off, .010, paint, tris, box=((-.06, y1 - .03, -.06), (.06, y0 + .03, .30 + P.b.belly * .05)), legs=False)
def bowtie(P, col, w=.044, off=.016, tris=160):
    y = P.neck_y - .012; z = P.front(y) + off
    f = lambda p: np.minimum(np.minimum(*[np.maximum(rbox(p, v(s * w * .55, y, z), v(w * .5, .010 + .30 * w, .009), .005), np.abs(p[:, 1] - y) - .008 - .42 * np.abs(p[:, 0])) for s in (1, -1)]), rbox(p, v(0, y, z + .003), v(.009, .011, .010), .004))
    return P.prop("bow", f, ((-w * 1.2, y - .05, z - .04), (w * 1.2, y + .05, z + .04)), "Spine", lambda p, n: mixc(np.tile(np.array(col, float), (len(p), 1)), INK, (np.abs(np.abs(p[:, 0]) - .010) < .0014) * .8), tris, .0028)
def strap(P, col, a=(.135, None), b_=(-.165, None), w=.013, off=.018, thick=.007, side="all", tris=420, name="strap"):
    """A bag strap or sash running over his left shoulder to the opposite hip."""
    ya = P.shoulder + .01 if a[1] is None else a[1]; yb = P.waist - .06 if b_[1] is None else b_[1]; A, Bb = np.array([a[0], ya]), np.array([b_[0], yb]); d = unit(Bb - A); n = np.array([-d[1], d[0]])
    m = lambda p: np.maximum(np.abs((p[:, :2] - A) @ n) - w, np.maximum(yb - .01 - p[:, 1], (p[:, 1] - ya - .05)))
    return overlay(P, name, m, off, thick, lambda p, nn: mixc(np.tile(np.array(col, float), (len(p), 1)), INK, ss(.0032, .0020, w - np.abs((p[:, :2] - A) @ n)) * .7), tris, side)
def bag(P, col, at=(-.215, None, .02), size=(.030, .070, .095), flap=None, clasp=(.55, .46, .22), tris=320, tilt=0., bone="Hips"):
    y = P.waist - .11 if at[1] is None else at[1]; c = v(at[0] - np.sign(at[0]) * 0, y, at[2]); T = rot(y=tilt); sx = np.sign(at[0]); fl = shade(col, .82) if flap is None else flap
    def paint(p, n):
        u = (p - c) @ T; e = -size[1] * .10 - .02 * np.cos(u[:, 2] * 14); C = np.tile(np.array(col, float), (len(p), 1)); C = mixc(C, fl, (u[:, 1] > e) * 1.); C = mixc(C, INK, (np.abs(u[:, 1] - e) < .0020) * .9); return mixc(C, clasp, (np.hypot(u[:, 1] - e, u[:, 2]) < .012) * 1.)
    return P.prop("bag", lambda p: rbox(p, c, v(*size), .020, T), (c - .15, c + .15), bone, paint, tris, .0042, 1.0)
def apron(P, col, bib=.105, top=None, hem=None, w=.150, off=.020, pocket=True, art=None, tris=700, waist_only=False, stripe=None, strings=None):
    b = P.b; y1 = (P.waist if waist_only else P.chest + .055) if top is None else top; y0 = P.crotch - .16 if hem is None else hem; wy = P.waist + .02
    def field(p):
        y = p[:, 1]; q = p.copy(); q[:, 1] = np.maximum(y, P.crotch + .10); t = b.torso(q) - off - .012 * ss(P.crotch + .10, y0, y)
        for side in SIDES: h, k, _ = b.leg_pts(side); t = smin(t, cap(p, h, k, b.rl[0] + .020, b.rl[1] + .022) + .10 * ss(P.crotch + .02, P.crotch + .14, y), .06)
        ang = np.abs(b.polar(q)[1]); half = np.where(y > wy, bib + (1.0) * 0, 9); d = np.maximum(np.abs(t - .003) - .003, np.maximum(y0 - y, y - y1)); d = np.maximum(d, np.where(y > wy, np.abs(p[:, 0]) - bib - .6 * np.maximum(wy + .06 - y, 0), (ang - 1.35) * .14)); d = np.maximum(d, -(p[:, 2] - b.axis_z(np.maximum(y, P.crotch))) - .02)
        band = np.maximum(np.maximum(np.abs(t - .004) - .005, np.abs(y - wy) - .012), -9); return np.minimum(d, band)
    def paint(p, n):
        y = p[:, 1]; c = np.tile(np.array(col, float), (len(p), 1)) * (1 + .05 * grain(p, 13, 50))[:, None]
        if stripe is not None: c = mixc(c, stripe, ((p[:, 0] / .034) % 1 < .42) * 1.)
        c = mixc(c, shade(col, .55), (np.abs(y - wy) > .012) * (np.abs(y - wy) < .017) * 1.); c = mixc(c, INK, (np.abs(np.abs(y - wy) - .0125) < .0013) * .8)
        if pocket: r = np.maximum(np.abs(p[:, 0]) - .075, np.abs(y - (P.crotch + .035)) - .045); c = mixc(c, INK, (np.abs(r) < .0016) * (p[:, 2] > 0) * .8); c = mixc(c, INK, (np.abs(p[:, 0]) < .0014) * (r < 0) * (p[:, 2] > 0) * .7)
        for y2, x2 in ((P.waist - .03, .05), (P.waist - .05, -.07), (P.crotch - .06, .03)): c = mixc(c, shade(col, .62), (np.abs(y - y2 - .5 * (p[:, 0] - x2)) < .004) * (np.abs(p[:, 0] - x2) < .05) * .7)
        c = P._art(art, p, n, c); return mixc(c, INK, (np.abs(y - y1 + .008) < .0013) * .6)
    Z = max(b.f.max(), b.b.max()) + .10; X = max(b.w) + .09; P.add(Part("apron", field, ((-X, y0 - .02, -Z - .08), (X, y1 + .02, Z + .04)), .0046, tris, lambda p: b.w_trunk(p, arms=False), paint, 1.0, keep=60))
    if not waist_only:
        c2 = col if strings is None else strings
        for s in (1, -1): overlay(P, "apstr", lambda p, s=s: np.maximum(np.abs(p[:, 0] * s - bib * .80 + .30 * np.maximum(p[:, 1] - y1, 0)) - .008, np.maximum(y1 - .012 - p[:, 1], p[:, 1] - P.neck_y - .03)), off - .002, .006, c2, 70, "front", legs=False)
def headphones(P, col=(.09, .085, .10), accent=(.45, .10, .09), neck=True, tris=520):
    """Round the neck, or on the ears."""
    b, h = P.b, P.h; ny = b.J["neck"][1]
    if neck:
        o = v(0, ny + .052, float(b.axis_z(ny)) + .012); ax = unit(v(0, 1, .30)); R = .092
        def f(p):
            q = p - o; d = np.maximum(torus(p, o, ax, R, .010), q[:, 2] - .035); m = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1); c = o + v(.084, -.016, .052); a = unit(v(.55, .10, .83)); d = np.minimum(d, disc(m, c, a, .036, .012, .006)); return np.minimum(d, disc(m, c - a * .014, a, .031, .010, .008))
        def paint(p, n): m = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1); c = o + v(.084, -.016, .052); a = unit(v(.55, .10, .83)); u = (m - c) @ a; r = np.linalg.norm(m - c - u[:, None] * a, axis=1); C = np.tile(np.array(col, float), (len(p), 1)); return mixc(C, accent, (u > .008) * (r < .020) * (r > .011) * 1.)
        return P.prop("phones", f, (o - v(.16, .09, .13), o + v(.16, .08, .15)), "Spine", paint, tris, .0036, 1.1)
    def g(q): d = np.maximum(torus(q, v(0, .010, -.012), v(0, 0, 1), .132, .0085), -q[:, 1] - .0); m = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1); return np.minimum(d, disc(m, v(.098, -.002, -.012), v(1, 0, 0), .036, .015, .008))
    return _head_part(P, "phones", g, (-.16, -.05, -.07), (.16, .16, .05), lambda q, n: mixc(np.tile(np.array(col, float), (len(q), 1)), accent, (np.abs(q[:, 0]) > .108) * (np.hypot(q[:, 1] + .002, q[:, 2] + .012) < .02)), tris, .0036)
def necklace(P, col=(.62, .48, .14), drop=.09, r=.0055, pendant=None, off=.014, tris=300, beads=0):
    y0 = P.neck_y + .012; pts = [(np.sin(t) * .082, y0 - drop * (1 - np.abs(np.sin(t)) ** 1.6) ) for t in np.linspace(-np.pi / 2, np.pi / 2, 24)]
    def m(p): return seg_dist(p[:, 0], p[:, 1], pts) - r
    def paint(p, n): c = np.tile(np.array(col, float), (len(p), 1)); return mixc(c, shade(col, .45), (np.sin((p[:, 0] * 1.0 + p[:, 1] * np.sign(p[:, 0])) * (380 if not beads else 260)) > .45) * .8)
    overlay(P, "chain", m, off, r * 1.8, paint, tris, "front", .0028, legs=False, box=((-.12, y0 - drop - .03, 0 - .05), (.12, y0 + .04, .28)))
    if pendant: z = P.front(y0 - drop - .012) + off; pendant(v(0, y0 - drop - .014, z))
def badge(P, y=None, x=.085, col=WHITE, w=.026, h=.018, off=.016, art=None, tris=40, name="badge"):
    y = P.chest + .01 if y is None else y; m = lambda p: np.maximum(np.abs(p[:, 0] - x) - w, np.abs(p[:, 1] - y) - h)
    def paint(p, n):
        c = np.tile(np.array(col, float), (len(p), 1)); c = mixc(c, INK, (m(p) > -.0022) * .8)
        for dy in (.004, -.003, -.009): c = mixc(c, (.25, .23, .26), (np.abs(p[:, 1] - y - dy) < .0014) * (np.abs(p[:, 0] - x) < w * .65) * .8)
        return c if art is None else over(c, art.sample(p[:, 0], p[:, 1]), np.ones(len(p)))
    return overlay(P, name, m, off, .005, paint, tris, "front", .0030, box=((x - w - .02, y - h - .02, 0), (x + w + .02, y + h + .02, .32)), legs=False, texel=1.6)
def beardpaint(kind="stubble", col=(.20, .13, .10), k=1.):
    """Painted beards: stubble, full, goatee, tache."""
    def f(P, q, n, c):
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; my = P.h.mouth_y(); lips = ss(1.25, .95, np.hypot(x / .026, (y - my) / .0115)); jaw = ss(-.030, -.050, y + .35 * ss(.03, .07, x) * .05 - .12 * (x - .02) * (x > .02)) * ss(-.02, .01, z) * ss(-.175, -.150, y); side = (z < .06) * ss(-.020, .0, z) * ss(-.005, -.03, y) * ss(-.175, -.15, y); mus = ss(.034, .028, x) * ss(-.030 - .012, -.045, y) * (y > my) * (z > .05)
        if kind == "tache": m = mus * ss(my + .004, my + .009, y)
        elif kind == "goatee": m = np.maximum(mus, ss(.034, .024, x) * ss(my - .004, my - .010, y) * (z > .04) * ss(-.175, -.15, y))
        else: m = np.maximum(np.maximum(jaw, side), mus)
        m = m * (1 - lips); 
        if kind == "stubble": st = ss(.1, .8, np.sin(q[:, 0] * 1900 + 3 * np.sin(q[:, 1] * 700)) * np.sin(q[:, 1] * 1500 + 2 * np.sin(q[:, 0] * 900))); return mixc(c, col, m * (.30 + .30 * st) * k)
        st = ss(.35, .9, np.sin(q[:, 0] * 900 + q[:, 1] * 260 + 2 * np.sin(q[:, 1] * 300))); c = mixc(c, col, m * .96 * k); return mixc(c, shade(col, .5), m * st * .6)
    return f
def beard(P, col, kind="full", size=1., seed=5, tris=900, **k):
    """A beard with real volume, grown in clumps like the hair."""
    h = P.h; my = h.mouth_y()
    def line(q):
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; top = np.interp(x, [0, .022, .034, .055, .075, .09], [my - .012, my - .010, my + .004, -.040, -.012, .0]); m = np.minimum(top - y, z + .012) if kind != "goatee" else np.minimum(np.minimum(my - .010 - y, .034 - x), z - .02); mu = np.minimum(np.minimum(y - my - .0045 - .10 * x, .038 - x), np.minimum(my + .024 - y - .25 * x, z - .05)); return np.maximum(m, mu) if kind != "chops" else np.minimum(m, x - .036)
    H = Hair(h, seed=seed, shell=.006 + .004 * size, hairline=line); r = H.roots(150, lambda q: q[:, 2] > .0)
    H.grow(r, lambda q: np.stack([q[:, 0] * 1.5, -1 + 0 * q[:, 0], .25 + 0 * q[:, 0]], 1), .030 * size, .0085, .010 * size, steps=4, tip=.002, jitter=.2)
    H.bounds = lambda: (h.world(v(-.12, -.17 - .06 * size, -.06)), h.world(v(.12, .02, .15))); return P.add(H.part(paint_hair(H, col, **k), tris, .0038, 1.5, "beard"))
def moustache(P, col, w=.040, droop=.012, r=.0085, curl=0., tris=260, **k):
    my = P.h.mouth_y(); H = Hair(P.h, seed=3, shell=0.); y = my + .016; z = .108
    for s in (1, -1):
        for dy, rr in ((.003, 1.), (-.003, .85)): H.lock([(s * .001, y + dy, z), (s * w * .45, y + dy - droop * .15, z - .004), (s * w * .85, y + dy - droop, z - .018), (s * w * 1.1, y + dy - droop + curl, z - .028)], r * rr, .0022, .3)
    H.bounds = lambda: (P.h.world(v(-w * 1.6, my - .05, .02)), P.h.world(v(w * 1.6, my + .07, .15))); return P.add(H.part(paint_hair(H, col, **k), tris, .0028, 1.6, "tache"))
def hold(P, name, field_l, size, paint, side="Right", tris=300, vox=.0040, texel=1.0):
    """Something gripped in a fist. Hand space: x = along the forearm out through the fist, y = up toward the thumb, z = out of the palm."""
    b = P.b; w, h, t, n = b.hand_frame(side); m = np.stack([h, t, n], 1); o = w + b.hs * (h * .088 + n * .034); lo, hi = np.array(size[0], float), np.array(size[1], float); cs = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]) @ m.T + o
    return P.prop(name, lambda p: field_l((p - o) @ m), (cs.min(0) - .01, cs.max(0) + .01), side + "Hand", (lambda p, nn: paint((p - o) @ m, nn @ m)) if callable(paint) else paint, tris, vox, texel)
# ------------------------------------------------------------------ patterns
def stripes(c2, w=.030, duty=.45, vertical=False, thin=None):
    def f(P, p, n, a, y, c): u = (y if not vertical else a * .15) / w; c = mixc(c, c2, (u % 1 < duty) * 1.); return c if thin is None else mixc(c, thin, ((u + .3) % 1 < .08) * 1.)
    return f
def plaid(c2, c3, w=.052):
    def f(P, p, n, a, y, c): u, t = (y / w) % 1, (a * .155 / w) % 1; c = mixc(c, c2, ((u < .34) * .55 + (t < .34) * .45)); return mixc(c, c3, ((np.abs(u - .67) < .035) | (np.abs(t - .67) < .035)) * .8)
    return f
def print_spots(cols, size=.030, seed=2, kind="flower"):
    """Hawaiian flowers, leopard, dots."""
    def f(P, p, n, a, y, c):
        r = np.random.default_rng(seed); g = size * 2.1; k = np.floor(p / g).astype(int); h = (k[:, 0] * 73856093 ^ k[:, 1] * 19349663 ^ k[:, 2] * 83492791) & 0xffff; o = np.stack([(h % 97) / 97., (h % 89) / 89., (h % 83) / 83.], 1) * .5 + .25; u = p - (k + o) * g; d = np.linalg.norm(u, axis=1); an = np.arctan2(u[:, 1], u[:, 0] + u[:, 2]); C = np.array(cols)[h % len(cols)]
        if kind == "flower": R = size * (.70 + .28 * np.cos(an * 5 + h)); m = d < R; c = np.where(m[:, None], C, c); c = mixc(c, INK, (np.abs(d - R) < .0016) * .6); return mixc(c, (.60, .48, .12), (d < size * .20) * 1.)
        if kind == "leopard": R = size * .55; m = (d < R) & (d > R * .5) & (np.sin(an * 2 + h) > -.6); c = mixc(c, cols[0], m * 1.); return mixc(c, cols[-1], (d < R * .5) * .7)
        return np.where((d < size * .45)[:, None], C, c)
    return f
def camo(cols, f=26):
    def g(P, p, n, a, y, c):
        for i, k in enumerate(cols): c = mixc(c, k, ss(.15, .22, noise(p, f, 50 + i)) * 1.)
        return c
    return g
def logo_view(draw, w=.16, h=.16, y=0., s=2200):
    V = View((-w, y - h), (w, y + h)); draw(V, y); return V
