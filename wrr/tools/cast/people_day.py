"""The everyday crowd: bus stop, morning bus, dine and dash, porch pirates."""
from props import *
CAST = {}
def cast(f): CAST[f.__name__] = f; return f

@cast
def sir_sendsback():
    """Sir Sends-It-Back. Ordered it medium rare, sent it back three times. Green blazer, silk cravat, nose in the air."""
    P = Person("sir_sendsback", skin="pale", bones=dict(Leg=1.05, UpLeg=1.05, Arm=.92), body=dict(slim=.7), head=dict(w=.92, jaw=.88, jawlen=.008, chin=1.15, nose=(1.45, .82, .5, .9), cheek=1.2), seed=3)
    P.head(eyes=dict(open=.62, iris=(.22, .34, .20), tilt=.4), brows=dict(col=(.38, .10, .05), thick=.85, angle=-.15, arch=1.3, y=.004), mouth="sneer", lines=.35, blush=.5, beard=beardpaint("goatee", (.42, .12, .05), .9))
    P.hair(lambda H: H.swept(length=.10, r=.0125, lift=.020, up=1.0, n=95, jitter=.10), (.47, .115, .045)); moustache(P, (.45, .11, .045), w=.034, droop=.002, curl=.012, r=.0062)
    P.top((.60, .58, .54), sleeve=0, tuck=True, neck="collar", tris=700, folds=.6)
    m = lambda p: np.maximum(np.abs(p[:, 0]) - .030 - .10 * np.clip(P.neck_y - p[:, 1], 0, .13) - .006 * np.sin(p[:, 1] * 120), np.maximum(P.chest - .055 - p[:, 1], p[:, 1] - P.neck_y - .030))
    overlay(P, "cravat", m, .012, .022, lambda p, n: mixc(np.tile(np.array([.62, .56, .44]), (len(p), 1)), shade((.62, .56, .44), .5), ss(.4, .9, np.sin(p[:, 1] * 120 + p[:, 0] * 60)) * .8), 260, legs=False)
    P.coat((.115, .32, .175), gap=(.060, .040, .050, .045), hem=P.crotch - .035, lapel="notch", lining=(.38, .30, .12), cuff=(.024, -.004), cufft=(.60, .58, .54), sleeve=1.97)
    P.hands(tris=700); P.pants((.13, .125, .15), hemw=.004, thigh=.002, crease=True, folds=.8); P.shoes("dress", (.34, .17, .085), (.12, .09, .08)); return P

@cast
def coupon_clipper():
    """The Coupon Clipper. Seventy-four, four coupons, zero mercy. Teal puffer, purple cat-eye glasses, red bag."""
    P = Person("coupon_clipper", "f", bones=dict(UpLeg=.86, Leg=.86, Arm=.96, Spine01=.97), skin="tan", body=dict(fat=.75, belly=.4, bust=.7, butt=.5, neck=1.1), head=dict(size=1.05, w=1.06, jaw=1.15, fat=.7, age=1., nose=(1.1, 1.35, .3, -.3), ear=1.1), seed=4)
    P.head(eyes=dict(open=.9, iris=(.20, .13, .08), lash=.5), brows=dict(col=(.50, .49, .50), thick=1.0, angle=.55, arch=.5), mouth="frown", lines=1., lip=(.52, .16, .20), blush=.7)
    P.hair(lambda H: (H.swept(length=.10, r=.013, lift=.012, n=100, jitter=.08), H.bun((0, .128, -.085), .044)), (.56, .55, .57), dark=(.30, .29, .34)); glasses(P, (.30, .09, .42), "cat", size=1.12, thick=.0042)
    P.top((.12, .38, .41), sleeve=1.92, hem=P.crotch - .055, ease=.034, sease=.026, neck="turtle", neck_drop=0, folds=0, sfold=0, tris=2600, detail=lambda s, p, d: _puff(P, p, d), pattern=lambda s, p, n, a, y, c: _puffink(P, p, n, a, y, c), hem_ink=False)
    strap(P, (.50, .07, .07), a=(.120, None), b_=(-.230, P.crotch + .03), off=.052); bag(P, (.52, .075, .075), at=(-.275, P.crotch - .02, .055), size=(.034, .062, .088), tilt=-18)
    P.hands(tris=640, nails=(.50, .12, .16)); P.pants((.115, .13, .25), folds=.8, hemw=.004); P.shoes("sneaker", (.56, .55, .54), (.60, .59, .58), lace=(.45, .45, .5)); return P
def _puff(P, p, d):
    y, a, _ = P.b.polar(p); s = np.zeros(len(p)); t = P.b.torso(p)
    arm = ss(.030, .055, t); 
    for side in SIDES: st, _, r = P.b.along(p, P.b.arm_pts(side)); s = np.where((p[:, 0] * SIDES[side] > 0), st, s)
    u = np.where(arm > .5, s, y); return d - .010 * (np.abs(np.sin(u * np.pi / .070)) ** .55 - .55)
def _puffink(P, p, n, a, y, c):
    s = np.zeros(len(p)); arm = ss(.030, .055, P.b.torso(p))
    for side in SIDES: st, _, r = P.b.along(p, P.b.arm_pts(side)); s = np.where((p[:, 0] * SIDES[side] > 0), st, s)
    k = np.abs(np.sin(np.where(arm > .5, s, y) * np.pi / .070)); c = mixc(c, INK, ss(.16, .05, k) * .75); c = mixc(c, lite(c.mean(0), 1.25), ss(.8, 1, k) * .3); return mixc(c, INK, (np.abs(p[:, 0]) < .0018) * (n[:, 2] > .2) * (arm < .5) * .8)

@cast
def lot_pete():
    """Parking Lot Pete. Guards one spot. It isn't his. Lavender curls, bomber jacket, headphones he can't hear you through."""
    P = Person("lot_pete", bones=dict(UpLeg=.96, Leg=.96, Arm=1.05), skin="fair", body=dict(fat=.8, belly=.8, neck=1.15), head=dict(size=1.02, w=1.04, jaw=1.12, fat=.55, nose=(1., 1.35, 0, .2)), seed=5)
    P.head(eyes=dict(open=.72, iris=(.30, .20, .12)), brows=dict(col=(.16, .11, .10), thick=1.5, angle=.8), mouth="frown", lines=.2, beard=beardpaint("stubble", (.24, .17, .16)))
    P.hair(lambda H: H.curls(130, r=.0165, out=.014, where=lambda q: q[:, 1] > .025), (.47, .36, .60), dark=(.24, .16, .34)); headphones(P)
    P.top((.105, .10, .115), sleeve=0, ease=.006, tris=800, neck="crew", folds=.7)
    P.coat((.30, .325, .125), gap=(.075, .070, .060, .060), hem=P.crotch + .045, sleeve=1.93, ease=.026, sease=.020, zip=(.50, .49, .47), cuff=(.045, -.006), lining=(.45, .20, .08), flare=-.008, pattern=lambda s, p, n, a, y, c: _rib(P, p, y, c, P.crotch + .045))
    P.hands(tris=640); P.pants((.26, .165, .10), thigh=.010); P.shoes("sneaker", (.40, .41, .43), (.58, .57, .55)); return P
def _rib(P, p, y, c, hem, h=.045): m = (y < hem + h) * (P.b.torso(p) < .06); a = np.arctan2(p[:, 0], p[:, 2]); c = mixc(c, shade(c.mean(0), .6), m * (np.sin(a * 60) > .2) * .8); return mixc(c, INK, m * (np.abs(y - hem - h + .001) < .0022) * .8)

@cast
def window_warrior():
    """The Window Seat Warrior. That seat is medical. Big red curls, tiny patience, mint cardigan with a brooch."""
    P = Person("window_warrior", "f", bones=dict(UpLeg=1.0, Leg=1.0, Arm=.84, ForeArm=.95, Hand=.95), skin="fair", body=dict(slim=.5, bust=.35, butt=.3), head=dict(w=.94, nose=(1.25, .85, .3, .5), jaw=.9, chin=1.1), seed=6)
    P.head(eyes=dict(open=1.1, iris=(.20, .30, .20), shadow=(.30, .42, .36)), brows=dict(col=(.30, .115, .06), thick=.7, angle=.9, arch=.8), mouth="pout", lines=.3, lip=(.58, .17, .15), blush=.6)
    P.hair(lambda H: H.curls(210, r=.022, out=.055), (.40, .135, .06), dark=(.17, .05, .03), tris=2300, vox=.0050); glasses(P, (.42, .28, .14), "cat", size=1.05)
    P.top((.58, .55, .50), sleeve=0, tuck=True, neck="crew", tris=700, folds=.5); necklace(P, (.55, .26, .10), drop=.055, beads=1, r=.0085)
    P.coat((.355, .52, .40), gap=(.030, .022, .040, .060), hem=P.waist - .055, sleeve=1.9, ease=.013, sease=.010, cuff=(.030, .000), folds=.9, pattern=lambda s, p, n, a, y, c: _buttons(P, p, n, y, c, .037, (P.waist - .02, P.waist + .05, P.chest - .05), (.55, .44, .20)))
    P.hands(tris=640, nails=(.55, .13, .12)); P.pants((.355, .075, .125), hemw=.002, thigh=.004, waist=P.waist + .02, crease=True, belt=(.12, .07, .06)); P.shoes("flat", (.13, .10, .12), (.09, .08, .09)); return P
def _buttons(P, p, n, y, c, x, ys, col, r=.0085):
    for yy in ys: d = np.hypot(p[:, 0] - x, y - yy); c = mixc(c, INK, (d < r + .002) * (n[:, 2] > 0) * .9); c = mixc(c, col, (d < r) * (n[:, 2] > 0) * 1.)
    return c

@cast
def manspreader():
    """The Manspreader. Two seats, one ticket. Basketball shorts in any weather, slides with socks."""
    P = Person("manspreader", bones=dict(Arm=1.12, UpLeg=1.08, Leg=1.04, LeftUpLeg=1.12, RightUpLeg=1.12), skin="brown", body=dict(fat=.45, belly=.35, muscle=.55, leg=1.1), head=dict(size=1.0, w=1.02, jaw=1.12, square=.7, nose=(1., 1.5, 0, 0), lips=1.25), seed=7)
    P.head(eyes=dict(open=.62), brows=dict(col=(.07, .05, .05), thick=1.3, angle=.2), mouth="smirk", beard=beardpaint("full", (.085, .06, .055)))
    P.hair(lambda H: None, (.085, .065, .06), buzz=True, shell=.007, tris=700, dark=(.05, .04, .04)); ballcap(P, (.50, .32, .07), back=True, brim=(.10, .10, .13), y=.052)
    V = logo_view(lambda V, y: (V.line([(-.06, y + .05), (.055, y + .05), (-.01, y - .055)], .020, (.60, .56, .50), taper=False, smooth=False),), y=P.chest - .03)
    P.top((.105, .125, .235), sleeve=0, hem=P.crotch - .03, ease=.016, neck="scoop", trim=(.52, .34, .08), art=dict(front=V, back=V), folds=1.1, tris=2300); P.hands(start=-.03, tris=1200, tattoo=_band_tattoo)
    P.pants((.105, .125, .235), length=1.12, ease=.030, thigh=.016, hemw=.026, side_stripe=(.52, .34, .08), pockets=False, fly=False, folds=1.3); P.legs(start=.33, sock=(.58, .57, .55), sock_h=.115); P.shoes("slipper", (.09, .09, .11), (.16, .16, .18)); return P
def _band_tattoo(P, side, t, a, n, c): return mixc(c, shade(P.skin, .45), ((np.abs(t - .135) < .008) | ((np.abs(t - .160 - .010 * np.sin(a * 5)) < .004))) * .8) if side == "Left" else c

@cast
def tab_dodger():
    """The Tab Dodger. Goes to the bathroom when the bill comes. Slick hair, silk shirt, running shoes, always running shoes."""
    P = Person("tab_dodger", bones=dict(Arm=.96), skin="olive", body=dict(slim=.35, muscle=.1), head=dict(w=.95, jaw=.95, nose=(1.2, .95, .5, -.1), chin=1.05), seed=8)
    P.head(eyes=dict(open=.75, iris=(.16, .11, .07), look=.7), brows=dict(col=(.06, .045, .045), thick=1.15, angle=.1, arch=.9), mouth="smirk", beard=beardpaint("stubble", (.14, .11, .11), 1.2), lines=.15)
    P.hair(lambda H: H.swept(length=.13, r=.010, lift=.010, up=.1, n=120, jitter=.04), (.075, .062, .075), light=(.26, .25, .32), dark=(.03, .025, .035))
    P.top((.40, .10, .24), sleeve=1.55, hem=P.crotch + .01, ease=.014, neck="v", neck_drop=.02, cuff=(.045, .006), loose=.006, pattern=lambda s, p, n, a, y, c: _placket(P, p, n, y, stripes((.52, .17, .33), .022, .5, True)(P, p, n, a, y, c)), folds=1.2); P.collar((.42, .11, .25), h=.038, w=.058, open=34, spread=.006)
    necklace(P, drop=.075, r=.0035); P.hands(tris=800, watch=(.58, .45, .13), hair=.6); P.pants((.125, .115, .135), hemw=.000, thigh=.002, belt=(.40, .22, .10), folds=.9); P.shoes("sneaker", (.55, .55, .55), (.55, .20, .10), accent=(.50, .12, .09)); return P
def _placket(P, p, n, y, c, w=.012): f = (n[:, 2] > .15); c = mixc(c, INK, f * (np.abs(np.abs(p[:, 0]) - w) < .0013) * .6); return mixc(c, (.56, .54, .50), f * (np.hypot(p[:, 0], ((y / .055) % 1 - .5) * .055) < .0055) * 1.)

@cast
def split_steve():
    """Split-Check Steve. Had the water. Brought a calculator. Sweater vest, bow tie, exact change."""
    P = Person("split_steve", bones=dict(UpLeg=.93, Leg=.93, Arm=.88, neck=1.1), skin="pale", body=dict(fat=.15, belly=.35, slim=.2), head=dict(size=1.05, w=.98, jaw=.9, nose=(1.15, 1.1, 0, .6), ear=1.25, chin=.8, hairline=.012), seed=9)
    P.head(eyes=dict(open=1.15, iris=(.20, .28, .38)), brows=dict(col=(.30, .20, .11), thick=.8, angle=.3, arch=.4), mouth="flat", blush=.6, lines=.25)
    P.hair(lambda H: H.parted(length=.062, r=.0115, lift=.006, part=.038, n=120, fall=2.2, jitter=.05), (.36, .235, .12)); glasses(P, (.09, .08, .10), "square", thick=.0040)
    P.top((.55, .57, .62), sleeve=1.93, tuck=True, neck="collar", cuff=(.040, .003), folds=.7, tris=1500, pattern=lambda s, p, n, a, y, c: stripes((.30, .38, .55), .015, .18, True)(P, p, n, a, y, c)); P.collar((.57, .58, .62), h=.034, open=24); bowtie(P, (.50, .12, .10))
    P.top((.38, .27, .085), sleeve=0, hem=P.waist - .05, neck="v", neck_drop=.035, ease=.023, trim=(.27, .16, .06), name="vest", tris=1500, pattern=lambda s, p, n, a, y, c: _argyle(p, a, y, c)); badge(P, x=.075, y=P.chest - .045, col=(.16, .17, .20), w=.020, h=.030, off=.024)
    P.hands(tris=640); P.pants((.32, .28, .21), hemw=-.002, crease=True, belt=(.16, .09, .06)); P.shoes("dress", (.20, .105, .06)); return P
def _argyle(p, a, y, c): u, t = a * .16 / .075, y / .100; d = np.abs((u % 1) - .5) + np.abs((t % 1) - .5); c = mixc(c, (.42, .115, .09), (d < .34) * (np.abs(a) < 1.2)); e = np.minimum(np.abs((u + t) % 1 - .5), np.abs((u - t) % 1 - .5)); return mixc(c, (.58, .52, .38), (e < .025) * (np.abs(a) < 1.2) * .8)

@cast
def birthday_guy():
    """Birthday Guy. It has been his birthday since March. Party hat, loud shirt, nobody else's cake is safe."""
    P = Person("birthday_guy", bones=dict(UpLeg=.95, Leg=.95, Arm=1.02), skin="ruddy", body=dict(fat=.7, belly=1.), head=dict(size=1.03, w=1.05, jaw=1.05, fat=.6, nose=(.95, 1.4, 0, .5)), seed=10)
    P.head(eyes=dict(open=1.1, iris=(.20, .32, .42)), brows=dict(col=(.33, .19, .09), thick=1.2, angle=-.2, arch=1.), mouth="grin", blush=1.2)
    P.hair(lambda H: (H.parted(length=.07, r=.013, lift=.014, part=0, n=100, fall=.8, jitter=.35), H.fringe(length=.035, n=10, r=.010)), (.50, .31, .12)); cone(P, (.42, .12, .40), (.60, .50, .13)); beard(P, (.46, .27, .10), size=.7, tris=800)
    P.top((.115, .36, .47), sleeve=.62, hem=P.crotch - .005, ease=.018, loose=.010, neck="v", sease=.022, pattern=lambda s, p, n, a, y, c: _placket(P, p, n, y, print_spots([(.60, .22, .12), (.58, .47, .12), (.58, .55, .50)], .026)(P, p, n, a, y, c)), folds=.7); P.collar((.13, .38, .49), h=.030, w=.056, open=36, spread=.006)
    P.hands(tris=950, hair=.5); P.pants((.43, .36, .245), length=1.10, ease=.018, thigh=.012, hemw=.018, folds=1.); P.legs(start=.33, sock=(.57, .56, .54), sock_h=.06); P.shoes("sneaker", (.56, .55, .53), (.56, .55, .52), accent=(.12, .30, .45)); return P

@cast
def mr_comped():
    """Mr. Comped. Has never paid for a dessert. Camel suit, comb-over, a finger already in the air."""
    P = Person("mr_comped", bones=dict(Arm=.98), skin="warm", body=dict(fat=.55, belly=.75, neck=1.1), head=dict(w=1.02, jaw=1.08, fat=.55, age=.8, nose=(1.2, 1.35, .6, -.4), hairline=.028), seed=11)
    P.head(eyes=dict(open=.8, iris=(.22, .16, .10)), brows=dict(col=(.22, .19, .18), thick=1.4, angle=.6), mouth="frown", lines=.9, blush=.8)
    P.hair(lambda H: (H.grow(H.roots(70, lambda q: q[:, 1] < .055), lambda q: np.stack([0 * q[:, 0], -1 + 0 * q[:, 0], -.6 + 0 * q[:, 0]], 1), .04, .011, .008), [H.lock([(.072, .072, z), (.035, .134, z + .004), (-.030, .137, z + .006), (-.075, .085, z + .002)], .0060, .003, .3) for z in np.linspace(-.060, .045, 9)]), (.25, .215, .20), shell=.0)
    moustache(P, (.24, .20, .19), w=.036, droop=.007, r=.0090); P.top((.55, .53, .50), sleeve=0, tuck=True, neck="collar", tris=700, folds=.5); P.collar((.57, .55, .52), h=.034, open=22); tie(P, (.38, .08, .09), stripe=(.52, .40, .14), w=.034)
    P.coat((.46, .33, .185), gap=(.120, .085, .055, .040), hem=P.crotch - .045, lapel="wide", lining=(.33, .10, .10), sleeve=1.97, cuff=(.024, -.004), cufft=(.55, .53, .50), ease=.022, pattern=lambda s, p, n, a, y, c: _pocketsq(P, p, n, y, c, (.42, .09, .10))); P.hands(tris=640, watch=(.58, .45, .13)); P.pants((.43, .31, .175), crease=True, belt=(.13, .08, .06), hemw=.004); P.shoes("dress", (.17, .085, .05)); return P
def _pocketsq(P, p, n, y, c, col, x=.105): u, t = p[:, 0] - x, y - P.chest - .010; f = (n[:, 2] > 0); c = mixc(c, INK, f * (np.abs(t) < .0016) * (np.abs(u) < .030) * .9); return mixc(c, col, f * (t > .001) * (t < .022 - np.abs(np.abs(u) - .011) * 1.2) * (np.abs(u) < .024) * 1.)

@cast
def the_critic():
    """The Critic. Gave a hospital two stars. All black, long scarf, notebook, disappointment."""
    P = Person("the_critic", "f", bones=dict(UpLeg=1.08, Leg=1.08, Arm=.88, neck=1.25), skin="deep", body=dict(slim=.6, bust=.3, butt=.2), head=dict(w=.93, jaw=.9, cheek=1.35, nose=(1.15, 1.15, .1, .2), lips=1.35), seed=12)
    P.head(eyes=dict(open=.62, tilt=.6, shadow=(.30, .16, .34)), brows=dict(col=(.045, .035, .04), thick=.8, angle=-.1, arch=1.7, y=.004), mouth="pout", lip=(.42, .07, .13), lines=.15)
    P.hair(lambda H: None, (.50, .49, .52), buzz=True, shell=.008, tris=800, dark=(.27, .26, .30)); glasses(P, (.10, .09, .10), "round", size=1.18, thick=.0040)
    P.top((.10, .092, .11), sleeve=0, tuck=True, neck="turtle", ease=.006, tris=1000, folds=.8); P.coat((.135, .125, .15), gap=(.10, .085, .080, .075), hem=P.J["LeftLeg"][1] - .02, sleeve=1.88, ease=.020, sease=.016, lapel="shawl", lining=(.36, .10, .16), flare=.030, tris=2800)
    m = lambda p: np.maximum(np.minimum(np.abs(p[:, 0] - .062) - .026, np.maximum(np.abs(p[:, 0] + .060) - .026, P.waist + .02 - p[:, 1])), np.maximum(P.crotch - .02 - p[:, 1], p[:, 1] - P.neck_y - .02)); fr = lambda p, n: mixc(mixc(np.tile(np.array([.46, .11, .13]), (len(p), 1)), (.56, .42, .16), ((p[:, 1] / .055) % 1 < .16) * 1.), INK, (p[:, 1] < P.crotch + .012) * (np.sin(p[:, 0] * 700) > .1) * .9)
    overlay(P, "scarf", m, .026, .012, fr, 360); o = v(0, P.neck_y + .035, float(P.b.axis_z(P.neck_y)) + .010); P.prop("scarfn", lambda p: torus(p, o, unit(v(0, 1, .25)), .070, .024) - .003 * np.sin(np.arctan2(p[:, 0], p[:, 2] - o[2]) * 9), (o - .12, o + .12), "neck", fr, 420)
    hold(P, "notebook", lambda q: rbox(q, v(.02, .045, .012), v(.055, .070, .010), .003), ((-.05, -.04, -.01), (.09, .13, .04)), lambda q, n: mixc(np.tile(np.array([.40, .09, .10]), (len(q), 1)), WHITE, (np.abs(q[:, 2] - .012) < .006) * 1.), "Left", 60)
    P.hands(tris=640, nails=(.42, .07, .13)); P.pants((.105, .098, .115), hemw=-.004, thigh=.0, folds=.8); P.shoes("boot", (.10, .09, .10), (.07, .06, .07), lace=(.20, .18, .20)); return P

@cast
def porch_pirate():
    """The Porch Pirate. Hood up, shades on, skull bandana. Your package is a hobby."""
    P = Person("porch_pirate", bones=dict(Arm=1.0, UpLeg=.98, Leg=.98), skin="fair", body=dict(muscle=.25, slim=.1), head=dict(jaw=1.0, nose=(1.05, 1.05, .3, 0)), seed=13)
    P.head(eyes=dict(open=.7), brows=dict(col=(.36, .15, .06), thick=1.2, angle=.9), mouth="smirk", beard=beardpaint("stubble", (.40, .19, .09)), freckles=14)
    P.hair(lambda H: H.fringe(length=.062, n=15, r=.0105, side=.5, y=.074, lift=.010), (.44, .18, .065), shell=.0, tris=600); glasses(P, (.06, .055, .07), "wrap", lens=(.075, .07, .10), thick=.0036); hood(P, (.135, .15, .255))
    V = logo_view(_skull, y=P.chest - .035); P.top((.135, .15, .255), sleeve=1.94, hem=P.crotch - .005, ease=.022, sease=.018, neck="crew", cuff=(.045, -.004), folds=1.4, art=dict(front=V), pattern=lambda s, p, n, a, y, c: _kanga(P, p, n, y, _rib(P, p, y, c, P.crotch - .005, .05)), tris=2300)
    P.hands(tris=640, glove=(.10, .09, .11)); P.pants((.19, .255, .37), folds=1.4, thigh=.010, hemw=.016, pattern=lambda s, p, n, a, y, c: _faded(P, p, n, y, c)); P.shoes("sneaker", (.12, .12, .16), (.57, .56, .54), lace=(.60, .58, .56), toe=(.56, .55, .53)); return P
def _skull(V, y):
    W = (.56, .54, .50); V.oval((0, y + .012), .034, .032, W); V.poly([(-.020, y - .010), (.020, y - .010), (.016, y - .036), (-.016, y - .036)], W)
    for s in (1, -1): V.oval((s * .013, y + .008), .0095, .0105, INK); V.line([(s * .058, y - .062), (s * -.058, y - .030)], .012, W, taper=False); V.dot((s * .060, y - .056), .009, W); V.dot((s * .060, y - .028), .009, W); V.line([(s * .006, y - .016), (s * .006, y - .034)], .0022, INK, taper=False)
    V.poly([(-.004, y - .006), (.004, y - .006), (0, y + .002)], INK)
def _kanga(P, p, n, y, c): x = np.abs(p[:, 0]); m = seg_dist(x, y, [(.050, P.waist + .01), (.105, P.waist - .055), (.105, P.crotch + .055), (0, P.crotch + .055)]); top = seg_dist(x, y, [(0, P.waist + .01), (.050, P.waist + .01)]); c = mixc(c, INK, (n[:, 2] > .1) * (np.minimum(m, top) < .0018) * .8); d = np.minimum(seg_dist(p[:, 0], y, [(.030, P.neck_y - .02), (.036, P.chest - .02)]), seg_dist(p[:, 0], y, [(-.030, P.neck_y - .02), (-.040, P.chest + .005)])); return mixc(c, (.58, .57, .54), (n[:, 2] > .1) * (d < .0042) * 1.)
def _faded(P, p, n, y, c): return mixc(c, lite(c.mean(0), 1.45), ss(.3, .9, n[:, 2]) * ss(.28, .0, np.abs(y - P.J["LeftUpLeg"][1] + .16)) * (.6 + .4 * noise(p, 60, 4)) * .55)

@cast
def lookout_larry():
    """Lookout Larry. Whistles when he sees a cop. Also when he sees a dog. Bucket hat, binoculars, fishing vest."""
    P = Person("lookout_larry", bones=dict(UpLeg=1.04, Leg=1.06, Arm=.86, neck=1.35, Spine01=1.05), skin="ruddy", body=dict(slim=.85), head=dict(w=.88, jaw=.85, jawlen=.010, chin=.75, nose=(1.55, 1.0, .7, -.5), ear=1.35), seed=14)
    P.head(eyes=dict(open=1.35, iris=(.24, .33, .36), look=-.5), brows=dict(col=(.32, .21, .12), thick=.8, angle=-.5, arch=.9, y=.004), mouth="teeth", lines=.5, beard=beardpaint("stubble", (.34, .23, .16)))
    P.hair(lambda H: H.grow(H.roots(60, lambda q: q[:, 1] < .05), lambda q: np.stack([q[:, 0] * 2, -1 + 0 * q[:, 0], -.3 + 0 * q[:, 0]], 1), .055, .010, .010, jitter=.3), (.36, .235, .12), shell=.006, tris=800); bucket(P, (.40, .36, .22), y=.078, flare=.036, band=(.16, .19, .12))
    P.top((.42, .13, .09), sleeve=1.93, hem=P.crotch + .01, neck="crew", ease=.012, sease=.012, pattern=lambda s, p, n, a, y, c: plaid((.13, .10, .11), (.56, .47, .22), .050)(P, p, n, a, y, c), tris=1700); P.top((.29, .285, .165), sleeve=0, hem=P.waist - .06, ease=.028, neck="v", neck_drop=.06, name="vest", tris=1300, cut=lambda p: -np.maximum(np.abs(p[:, 0]) - .030, .01 - (p[:, 2] - P.b.axis_z(p[:, 1]))), pattern=lambda s, p, n, a, y, c: _pockets(P, p, n, y, c))
    z = P.front(P.chest) + .052; y0 = P.chest - .015; B = lambda p: np.minimum.reduce([union(.004, cap(p, v(s * .030, y0 + .026, z), v(s * .030, y0 - .030, z + .004), .019, .025), cap(p, v(s * .030, y0 + .026, z), v(s * .030, y0 + .042, z), .014)) for s in (1, -1)] + [rbox(p, v(0, y0 + .004, z), v(.020, .018, .010), .004)])
    P.prop("binoc", B, ((-.08, y0 - .07, z - .05), (.08, y0 + .07, z + .05)), "Spine", lambda p, n: mixc(np.tile(np.array([.10, .095, .11]), (len(p), 1)), (.30, .42, .50), (p[:, 1] < y0 - .048) * 1.), 420, .0032); necklace(P, (.12, .10, .09), drop=.105, r=.004, off=.034)
    P.hands(tris=640); P.pants((.235, .23, .16), hemw=.010, thigh=.010, folds=1.3); P.shoes("boot", (.27, .165, .085), (.10, .08, .07), lace=(.46, .36, .18)); return P
def _pockets(P, p, n, y, c):
    f = (n[:, 2] > .1)
    for s in (1, -1):
        for yy in (P.chest - .015, P.waist + .005): r = np.maximum(np.abs(p[:, 0] * s - .090) - .032, np.abs(y - yy) - .030); c = mixc(c, INK, f * (np.abs(r) < .0017) * .85); c = mixc(c, INK, f * (r < 0) * (np.abs(y - yy - .010) < .0014) * .8); c = mixc(c, shade(c.mean(0), .7), f * (r < 0) * (y > yy + .010) * .5)
    return c

@cast
def getaway_guy():
    """The Getaway Guy. Drives a scooter. Leather jacket, driving gloves, never signals."""
    P = Person("getaway_guy", bones=dict(Arm=1.06), skin="tan", body=dict(muscle=.6), head=dict(jaw=1.15, square=1., chin=1.15, nose=(1.05, 1.15, .7, -.2)), seed=15)
    P.head(eyes=dict(open=.7, iris=(.18, .12, .08)), brows=dict(col=(.075, .055, .05), thick=1.5, angle=.6), mouth="flat", beard=beardpaint("stubble", (.13, .095, .085), 1.1), lines=.35)
    P.hair(lambda H: (H.swept(length=.09, r=.014, lift=.034, up=1.6, n=80, jitter=.10), ), (.095, .07, .065), light=(.27, .22, .22)); glasses(P, (.50, .38, .13), "aviator", lens=(.27, .15, .07), up=.0)
    P.top((.56, .545, .52), sleeve=0, tuck=True, neck="crew", tris=700, folds=.8); P.coat((.215, .115, .080), gap=(.050, .050, .060, .070), hem=P.waist - .055, sleeve=1.93, ease=.020, sease=.018, lapel="notch", zip=(.52, .51, .50), lining=(.32, .09, .07), cuff=(.040, .000), folds=1.3); 
    P.hands(tris=700, glove=(.12, .09, .08)); P.pants((.15, .17, .25), belt=(.09, .06, .05), hemw=.004, folds=1.2, pattern=lambda s, p, n, a, y, c: _faded(P, p, n, y, c)); P.shoes("boot", (.13, .095, .085), (.07, .06, .06), lace=(.25, .20, .16)); return P
