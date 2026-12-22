"""The nine bosses, designed for this pass from what the story says about each one. The game draws them 1.18x."""
from props import *
from props import _head_part
from people_day import _placket, _buttons, _faded, _pocketsq
from people_quests import suit, chefcoat, braces, ruff, _armstripe
CAST = {}
def cast(f):
    def g(): P = f(); P.tex = 1280; return P
    CAST[f.__name__] = g; return g
GOLD = (.60, .46, .15)
def ring_belt(P, name="belt"):
    """The League belt: leather strap, one big plate, two small ones."""
    y = P.waist + .015; overlay(P, name, lambda p: np.abs(p[:, 1] - y) - .040, .012, .010, lambda p, n: mixc(np.tile(np.array([.13, .10, .10]), (len(p), 1)), GOLD, (np.abs(np.abs(p[:, 1] - y) - .034) < .003) * 1.), 420, "all", legs=False)
    def plate(p): x, t = p[:, 0], p[:, 1] - y; return np.minimum(np.hypot(x / 1.25, t) - .070, np.hypot(np.abs(x) - .125, t) - .036)
    def paint(p, n):
        x, t = p[:, 0], p[:, 1] - y; c = np.tile(np.array(GOLD), (len(p), 1)); r = np.hypot(x / 1.25, t); c = mixc(c, shade(GOLD, .45), (np.abs(r - .058) < .003) * 1.); c = mixc(c, (.42, .09, .08), (r < .040) * 1.); a = np.arctan2(t, x); c = mixc(c, lite(GOLD, 1.25), (r < .030 * (.62 + .38 * np.cos(5 * (a - np.pi / 2)))) * 1.); return mixc(c, INK, (np.abs(plate(p) + .003) < .0016) * .9)
    overlay(P, "plate", plate, .024, .012, paint, 420, "front", legs=False)

@cast
def the_champ():
    """The Champ. Undefeated on birthdays. Gold mohawk, taped jaw, satin robe with the sleeves torn off, the League belt."""
    P = Person("the_champ", bones=dict(Arm=1.24, neck=.72, Head=.92, UpLeg=1.03, Leg=1.0, LeftUpLeg=1.1, RightUpLeg=1.1), skin="warm", body=dict(muscle=1.55, fat=.12, neck=1.35, hand=1.1), head=dict(size=1.02, w=1.04, jaw=1.3, square=1., brow=1.4, nose=(1., 1.55, -.7, -.3), ear=.85, cheek=1.2), seed=201)
    def marks(V, P): V.line([(.020, .046), (.030, .024), (.029, .010)], .0036, (.50, .28, .24)); V.line([(-.055, -.020), (-.036, -.030)], .0032, (.50, .28, .24)); V.poly([(-.012, -.012), (.012, -.008), (.012, -.019), (-.012, -.023)], (.60, .55, .46)); V.line([(-.012, -.012), (.012, -.008)], .0014); V.line([(-.012, -.023), (.012, -.019)], .0014)
    P.head(eyes=dict(open=.72, iris=(.22, .34, .42)), brows=dict(col=(.33, .22, .08), thick=1.5, angle=1.), mouth="teeth", lines=.5, extra=marks, beard=beardpaint("stubble", (.38, .27, .15), 1.2))
    P.hair(lambda H: H.grow(H.roots(150, lambda q: (np.abs(q[:, 0]) < .022) & (q[:, 1] > .02)), lambda q: np.stack([0 * q[:, 0], 1.1 + 0 * q[:, 0], -.45 + q[:, 2] * 5], 1), .105, .0125, .08, jitter=.06, hug=False), (.62, .46, .13), shell=.004, hairline=lambda q: .021 - np.abs(q[:, 0]) + .0 * q[:, 1] - 9 * (q[:, 1] < -.03), dark=(.32, .18, .05)); beard(P, (.50, .35, .12), "goatee", size=1.5, tris=560)
    P.top(tuple(P.skin), sleeve=0, tuck=True, neck="scoop", ease=.001, folds=0, tris=1000, hem_ink=False, neck_drop=.03, detail=lambda s, p, d: d, pattern=_chestpaint(P)); P.hands(start=-.03, tris=1100, glove=(.13, .11, .12), thick=2.0, cuffg=.42, tattoo=_champ_tat)
    V = logo_view(lambda V, y: (V.oval((0, y), .085, .085, GOLD), V.oval((0, y), .070, .070, (.13, .10, .12)), [V.poly([(np.cos(a) * r, y + np.sin(a) * r) for a, r in [(np.pi / 2 + i * np.pi / 5, .058 if i % 2 == 0 else .024) for i in range(10)]], GOLD)]), y=P.chest - .06, h=.2)
    P.coat((.36, .065, .075), gap=(.17, .13, .105, .085), hem=P.crotch - .22, sleeve=0, ease=.026, lapel="shawl", lining=GOLD, flare=.035, art=dict(back=V), folds=1.2, tris=1700)
    ring_belt(P); P.pants((.50, .39, .13), length=.70, ease=.024, thigh=.018, hemw=.026, side_stripe=(.13, .10, .12), pockets=False, fly=False); P.legs(start=.22, tris=600); P.shoes("boot", (.13, .11, .12), (.52, .50, .46), lace=GOLD); boots_high(P, (.13, .11, .12), GOLD); return P
def _chestpaint(P):
    def f(s, p, n, a, y, c):
        b = P.b; ch = P.chest; x = np.abs(p[:, 0]); D = np.array(shade(P.skin, .60)); f = n[:, 2] > .1
        c = mixc(c, D, f * np.maximum.reduce([ss(.0040, .001, x) * (y < ch + .06), ss(.0042, .001, np.abs(y - ch + .052 + 1.4 * np.maximum(x - .06, 0) ** 1.6 - .10 * np.maximum(.03 - x, 0))) * (x < .16)] + [ss(.0036, .001, np.abs(y - ch + .115 + i * .058 - .3 * x)) * (x < .062) for i in range(3)] + [ss(.0040, .001, np.abs(x - .070 + .12 * (ch - .10 - y))) * (y < ch - .08)]) * .85); return mixc(c, (.52, .25, .21), f * (np.hypot(x - .092, (y - ch + .022)) < .0105) * .9)
    return f
def _champ_tat(P, side, t, a, n, c): k = np.abs(np.sin(t * 34 + 1.3 * np.sin(a * 2 + t * 8))); return mixc(c, shade(P.skin, .42), (t > .02) * (t < .24) * (k < .26) * .85)
def boots_high(P, col, trim):
    for side in SIDES:
        _, k, f = P.b.leg_pts(side); d = f - k; a = k + d * .30; L = np.linalg.norm(f + d * .10 - a); u = unit(d)
        def g(p, a=a, u=u, L=L, side=side): s = (p - a) @ u; return np.maximum(P.b.leg(p, side) - .008 - .003 * (s < .022), np.maximum(-s, s - L))
        P.prop("boot" + side, g, box_of([a, f + d * .12], .12), side + "Leg", lambda p, n, a=a, u=u: mixc(mixc(np.tile(np.array(col), (len(p), 1)), trim, (((p - a) @ u) < .022) * 1.), trim, (n[:, 2] > .55) * (np.abs((((p - a) @ u) / .028) % 1 - .5) < .18) * 1.), 260, .0046)

@cast
def coupon_queen():
    """The Coupon Queen. Never paid full price. Crown of coupons, a cape quilted out of them, and scissors the size of an oar."""
    P = Person("coupon_queen", "f", bones=dict(Arm=1.0, UpLeg=1.03, Leg=1.03), skin="fair", body=dict(fat=.55, bust=1.1, butt=.9, belly=.2), head=dict(size=1.06, w=1.02, age=.7, nose=(1.2, 1.0, .5, .3), chin=1.15, cheek=1.3, fat=.25), seed=202)
    P.head(eyes=dict(open=.85, iris=(.36, .22, .46), tilt=.8, shadow=(.36, .18, .46), size=1.05), brows=dict(col=(.24, .13, .10), thick=.7, angle=.6, arch=1.9, y=.004), mouth="sneer", lip=(.52, .08, .17), lines=.6, blush=1.)
    P.hair(lambda H: (H.swept(length=.10, r=.014, lift=.020, up=1.6, n=130, jitter=.05), H.bun((0, .165, -.040), .068, 14)), (.52, .22, .12), dark=(.24, .08, .05), tris=1900)
    cp = [(.60, .54, .36), (.58, .20, .15), (.56, .55, .50), (.30, .44, .28)]
    def crown(q):
        c = v(0, .118, -.012); u = q - c; r = np.hypot(u[:, 0], u[:, 2] * .92); a = np.arctan2(u[:, 0], u[:, 2]); pt = .052 + .050 * (1 - np.abs(((a / (2 * np.pi) * 9) % 1) * 2 - 1)); return np.maximum(np.abs(r - .100 - .16 * u[:, 1]) - .0055, np.maximum(-u[:, 1], u[:, 1] - pt)) * .8
    def cpaint(q, n):
        u = q - v(0, .118, -.012); a = np.arctan2(u[:, 0], u[:, 2]); i = np.floor(a / (2 * np.pi) * 9).astype(int); c = np.array(cp)[i % 4]; f = (a / (2 * np.pi) * 9) % 1; c = mixc(c, INK, (np.abs(f - .5) > .46) * .9); c = mixc(c, INK, (np.abs(u[:, 1] - .022) < .0018) * (np.sin(a * 90) > 0) * .9); return mixc(c, INK, (np.abs(u[:, 1] - .038) < .0040) * (np.abs(f - .5) < .22) * .85)
    _head_part(P, "crown", crown, (-.16, .10, -.17), (.16, .26, .15), cpaint, 620, .0036, 1.5); necklace(P, (.58, .57, .55), drop=.060, beads=1, r=.0085); necklace(P, (.58, .57, .55), drop=.105, beads=1, r=.0075, off=.020)
    P.top((.30, .11, .38), sleeve=1.93, tuck=True, neck="scoop", neck_drop=.02, ease=.008, sease=.012, puff=.030, trim=GOLD, folds=1., cuff=(.050, .004), tris=1900); P.skirt((.30, .11, .38), length=1.80, flare=.10, pleats=12, belt=GOLD, tris=1500); cape(P, _couponcloth(cp), P.J["LeftFoot"][1] + .02)
    P.shoes("heel", GOLD); P.hands(tris=760, nails=(.52, .08, .17), glove=None)
    def sciss(q): m = np.minimum.reduce([rbox(q, v(-.005 + s * .010, .36, s * .004), v(.021, .26, .005), .004, rot(z=-s * 7)) for s in (1, -1)] + [torus(q, v(-.005 + s * .050, -.06, 0), v(0, 0, 1), .044, .013) for s in (1, -1)] + [cap(q, v(-.005 + s * .030, -.01, 0), v(-.005 - s * .012, .12, 0), .014) for s in (1, -1)] + [disc(q, v(-.005, .11, 0), v(0, 0, 1), .018, .014)]); return m
    hold(P, "scissors", sciss, ((-.12, -.14, -.03), (.11, .64, .03)), lambda q, n: mixc(np.tile(np.array([.54, .55, .58]), (len(q), 1)), GOLD, (q[:, 1] < .10) * 1.), "Right", 760, .0044); return P
def _couponcloth(cp):
    def f(P, p, n):
        y, a, r = P.b.polar(p); g = .150; u, t = a * .30 / g + (np.floor(y / .105) % 2) * .5, y / .105; i = (np.floor(u) * 3 + np.floor(t) * 5).astype(int); c = np.array(cp)[i % 4] * (1 + .05 * grain(p, 5, 60))[:, None]; fu, ft = u % 1, t % 1; e = np.minimum(np.minimum(fu, 1 - fu) * g, np.minimum(ft, 1 - ft) * .105)
        c = mixc(c, INK, (np.abs(e - .008) < .0018) * (np.sin((u * g + y) * 420) > -.1) * .9); c = mixc(c, INK, (e < .0016) * .8); c = mixc(c, INK, (np.abs(ft - .36) < .040) * (np.abs(fu - .5) < .30) * .8); return mixc(c, (.50, .10, .09), (np.hypot((fu - .28) * g, (ft - .66) * .105) < .020) * (i % 3 > 0) * 1.)
    return f
def cape(P, paint, hem, col=(.42, .10, .12), collar=True, spread=.15, tris=1900):
    b = P.b; top = P.shoulder + .015
    def f(p):
        y = np.minimum(p[:, 1], top); q = p.copy(); q[:, 1] = np.maximum(y, P.crotch + .12); t = np.clip((top - p[:, 1]) / (top - hem), 0, 1); z = p[:, 2] - b.axis_z(q[:, 1]); r = np.hypot(p[:, 0], z); a = np.arctan2(p[:, 0], z); R = np.maximum(b.radius(q[:, 1], a) + .058, .195 + .05 * np.abs(np.sin(a))) + spread * t + .012 * np.sin(a * 13) * ss(.15, .8, t)
        sh = b.torso(p) - .046; d = smin((r - R) * .9, sh, .05); d = np.maximum(np.abs(d) - .006, np.maximum(hem - p[:, 1], p[:, 1] - top - .05)); return np.maximum(d, (1.05 + .35 * t - np.abs(a)) * .16)
    def pt(p, n): c = paint(P, p, n); y, a, r = b.polar(p); q = p.copy(); q[:, 1] = np.maximum(p[:, 1], P.crotch + .12); inn = (n[:, 0] * p[:, 0] + n[:, 2] * (p[:, 2] - b.axis_z(p[:, 1]))) < 0; return np.where(inn[:, None], np.array(col), c)
    def w(p): t = ss(P.crotch + .25, hem, p[:, 1]); s = np.sign(p[:, 0]); W = b.w_trunk(p, arms=False, legs=False); L = b.table(["Hips", "LeftUpLeg", "RightUpLeg"], [np.ones(len(p)) * .7, .3 * ss(-.05, .12, p[:, 0]), .3 * ss(.05, -.12, p[:, 0])]); return W * (1 - t[:, None]) + L * t[:, None]
    X = .20 + spread + .22 + b.fat * .06; P.add(Part("cape", f, ((-X, hem - .02, -X - .10), (X, top + .06, .26)), .0066, tris, w, pt, .95, keep=200))
    if collar:
        ny = P.neck_y; cz = float(b.axis_z(ny))
        def g(p): q = p - v(0, 0, cz); r = np.hypot(q[:, 0], q[:, 2]); a = np.abs(np.arctan2(q[:, 0], -q[:, 2])); h = .150 * ss(2.3, .9, a); return np.maximum(np.maximum(np.abs(r - .110 - .30 * np.maximum(p[:, 1] - ny, 0)) - .007, a - 2.05), np.maximum(ny - .03 - p[:, 1], p[:, 1] - ny - .02 - h)) * .85
        P.prop("collar", g, ((-.22, ny - .05, cz - .24), (.22, ny + .20, cz + .14)), "Spine", lambda p, n: np.where(((n[:, 0] * p[:, 0] + n[:, 2] * (p[:, 2] - cz)) < 0)[:, None], np.array(col), paint(P, p, n)), 420, .0048)

@cast
def ms_prim():
    """Ms. Prim, Director. Interviews with her fists. Navy to the throat, bun pulled tight enough to hum, a ruler, a skull stamp for a brooch."""
    P = Person("ms_prim", "f", bones=dict(Arm=.98, UpLeg=1.12, Leg=1.12, neck=1.3, Spine01=1.04), skin="pale", body=dict(slim=.55, bust=.35, butt=.25, muscle=.25), head=dict(w=.90, jaw=.85, jawlen=.010, chin=1.2, cheek=1.5, nose=(1.4, .75, .4, .1), age=.75, lips=.8), seed=203)
    P.head(eyes=dict(open=.72, iris=(.26, .36, .42), tilt=.9, shadow=(.34, .32, .40)), brows=dict(col=(.16, .13, .14), thick=.65, angle=1.1, arch=1.3), mouth="flat", lip=(.40, .10, .13), lines=.7, blush=.15)
    P.hair(lambda H: (H.swept(length=.10, r=.0095, lift=.003, up=0, n=150, jitter=.01), H.bun((0, .100, -.118), .046, 12)), (.27, .25, .285), dark=(.10, .09, .12), light=(.46, .44, .50)); f = lambda q: np.minimum(cap(q, v(-.075, .125, -.155), v(.065, .080, -.140), .0045), np.linalg.norm(q - v(-.078, .126, -.156), axis=1) - .010); _head_part(P, "pin", f, (-.10, .06, -.18), (.08, .15, -.11), (.42, .09, .10), 120, .0028)
    glasses(P, (.13, .10, .12), "half", y=-.013, thick=.0032); navy = (.105, .135, .235)
    P.top(navy, sleeve=1.95, tuck=True, neck="turtle", ease=.006, sease=.010, puff=.026, cuff=(.045, .003), trim=(.52, .51, .49), folds=.8, tris=2000, pattern=lambda s, p, n, a, y, c: _buttons(P, p, n, y, c, 0, np.linspace(P.waist + .02, P.neck_y - .02, 8), (.50, .49, .47), .0075)); P.skirt(navy, length=1.72, flare=.045, pleats=9, belt=(.13, .10, .11), tris=1500)
    ruff(P, (.53, .52, .50), (.53, .52, .50), r=.100, tris=360); z = P.front(P.neck_y - .045) + .022; c = v(0, P.neck_y - .050, z)
    P.prop("brooch", lambda p: disc(p, c, v(0, .15, 1), .026, .007), (c - .05, c + .05), "Spine", lambda p, n: _skullpin(p - c), 160, .0026, 2.2)
    hold(P, "ruler", lambda q: rbox(q, v(-.005, .16, .0), v(.022, .25, .0045), .003), ((-.05, -.11, -.02), (.04, .42, .02)), lambda q, n: mixc(np.tile(np.array([.52, .38, .18]), (len(q), 1)), INK, (np.abs((q[:, 1] / .030) % 1 - .5) < .07) * (q[:, 0] > -.002) * .9), "Right", 80); P.hands(tris=800, glove=(.15, .11, .12), thick=1.05); P.legs(start=.60, col=(.14, .12, .15)); P.shoes("heel", (.12, .095, .11), (.40, .09, .09)); return P
def _skullpin(u): c = np.tile(np.array(GOLD), (len(u), 1)); r = np.hypot(u[:, 0], u[:, 1]); c = mixc(c, (.13, .10, .12), (r < .021) * 1.); sk = np.minimum(np.hypot(u[:, 0], u[:, 1] - .003) - .0115, np.maximum(np.abs(u[:, 0]) - .0065, np.abs(u[:, 1] + .010) - .006)); c = mixc(c, (.58, .57, .54), (sk < 0) * 1.); return mixc(c, INK, (np.hypot(np.abs(u[:, 0]) - .0048, u[:, 1] - .002) < .0034) * 1.)

@cast
def vic_vargas():
    """Vic Vargas. Taught beside you, stole your crew. Blood-red chef's coat, gold buttons, white streak, a ladle he swings like a bat."""
    P = Person("vic_vargas", bones=dict(Arm=1.10, neck=.92, UpLeg=1.02, Leg=1.02), skin="olive", body=dict(muscle=.85, belly=.1, neck=1.1), head=dict(jaw=1.1, square=.6, chin=1.25, nose=(1.2, 1.05, .8, -.2), cheek=1.25, brow=1.2), seed=204)
    P.head(eyes=dict(open=.72, iris=(.26, .18, .08), tilt=.4), brows=dict(col=(.07, .05, .05), thick=1.4, angle=.8, arch=1.1), mouth="smirk", lines=.5, beard=beardpaint("goatee", (.08, .06, .06)))
    P.hair(lambda H: H.swept(length=.13, r=.0125, lift=.022, up=.7, n=130, jitter=.05), (.085, .068, .078), light=(.28, .26, .33), dark=(.03, .025, .035)); HP = P.hairdo; q0 = P.parts[-1]; old = q0.paint; q0.paint = lambda p, n: np.where((np.abs(P.h.loc(p)[:, 0] - .030 - .10 * np.maximum(-P.h.loc(p)[:, 2], 0)) < .014)[:, None], old(p, n) * 3.2 + .22, old(p, n)); moustache(P, (.08, .06, .06), w=.036, droop=.010, r=.0075)
    chefcoat(P, (.44, .065, .065), GOLD, sleeve=1.38, scarf=(.13, .11, .13), trim=(.13, .11, .13), hem=P.crotch - .03, tris=2300); badge(P, x=.105, y=P.chest + .025, col=(.13, .11, .13), w=.032, h=.018, off=.026, art=logo_view(lambda V, y: [V.line([(.105 + dx - .008, y + .009), (.105 + dx, y - .009), (.105 + dx + .008, y + .009)], .0045, GOLD, taper=False, smooth=False) for dx in (-.012, .012)], y=P.chest + .025, h=.06))
    P.hands(tris=1200, hair=.5, tattoo=lambda P, side, t, a, n, c: mixc(c, shade(P.skin, .40), np.maximum((np.abs(a - 1.2) < .10) * (t > .42) * (t < .60), (np.abs(a - 1.2) < .30) * (np.abs(t - .42) < .008)) * .9) if side == "Left" else mixc(c, (.50, .22, .17), (np.abs(t - .46 - .03 * a) < .006) * (np.abs(a) < .8) * .8)); apron(P, (.14, .125, .15), waist_only=True, tris=560, hem=P.crotch - .24)
    hold(P, "ladle", lambda q: np.minimum(cap(q, v(-.005, -.10, 0), v(-.005, .42, .0), .0095, .0080), np.maximum(np.abs(np.linalg.norm(q - v(-.005, .455, .055), axis=1) - .066) - .006, q[:, 1] - .475)), ((-.09, -.12, -.03), (.08, .54, .14)), lambda q, n: mixc(np.tile(np.array([.52, .53, .56]), (len(q), 1)), (.28, .13, .08), (q[:, 1] < .06) * 1.), "Right", 420, .0040); P.pants((.14, .13, .155), crease=True, belt=(.08, .07, .07), pattern=lambda s, p, n, a, y, c: stripes((.30, .10, .10), .030, .12, True)(P, p, n, a, y, c)); P.shoes("dress", (.12, .09, .10), (.42, .07, .07)); return P

@cast
def inspector_grimes():
    """Inspector Grimes. Shame if it failed. Mustard trench coat with something on it, one rubber glove, a pen that only writes no."""
    P = Person("inspector_grimes", bones=dict(Arm=1.12, neck=.8), skin=(.545, .435, .315), body=dict(fat=.55, belly=.75, muscle=.5, neck=1.15), head=dict(size=1.03, w=1.05, jaw=1.15, fat=.45, age=.8, nose=(1.35, 1.6, .3, -.9), hairline=.03, brow=1.3), seed=205)
    P.head(eyes=dict(open=.60, iris=(.30, .32, .14), look=.4, shadow=(.36, .25, .24)), brows=dict(col=(.16, .13, .12), thick=1.8, angle=.5), mouth="smirk", lines=.95, beard=beardpaint("stubble", (.23, .19, .17), 1.4), blush=.8)
    P.hair(lambda H: H.grow(H.roots(80, lambda q: q[:, 1] < .06), lambda q: np.stack([q[:, 0] * 1.5, -1 + 0 * q[:, 0], -.5 + 0 * q[:, 0]], 1), .075, .0105, .006, jitter=.06), (.15, .125, .12), shell=.006, tris=900, light=(.34, .31, .30)); moustache(P, (.15, .12, .115), w=.040, droop=.020, r=.0105); brimhat(P, (.31, .27, .18), band=(.14, .11, .10), y=.060, tall=.090, brim=.056, curl=.016, tilt=6)
    P.top((.52, .51, .44), sleeve=0, tuck=True, neck="collar", tris=600); P.collar((.52, .51, .44), h=.034, open=24); tie(P, (.24, .30, .16), stripe=(.44, .36, .14), loose=.014)
    def stains(s, p, n, a, y, c): c = mixc(c, (.30, .22, .10), ss(.50, .66, noise(p, 16, 5)) * .55); c = mixc(c, (.34, .13, .08), ss(.72, .80, noise(p, 22, 8)) * .6); return _buttons(P, p, n, y, c, .100, np.linspace(P.waist + .02, P.chest - .02, 3), (.17, .13, .10), .0115)
    P.coat((.46, .375, .20), gap=(.115, .085, .062, .050), hem=P.J["LeftLeg"][1] - .01, sleeve=1.62, ease=.026, sease=.024, lapel="wide", lining=(.27, .21, .14), cuff=(.065, .008), flare=.035, folds=1.4, pattern=stains, tris=3000); overlay(P, "belt", lambda p: np.maximum(np.abs(p[:, 1] - P.waist + .005) - .020, .10 - np.abs(p[:, 0]) - 1. * (p[:, 2] < P.b.axis_z(p[:, 1]))), .036, .010, (.34, .27, .14), 300, "all", legs=False)
    badge(P, x=-.105, y=P.chest + .012, col=GOLD, w=.024, h=.030, off=.034)
    hold(P, "board", lambda q: np.minimum(rbox(q, v(.03, .070, .012), v(.085, .125, .007), .003), rbox(q, v(.03, .190, .020), v(.030, .012, .012), .003)), ((-.07, -.07, -.02), (.13, .22, .05)), lambda q, n: mixc(mixc(np.tile(np.array([.30, .20, .11]), (len(q), 1)), WHITE, (np.maximum(np.abs(q[:, 0] - .03) - .073, np.abs(q[:, 1] - .060) - .105) < 0) * (n[:, 2] > .5) * 1.), (.48, .09, .08), (np.minimum(np.abs((q[:, 0] - .03) - (q[:, 1] - .06) * .8), np.abs((q[:, 0] - .03) + (q[:, 1] - .06) * .8)) < .010) * (np.hypot(q[:, 0] - .03, q[:, 1] - .06) < .075) * (n[:, 2] > .5) * 1.), "Left", 90, texel=1.4)
    P.hands(tris=1000, hair=.8); g = [q for q in P.parts if q.name == "armRight"][0]; old = g.paint; b = P.b; l1, l2 = b.arm_len(); g.paint = lambda p, n: np.where((b.along(p, b.arm_pts("Right"))[0] > l1 + l2 - .075)[:, None], np.array([.24, .44, .42]) * (1 + .06 * grain(p, 9, 70))[:, None], old(p, n)); of = g.field; g.field = lambda p: of(p) - .004 * ss(l1 + l2 - .078, l1 + l2 - .072, b.along(p, b.arm_pts("Right"))[0])
    P.pants((.23, .215, .185), folds=1.2, belt=(.12, .09, .07)); P.shoes("dress", (.16, .11, .08)); return P

@cast
def mr_silk():
    """Mr. Silk. Buys debts, wears robes. Emerald paisley to the floor, silver widow's peak, silk-wrapped brass knuckles."""
    P = Person("mr_silk", bones=dict(Arm=1.02, UpLeg=1.08, Leg=1.08, neck=1.1), skin="tan", body=dict(slim=.2, muscle=.35), head=dict(w=.93, jaw=.95, jawlen=.006, chin=1.2, cheek=1.4, nose=(1.35, .85, .7, -.1), age=.5, hairline=.010), seed=206)
    P.head(eyes=dict(open=.66, iris=(.20, .40, .32), tilt=.5, shadow=(.33, .23, .22)), brows=dict(col=(.15, .13, .145), thick=.95, angle=.5, arch=1.8, y=.003), mouth="smirk", lines=.55, blush=.2)
    P.hair(lambda H: H.swept(length=.14, r=.010, lift=.006, up=.15, n=150, jitter=.01), (.43, .43, .46), dark=(.17, .17, .21), light=(.62, .62, .65), root=(.15, .14, .17)); moustache(P, (.17, .15, .165), w=.032, droop=.001, r=.0045, curl=.004)
    my = P.h.mouth_y(); _head_part(P, "soul", lambda q: cap(q, v(0, my - .016, .098), v(0, my - .034, .097), .0060, .0032), (-.02, my - .05, .07), (.02, my, .12), (.17, .15, .165), 60, .0024); em = (.060, .255, .195)
    P.top(tuple(P.skin), sleeve=0, tuck=True, neck="v", neck_drop=.02, ease=.001, folds=0, tris=700, hem_ink=False, pattern=_chestpaint(P)); m = lambda p: np.maximum(np.abs(p[:, 0]) - .028 - .24 * np.clip(P.neck_y + .01 - p[:, 1], 0, .10) + .5 * np.maximum(P.chest - .01 - p[:, 1], 0), np.maximum(P.chest - .075 - p[:, 1], p[:, 1] - P.neck_y - .03)); overlay(P, "ascot", m, .008, .016, lambda p, n: mixc(np.tile(np.array([.50, .40, .16]), (len(p), 1)), shade((.50, .40, .16), .55), ss(.4, .9, np.sin(p[:, 0] * 160 + p[:, 1] * 60)) * .8), 260, legs=False)
    P.coat(em, gap=(.030, .012, .070, .075), hem=P.J["LeftFoot"][1] + .055, sleeve=1.90, ease=.022, sease=.030, lapel="shawl", lining=(.50, .40, .16), flare=.055, folds=1.3, sfold=1.2, cuff=(.090, .010), cufft=(.115, .095, .11), pattern=_paisley(P, (.13, .40, .30), (.52, .42, .16)), tris=3300)
    y = P.waist + .015; overlay(P, "sash", lambda p: np.minimum(np.abs(p[:, 1] - y) - .026, np.maximum(np.abs(p[:, 0] - .055 - .10 * (y - p[:, 1])) - .017, np.maximum(y - .30 - p[:, 1], p[:, 1] - y))), .036, .011, lambda p, n: mixc(np.tile(np.array([.115, .095, .11]), (len(p), 1)), GOLD, (np.abs(np.abs(p[:, 1] - y) - .020) < .0025) * 1. + (p[:, 1] < y - .275) * 1.), 520, "all")
    P.hands(tris=760); knuckles(P, "Left"); knuckles(P, "Right"); P.pants((.115, .095, .11), hemw=.004, thigh=0, folds=.8, pattern=lambda s, p, n, a, y, c: stripes((.17, .14, .16), .020, .5, True)(P, p, n, a, y, c), pockets=False, fly=False); P.shoes("slipper", (.36, .065, .115), (.115, .095, .11)); return P
def _paisley(P, c1, c2):
    def f(s, p, n, a, y, c):
        g = .085; q = p * v(1, 1, 1); k = np.floor(np.stack([a * .17 / g + (np.floor(y / g) % 2) * .5, y / g], 1)).astype(int); u = np.stack([(a * .17 / g + (np.floor(y / g) % 2) * .5) % 1 - .5, (y / g) % 1 - .5], 1); fl = np.where((k.sum(1) % 2) == 0, 1., -1.); x, t = u[:, 0] * fl, u[:, 1]; r = np.hypot(x + .16 * np.maximum(t, 0) ** 1.4 * 3, t); d = r - .30 + .24 * np.maximum(t, 0); c = mixc(c, c1, (d < 0) * 1.); c = mixc(c, c2, (np.abs(d + .015) < .022) * 1.); return mixc(c, c2, (np.hypot(x, t + .08) < .07) * 1.)
    return f
def knuckles(P, side):
    b = P.b; hold(P, "knuck" + side, lambda q: np.minimum.reduce([torus(q, v(.004, off * b.hs, -.026), v(0, 0, 1) * 0 + v(1, 0, 0), .0145, .0062) for off in (.0345, .0118, -.0112, -.0330)] + [cap(q, v(.004, .036, -.040), v(.004, -.036, -.040), .0085)]), ((-.03, -.07, -.07), (.04, .07, .01)), lambda q, n: mixc(np.tile(np.array(GOLD), (len(q), 1)), (.36, .065, .115), (np.abs((q[:, 1] / .024) % 1 - .5) < .20) * 1.), side, 420, .0028)

@cast
def blaze_bellamy():
    """Blaze Bellamy, CEO. Every camera's his good side. Black-and-gold jacket, hair dyed like a burner on high, a blowtorch for a handshake."""
    P = Person("blaze_bellamy", bones=dict(Arm=1.12, neck=.95, UpLeg=1.05, Leg=1.05), skin="brown", body=dict(muscle=1.0, slim=.1), head=dict(jaw=1.08, square=.4, chin=1.2, cheek=1.3, nose=(1.05, 1.15, .2, .1), lips=1.15), seed=207)
    P.head(eyes=dict(open=.9, iris=(.42, .28, .08), tilt=.3), brows=dict(col=(.06, .045, .04), thick=1.1, angle=.4, arch=1.5, y=.003), mouth="grin", lines=.2, beard=beardpaint("full", (.075, .05, .045), .9))
    P.hair(lambda H: H.grow(H.roots(150, lambda q: (q[:, 1] > .050) & (np.abs(q[:, 0]) < .062)), lambda q: np.stack([-q[:, 0] * 3 + .15 * np.sin(q[:, 1] * 40), 1.35 + 0 * q[:, 0], -.10 + .8 * np.maximum(.03 - q[:, 2], 0) * 4], 1), .17, .0165, .10, steps=8, tip=.0015, jitter=.16, hug=False), (.60, .24, .05), root=(.42, .07, .04), light=(.66, .52, .12), dark=(.30, .05, .03), shell=.004, tris=2100, streak=(.64, .44, .08))
    H2 = Hair(P.h, seed=9, shell=.005); P.add(H2.part(paint_buzz(H2, (.09, .065, .06), (.05, .035, .035)), 500, .0044, 1.4, "sides")); _head_part(P, "boom", lambda q: np.minimum(cap(q, v(-.098, -.010, .0), v(-.060, -.070, .102), .0032), np.linalg.norm(q - v(-.054, -.072, .106), axis=1) - .008), (-.12, -.10, -.03), (-.03, .02, .13), (.12, .11, .12), 100, .0026)
    def flames(s, p, n, a, y, c):
        for side, sg in SIDES.items(): st, sa, sr = P.b.along(p, P.b.arm_pts(side)); m = (p[:, 0] * sg > P.J["LeftArm"][0] * .8) * (P.b.torso(p) > .012); L = P.b.arm_len(); h = (sum(L) - st) / .30; w = .55 + .45 * np.abs(np.sin(sa * 2.5 + .6 * np.sin(st * 30))); c = mixc(c, (.46, .10, .04), m * (h < w) * 1.); c = mixc(c, (.60, .30, .05), m * (h < w * .72) * 1.); c = mixc(c, (.62, .50, .12), m * (h < w * .42) * 1.); c = mixc(c, INK, m * (np.abs(h - w) < .025) * .8)
        f = n[:, 2] > .05; c = mixc(c, GOLD, f * (np.abs(p[:, 0] - .068 - .03 * ss(P.chest, P.neck_y, y)) < .0045) * (y > P.crotch) * 1.)
        for x in (.040, -.040): c = _buttons(P, p, n, y, c, x, np.linspace(P.waist - .01, P.chest + .015, 4), GOLD, .0095)
        return c
    P.top((.125, .11, .13), sleeve=1.93, hem=P.crotch - .01, neck="collar", ease=.012, sease=.012, trim=GOLD, folds=.9, pattern=flames, tris=2300, cuff=(.020, .002)); P.collar((.125, .11, .13), h=.050, w=.013, open=14, spread=.006, tris=300); V = logo_view(lambda V, y: (V.poly([(0, y + .075), (.030, y + .020), (.046, y + .030), (.050, y - .030), (.022, y - .062), (-.022, y - .062), (-.050, y - .030), (-.040, y + .022), (-.018, y + .005)], (.60, .30, .05)), V.poly([(.002, y + .025), (.022, y - .020), (.014, y - .052), (-.014, y - .052), (-.022, y - .018)], (.62, .50, .12))), y=P.crotch - .02, h=.12); apron(P, (.52, .50, .47), waist_only=True, hem=P.crotch - .22, pocket=False, art=dict(front=V), tris=560); badge(P, x=-.100, y=P.chest + .020, col=GOLD, w=.026, h=.012, off=.022)
    def torch(q): return np.minimum.reduce([cap(q, v(-.005, -.09, 0), v(-.005, .035, 0), .029), cap(q, v(-.005, .05, 0), v(-.005, .100, 0), .015), cap(q, v(-.005, .100, 0), v(.085, .125, 0), .0105, .0125), rbox(q, v(-.035, .070, 0), v(.022, .012, .009), .004)])
    hold(P, "torch", torch, ((-.07, -.13, -.04), (.11, .15, .04)), lambda q, n: mixc(np.tile(np.array([.46, .10, .07]), (len(q), 1)), (.52, .52, .55), (q[:, 1] > .045) * 1.), "Right", 360); hold(P, "flame", lambda q: np.maximum(np.linalg.norm((q - v(.150, .142, 0)) * v(.62, 1.5, 1.5), axis=1) - .040, -9), ((.08, .09, -.05), (.24, .20, .05)), lambda q, n: mixc(np.tile(np.array([.64, .34, .06]), (len(q), 1)), (.30, .48, .66), (q[:, 0] < .118) * 1.), "Right", 90)
    P.hands(tris=760, watch=GOLD); P.pants((.13, .115, .135), hemw=.0, thigh=.002, folds=.9, belt=(.10, .08, .08), buckle=GOLD); P.shoes("boot", (.40, .09, .05), (.12, .10, .11), lace=GOLD); return P

@cast
def the_landlord():
    """The Landlord. Rent is due. Plush burgundy bathrobe on the roof at sunset, white mane and chops, every deed in town in one fist."""
    P = Person("the_landlord", bones=dict(Arm=1.16, neck=.75, UpLeg=.98, Leg=.98, LeftUpLeg=1.08, RightUpLeg=1.08), skin="ruddy", body=dict(fat=.9, belly=1.15, muscle=.7, neck=1.25, hand=1.08), head=dict(size=1.07, w=1.08, jaw=1.25, square=.7, fat=.6, age=.95, brow=1.4, nose=(1.2, 1.6, .5, -.2)), seed=208)
    P.head(eyes=dict(open=.66, iris=(.28, .36, .42)), brows=dict(col=(.55, .54, .53), thick=2., angle=.9), mouth="teeth", lines=1., blush=1.4); wh = (.56, .55, .55)
    P.hair(lambda H: H.swept(length=.15, r=.0155, lift=.034, up=1.1, side=.0, n=140, jitter=.14), wh, dark=(.28, .27, .32), tris=1600); beard(P, wh, "chops", size=1.9, tris=900, dark=(.28, .27, .32)); my = P.h.mouth_y()
    _head_part(P, "cigar", lambda q: cap(q, v(.014, my - .001, .100), v(.052, my - .012, .172), .0085, .0095), (-.01, my - .04, .08), (.08, my + .03, .20), lambda q, n: mixc(np.tile(np.array([.27, .15, .08]), (len(q), 1)), (.62, .22, .06), (q[:, 2] > .160) * 1.), 100, .0026)
    fur = lambda s, p, n, a, y, c: mixc(_chestpaint(P)(s, p, n, a, y, c), (.50, .48, .47), (np.sin(p[:, 0] * 420 + 3 * np.sin(p[:, 1] * 200)) * np.sin(p[:, 1] * 360) > .35) * ss(.15, .10, np.hypot(p[:, 0], (y - P.chest + .01) * 1.3)) * (n[:, 2] > .1) * .8)
    P.top(tuple(P.skin), sleeve=0, tuck=True, neck="v", neck_drop=.02, ease=.001, folds=0, tris=1000, hem_ink=False, pattern=fur); necklace(P, GOLD, drop=.110, r=.0075, off=.006, pendant=lambda c: P.prop("key", lambda p: np.minimum.reduce([torus(p, c + v(0, -.012, .006), v(0, 0, 1), .017, .0055), cap(p, c + v(0, -.028, .006), c + v(0, -.088, .006), .0055), rbox(p, c + v(.013, -.078, .006), v(.011, .012, .004), .002)]), (c - v(.05, .11, .03), c + v(.05, .03, .04)), "Spine", GOLD, 240, .0028))
    robe = (.355, .060, .085); trim = (.54, .43, .18); P.coat(robe, gap=(.055, .040, .095, .090), hem=P.J["LeftLeg"][1] - .10, sleeve=1.82, ease=.034, sease=.034, lapel="shawl", lining=trim, flare=.040, folds=1.2, cuff=(.090, .012), cufft=trim, tris=2800, pattern=lambda s, p, n, a, y, c: mixc(mixc(c, trim, ss(.030, .026, np.abs(p[:, 0]) - np.interp(y, [P.J["LeftLeg"][1] - .10, P.waist, P.chest, P.neck_y], [.055, .040, .095, .090])) * (p[:, 2] > P.b.axis_z(y)) * 1.), shade(robe, .72), ss(.55, .75, noise(p, 150, 3)) * .5))
    y = P.waist - .02; overlay(P, "sash", lambda p: np.minimum(np.abs(p[:, 1] - y) - .024, np.maximum(np.abs(np.abs(p[:, 0] - .03) - .030 - .05 * (y - p[:, 1])) - .012, np.maximum(y - .24 - p[:, 1], p[:, 1] - y))), .046, .013, lambda p, n: mixc(np.tile(np.array(trim), (len(p), 1)), shade(trim, .55), (np.sin(p[:, 0] * 260 + p[:, 1] * 260) > .2) * .8), 560, "all")
    hold(P, "deeds", lambda q: np.minimum.reduce([cap(q, v(-.005 + dx, -.14, dz), v(-.005 + dx * 1.6, .17, dz * 1.8), .021) for dx, dz in ((0, 0), (.032, .014), (-.026, .022), (.010, -.030))]), ((-.10, -.18, -.09), (.10, .21, .09)), lambda q, n: mixc(np.tile(np.array([.56, .50, .37]), (len(q), 1)), (.44, .08, .09), (np.abs(q[:, 1] - .055) < .014) * 1.), "Left", 520, .0040)
    P.hands(tris=760, hair=.8); [hold(P, "ring" + s, lambda q: np.minimum(torus(q, v(-.006, .0125, -.012), v(1, 0, 0), .0165, .0055), rbox(q, v(-.006, .0125, -.036), v(.010, .010, .008), .003)), ((-.04, -.02, -.06), (.03, .05, .02)), lambda q, n: mixc(np.tile(np.array(GOLD), (len(q), 1)), (.15, .40, .30), (q[:, 2] < -.034) * 1.), s, 160, .0026) for s in SIDES]
    P.pants((.42, .44, .50), length=2., pattern=stripes((.30, .33, .42), .030, .4, True), folds=1.3, hemw=.012, pockets=False, fly=False); P.shoes("slipper", robe, trim); return P

@cast
def the_sandman():
    """The Sandman. Seven feet of sleep debt. Midnight robe full of stars, a nightcap that never ends, a beard that pours, a sack of tomorrow's yawns."""
    P = Person("the_sandman", bones=dict(Arm=1.10, ForeArm=1.10, Hand=1.08, UpLeg=1.16, Leg=1.16, Spine01=1.06, neck=1.1), skin=(.56, .45, .27), body=dict(slim=.35, muscle=.2, hand=1.2), head=dict(size=1.06, w=.94, jawlen=.012, age=1.1, nose=(1.6, 1.0, .5, -.7), ear=1.3, brow=1.3), seed=209)
    P.head(eyes=dict(open=.62, iris=(.66, .56, .20), shadow=(.30, .20, .34), tilt=-.6, size=1.05), brows=dict(col=(.62, .54, .36), thick=2.1, angle=-.2, arch=1.), mouth="flat", lines=1.2, blush=0, freckles=30)
    sand = (.58, .47, .26); beard(P, sand, size=3.6, tris=1500, dark=(.33, .23, .12), light=(.66, .58, .38)); P.hair(lambda H: H.grow(H.roots(80, lambda q: q[:, 1] < .05), lambda q: np.stack([q[:, 0] * 2, -1 + 0 * q[:, 0], -.4 + 0 * q[:, 0]], 1), .16, .013, .014, jitter=.1), sand, shell=.007, tris=1100, dark=(.33, .23, .12)); nv = (.095, .095, .255); gd = (.62, .52, .22)
    def capf(q):
        d = smax(P.h.skull_l(q) - .018, .050 - q[:, 1] + .10 * q[:, 2], .006); pts = [v(0, .125, -.03), v(.045, .200, -.085), v(.115, .195, -.130), v(.165, .110, -.145), v(.180, .0, -.135)]; r = [.082, .056, .038, .026, .017]
        for i in range(4): d = smin(d, cap(q, pts[i], pts[i + 1], r[i], r[i + 1]), .02)
        m = P.h.skull_l(q) - .027; band = np.maximum(m, np.abs(q[:, 1] - .10 * q[:, 2] - .054) - .015); return np.minimum(np.minimum(d, band), np.linalg.norm(q - v(.182, -.022, -.134), axis=1) - .030)
    def capp(q, n): c = starry(q * 1.0, nv, gd, .055); c = mixc(c, (.58, .55, .48), (np.abs(q[:, 1] - .10 * q[:, 2] - .054) < .017) * (P.h.skull_l(q) < .034) * 1.); return mixc(c, gd, (np.linalg.norm(q - v(.182, -.022, -.134), axis=1) < .034) * 1.)
    _head_part(P, "cap", capf, (-.14, -.07, -.20), (.23, .28, .15), capp, 1000, .0044, 1.2)
    P.coat(nv, gap=(.020, .010, .010, .030), hem=P.J["LeftFoot"][1] + .02, sleeve=1.86, ease=.028, sease=.040, lapel=None, lining=(.40, .33, .19), flare=.075, folds=1.4, sfold=1.3, cuff=(.070, .014), cufft=gd, tris=3000, pattern=lambda s, p, n, a, y, c: mixc(starry(p, nv, gd, .115), gd, (np.abs(y - P.J["LeftFoot"][1] - .055) < .020) * 1.))
    y = P.waist + .02; overlay(P, "rope", lambda p: np.minimum(np.abs(p[:, 1] - y) - .014, np.maximum(np.abs(p[:, 0] - .05) - .010, np.maximum(y - .34 - p[:, 1], p[:, 1] - y))), .046, .016, lambda p, n: mixc(np.tile(np.array([.50, .40, .22]), (len(p), 1)), (.28, .20, .11), (np.sin((p[:, 0] + p[:, 1]) * 330) > .2) * .8), 420, "all")
    c = v(-.24 - .02, P.crotch + .02, .05); P.prop("sack", lambda p: smin(ell(p, c, (.080, .115, .080)), np.maximum(cap(p, c + v(0, .10, 0), c + v(.01, .16, 0), .026, .046), -9), .025), (c - v(.13, .16, .13), c + v(.13, .24, .13)), "Hips", lambda p, n: mixc(mixc(np.tile(np.array([.40, .30, .17]), (len(p), 1)) * (1 + .10 * grain(p, 7, 80))[:, None], (.22, .15, .09), (np.abs(p[:, 1] - c[1] - .105) < .010) * 1.), sand, (p[:, 1] > c[1] + .175) * 1.), 420, .0050)
    def glass(q): t = np.abs(q[:, 1] - .10); r = np.hypot(q[:, 0] + .005, q[:, 2]); return np.minimum.reduce([np.maximum((r - .010 - .042 * ss(0, .055, t)) * .8, t - .078), np.maximum(r - .060, np.abs(t - .086) - .009)] + [cap(q, v(-.005 + .050 * np.cos(i * 2.09), .02, .050 * np.sin(i * 2.09)), v(-.005 + .050 * np.cos(i * 2.09), .18, .050 * np.sin(i * 2.09)), .0052) for i in range(3)] + [cap(q, v(-.005, -.05, 0), v(-.005, .02, 0), .012)])
    hold(P, "hourglass", glass, ((-.08, -.07, -.075), (.07, .21, .075)), lambda q, n: mixc(mixc(np.tile(np.array([.40, .46, .50]), (len(q), 1)), sand, (np.abs(q[:, 1] - .055) < .025) * 1. + (np.abs(q[:, 1] - .135) < .012) * 1.), gd, (np.abs(np.abs(q[:, 1] - .10) - .086) < .011) * 1. + (np.hypot(q[:, 0] + .005, q[:, 2]) > .0445) * 1.), "Left", 620, .0034)
    P.hands(tris=800); P.pants(nv, folds=.8, pockets=False, fly=False); P.shoes("slipper", (.36, .12, .16), gd); return P
def starry(p, base, gold, g):
    c = np.tile(np.array(base), (len(p), 1)) * (1 + .07 * grain(p, 3, 45))[:, None]; k = np.floor(p / g).astype(int); h = (k[:, 0] * 73856093 ^ k[:, 1] * 19349663 ^ k[:, 2] * 83492791) & 0xffff; o = np.stack([(h % 97) / 97., (h % 89) / 89., (h % 83) / 83.], 1) * .5 + .25; u = p - (k + o) * g; r = np.linalg.norm(u, axis=1); a = np.arctan2(u[:, 1], u[:, 0] + u[:, 2]); R = g * (.12 + .10 * ((h % 7) / 6.)); return mixc(c, gold, (r < R * (.62 + .38 * np.cos(a * 5))) * (h % 3 > 0) * 1.)
