"""The quest crowd: the League, Coupon Wars, daycare, the 3 AM room, the rival kitchen, inspectors, collectors,
the corporate offices, the pageant, the tower and the late-night drives."""
from props import *
from people_day import _placket, _rib, _faded, _pocketsq, _buttons
CAST = {}
def cast(f): CAST[f.__name__] = f; return f
def suit(P, col, shirt=(.56, .55, .53), tie_=None, stripe=None, lapel="notch", lining=None, pin=None, sq=None, shoe=(.12, .08, .06), belt=(.10, .07, .06), hem=-.04, gap=(.095, .070, .055, .042), pants=None, ease=.020, knot=0., collar=True, vest=None, flare=.010):
    """Shirt front, collar, tie, jacket, trousers, dress shoes."""
    pat = stripes(pin, .024, .10, True) if pin is not None else None
    P.top(shirt, sleeve=0, tuck=True, neck="collar", tris=650, folds=.5)
    if vest is not None: P.top(vest, sleeve=0, hem=P.waist - .045, neck="v", neck_drop=.045, ease=.012, name="vest", tris=700, folds=.4, pattern=lambda s, p, n, a, y, c: _buttons(P, p, n, y, c, 0, np.linspace(P.waist - .02, P.chest - .06, 4), shade(vest, .4)))
    if collar: P.collar(shirt, h=.034, open=22)
    if tie_ is not None: tie(P, tie_, stripe=stripe, loose=knot)
    P.coat(col, gap=gap, hem=P.crotch + hem, lapel=lapel, lining=lining, sleeve=1.97, cuff=(.022, -.004), cufft=shirt, ease=ease, flare=flare, pattern=(lambda s, p, n, a, y, c: _pocketsq(P, p, n, y, pat(P, p, n, a, y, c) if pat else c, sq if sq is not None else shade(col, .8))))
    P.hands(tris=620); P.pants(col if pants is None else pants, crease=True, belt=belt, hemw=.003, thigh=.003, folds=.8, pattern=pat); P.shoes("dress", shoe)
def shirt(P, col, tie_=None, stripe=None, sleeve=1.95, pat=None, knot=0., cuff=(.034, .002), open=24, folds=1., tuck=True):
    P.top(col, sleeve=sleeve, tuck=tuck, neck="collar", cuff=cuff if sleeve > 1 else None, folds=folds, tris=1900, ease=.012, sease=.012, pattern=lambda s, p, n, a, y, c: _placket(P, p, n, y, pat(P, p, n, a, y, c) if pat else c)); P.collar(col, h=.034, open=open)
    if tie_ is not None: tie(P, tie_, stripe=stripe, loose=knot, off=.018)
def lanyard(P, col=(.15, .30, .45), card=WHITE): 
    m = lambda p: np.maximum(np.abs(np.abs(p[:, 0]) - np.interp(p[:, 1], [P.waist + .06, P.neck_y], [.004, .070])) - .0055, np.maximum(P.waist + .055 - p[:, 1], p[:, 1] - P.neck_y - .015)); overlay(P, "lany", m, .018, .004, col, 160, legs=False); badge(P, y=P.waist + .030, x=0, col=card, w=.026, h=.034, off=.019)

# ---------------------------------------------------------------- the League
@cast
def undercard():
    """The Undercard. 0 and 14. Headgear, high socks, unreasonable hope."""
    P = Person("undercard", bones=dict(Arm=.92, neck=1.15), skin="pale", body=dict(slim=.6, muscle=.15), head=dict(w=.94, nose=(1.1, 1.3, -.3, .2), ear=1.2), seed=21)
    P.head(eyes=dict(open=1.1, iris=(.22, .32, .40), shadow=(.30, .20, .36)), brows=dict(col=(.33, .22, .13), thick=.9, angle=-.5, arch=.4), mouth="teeth", blush=.9)
    f = lambda q: np.maximum(smax(P.h.skull_l(q) - .021, np.where(q[:, 2] > .0, (1 - np.hypot(q[:, 0] / .058, (q[:, 1] + .022) / .070)) * .058, -9), .010), -.095 - q[:, 1])
    from props import _head_part
    _head_part(P, "gear", f, (-.12, -.11, -.16), (.12, .17, .14), lambda q, n: mixc(mixc(np.tile(np.array([.44, .10, .09]), (len(q), 1)), INK, (np.abs(np.abs(q[:, 1] - .062) - .020) < .0016) * .8), (.55, .53, .50), (np.abs(q[:, 1] - .062) < .018) * (np.abs(q[:, 0]) < .045) * (q[:, 2] > 0) * 1.), 800)
    P.top((.50, .49, .47), sleeve=0, tuck=True, neck="scoop", neck_drop=.02, ease=.006, tris=1300, folds=1.); P.hands(start=-.03, glove=(.44, .10, .09), thick=1.9, cuffg=.42, tris=1250)
    P.pants((.13, .20, .42), length=.72, ease=.026, thigh=.02, hemw=.03, side_stripe=(.56, .54, .50), pockets=False, fly=False); P.legs(start=.24, sock=(.55, .54, .52), sock_h=.22); P.shoes("boot", (.50, .49, .47), (.35, .10, .09), lace=(.4, .1, .1)); return P

@cast
def the_twin():
    """Twin One. Also Twin Two. Matching singlets, matching mullets, one brain cell in a joint account."""
    P = Person("the_twin", bones=dict(Arm=1.10, neck=.85), skin="fair", body=dict(muscle=.9, fat=.2), head=dict(w=1.0, jaw=1.2, square=1., nose=(.95, 1.2, -.2, .3)), seed=22)
    P.head(eyes=dict(open=.75, iris=(.20, .30, .38)), brows=dict(col=(.42, .29, .12), thick=1.3, angle=.7), mouth="grin")
    P.hair(lambda H: (H.grow(H.roots(60, lambda q: q[:, 1] > .06), lambda q: np.stack([q[:, 0] * 3, 1 + 0 * q[:, 0], .2 + 0 * q[:, 0]], 1), .030, .011, .022, jitter=.15), H.grow(H.roots(60, lambda q: (q[:, 1] < .06) & (q[:, 2] < -.02)), lambda q: np.stack([q[:, 0] * 2, -1 + 0 * q[:, 0], -.5 + 0 * q[:, 0]], 1), .13, .013, .014, jitter=.12)), (.56, .42, .17)); moustache(P, (.52, .38, .15), w=.032, droop=.018, r=.0085); headband(P, (.55, .17, .10))
    V = logo_view(lambda V, y: V.poly([(-.012, y + .06), (.055, y + .06), (.012, y + .005), (.045, y + .005), (-.045, y - .075), (-.012, y - .015), (-.050, y - .015)], (.58, .46, .12)), y=P.chest - .055)
    P.top((.52, .15, .09), sleeve=0, hem=P.crotch + .005, neck="scoop", neck_drop=.045, ease=.005, trim=(.58, .46, .12), art=dict(front=V, back=V), folds=.8, tris=1500); P.hands(start=-.03, tris=1250, glove=None)
    P.pants((.52, .15, .09), length=.55, ease=.006, thigh=.0, hemw=.0, pockets=False, fly=False, side_stripe=(.58, .46, .12), folds=.6); P.legs(start=.18, sock=(.57, .56, .53), sock_h=.16); P.shoes("boot", (.11, .10, .12), (.55, .53, .50)); return P

@cast
def the_bouncer():
    """The Bouncer. Not tonight. Bald, black tee, earpiece, shoulders you could land on."""
    P = Person("the_bouncer", bones=dict(Arm=1.24, Hand=1.04, neck=.75, UpLeg=1.05, Leg=1.04, LeftUpLeg=1.1, RightUpLeg=1.1), skin="deep", body=dict(muscle=1.3, fat=.45, neck=1.35, hand=1.12), head=dict(size=1.02, w=1.05, jaw=1.3, square=1., nose=(.95, 1.5, 0, 0), lips=1.3, ear=.95), seed=23)
    P.head(eyes=dict(open=.6), brows=dict(col=(.055, .04, .04), thick=1.4, angle=.7), mouth="flat", beard=beardpaint("goatee", (.06, .045, .045))); glasses(P, (.06, .055, .07), "square", lens=(.07, .065, .085), size=1.05)
    f = lambda q: np.minimum(cap(q, v(-.096, -.006, -.004), v(-.100, -.030, -.020), .0055), cap(q, v(-.100, -.030, -.020), v(-.072, -.110, -.040), .0030))
    from props import _head_part
    _head_part(P, "earpiece", f, (-.12, -.13, -.06), (-.05, .02, .02), (.52, .51, .50), 120, .0026)
    V = logo_view(lambda V, y: [V.line([(x - .012, y - .012), (x - .012, y + .012), (x + .010, y + .012)], .0055, (.56, .55, .52), taper=False, smooth=False) for x in (-.075, -.045, -.015, .015, .045, .075)], y=P.chest)
    P.top((.105, .10, .12), sleeve=.42, tuck=True, neck="crew", ease=.004, sease=.004, folds=1.2, art=dict(back=V), tris=1900); P.hands(tris=1200, tattoo=lambda P, side, t, a, n, c: mixc(c, shade(P.skin, .5), (np.abs(np.sin(t * 60 + 2 * np.sin(a * 3))) < .22) * (t < .40) * .8) if side == "Right" else c)
    P.pants((.135, .13, .155), belt=(.07, .06, .06), folds=1., thigh=.006); P.shoes("boot", (.09, .08, .09), (.06, .055, .06), lace=(.16, .15, .16)); return P

@cast
def the_bookie():
    """The Bookie. Green visor, sleeve garters, knows your odds. They're bad."""
    P = Person("the_bookie", bones=dict(UpLeg=.92, Leg=.92, Arm=.94), skin="olive", body=dict(fat=.35, belly=.7), head=dict(w=.98, fat=.35, age=.7, nose=(1.4, 1.2, .5, -.5), hairline=.02), seed=24)
    P.head(eyes=dict(open=.8, look=-.6), brows=dict(col=(.16, .13, .13), thick=1.3, angle=.1, arch=.8), mouth="smirk", lines=.8, beard=beardpaint("stubble", (.20, .17, .17)))
    P.hair(lambda H: H.swept(length=.07, r=.010, lift=.006, up=0, n=90, jitter=.05), (.20, .17, .18), light=(.36, .34, .38)); ballcap(P, (.10, .33, .20), visor=True, y=.052, tris=420); glasses(P, (.45, .36, .14), "half", y=-.012)
    shirt(P, (.55, .53, .47), tie_=(.11, .11, .13), pat=stripes((.30, .22, .22), .018, .16, True), knot=.02); P.top((.18, .13, .16), sleeve=0, hem=P.waist - .045, neck="v", neck_drop=.05, ease=.022, name="vest", tris=1200, pattern=lambda s, p, n, a, y, c: _buttons(P, p, n, y, c, 0, np.linspace(P.waist - .02, P.chest - .06, 4), (.50, .40, .16)))
    for s in SIDES: 
        a, e, w = P.b.arm_pts(s); c = a + (e - a) * .62; ax = unit(e - a); P.prop("garter" + s, lambda p, c=c, ax=ax: torus(p, c, ax, .073, .009), (c - .11, c + .11), s + "Arm", (.42, .09, .10), 140)
    hold(P, "cash", lambda q: rbox(q, v(.035, .010, .0), v(.060, .028, .016), .004), ((-.04, -.03, -.03), (.11, .05, .03)), lambda q, n: mixc(np.tile(np.array([.26, .42, .25]), (len(q), 1)), INK, (np.abs((q[:, 2] / .005) % 1 - .5) < .16) * (np.abs(n[:, 2]) < .5) * .7), "Left", 60)
    P.hands(tris=620, watch=(.58, .45, .13)); P.pants((.17, .125, .15), crease=True, belt=(.10, .07, .06)); P.shoes("dress", (.13, .08, .06)); return P

@cast
def the_ref():
    """The Ref. Saw nothing. Has always seen nothing. Stripes, whistle, ponytail."""
    P = Person("the_ref", "f", bones=dict(Arm=.92, UpLeg=1.02, Leg=1.02), skin="brown", body=dict(muscle=.4, bust=.4, butt=.4), head=dict(jaw=1.0, nose=(1., 1.15, 0, .3), lips=1.25), seed=25)
    P.head(eyes=dict(open=.95), brows=dict(col=(.07, .05, .045), thick=.9, angle=.5, arch=.8), mouth="flat")
    P.hair(lambda H: (H.swept(length=.09, r=.010, lift=.006, up=0, n=110, jitter=.04), H.tail(base=(0, .095, -.105), length=.17, n=12, r=.017, back=1.)), (.11, .075, .065), light=(.27, .19, .16))
    P.top((.57, .56, .545), sleeve=.5, hem=P.crotch + .02, neck="collar", ease=.010, pattern=stripes((.095, .085, .10), .050, .5, True), tris=1900); P.collar((.095, .085, .10), h=.030, open=30); necklace(P, (.10, .09, .11), drop=.13, r=.0038)
    z = P.front(P.chest - .055) + .030; c = v(0, P.chest - .055, z); P.prop("whistle", lambda p: np.minimum(disc(p, c, v(1, 0, 0), .015, .009), rbox(p, c + v(0, .010, .014), v(.008, .005, .016), .003)), (c - .05, c + .05), "Spine", (.56, .56, .58), 120, .0026)
    P.hands(tris=850); P.pants((.115, .105, .125), folds=.8, hemw=.002, thigh=.002, belt=(.08, .07, .08)); P.shoes("sneaker", (.12, .11, .13), (.55, .54, .52), accent=(.5, .49, .47)); return P

@cast
def the_cutman():
    """The Cutman. Seventy, steady hands, terrible jokes. Towel, swabs behind the ear, satin vest."""
    P = Person("the_cutman", bones=dict(Arm=.93, UpLeg=.95, Leg=.95), skin="brown", body=dict(slim=.45, belly=.35), head=dict(w=.95, age=1., nose=(1.15, 1.45, .2, -.3), jaw=.95, ear=1.2), seed=26)
    P.head(eyes=dict(open=.7), brows=dict(col=(.52, .50, .50), thick=1.3, angle=.0, arch=.7), mouth="smirk", lines=1.); beard(P, (.55, .54, .53), size=.55, tris=700)
    P.hair(lambda H: H.curls(90, r=.012, out=.004, where=lambda q: q[:, 1] < .075), (.55, .54, .54), shell=.004, tris=900, dark=(.32, .31, .33))
    P.top((.53, .52, .50), sleeve=.45, tuck=True, neck="crew", tris=1200); P.top((.12, .17, .37), sleeve=0, hem=P.waist - .06, ease=.022, neck="v", neck_drop=.05, name="vest", tris=1200, trim=(.55, .43, .13), cut=lambda p: -np.maximum(np.abs(p[:, 0]) - .022, .01 - (p[:, 2] - P.b.axis_z(p[:, 1]))))
    m = lambda p: np.maximum(np.abs(np.abs(p[:, 0]) - .076) - .030, np.maximum(P.chest - .075 - p[:, 1], p[:, 1] - P.shoulder - .06)); overlay(P, "towel", m, .036, .012, lambda p, n: mixc(np.tile(np.array(WHITE), (len(p), 1)), (.20, .32, .50), (np.abs(p[:, 1] - P.chest + .045) < .007) * 1.), 420, "all", legs=False)
    P.hands(tris=850); P.pants((.24, .235, .25), folds=1.1, belt=(.10, .07, .06)); P.shoes("sneaker", (.50, .49, .48)); return P

@cast
def hype_man():
    """The Hype Man. Volume is a personality. Purple tracksuit, three chains, shades at night."""
    P = Person("hype_man", bones=dict(Arm=.90, UpLeg=1.02, Leg=1.02), skin="deep", body=dict(slim=.45), head=dict(w=.95, nose=(1., 1.35, 0, .2), lips=1.3), seed=27)
    P.head(eyes=dict(open=1.), brows=dict(col=(.05, .04, .04), thick=1., angle=-.2, arch=1.4, y=.004), mouth="shout"); glasses(P, (.55, .43, .12), "square", lens=(.34, .12, .42), size=1.08)
    P.hair(lambda H: H.grow(H.roots(70, lambda q: q[:, 1] > .045), lambda q: np.stack([q[:, 0] * 4, 1 + 0 * q[:, 0], q[:, 2] * 2], 1), .055, .0125, .05, tip=.009, jitter=.06, hug=False), (.10, .075, .07), shell=.006, streak=(.42, .16, .50), tris=1500)
    P.coat((.27, .115, .40), gap=(.012, .018, .045, .055), hem=P.crotch + .035, sleeve=1.95, zip=(.55, .53, .50), cuff=(.035, -.002), ease=.018, sease=.014, pattern=lambda s, p, n, a, y, c: _rib(P, p, y, _armstripe(P, p, c, (.56, .54, .51)), P.crotch + .035, .035)); P.collar((.27, .115, .40), h=.050, w=.012, open=30, spread=.010, tris=260); P.top((.10, .09, .11), sleeve=0, tuck=True, neck="scoop", tris=600)
    necklace(P, drop=.075, r=.0060); necklace(P, drop=.125, r=.0070, off=.022, pendant=lambda c: P.prop("medal", lambda p: disc(p, c + v(0, -.012, .006), v(0, .1, 1), .026, .005), (c - .05, c + .05), "Spine", lambda p, n: mixc(np.tile(np.array([.60, .46, .13]), (len(p), 1)), (.30, .20, .05), (np.abs(np.hypot(p[:, 0], p[:, 1] - c[1] + .012) - .019) < .0022) * 1.), 120))
    hold(P, "mic", lambda q: np.minimum(cap(q, v(-.01, -.05, 0), v(-.01, .060, 0), .010, .014), np.linalg.norm(q - v(-.01, .080, 0), axis=1) - .024), ((-.05, -.08, -.04), (.04, .12, .04)), lambda q, n: mixc(np.tile(np.array([.11, .10, .12]), (len(q), 1)), (.45, .45, .47), (q[:, 1] > .060) * 1.), "Right", 160)
    P.hands(tris=640, watch=(.60, .46, .13)); P.pants((.27, .115, .40), folds=1.4, side_stripe=(.56, .54, .51), hemw=.010, thigh=.012, pockets=False, fly=False); P.shoes("sneaker", (.56, .55, .54), (.55, .43, .12), accent=(.27, .115, .40)); return P
def _armstripe(P, p, c, col):
    for side, s in SIDES.items(): st, a, r = P.b.along(p, P.b.arm_pts(side)); c = mixc(c, col, (np.abs(angdiff(a * 1., np.pi / 2)) < .20) * (p[:, 0] * s > P.J["LeftArm"][0] * .75) * (P.b.torso(p) > .015) * 1.)
    return c

# ---------------------------------------------------------------- Coupon Wars
@cast
def binder_barb():
    """Binder Barb. Laminated. Alphabetized. Rollers in, reading glasses on a chain, a binder that has killed."""
    P = Person("binder_barb", "f", bones=dict(UpLeg=.90, Leg=.90, Arm=.95), skin="ruddy", body=dict(fat=.8, bust=1., butt=.8, belly=.2), head=dict(size=1.03, w=1.05, fat=.6, age=.6, nose=(.95, 1.2, 0, .6)), seed=31)
    P.head(eyes=dict(open=.9, iris=(.20, .28, .30), shadow=(.20, .38, .46)), brows=dict(col=(.26, .15, .09), thick=.6, angle=.9, arch=1.4), mouth="frown", lip=(.55, .20, .28), lines=.6, blush=1.)
    def rollers(H):
        H.swept(length=.06, r=.010, lift=.004, n=90, jitter=.08)
        for yz in ((.118, .040), (.140, -.010), (.128, -.062), (.085, -.102)):
            for x in (-.045, 0, .045): c = H.surf(v(x, yz[0] - .020, yz[1] + .012), .014)[0]; H.lock([c - v(.019, 0, 0), c, c + v(.019, 0, 0)], .0185, .0185, 0)
    H = P.hair(rollers, (.42, .25, .13), tris=2100); HP = P.hairdo; old = H.paint; H.paint = lambda p, n: np.where(((HP.locks_l(P.h.loc(p))[1] >= HP.n - 12) & (HP.locks_l(P.h.loc(p))[0] < .004))[:, None], np.array([.52, .22, .34]) * (1 - .35 * (np.sin(p[:, [0]] * 700) > .3)), old(p, n))
    glasses(P, (.45, .12, .15), "half", y=-.014)
    P.top((.38, .19, .31), sleeve=1.6, hem=P.crotch - .035, ease=.016, sease=.016, neck="scoop", loose=.006, pattern=print_spots([(.55, .47, .50), (.50, .30, .42)], .016, kind="dots")); P.hands(tris=850, nails=(.55, .20, .28))
    hold(P, "binder", lambda q: rbox(q, v(.03, .055, .020), v(.090, .110, .026), .005), ((-.08, -.07, -.02), (.13, .18, .06)), lambda q, n: mixc(mixc(np.tile(np.array([.50, .12, .11]), (len(q), 1)), WHITE, (np.abs(q[:, 2] - .020) < .018) * (np.maximum(np.abs(q[:, 0] - .03) - .086, np.abs(q[:, 1] - .055) - .106) > 0) * 1.), (.56, .50, .20), (np.abs(q[:, 1] - .09) < .025) * (np.abs(q[:, 0] - .03) < .05) * (np.abs(n[:, 2]) > .6) * 1.), "Left", 80)
    P.pants((.205, .235, .33), hemw=.0, thigh=.002, folds=.9); P.shoes("slipper", (.50, .36, .42), (.40, .28, .33)); return P

@cast
def clipper_carl():
    """Clipper Carl. Scissors out in public. Short sleeves, pocket protector, socks with sandals."""
    P = Person("clipper_carl", bones=dict(neck=1.3, Arm=.86, UpLeg=1.05, Leg=1.05), skin="fair", body=dict(slim=.75), head=dict(w=.90, jaw=.86, jawlen=.006, chin=.8, nose=(1.45, 1., .4, -.2), age=.5, hairline=.022, ear=1.2), seed=32)
    P.head(eyes=dict(open=1.0, iris=(.24, .30, .34)), brows=dict(col=(.30, .24, .19), thick=.8, angle=.4), mouth="flat", lines=.6); glasses(P, (.12, .10, .11), "aviator", thick=.0038, size=1.08)
    P.hair(lambda H: H.parted(length=.055, r=.009, lift=.004, part=-.040, n=120, fall=2.4, jitter=.04), (.36, .29, .22)); ballcap(P, (.55, .53, .49), visor=True, brim=(.14, .36, .24), y=.054, tris=420)
    shirt(P, (.50, .52, .40), sleeve=.62, pat=plaid((.40, .43, .30), (.42, .22, .14), .040)); badge(P, x=.080, y=P.chest - .030, col=WHITE, w=.026, h=.024, off=.020)
    hold(P, "scissors", lambda q: np.minimum.reduce([rbox(q, v(-.005, .100, 0), v(.0075, .070, .003), .002, rot(z=s * 9)) for s in (1, -1)] + [np.maximum(torus(q, v(-.005 + s * .020, -.010, 0), v(0, 0, 1), .017, .0055), -9) for s in (1, -1)]), ((-.06, -.05, -.02), (.05, .18, .02)), lambda q, n: mixc(np.tile(np.array([.56, .56, .58]), (len(q), 1)), (.55, .20, .08), (q[:, 1] < .025) * 1.), "Right", 260, .0030)
    P.hands(tris=900); P.pants((.36, .30, .20), length=1.04, ease=.016, hemw=.010, thigh=.006, belt=(.16, .10, .07)); P.legs(start=.31, sock=(.56, .55, .53), sock_h=.20); P.shoes("sandal", (.26, .16, .10), (.14, .10, .08), sock=(.56, .55, .53)); return P

@cast
def rain_ron():
    """Rain-Check Ron. It's sunny. He's ready. Yellow slicker, rubber boots, expired coupons in every pocket."""
    P = Person("rain_ron", bones=dict(Arm=1.02, UpLeg=.93, Leg=.93), skin="ruddy", body=dict(fat=.55, belly=.5), head=dict(w=1.02, fat=.4, age=.4, nose=(1.1, 1.6, 0, .5)), seed=33)
    P.head(eyes=dict(open=.75, iris=(.22, .30, .34)), brows=dict(col=(.42, .27, .13), thick=1.4, angle=.1), mouth="frown", lines=.5, blush=1.1); beard(P, (.50, .33, .15), size=1.1, tris=900)
    P.hair(lambda H: H.fringe(length=.04, n=12, y=.066), (.50, .33, .15), shell=0., tris=350); hood(P, (.56, .43, .08), lining=(.24, .20, .10), open=(.074, .100), lift=.030)
    P.top((.56, .43, .08), sleeve=1.93, hem=P.crotch - .16, ease=.034, sease=.028, neck="collar", flare=.040, folds=1.2, sfold=1.2, tris=2300, pattern=lambda s, p, n, a, y, c: mixc(_buttons(P, p, n, y, c, 0, np.linspace(P.crotch - .06, P.chest, 5), (.12, .11, .12), .011), INK, (np.abs(p[:, 0] - .028) < .0017) * (n[:, 2] > .1) * .7)); P.hands(tris=620)
    P.pants((.17, .19, .27), folds=1.); P.shoes("boot", (.14, .28, .18), (.10, .18, .12), lace=(.14, .28, .18)); return P

@cast
def cart_knight():
    """The Cart Knight. Sworn to the queue. Colander helm, baking-tray breastplate, oven mitts of justice."""
    P = Person("cart_knight", bones=dict(Arm=1.08, neck=.9), skin="fair", body=dict(muscle=.6, fat=.35, belly=.3), head=dict(jaw=1.1, square=.6, nose=(1.1, 1.1, .2, 0)), seed=34)
    P.head(eyes=dict(open=.9, iris=(.20, .34, .22)), brows=dict(col=(.30, .18, .10), thick=1.3, angle=.8), mouth="shout"); beard(P, (.36, .22, .12), "goatee", size=1.0, tris=500)
    P.hair(lambda H: H.grow(H.roots(50, lambda q: q[:, 1] < .05), lambda q: np.stack([q[:, 0] * 2, -1 + 0 * q[:, 0], -.3 + 0 * q[:, 0]], 1), .10, .012, .012), (.36, .22, .12), shell=.006, tris=900)
    from props import _head_part
    def col_f(q): d = smax(P.h.skull_l(q * v(1, .94, 1)) - .022, .048 - q[:, 1], .005); r = np.hypot(q[:, 0], (q[:, 2] + .015) * .9); d = np.minimum(d, np.maximum(np.abs(r - .110) - .012, np.abs(q[:, 1] - .050) - .0045)); m = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1); return np.minimum(d, torus(m, v(.135, .052, -.013), v(0, 1, 0), .020, .0055))
    _head_part(P, "colander", col_f, (-.17, .03, -.17), (.17, .20, .15), lambda q, n: mixc(np.tile(np.array([.46, .47, .49]), (len(q), 1)), (.13, .12, .14), (np.hypot((np.arctan2(q[:, 0], q[:, 2] + .015) * 6 / 1.0) % 1 - .5, (q[:, 1] / .021) % 1 - .5) < .24) * (q[:, 1] > .062) * (q[:, 1] < .15) * 1.), 700)
    P.top((.36, .13, .11), sleeve=1.93, hem=P.crotch - .02, neck="crew", ease=.012, sease=.014, tris=1900, folds=1.1)
    y = (P.chest + P.waist) / 2 + .015; m = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - .135, np.abs(p[:, 1] - y) - .125), np.hypot(np.maximum(np.abs(p[:, 0]) - .115, 0), np.maximum(np.abs(p[:, 1] - y) - .105, 0)) - .020)
    overlay(P, "tray", m, .024, .012, lambda p, n: mixc(mixc(np.tile(np.array([.40, .41, .44]), (len(p), 1)), INK, (np.abs(m(p) + .015) < .0018) * .8), (.25, .20, .18), ss(.3, .7, noise(p, 55, 3)) * .45), 420, "front", legs=False)
    for s in (1, -1): overlay(P, "rope", lambda p, s=s: np.maximum(np.abs(p[:, 0] * s - .100) - .010, np.maximum(y + .10 - p[:, 1], p[:, 1] - P.shoulder - .05)), .020, .008, (.42, .33, .20), 140, "all", legs=False)
    P.hands(tris=900, glove=(.46, .12, .10), thick=1.55, cuffg=.36); P.pants((.27, .27, .30), folds=1.1, belt=(.16, .10, .06), thigh=.008); P.shoes("boot", (.23, .15, .10), (.12, .09, .08)); return P

@cast
def sample_lady():
    """The Sample Lady. One per customer. ONE. Hairnet, red apron, toothpicks."""
    P = Person("sample_lady", "f", bones=dict(UpLeg=.90, Leg=.90, Arm=.92), skin="deep", body=dict(fat=.5, bust=.8, butt=.6), head=dict(w=1.0, fat=.35, age=.7, nose=(1., 1.4, 0, .2), lips=1.25), seed=35)
    P.head(eyes=dict(open=1.0, shadow=(.16, .30, .42)), brows=dict(col=(.05, .04, .04), thick=.7, angle=.7, arch=1.2), mouth="pout", lip=(.42, .08, .12), lines=.6)
    P.hair(lambda H: H.bun((0, .055, -.112), .040), (.27, .25, .27), shell=.010, tris=900, dark=(.13, .12, .14)); hairnet(P, (.36, .34, .37), y=.044)
    P.top((.54, .53, .50), sleeve=.75, hem=P.crotch - .02, neck="collar", ease=.012, tris=1700); P.collar((.54, .53, .50), h=.028, open=30); V = logo_view(lambda V, y: (V.poly([(0, y + .035), (.045, y - .025), (-.045, y - .025)], (.58, .46, .12)), V.line([(-.05, y - .040), (.05, y - .040)], .006, WHITE, taper=False)), y=P.chest - .015); apron(P, (.45, .10, .10), art=dict(front=V)); badge(P, x=.070, y=P.chest + .038, off=.030, w=.022, h=.010)
    hold(P, "plate", lambda q: np.minimum(disc(q, v(.02, .0, .035), v(0, .95, .3), .085, .006), np.minimum.reduce([rbox(q, v(.02 + .035 * np.cos(i), .016, .035 + .035 * np.sin(i)), v(.011, .011, .011), .003) for i in range(6)])), ((-.09, -.05, -.08), (.13, .06, .15)), lambda q, n: mixc(np.tile(np.array(WHITE), (len(q), 1)), (.52, .37, .14), (q[:, 1] > .012 - .3 * (q[:, 2] - .035)) * 1.), "Left", 320, .0034)
    P.hands(tris=900); P.pants((.13, .125, .15), hemw=.0); P.shoes("sneaker", (.50, .49, .48), (.52, .51, .50)); return P

def _bagger(name, skin, haircol, seed, make, col, freck=0, iris=(.2, .3, .2), sex="m"):
    P = Person(name, sex, bones=dict(neck=1.25, Arm=.84, UpLeg=1.03, Leg=1.05), skin=skin, body=dict(slim=.85), head=dict(size=1.02, w=.93, jaw=.86, chin=.85, nose=(1.1, 1.1, 0, .5), ear=1.25), seed=seed)
    P.head(eyes=dict(open=1.05, iris=iris), brows=dict(col=shade(haircol, .6), thick=.9, angle=-.6, arch=.5), mouth="teeth" if sex == "m" else "flat", freckles=freck, blush=1.)
    P.hair(make, haircol); shirt(P, (.55, .54, .52), sleeve=.6, tie_=(.10, .09, .11), knot=.012); apron(P, col); badge(P, x=.066, y=P.chest + .030, off=.030, w=.024, h=.010); P.hands(tris=900)
    P.pants((.14, .135, .16), hemw=.0, thigh=.0, folds=.9, belt=(.07, .06, .06)); P.shoes("sneaker", (.12, .11, .13), (.55, .54, .52), lace=(.55, .54, .52), toe=(.55, .54, .52)); return P
@cast
def the_bagger():
    """Her Bagger. Paper or plastic. Sixteen, all elbows."""
    return _bagger("the_bagger", "pale", (.46, .22, .08), 36, lambda H: (H.parted(length=.075, r=.0115, lift=.012, part=0, n=100, fall=1.4, fwd=.6, jitter=.10), H.fringe(length=.050, n=14)), (.12, .32, .20), 26)
@cast
def the_bagger_b():
    """Her Other Bagger. Puts the eggs on the bottom on purpose."""
    return _bagger("the_bagger_b", "warm", (.095, .075, .085), 37, lambda H: (H.parted(length=.17, r=.012, lift=.010, part=-.02, n=110, fall=1.8, jitter=.05), H.fringe(length=.050, n=16, side=0)), (.12, .32, .20), 0, (.14, .09, .06), "f")

# ---------------------------------------------------------------- Little Lambs
@cast
def soccer_mom():
    """Soccer Mom. The minivan is running. Visor, vest, iced coffee, a whistle nobody gave her."""
    P = Person("soccer_mom", "f", bones=dict(Arm=.90, UpLeg=1.03, Leg=1.03), skin="tan", body=dict(muscle=.2, bust=.55, butt=.5), head=dict(w=.96, nose=(1., .9, 0, .7), chin=1.05, cheek=1.2), seed=41)
    P.head(eyes=dict(open=1.05, iris=(.18, .32, .40)), brows=dict(col=(.36, .24, .11), thick=.7, angle=.8, arch=1.2), mouth="grin", lip=(.58, .24, .25))
    P.hair(lambda H: (H.swept(length=.10, r=.010, lift=.008, up=0, n=110, jitter=.04), H.tail(base=(0, .105, -.100), length=.20, n=13, r=.017, back=1.1)), (.58, .43, .19), root=(.36, .25, .12)); ballcap(P, (.54, .53, .52), visor=True, brim=(.50, .20, .32), y=.056, tris=420)
    P.top((.50, .20, .32), sleeve=1.93, hem=P.crotch + .03, neck="crew", ease=.006, sease=.006, tris=1500, folds=.8); P.top((.19, .20, .25), sleeve=0, hem=P.waist - .075, ease=.030, neck="v", neck_drop=.035, name="vest", tris=1500, folds=0, cut=lambda p: -np.maximum(np.abs(p[:, 0]) - .024, .01 - (p[:, 2] - P.b.axis_z(p[:, 1]))), detail=lambda s, p, d: d - .008 * (np.abs(np.sin((p[:, 1]) * np.pi / .062)) ** .6 - .5), pattern=lambda s, p, n, a, y, c: mixc(c, INK, ss(.18, .06, np.abs(np.sin(y * np.pi / .062))) * .7))
    hold(P, "coffee", lambda q: np.minimum(np.maximum((np.hypot(q[:, 0], q[:, 2] - .010) - .030 - .10 * q[:, 1]) * .95, np.abs(q[:, 1] - .035) - .070), cap(q, v(.005, .08, .010), v(.022, .165, .010), .0045)), ((-.06, -.05, -.05), (.06, .18, .07)), lambda q, n: mixc(mixc(np.tile(np.array([.33, .20, .11]), (len(q), 1)), WHITE, (q[:, 1] > .090) * 1.), (.12, .36, .24), (q[:, 1] > .108) * 1.), "Right", 220, .0034)
    P.hands(tris=640, nails=(.52, .22, .30)); P.pants((.135, .13, .165), ease=.002, thigh=0., hemw=-.004, folds=.5, pockets=False, fly=False, side_stripe=(.50, .20, .32)); P.shoes("sneaker", (.55, .54, .53), (.50, .20, .32), accent=(.19, .20, .25)); return P

@cast
def crossfit_dad():
    """Crossfit Dad. You'll hear about it. Tank top, beard, kettlebell he brought to daycare."""
    P = Person("crossfit_dad", bones=dict(Arm=1.16, neck=.85), skin="warm", body=dict(muscle=1.2, slim=.1, hand=1.05), head=dict(jaw=1.12, square=.7, nose=(1., 1.05, .1, .1)), seed=42)
    P.head(eyes=dict(open=.9, iris=(.20, .28, .30)), brows=dict(col=(.17, .10, .07), thick=1.4, angle=.7), mouth="grin"); beard(P, (.21, .125, .085), size=1.0, tris=900)
    P.hair(lambda H: (H.swept(length=.08, r=.011, lift=.010, up=.3, n=70, jitter=.05), H.bun((0, .150, -.045), .030, 7)), (.21, .125, .085), shell=.007); headband(P, (.11, .32, .38))
    V = logo_view(lambda V, y: (V.poly([(-.075, y + .010), (.075, y + .010), (.075, y - .010), (-.075, y - .010)], (.57, .56, .53)), [V.poly([(s * .045 - .010, y + .035), (s * .045 + .010, y + .035), (s * .045 + .010, y - .035), (s * .045 - .010, y - .035)], (.57, .56, .53)) for s in (1, -1)]), y=P.chest - .040)
    P.top((.30, .31, .33), sleeve=0, hem=P.crotch + .015, neck="scoop", neck_drop=.05, ease=.005, art=dict(front=V), folds=1.1, tris=1700)
    def wraps(P, side, t, a, n, c): l1, l2 = P.b.arm_len(); c = mixc(c, (.11, .10, .12), (t > l1 + l2 - .055) * (t < l1 + l2 + .008) * 1.); return mixc(c, shade(P.skin, .5), (t > .10) * (t < .16) * (np.sin(a * 6 + t * 90) > .4) * .8) if side == "Left" else c
    P.hands(start=-.03, tris=1300, tattoo=wraps); hold(P, "kettle", lambda q: union(.010, np.linalg.norm(q - v(-.005, -.085, .0), axis=1) - .052, np.maximum(torus(q, v(-.005, -.020, 0), v(0, 0, 1), .033, .0095), -9)), ((-.07, -.15, -.07), (.06, .03, .07)), (.13, .125, .145), "Right", 260)
    P.pants((.12, .12, .15), length=.92, ease=.014, thigh=.010, hemw=.014, side_stripe=(.11, .32, .38), pockets=False, fly=False); P.legs(start=.29, sock=(.11, .32, .38), sock_h=.17); P.shoes("sneaker", (.50, .49, .48), (.11, .32, .38), accent=(.55, .22, .08)); return P

@cast
def lawyer_m():
    """Lawyer Dad, Senior Partner. Bills in six-minute steps. Navy pinstripe, silver hair, no eye contact."""
    P = Person("lawyer_m", bones=dict(UpLeg=1.03, Leg=1.03), skin="fair", body=dict(belly=.25, muscle=.1), head=dict(jaw=1.08, square=.5, nose=(1.2, .95, .4, -.2), age=.6, chin=1.15), seed=43)
    P.head(eyes=dict(open=.75, iris=(.24, .32, .40)), brows=dict(col=(.33, .32, .33), thick=1.1, angle=.6), mouth="flat", lines=.7)
    P.hair(lambda H: H.swept(length=.095, r=.011, lift=.012, up=.5, side=.4, n=110, jitter=.04), (.44, .44, .46), dark=(.20, .20, .23)); suit(P, (.115, .14, .235), tie_=(.44, .09, .10), stripe=(.55, .52, .45), pin=(.33, .37, .46), sq=(.56, .55, .53)); return P

@cast
def lawyer_f():
    """His Lawyer, the Paralegal, the Publicist. Speaks only in clauses. Charcoal suit, razor bob, briefcase."""
    P = Person("lawyer_f", "f", bones=dict(UpLeg=1.05, Leg=1.05, Arm=.90), skin="warm", body=dict(slim=.35, bust=.4, butt=.35), head=dict(w=.94, cheek=1.3, nose=(1.05, .85, .1, .3), chin=1.05), seed=44)
    P.head(eyes=dict(open=.85, iris=(.15, .10, .07), tilt=.5, shadow=(.28, .22, .27)), brows=dict(col=(.09, .065, .07), thick=.85, angle=.6, arch=1.2), mouth="flat", lip=(.50, .09, .11))
    P.hair(lambda H: (H.parted(length=.135, r=.013, lift=.010, part=.030, n=130, fall=2.4, jitter=.02), ), (.085, .07, .085), light=(.27, .26, .33)); glasses(P, (.09, .08, .10), "square", size=.98)
    P.top((.52, .16, .15), sleeve=0, tuck=True, neck="v", neck_drop=.02, tris=650); P.coat((.215, .215, .24), gap=(.050, .020, .045, .050), hem=P.crotch + .015, lapel="notch", sleeve=1.97, cuff=(.022, -.004), cufft=(.52, .16, .15), ease=.013, sease=.010, flare=.016)
    hold(P, "case", lambda q: np.minimum(rbox(q, v(-.005, -.115, 0), v(.105, .080, .024), .010), np.maximum(torus(q, v(-.005, -.028, 0), v(0, 0, 1), .026, .0065), -.034 - q[:, 1])), ((-.13, -.21, -.05), (.12, .02, .05)), lambda q, n: mixc(mixc(np.tile(np.array([.31, .17, .09]), (len(q), 1)), INK, (np.abs(q[:, 1] + .075) < .0020) * .9), (.56, .45, .16), (np.abs(np.abs(q[:, 0] + .005) - .050) < .009) * (np.abs(q[:, 1] + .075) < .011) * 1.), "Right", 260)
    P.hands(tris=620, nails=(.50, .09, .11)); P.skirt((.205, .205, .23), length=.92, flare=-.01); P.legs(start=.30, col=(.20, .16, .17)); P.shoes("heel", (.10, .085, .10), (.42, .08, .09)); return P

# ---------------------------------------------------------------- 3 AM
@cast
def the_shadow():
    """Hallway Shadow. It's a coat. It was a coat. Two lamps for eyes, a hem that never ends."""
    P = Person("the_shadow", bones=dict(Arm=.95, ForeArm=1.25, Hand=1.2, neck=1.2, UpLeg=1.05, Leg=1.05), skin=(.105, .075, .19), body=dict(slim=.9, hand=1.25), head=dict(w=.86, jaw=.7, jawlen=.02, nose=(.6, .7, 0, 0), ear=.5), seed=51)
    def eyes_(V, P):
        for s in (1, -1): V.poly([(s * .012, .000), (s * .030, .015), (s * .052, .012), (s * .044, -.006), (s * .026, -.010)], (.66, .60, .28)); V.oval((s * .034, .003), .0040, .0070, (.30, .10, .28))
        V.poly([(-.036, -.055), (-.020, -.064), (-.008, -.058), (.004, -.067), (.016, -.058), (.036, -.052), (.022, -.080), (0, -.088), (-.022, -.081)], (.60, .52, .30)); V.line([(-.034, -.062), (0, -.074), (.032, -.060)], .0035, INK)
    P.head(eyes=dict(style="closed"), brows=dict(thick=0), mouth="flat", extra=eyes_, blush=0); hood(P, (.12, .085, .215), lining=(.055, .035, .10), peak=.045, lift=.022)
    P.coat((.12, .085, .215), gap=(.02, .012, .012, .02), hem=P.J["LeftFoot"][1] + .06, sleeve=1.97, ease=.024, sease=.020, flare=.035, folds=1.3, tris=2700, lining=(.05, .035, .10)); P.hands(tris=700); P.pants((.075, .055, .14), folds=.6); P.shoes("boot", (.075, .055, .14), (.05, .04, .10), lace=(.075, .055, .14)); return P

@cast
def closet_shadow():
    """Closet Shadow. Every winter thing you own, in a heap, in a hat. Two coat buttons watch you sleep."""
    P = Person("closet_shadow", bones=dict(Arm=.90, ForeArm=.90, neck=.6, UpLeg=.80, Leg=.80, Hand=1.1), skin=(.075, .115, .17), body=dict(fat=.9, belly=1.0, hand=1.2), head=dict(size=1.12, w=1.12, jaw=1.1, fat=.8, nose=(.7, .7, 0, 0), ear=.5), seed=74)
    def eyes_(V, P):
        for s, r in ((1, .0185), (-1, .0145)):
            V.oval((s * .032, .004), r, r, (.70, .55, .22)); V.oval((s * .032, .004), r * .72, r * .72, (.58, .42, .15))
            for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1)): V.dot((s * .032 + a * .0045, .004 + b * .0045), .0022, INK)
        V.line([(-.030, -.060), (-.015, -.052), (0, -.060), (.015, -.052), (.030, -.060)], .0040, (.60, .52, .30))
    P.head(eyes=dict(style="closed"), brows=dict(thick=0), mouth="flat", extra=eyes_, blush=0); brimhat(P, (.10, .15, .22), band=(.42, .16, .12), y=.050, tall=.080, brim=.066, dent=1.2, curl=.020, tilt=8)
    P.coat((.095, .165, .215), gap=(.03, .02, .02, .04), hem=P.J["LeftLeg"][1] - .16, sleeve=1.95, ease=.040, sease=.034, flare=.060, folds=1.6, tris=2700, lining=(.05, .07, .12)); P.collar((.42, .16, .12), h=.050, open=0)
    P.hands(tris=700, glove=(.40, .15, .12)); P.pants((.06, .09, .14), folds=.6); P.shoes("boot", (.10, .13, .18), (.05, .06, .10), lace=(.42, .16, .12)); return P

@cast
def ceiling_fan():
    """The Ceiling Fan. It wobbles at 3 AM because it hates you. Brass collar, five blades, a pull chain."""
    P = Person("ceiling_fan", bones=dict(Arm=1.02, neck=1.1), skin=(.52, .41, .19), body=dict(muscle=.4), head=dict(w=1.02, jaw=.9, nose=(.7, .8, 0, 0), ear=.6), seed=52)
    P.head(eyes=dict(open=.8, iris=(.45, .20, .10)), brows=dict(col=(.22, .15, .07), thick=1.6, angle=1.1), mouth="shout", blush=0)
    from props import _head_part
    def fan(q):
        c = v(0, .165, -.012); u = q - c; r = np.hypot(u[:, 0], u[:, 2]); a = np.arctan2(u[:, 0], u[:, 2]); d = np.minimum(np.maximum(r - .058, np.abs(u[:, 1]) - .024) , np.maximum(r - .018, np.maximum(-u[:, 1], u[:, 1] - .07))); k = angdiff(a * 5, 0) / 5; w = np.abs(np.sin(k)) * r; bl = np.maximum(np.maximum(w - .044 - .10 * np.clip(r - .06, 0, .1) * .3, np.abs(u[:, 1] + .010 + .28 * np.sin(k) * r) - .0055), np.maximum(r - .300, .050 - r)); return np.minimum(d, bl * .85)
    _head_part(P, "fan", fan, (-.31, .10, -.32), (.31, .25, .30), lambda q, n: mixc(np.tile(np.array([.33, .19, .10]), (len(q), 1)) * (1 + .12 * np.sin(q[:, [0]] * 260 + q[:, [2]] * 90)), (.54, .42, .17), (np.hypot(q[:, 0], q[:, 2] + .012) < .080) * 1.), 1100, .0052)
    P.top((.40, .37, .47), sleeve=1.93, hem=P.crotch - .02, neck="collar", ease=.018, sease=.018, pattern=stripes((.50, .48, .56), .030, .4, True), folds=1.2); P.collar((.40, .37, .47), h=.03, open=34); P.hands(tris=640); P.pants((.40, .37, .47), folds=1.3, pattern=stripes((.50, .48, .56), .030, .4, True), pockets=False, fly=False, hemw=.012); P.shoes("slipper", (.36, .15, .17), (.20, .10, .11)); return P

@cast
def mobile_sheep():
    """The Giant Mobile Sheep. Count it. Go on. Wool, felt face, the string still hanging off its head."""
    P = Person("mobile_sheep", bones=dict(Arm=1.10, neck=.8, UpLeg=.84, Leg=.84, LeftUpLeg=1.1, RightUpLeg=1.1), skin=(.19, .155, .21), body=dict(fat=1.1, belly=.6), head=dict(size=1.06, w=.96, jaw=.85, jawlen=.016, nose=(.8, 1.5, 0, 0), ear=1.), seed=53)
    P.head(eyes=dict(open=1.25, iris=(.52, .42, .14), size=1.1), brows=dict(thick=0), mouth="teeth", blush=0)
    P.hair(lambda H: H.curls(130, r=.024, out=.030, spread=.010), (.57, .55, .56), dark=(.36, .33, .42), tris=1500, vox=.0050)
    from props import _head_part
    _head_part(P, "ears", lambda q: ell(np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1), v(.125, .012, -.010), (.048, .013, .022), rot(z=-24)), (-.20, -.05, -.05), (.20, .06, .03), (.23, .18, .25), 160)
    _head_part(P, "string", lambda q: np.minimum(cap(q, v(0, .13, -.01), v(.01, .30, -.01), .0050), torus(q, v(.01, .315, -.01), v(0, 0, 1), .018, .005)), (-.04, .12, -.05), (.05, .35, .03), (.50, .36, .44), 120)
    w = lambda p: .017 * np.maximum.reduce([np.sin(p[:, 0] * 62 + i) * np.sin(p[:, 1] * 62 + 2 * i) * np.sin(p[:, 2] * 62 + 3 * i) for i in (0, 1.9)])
    P.top((.57, .55, .56), sleeve=1.72, hem=P.crotch - .02, ease=.040, sease=.032, neck="turtle", folds=0, sfold=0, tris=3000, detail=lambda s, p, d: d - np.abs(w(p)), pattern=lambda s, p, n, a, y, c: mixc(c, (.38, .35, .44), ss(.0035, .0, np.abs(w(p))) * .8), hem_ink=False, seam=False)
    P.hands(tris=640); P.pants((.57, .55, .56), length=1.35, ease=.030, thigh=.01, hemw=.005, folds=0, pockets=False, fly=False, pattern=lambda s, p, n, a, y, c: mixc(c, (.38, .35, .44), ss(.0035, .0, np.abs(w(p))) * .8)); P.legs(start=.42, col=(.19, .155, .21)); P.shoes("boot", (.13, .105, .14), (.10, .08, .11), lace=(.13, .105, .14)); return P

@cast
def sleep_debt():
    """Sleep Debt. You owe it eleven years. Bathrobe, one slipper mood, eyes like a parking garage."""
    P = Person("sleep_debt", bones=dict(Arm=.92, neck=1.1), skin=(.45, .45, .50), body=dict(slim=.6, belly=.25), head=dict(w=.95, jawlen=.010, age=1., nose=(1.2, 1.1, .3, -.6)), seed=54)
    P.head(eyes=dict(open=.55, iris=(.40, .16, .16), shadow=(.24, .16, .32), tilt=-.9), brows=dict(col=(.24, .22, .26), thick=1.1, angle=-.9), mouth="shout", lines=1., beard=beardpaint("stubble", (.26, .24, .30)), blush=0, lip=(.33, .27, .36))
    P.hair(lambda H: H.grow(H.roots(110), lambda q: np.stack([q[:, 0] * 4, .8 + 0 * q[:, 0], q[:, 2] * 3 - .2], 1), .065, .010, .040, jitter=.7, hug=False), (.30, .28, .34), shell=.008)
    P.top((.47, .46, .50), sleeve=0, tuck=False, hem=P.waist - .06, neck="crew", tris=700); P.coat((.27, .30, .46), gap=(.075, .030, .055, .05), hem=P.J["LeftLeg"][1] + .02, sleeve=1.85, ease=.028, sease=.026, lapel="shawl", flare=.035, folds=1.4, lining=(.38, .40, .52), cuff=(.05, .004), cufft=(.38, .40, .52), pattern=lambda s, p, n, a, y, c: plaid((.22, .25, .40), (.42, .44, .55), .070)(P, p, n, a, y, c))
    overlay(P, "belt", lambda p: np.abs(p[:, 1] - P.waist - .01) - .014, .034, .010, (.38, .40, .52), 300, "all", legs=False); P.hands(tris=640); P.pants((.40, .42, .50), pattern=stripes((.32, .34, .45), .028, .4, True), folds=1.4, pockets=False, fly=False); P.shoes("slipper", (.44, .40, .47), (.30, .27, .34)); return P

# ---------------------------------------------------------------- the rival kitchen
@cast
def dishwasher():
    """The Poached Dishwasher. Left for fifty cents more. Yellow gloves, wet apron, bandana."""
    P = Person("dishwasher", bones=dict(Arm=1.02), skin="olive", body=dict(muscle=.4, fat=.15), head=dict(nose=(1.05, 1.2, .2, 0), jaw=1.05), seed=61)
    P.head(eyes=dict(open=.75), brows=dict(col=(.08, .06, .06), thick=1.4, angle=.5), mouth="frown", beard=beardpaint("goatee", (.10, .075, .07))); P.hair(lambda H: H.grow(H.roots(50, lambda q: q[:, 1] < .045), lambda q: np.stack([q[:, 0] * 2, -1 + 0 * q[:, 0], -.3 + 0 * q[:, 0]], 1), .06, .011, .010), (.10, .075, .07), shell=.006, tris=700); bandana(P, (.40, .11, .10))
    P.top((.36, .38, .41), sleeve=.45, tuck=False, hem=P.crotch, neck="crew", tris=1500); apron(P, (.15, .20, .28), bib=.115, hem=P.crotch - .24); P.hands(tris=1200, glove=(.58, .47, .10), thick=1.12, cuffg=.36); P.pants((.13, .13, .155), folds=1.1); P.shoes("boot", (.12, .11, .13), (.09, .08, .09)); return P
def _server(name, sex, skin, seed, hd, **k):
    P = Person(name, sex, bones=dict(Arm=.90 if sex == "f" else .97, UpLeg=1.02, Leg=1.02), skin=skin, body=k.get("body"), head=hd, seed=seed); k["face"](P)
    shirt(P, (.55, .54, .52), sleeve=1.95 if sex == "m" else 1.5); P.top((.125, .115, .135), sleeve=0, hem=P.waist - .045, neck="v", neck_drop=.055, ease=.022, name="vest", tris=1100, pattern=lambda s, p, n, a, y, c: _buttons(P, p, n, y, c, 0, np.linspace(P.waist - .02, P.chest - .07, 3), (.50, .49, .47))); bowtie(P, k["bow"]); apron(P, (.13, .12, .14), waist_only=True, tris=420)
    P.hands(tris=640); P.pants((.13, .12, .14), hemw=.0, crease=True); P.shoes("dress" if sex == "m" else "flat", (.10, .085, .10), sock=(.10, .09, .11)); return P
@cast
def server_f():
    """The Poached Server. Smiles with half her face. Took the good section with her."""
    def face(P): P.head(eyes=dict(open=.95, iris=(.18, .28, .20)), brows=dict(col=(.22, .09, .06), thick=.8, angle=.6, arch=1.3), mouth="smirk", lip=(.50, .12, .13), freckles=12); P.hair(lambda H: (H.swept(length=.09, r=.010, lift=.008, up=.1, n=110, jitter=.05), H.bun((0, .120, -.100), .040)), (.38, .105, .055))
    return _server("server_f", "f", "fair", 62, dict(w=.94, nose=(1., .9, 0, .5)), body=dict(bust=.45, butt=.3), face=face, bow=(.43, .10, .10))
@cast
def server_m():
    """The Other Poached Server, the Concierge. Posture of a man who has never dropped a tray."""
    def face(P): P.head(eyes=dict(open=.7, iris=(.16, .11, .08)), brows=dict(col=(.075, .055, .055), thick=.9, angle=-.1, arch=1.4), mouth="flat"); P.hair(lambda H: H.parted(length=.07, r=.0095, lift=.004, part=.040, n=130, fall=1.8, jitter=.02), (.085, .068, .075), light=(.30, .28, .33)); moustache(P, (.09, .07, .07), w=.030, droop=-.002, r=.0048, curl=.010)
    return _server("server_m", "m", "tan", 63, dict(w=.94, nose=(1.25, .9, .4, 0), chin=1.05), body=dict(slim=.4), face=face, bow=(.10, .09, .11))
@cast
def sous_chef():
    """His Sous Chef. Yes, chef. Black double-breasted whites, red neckerchief, burns up both arms."""
    P = Person("sous_chef", bones=dict(Arm=1.02), skin="pale", body=dict(muscle=.35, fat=.2), head=dict(jaw=1.05, nose=(1., 1.2, 0, .3)), seed=64)
    P.head(eyes=dict(open=.7, iris=(.24, .32, .36)), brows=dict(col=(.36, .17, .07), thick=1.3, angle=.6), mouth="flat"); beard(P, (.42, .19, .07), size=1.2, tris=1000); P.hair(lambda H: None, (.36, .17, .07), buzz=True, shell=.006, tris=500, dark=(.24, .10, .04))
    beanie(P, (.11, .10, .12), y=.052, fold=.022); chefcoat(P, (.14, .13, .155), (.50, .48, .45)); P.hands(tris=900, tattoo=lambda P, side, t, a, n, c: mixc(c, (.56, .27, .22), (np.hypot(t - .40, a - 1.2) < .10) * .6)); apron(P, (.40, .38, .35), waist_only=True, tris=420); P.pants((.20, .20, .23), pattern=_houndstooth); P.shoes("dress", (.10, .09, .10), (.07, .06, .07)); return P
def _houndstooth(P, p, n, a, y, c): u, t = (y / .014) % 1, (a * .16 / .014) % 1; return mixc(c, (.42, .42, .44), ((u < .5) ^ (t < .5)) * .55)
def chefcoat(P, col, but, sleeve=1.45, scarf=(.42, .09, .09), trim=None, hem=None, ease=.018, tris=2100):
    def pat(s, p, n, a, y, c):
        f = n[:, 2] > .05; c = mixc(c, INK, f * (np.abs(p[:, 0] - .070 - .03 * ss(P.chest, P.neck_y, y)) < .0016) * (y > P.crotch) * .8)
        for x in (.045, -.045): c = _buttons(P, p, n, y, c, x, np.linspace(P.waist - .01, P.chest + .015, 4), but, .0095)
        return c
    P.top(col, sleeve=sleeve, hem=P.crotch - .005 if hem is None else hem, neck="collar", ease=ease, sease=.016, cuff=(.040, .005), trim=trim, pattern=pat, tris=tris); P.collar(col, h=.040, w=.012, open=12, spread=.006, tris=260)
    if scarf is not None: o = v(0, P.neck_y + .030, float(P.b.axis_z(P.neck_y)) + .010); z = P.front(P.neck_y - .02) + .030; P.prop("scarf", lambda p: np.minimum(torus(p, o, unit(v(0, 1, .30)), P.b.rn + .016, .014), np.minimum(np.linalg.norm(p - v(0, P.neck_y - .005, z), axis=1) - .014, np.minimum(cap(p, v(0, P.neck_y - .008, z), v(.026, P.neck_y - .055, z + .010), .008, .013), cap(p, v(0, P.neck_y - .008, z), v(-.020, P.neck_y - .060, z + .010), .008, .012)))), (v(-.12, P.neck_y - .09, -.17), v(.12, P.neck_y + .09, z + .05)), "Spine", scarf, 420)

# ---------------------------------------------------------------- the attic
def _dale(name, seed, haircol, sh, skin, cap_, vest=None, big=.0):
    P = Person(name, bones=dict(Arm=1.02, UpLeg=.97, Leg=.97), skin=skin, body=dict(fat=.4 + big, belly=.8 - big, neck=1.05), head=dict(w=1.0, fat=.3, nose=(1.05, 1.4, .2, .2), jaw=1.05), seed=seed); P.head(eyes=dict(open=.7, iris=(.22, .28, .22)), brows=dict(col=shade(haircol, .6), thick=1.3, angle=.1), mouth="teeth", lines=.3, blush=1.); return P
@cast
def cousin_dale():
    """Cousin Dale. Technically not a cousin. Overalls, trucker cap, wants the attic."""
    P = _dale("cousin_dale", 65, (.42, .25, .12), None, "ruddy", None); beard(P, (.44, .27, .13), size=1.7, tris=1100); P.hair(lambda H: H.grow(H.roots(60, lambda q: q[:, 1] < .05), lambda q: np.stack([q[:, 0] * 2, -1 + 0 * q[:, 0], -.4 + 0 * q[:, 0]], 1), .10, .012, .010), (.42, .25, .12), shell=.006, tris=800)
    V = logo_view(lambda V, y: (V.oval((0, .092), .034, .024, (.55, .53, .49)), V.line([(-.018, .086), (-.006, .100), (.004, .088), (.018, .100)], .0055, (.42, .10, .08))), h=.2); ballcap(P, (.17, .30, .20), mesh=(.52, .50, .46), logo=V)
    P.top((.40, .12, .10), sleeve=1.5, tuck=False, hem=P.crotch, neck="crew", pattern=plaid((.13, .11, .12), (.50, .42, .26), .056), cuff=(.04, .004), ease=.010, tris=1700); overalls(P, (.17, .22, .34)); P.hands(tris=800, hair=.6); P.shoes("boot", (.30, .18, .09), (.13, .09, .07), lace=(.48, .38, .2)); return P
@cast
def other_dale():
    """The Other Cousin Dale, Haggler Hank. Same story, different truck. Camo, no sleeves, big buckle."""
    P = _dale("other_dale", 66, (.30, .27, .25), None, "tan", None, big=-.15); moustache(P, (.34, .30, .27), w=.042, droop=.030, r=.0105); P.hair(lambda H: H.grow(H.roots(70, lambda q: (q[:, 1] < .05)), lambda q: np.stack([q[:, 0] * 2, -1 + 0 * q[:, 0], -.5 + 0 * q[:, 0]], 1), .15, .012, .012, jitter=.1), (.32, .28, .25), shell=.006, tris=1000); brimhat(P, (.33, .24, .14), band=(.13, .10, .08), y=.060, tall=.080, brim=.075, curl=.050)
    P.top((.27, .28, .17), sleeve=0, hem=P.crotch + .01, neck="crew", pattern=camo([(.17, .19, .11), (.36, .31, .18), (.13, .12, .10)]), ease=.010, tris=1600); P.hands(start=-.03, tris=1250, hair=1., tattoo=lambda P, side, t, a, n, c: mixc(c, shade(P.skin, .45), (np.hypot(t - .14, (a - 1.4) * .06) < .030) * (np.hypot(t - .14, (a - 1.4) * .06) > .020) * .8)); P.pants((.20, .235, .33), belt=(.26, .15, .08), buckle=(.58, .47, .18), folds=1.1, pattern=lambda s, p, n, a, y, c: _faded(P, p, n, y, c)); P.shoes("boot", (.25, .15, .08), (.12, .08, .06)); return P
def overalls(P, col):
    """Bib and braces over trousers."""
    P.pants(col, folds=1.2, thigh=.012, hemw=.014, waist=P.waist + .02, ease=.016, fly=False, pattern=lambda s, p, n, a, y, c: _faded(P, p, n, y, c)); w = .098; y1 = P.chest - .010; b = (.55, .45, .20)
    overlay(P, "bib", polymask([(-w, y1), (w, y1), (w + .035, P.waist - .02), (-w - .035, P.waist - .02)]), .018, .008, lambda p, n: mixc(mixc(np.tile(np.array(col), (len(p), 1)), INK, (np.abs(np.maximum(np.abs(p[:, 0]) - .055, np.abs(p[:, 1] - P.chest + .070) - .030)) < .0016) * .8), b, (np.hypot(np.abs(p[:, 0]) - .080, p[:, 1] - y1 + .016) < .0085) * 1.), 300, legs=False)
    for s in (1, -1): overlay(P, "brace", lambda p, s=s: np.maximum(np.abs(p[:, 0] * s - .082 + .25 * np.maximum(P.neck_y - .05 - p[:, 1], 0) * (p[:, 2] < P.b.axis_z(p[:, 1]))) - .013, np.maximum(np.where(p[:, 2] > P.b.axis_z(p[:, 1]), y1 - .02, P.waist - .01) - p[:, 1], p[:, 1] - P.shoulder - .06)), .018, .007, col, 220, "all", legs=False)
@cast
def dales_wife():
    """Cousin Dale's Wife, the Stage Mom. Hair to God, leopard to match. Has already measured the attic."""
    P = Person("dales_wife", "f", bones=dict(Arm=.93), skin="tan", body=dict(fat=.35, bust=1.1, butt=.8), head=dict(w=.98, nose=(1., 1., 0, .5), lips=1.2, age=.4), seed=67)
    P.head(eyes=dict(open=1.1, iris=(.18, .32, .28), shadow=(.18, .36, .50)), brows=dict(col=(.24, .13, .07), thick=.6, angle=.8, arch=1.7, y=.003), mouth="sneer", lip=(.58, .12, .24), lines=.4, blush=1.4)
    P.hair(lambda H: (H.grow(H.roots(120), lambda q: np.stack([q[:, 0] * 8, 1.4 * ss(-.05, .08, q[:, 1]) - 1.1, -.5 + q[:, 2] * 2], 1), .17, .020, .050, jitter=.20, curl=.3), H.fringe(length=.06, n=14, r=.013, side=.8, lift=.026)), (.56, .42, .18), root=(.26, .16, .09), tris=2300, vox=.0050)
    P.top((.47, .33, .15), sleeve=1.9, hem=P.crotch + .02, neck="wide", neck_drop=.02, ease=.005, sease=.008, pattern=print_spots([(.11, .08, .08), (.12, .09, .09), (.35, .21, .09)], .019, kind="leopard"), trim=(.11, .08, .08), tris=1800, folds=.7); necklace(P, drop=.060, r=.0075); P.hands(tris=620, nails=(.58, .12, .24)); P.pants((.40, .09, .20), ease=.0, thigh=0, hemw=-.006, folds=.5, belt=(.11, .09, .10), buckle=(.60, .47, .15)); P.shoes("heel", (.11, .09, .10), (.09, .07, .08)); return P

# ---------------------------------------------------------------- inspectors
@cast
def goon_hairnet():
    """The Hairnet. Six foot six of food safety. White coat, blue gloves, beard net."""
    P = Person("goon_hairnet", bones=dict(Arm=1.22, neck=.75, UpLeg=1.03, Leg=1.03, LeftUpLeg=1.1, RightUpLeg=1.1), skin="pale", body=dict(muscle=.9, fat=.7, belly=.4, neck=1.3, hand=1.1), head=dict(size=1.02, w=1.06, jaw=1.25, square=1., nose=(.9, 1.5, -.4, .2)), seed=71)
    P.head(eyes=dict(open=.55, iris=(.24, .30, .34)), brows=dict(col=(.16, .12, .11), thick=1.8, angle=.9), mouth="frown", beard=beardpaint("stubble", (.24, .20, .19))); hairnet(P, (.42, .50, .56), y=.046, lift=.013, puff=.020)
    P.coat((.56, .555, .54), gap=(.05, .018, .030, .045), hem=P.crotch - .16, sleeve=1.93, lapel="notch", ease=.024, sease=.018, flare=.02, folds=1.1, lining=(.42, .42, .44)); P.top((.20, .30, .36), sleeve=0, tuck=True, neck="v", tris=600); P.hands(tris=760, glove=(.18, .34, .52)); P.pants((.24, .25, .28)); P.shoes("boot", (.50, .49, .48), (.45, .44, .43), lace=(.50, .49, .48)); return P
@cast
def goon_clipboard():
    """The Clipboard, the Thermometer. Writes you up for the smell of nice. Lab coat, headlamp, probe."""
    P = Person("goon_clipboard", bones=dict(Arm=.90, neck=1.15, UpLeg=1.05, Leg=1.05), skin="olive", body=dict(slim=.6), head=dict(w=.92, jawlen=.008, nose=(1.35, .9, .4, -.3), hairline=.02, age=.3), seed=72)
    P.head(eyes=dict(open=.7), brows=dict(col=(.10, .08, .08), thick=1.1, angle=.7), mouth="frown", lines=.4); P.hair(lambda H: H.swept(length=.07, r=.009, lift=.004, up=0, n=110, jitter=.02), (.11, .09, .095), light=(.30, .28, .32)); glasses(P, (.10, .09, .10), "square", size=.95)
    P.coat((.54, .56, .55), gap=(.075, .060, .050, .045), hem=P.crotch - .20, sleeve=1.96, lapel="notch", ease=.020, sease=.014, flare=.025, cuff=(.022, -.003), cufft=(.35, .42, .50)); P.top((.35, .42, .50), sleeve=0, tuck=True, neck="collar", tris=600); P.collar((.35, .42, .50), h=.03, open=22); tie(P, (.15, .24, .20)); badge(P, x=.085, off=.030, y=P.chest + .012, col=(.55, .45, .16))
    hold(P, "board", lambda q: np.minimum(rbox(q, v(.03, .060, .012), v(.075, .110, .006), .003), rbox(q, v(.03, .165, .018), v(.026, .010, .010), .003)), ((-.06, -.06, -.02), (.12, .19, .05)), lambda q, n: mixc(mixc(np.tile(np.array([.32, .21, .12]), (len(q), 1)), WHITE, (np.maximum(np.abs(q[:, 0] - .03) - .064, np.abs(q[:, 1] - .050) - .092) < 0) * (n[:, 2] > .5) * 1.), (.40, .10, .09), (np.abs((q[:, 1] / .018) % 1 - .5) < .14) * (np.maximum(np.abs(q[:, 0] - .03) - .050, np.abs(q[:, 1] - .050) - .080) < 0) * (n[:, 2] > .5) * 1.), "Left", 90)
    hold(P, "probe", lambda q: np.minimum(cap(q, v(-.01, .0, 0), v(-.01, .26, 0), .0045, .003), disc(q, v(-.01, -.01, .012), v(0, .2, 1), .030, .010)), ((-.06, -.05, -.03), (.04, .27, .05)), lambda q, n: mixc(np.tile(np.array([.55, .55, .57]), (len(q), 1)), (.46, .11, .09), (np.hypot(q[:, 0] + .01, q[:, 1] + .01) < .016) * (n[:, 2] > .4) * 1.), "Right", 160, .0028)
    P.hands(tris=620); P.pants((.20, .20, .235), crease=True, belt=(.10, .07, .06)); P.shoes("dress", (.11, .08, .07)); return P
@cast
def goon_sanitizer():
    """The Sanitizer. You will be clean. Yellow hazmat suit, spray tank, goggles."""
    P = Person("goon_sanitizer", bones=dict(Arm=1.05, neck=.9), skin="warm", body=dict(fat=.5, muscle=.3), head=dict(w=1.0), seed=73)
    P.head(eyes=dict(open=.8), brows=dict(col=(.10, .08, .07), thick=1.2, angle=.8), mouth="flat"); hood(P, (.55, .45, .12), open=(.074, .088), lift=.026, peak=0.)
    from props import _head_part
    _head_part(P, "goggles", lambda q: smax(P.h.skull_l(q) - .020, np.maximum(np.abs(q[:, 1] - .006) - .026, .030 - q[:, 2]), .006), (-.11, -.04, .01), (.11, .05, .14), lambda q, n: mixc(np.tile(np.array([.12, .11, .13]), (len(q), 1)), (.32, .46, .52), (np.maximum(np.abs(q[:, 0]) - .050, np.abs(q[:, 1] - .006) - .017) < 0) * 1.), 320)
    _head_part(P, "mask", lambda q: np.minimum(ell(q, v(0, -.066, .095), (.040, .032, .034)), np.minimum(*[disc(q, v(s * .036, -.070, .106), unit(v(s, -.1, .8)), .020, .010) for s in (1, -1)])), (-.09, -.11, .04), (.09, -.02, .15), lambda q, n: mixc(np.tile(np.array([.25, .26, .28]), (len(q), 1)), (.45, .12, .10), (np.abs(q[:, 0]) > .030) * 1.), 360)
    P.top((.55, .45, .12), sleeve=1.93, hem=P.crotch + .02, neck="crew", ease=.030, sease=.026, folds=1.5, sfold=1.4, pattern=lambda s, p, n, a, y, c: mixc(c, INK, (np.abs(p[:, 0]) < .0022) * (n[:, 2] > 0) * .8)); P.pants((.55, .45, .12), ease=.026, thigh=.010, hemw=.010, folds=1.5, pockets=False, fly=False, waist=P.waist + .02)
    c = v(0, P.chest - .055, P.front(P.chest, np.pi) - .095); P.prop("tank", lambda p: np.minimum(*[cap(p, c + v(s * .052, -.11, 0), c + v(s * .052, .10, 0), .048) for s in (1, -1)]), (c - v(.13, .19, .08), c + v(.13, .19, .08)), "Spine", lambda p, n: mixc(np.tile(np.array([.17, .36, .32]), (len(p), 1)), WHITE, (np.abs(p[:, 1] - c[1]) < .03) * 1.), 420, .0050); hold(P, "wand", lambda q: np.minimum(cap(q, v(-.03, .0, .0), v(.30, .02, .0), .0075), cap(q, v(-.02, -.03, 0), v(-.01, .02, 0), .012)), ((-.06, -.06, -.03), (.33, .06, .03)), (.16, .15, .17), "Right", 160)
    P.hands(tris=700, glove=(.13, .13, .15), thick=1.15); P.shoes("boot", (.13, .13, .15), (.10, .10, .11), lace=(.13, .13, .15)); return P
@cast
def the_notary():
    """The Notary, the Fine Print. Stamps first, asks never. Bow-legged little suit, giant rubber stamp."""
    P = Person("the_notary", bones=dict(UpLeg=.82, Leg=.82, Arm=.90), skin="ruddy", body=dict(fat=.45, belly=.6), head=dict(size=1.08, w=1.02, fat=.5, age=.8, hairline=.060, nose=(1.1, 1.5, 0, .3)), seed=74)
    P.head(eyes=dict(open=1.0, iris=(.24, .30, .32)), brows=dict(col=(.44, .42, .41), thick=1.4, angle=.3), mouth="frown", lines=.9, blush=1.2); P.hair(lambda H: H.curls(70, r=.013, out=.010, where=lambda q: q[:, 1] < .040), (.50, .485, .48), shell=.0, tris=900, dark=(.28, .27, .29)); glasses(P, (.52, .42, .16), "round", size=1.05)
    suit(P, (.27, .20, .16), tie_=(.17, .28, .22), vest=(.33, .27, .13)); hold(P, "stamp", lambda q: union(.006, cap(q, v(-.005, .03, 0), v(-.005, -.030, 0), .012, .011), np.linalg.norm(q - v(-.005, .055, 0), axis=1) - .026, rbox(q, v(-.005, -.060, 0), v(.048, .020, .036), .006)), ((-.08, -.10, -.06), (.07, .09, .06)), lambda q, n: mixc(np.tile(np.array([.36, .20, .10]), (len(q), 1)), (.42, .09, .09), (q[:, 1] < -.066) * 1.), "Right", 300); return P

# ---------------------------------------------------------------- collectors
@cast
def velvet_tracksuit():
    """The Velvet Tracksuit. Collects politely, once. Maroon velour, gold chain, pinky ring energy."""
    P = Person("velvet_tracksuit", bones=dict(Arm=1.10, neck=.8), skin="tan", body=dict(fat=.6, belly=.7, muscle=.5, neck=1.2), head=dict(w=1.04, jaw=1.2, fat=.4, nose=(1.25, 1.35, .7, -.4), age=.5, hairline=.012), seed=75)
    P.head(eyes=dict(open=.6), brows=dict(col=(.09, .07, .075), thick=1.6, angle=.4), mouth="smirk", lines=.6, beard=beardpaint("stubble", (.19, .16, .165))); P.hair(lambda H: H.swept(length=.10, r=.010, lift=.008, up=.2, n=120, jitter=.02), (.12, .105, .115), light=(.36, .35, .40))
    P.top((.54, .53, .50), sleeve=0, tuck=True, neck="scoop", tris=600); st = (.56, .46, .20); P.coat((.36, .065, .115), gap=(.012, .020, .050, .060), hem=P.crotch + .02, sleeve=1.95, zip=(.58, .47, .16), cuff=(.035, .0), ease=.020, sease=.016, pattern=lambda s, p, n, a, y, c: _rib(P, p, y, _armstripe(P, p, c, st), P.crotch + .02, .035)); P.collar((.36, .065, .115), h=.046, w=.012, open=32, spread=.010, tris=260); necklace(P, drop=.085, r=.0070); P.hands(tris=640, watch=(.60, .47, .14)); P.pants((.36, .065, .115), side_stripe=st, folds=1.2, pockets=False, fly=False, thigh=.010); P.shoes("sneaker", (.55, .54, .52), (.54, .53, .51), accent=(.36, .065, .115)); return P
@cast
def the_driver():
    """His Driver. Double-parked. Chauffeur cap, black gloves, toothpick."""
    P = Person("the_driver", bones=dict(UpLeg=1.05, Leg=1.05), skin="deep", body=dict(muscle=.3), head=dict(w=.95, jaw=1.05, nose=(1.05, 1.3, .1, 0), lips=1.2), seed=76)
    P.head(eyes=dict(open=.6), brows=dict(col=(.05, .04, .04), thick=1.1, angle=.2), mouth="flat"); P.hair(lambda H: None, (.07, .055, .055), buzz=True, shell=.006, tris=500, dark=(.04, .03, .035)); glasses(P, (.06, .055, .065), "aviator", lens=(.07, .065, .08)); peaked(P, (.115, .11, .135), badge_=(.57, .46, .16)); suit(P, (.125, .12, .145), tie_=(.09, .085, .10), shoe=(.09, .08, .085)); 
    for q in P.parts:
        if q.name.startswith("arm"): q.paint = (lambda f: lambda p, n: mixc(f(p, n), (.09, .085, .10), 1.0 * np.ones(len(p))))(q.paint)
    return P
def peaked(P, col, badge_=None, band=None, y=.052, h=.050, flare=.022, tris=620):
    """Chauffeur's or doorman's cap."""
    from props import _head_part
    def f(q):
        r = np.hypot(q[:, 0], (q[:, 2] + .012) * .90); t = np.clip((q[:, 1] - y - .022) / .030, 0, 1); d = np.maximum(r - .097 - flare * t, np.maximum(y - q[:, 1], q[:, 1] - y - h - .25 * (q[:, 2] + .02))); d = smax(d, d, .01); b = np.stack([np.hypot(q[:, 0], (q[:, 2] - .052) / 1.05) - .078, np.abs(q[:, 1] - y - .002 + .55 * np.maximum(q[:, 2] - .070, 0) + 3 * q[:, 0] ** 2) - .0035, .055 - q[:, 2]], 1); return np.minimum(d, b.max(1))
    def paint(q, n): c = np.tile(np.array(col, float), (len(q), 1)); c = mixc(c, band if band is not None else shade(col, .55), (q[:, 1] < y + .022) * 1.); c = mixc(c, (.08, .07, .08), (q[:, 2] > .092) * (q[:, 1] < y + .004) * 1.); c = mixc(c, INK, (np.abs(q[:, 1] - y - .022) < .0014) * .8); return c if badge_ is None else mixc(c, badge_, (np.hypot(q[:, 0], q[:, 1] - y - .030) < .015) * (q[:, 2] > 0) * 1.)
    return _head_part(P, "hat", f, (-.14, y - .05, -.17), (.14, y + h + .06, .16), paint, tris, .0042, 1.2)
@cast
def boffo():
    """Boffo the Clown. Overdue is not funny. Red nose, green tufts, shoes for miles."""
    P = Person("boffo", bones=dict(Arm=1.06, UpLeg=.95, Leg=.95), skin=(.63, .60, .60), body=dict(fat=.4, belly=.9, muscle=.4), head=dict(size=1.05, w=1.03, fat=.4, nose=(.9, 1.1, 0, 0), hairline=.05, ear=1.1), seed=77)
    def clown(V, P):
        for s in (1, -1): V.poly([(s * .024, .024), (s * .032, .060), (s * .040, .024)], (.16, .32, .50)); V.poly([(s * .026, -.006), (s * .032, -.030), (s * .038, -.006)], (.16, .32, .50))
        my = P.h.mouth_y(); V.line([(-.046, my + .012), (-.030, my - .012), (0, my - .020), (.030, my - .012), (.046, my + .012)], .0085, (.52, .08, .08), taper=False)
    P.head(eyes=dict(open=.75, iris=(.36, .30, .10)), brows=dict(col=(.14, .10, .10), thick=1.3, angle=1.0, y=.010), mouth="teeth", lip=(.52, .08, .08), extra=clown, lines=.5, blush=1.5, beard=beardpaint("stubble", (.40, .37, .38)))
    from props import _head_part
    _head_part(P, "nose", lambda q: np.linalg.norm(q - v(0, -.030, .120), axis=1) - .023, (-.03, -.06, .08), (.03, .0, .15), (.55, .07, .07), 140, .0028); P.hair(lambda H: H.curls(110, r=.022, out=.050, where=lambda q: (np.abs(q[:, 0]) > .050) & (q[:, 1] < .10)), (.17, .42, .14), shell=.0, tris=1400, vox=.0048, dark=(.07, .22, .08))
    P.top((.56, .47, .12), sleeve=1.9, hem=P.crotch - .02, neck="crew", ease=.026, sease=.028, pattern=print_spots([(.44, .10, .32), (.12, .33, .48)], .040, kind="dots"), sleeve_col=None, folds=1.2, puff=.02); ruff(P, (.57, .56, .55), (.12, .33, .48)); P.hands(tris=700, glove=(.57, .56, .54), thick=1.2); P.pants((.44, .10, .32), ease=.030, thigh=.020, hemw=.028, pattern=stripes((.33, .06, .24), .040, .5, True), folds=1.3, pockets=False, fly=False); P.shoes("clown", (.48, .09, .08), (.56, .54, .50), toe=(.56, .47, .12)); return P
def ruff(P, col, edge, r=.135, tris=520):
    o = v(0, P.neck_y + .012, float(P.b.axis_z(P.neck_y)) + .010)
    def f(p): q = p - o; a = np.arctan2(q[:, 0], q[:, 2]); rr = np.hypot(q[:, 0], q[:, 2]); return np.maximum(np.maximum(np.abs(q[:, 1] - .016 * np.sin(a * 12) * ss(.06, .12, rr) + .25 * (rr - .07)) - .010, rr - r), P.b.rn - .002 - rr) * .8
    return P.prop("ruff", f, (o - v(r + .02, .07, r + .02), o + v(r + .02, .06, r + .02)), "Spine", lambda p, n: mixc(np.tile(np.array(col), (len(p), 1)), edge, (np.hypot(p[:, 0], p[:, 2] - o[2]) > r - .014) * 1.), tris, .0042)
@cast
def balloon_guy():
    """Boffo's Balloon Guy. Can make a dog. Will make a scene. Striped shirt, suspenders, straw hat."""
    P = Person("balloon_guy", bones=dict(Arm=.88, neck=1.2, UpLeg=1.05, Leg=1.05), skin="pale", body=dict(slim=.7), head=dict(w=.92, nose=(1.2, 1.1, 0, .6), ear=1.3, chin=.85), seed=78)
    P.head(eyes=dict(open=1.15, iris=(.20, .32, .30)), brows=dict(col=(.36, .22, .10), thick=.9, angle=-.4, arch=1.2), mouth="grin", blush=1.6); P.hair(lambda H: H.parted(length=.05, r=.010, lift=.006, part=0, n=100, fall=2.), (.44, .27, .11)); brimhat(P, (.54, .45, .26), band=(.42, .09, .10), y=.060, tall=.050, brim=.050, dent=0, curl=0.)
    P.top((.57, .555, .53), sleeve=1.6, tuck=True, neck="crew", pattern=stripes((.42, .09, .10), .044, .45), cuff=(.030, .003)); braces(P, (.12, .22, .36)); P.hands(tris=800); bal = [(.0, .60, .02, (.48, .09, .10)), (.12, .52, .05, (.14, .32, .52)), (-.11, .54, -.06, (.56, .45, .12))]
    hold(P, "balloons", lambda q: np.minimum.reduce([ell(q @ np.eye(3), v(x, y, z), (.078, .092, .078)) for x, y, z, _ in bal] + [cap(q, v(-.005, -.02, 0), v(x, y - .09, z), .0036) for x, y, z, _ in bal]), ((-.22, -.05, -.17), (.22, .72, .16)), lambda q, n: np.where((q[:, 1] > .40)[:, None], np.array([b[3] for b in bal])[np.argmin(np.stack([np.linalg.norm(q - v(*b[:3]), axis=1) for b in bal]), 0)], np.array([.5, .48, .46])), "Right", 620, .0056)
    P.pants((.16, .18, .25), waist=P.waist + .015, crease=True); P.shoes("sneaker", (.42, .09, .10), (.55, .54, .52), toe=(.55, .54, .52)); return P
def braces(P, col):
    for s in (1, -1): overlay(P, "brace", lambda p, s=s: np.maximum(np.abs(p[:, 0] * s - .070) - .010, np.maximum(P.waist - .035 - p[:, 1], p[:, 1] - P.shoulder - .06)), .014, .006, col, 260, "all", legs=False)

# ---------------------------------------------------------------- the offices
@cast
def hr_karen():
    """HR Karen. This is a safe space. It isn't. Peach blazer, spiked bob, mug she'd like you to read."""
    P = Person("hr_karen", "f", bones=dict(Arm=.91), skin="fair", body=dict(bust=.6, butt=.5, fat=.15), head=dict(w=.97, nose=(1.05, .9, .2, .2), chin=1., age=.3), seed=81)
    P.head(eyes=dict(open=1.0, iris=(.24, .33, .38), shadow=(.42, .30, .24)), brows=dict(col=(.34, .23, .12), thick=.7, angle=.7, arch=1.3), mouth="grin", lip=(.55, .20, .18), lines=.35)
    P.hair(lambda H: (H.parted(length=.13, r=.013, lift=.022, part=.034, n=110, fall=1.3, jitter=.10), H.grow(H.roots(40, lambda q: (q[:, 1] > .06) & (q[:, 2] < 0)), lambda q: np.stack([q[:, 0] * 5, 1 + 0 * q[:, 0], -.8 + 0 * q[:, 0]], 1), .05, .012, .04, jitter=.25, hug=False)), (.57, .43, .21), streak=(.36, .22, .10), tris=2000)
    P.top((.54, .52, .49), sleeve=0, tuck=True, neck="scoop", tris=600); P.coat((.53, .32, .235), gap=(.055, .025, .050, .055), hem=P.crotch + .02, lapel="notch", sleeve=1.7, cuff=(.030, .002), ease=.014, sease=.012, flare=.014); lanyard(P, (.13, .28, .30)); necklace(P, (.58, .56, .53), drop=.045, beads=1, r=.0065)
    hold(P, "mug", lambda q: np.minimum(np.maximum(np.maximum(np.hypot(q[:, 0] - .005, q[:, 2] - .012) - .037, np.abs(q[:, 1] - .015) - .042), -np.maximum(np.hypot(q[:, 0] - .005, q[:, 2] - .012) - .031, .045 - q[:, 1])), torus(q, v(-.04, .015, .012), v(0, 0, 1), .020, .006)), ((-.09, -.04, -.05), (.06, .08, .07)), lambda q, n: mixc(np.tile(np.array([.55, .54, .52]), (len(q), 1)), (.48, .10, .12), (np.hypot(q[:, 1] - .015, (q[:, 2] - .012) * .8 + 0) < .016) * 1.), "Left", 260, .0032)
    P.hands(tris=700, nails=(.52, .22, .2)); P.pants((.21, .195, .235), crease=True, hemw=-.002, thigh=0); P.shoes("heel", (.40, .22, .16)); return P
@cast
def hr_kevin():
    """HR Kevin, the Assistant. Loves a policy. Polo, khakis, fleece vest, phone on the belt."""
    P = Person("hr_kevin", bones=dict(Arm=.95), skin="warm", body=dict(belly=.45, fat=.2), head=dict(w=1.0, fat=.25, jaw=.95, nose=(1., 1.2, 0, .4), chin=.85), seed=82)
    P.head(eyes=dict(open=.95), brows=dict(col=(.10, .075, .07), thick=1., angle=-.4), mouth="smirk", beard=beardpaint("goatee", (.13, .10, .09), .9)); P.hair(lambda H: H.grow(H.roots(110), lambda q: np.stack([q[:, 0] * 2, .6 + 0 * q[:, 0], .6 + 0 * q[:, 0]], 1), .035, .010, .016, jitter=.12), (.12, .09, .085)); glasses(P, (.13, .17, .28), "square")
    P.top((.30, .43, .50), sleeve=.55, tuck=True, neck="collar", tris=1500, ease=.012); P.collar((.30, .43, .50), h=.030, open=30); P.top((.22, .23, .27), sleeve=0, hem=P.waist - .05, ease=.026, neck="v", neck_drop=.04, name="vest", tris=1200, cut=lambda p: -np.maximum(np.abs(p[:, 0]) - .020, .01 - (p[:, 2] - P.b.axis_z(p[:, 1])))); lanyard(P, (.50, .23, .09)); P.hands(tris=900, watch=(.12, .11, .13)); P.pants((.42, .35, .24), crease=True, belt=(.20, .12, .08)); P.shoes("dress", (.25, .15, .09)); return P
@cast
def the_intern():
    """The Intern. Unpaid. Unwell. Carrying nine coffees' worth of fear and a shirt with the folds still in it."""
    P = Person("the_intern", bones=dict(Arm=.86, neck=1.25), skin="brown", body=dict(slim=.8), head=dict(size=1.02, w=.93, jaw=.88, nose=(1., 1.2, 0, .3), ear=1.2), seed=83)
    P.head(eyes=dict(open=1.35, look=.4), brows=dict(col=(.06, .045, .045), thick=.9, angle=-.9, arch=.8, y=.003), mouth="teeth"); P.hair(lambda H: H.curls(120, r=.0135, out=.016, where=lambda q: q[:, 1] > .04), (.085, .065, .065), shell=.007); shirt(P, (.53, .55, .58), tie_=(.42, .24, .08), stripe=(.55, .48, .3), knot=.03, folds=1.3); lanyard(P, (.42, .09, .1), (.55, .5, .2))
    P.hands(tris=640); hold(P, "tray", lambda q: np.minimum(rbox(q, v(.02, -.010, .03), v(.085, .010, .075), .004), np.minimum.reduce([np.maximum(np.hypot(q[:, 0] - x, q[:, 2] - z) - .026 - .08 * q[:, 1], np.abs(q[:, 1] - .035) - .040) for x in (-.02, .06) for z in (-.008, .068)])), ((-.08, -.03, -.06), (.12, .09, .12)), lambda q, n: mixc(mixc(np.tile(np.array([.44, .36, .25]), (len(q), 1)), (.54, .53, .50), (q[:, 1] > .002) * 1.), (.30, .18, .10), (np.abs(q[:, 1] - .035) < .014) * 1.), "Left", 420, .0040)
    P.pants((.18, .19, .24), hemw=.004, folds=1.2, belt=(.09, .07, .07)); P.shoes("dress", (.10, .08, .08)); return P
@cast
def regional_manager():
    """The Regional Manager, the Angrier Investor. Vein on the forehead, numbers on the brain. Suspenders, rolled sleeves."""
    P = Person("regional_manager", bones=dict(Arm=1.08, neck=.8), skin="ruddy", body=dict(fat=.8, belly=1., neck=1.2), head=dict(size=1.03, w=1.06, jaw=1.2, fat=.7, age=.6, hairline=.045, nose=(1., 1.5, 0, .2)), seed=84)
    P.head(eyes=dict(open=.85, iris=(.22, .30, .34)), brows=dict(col=(.25, .17, .11), thick=1.7, angle=1.), mouth="shout", lines=.7, blush=2.2); P.hair(lambda H: H.swept(length=.06, r=.010, lift=.006, up=0, n=80, jitter=.04), (.30, .20, .12)); shirt(P, (.45, .50, .56), sleeve=1.35, tie_=(.45, .10, .10), stripe=(.14, .16, .28), knot=.012, cuff=(.045, .006)); braces(P, (.36, .08, .09)); P.hands(tris=850, watch=(.55, .55, .57), hair=.6); P.pants((.215, .21, .24), crease=True, belt=(.11, .08, .07)); P.shoes("dress", (.10, .08, .08)); return P
@cast
def angry_investor():
    """The Angry Investor, the Junior Partner. Bought in at the top. Loose tie, no jacket, phone still open to the chart."""
    P = Person("angry_investor", bones=dict(Arm=1.0), skin="tan", body=dict(muscle=.35), head=dict(jaw=1.05, nose=(1.1, 1., .3, 0), chin=1.05), seed=85)
    P.head(eyes=dict(open=.9, iris=(.17, .12, .08)), brows=dict(col=(.09, .065, .06), thick=1.3, angle=1.1), mouth="shout", beard=beardpaint("stubble", (.16, .12, .11), 1.2)); P.hair(lambda H: H.swept(length=.09, r=.0115, lift=.024, up=.9, side=.3, n=95, jitter=.2), (.13, .09, .08), light=(.30, .22, .19)); shirt(P, (.55, .54, .53), sleeve=1.4, tie_=(.12, .25, .36), knot=.045, cuff=(.050, .007), folds=1.4, open=40)
    hold(P, "phone", lambda q: rbox(q, v(.0, .040, .010), v(.036, .066, .006), .004), ((-.05, -.04, -.01), (.05, .12, .03)), lambda q, n: mixc(mixc(np.tile(np.array([.10, .10, .12]), (len(q), 1)), (.13, .20, .26), (np.maximum(np.abs(q[:, 0]) - .031, np.abs(q[:, 1] - .04) - .058) < 0) * (np.abs(n[:, 2]) > .6) * 1.), (.58, .12, .10), (np.abs(q[:, 1] - .045 + .7 * q[:, 0] - .010 * np.sin(q[:, 0] * 300)) < .003) * (np.abs(q[:, 0]) < .028) * (np.abs(n[:, 2]) > .6) * 1.), "Left", 60)
    P.hands(tris=850, watch=(.55, .45, .16)); P.pants((.20, .225, .30), crease=True, belt=(.24, .14, .08)); P.shoes("dress", (.24, .14, .08)); return P
@cast
def synergy():
    """The Synergy Consultant, the Chatty One. Let's circle back. Headset, turtleneck, very white teeth."""
    P = Person("synergy", bones=dict(UpLeg=1.04, Leg=1.04), skin="brown", body=dict(muscle=.2, slim=.2), head=dict(jaw=1.02, nose=(1., 1.15, .1, .1), cheek=1.2), seed=86)
    P.head(eyes=dict(open=1.1), brows=dict(col=(.06, .045, .045), thick=1., angle=-.3, arch=1.2), mouth="grin"); P.hair(lambda H: H.curls(130, r=.0095, out=.005, where=lambda q: q[:, 1] > .05), (.075, .058, .058), shell=.007, tris=1300); headphones(P, (.10, .095, .11), (.10, .36, .40), neck=False)
    from props import _head_part
    _head_part(P, "boom", lambda q: np.minimum(cap(q, v(.100, -.010, .0), v(.060, -.075, .105), .0036), np.linalg.norm(q - v(.052, -.077, .108), axis=1) - .009), (.03, -.10, -.02), (.12, .02, .13), (.10, .095, .11), 100, .0026)
    P.top((.10, .34, .37), sleeve=0, tuck=True, neck="turtle", ease=.006, tris=900); P.coat((.33, .34, .36), gap=(.095, .075, .065, .06), hem=P.crotch - .035, lapel="notch", sleeve=1.97, ease=.018, cuff=(.02, -.004), cufft=(.10, .34, .37)); P.hands(tris=640); P.pants((.15, .17, .235), hemw=-.002, thigh=0., belt=(.22, .13, .08)); P.shoes("sneaker", (.55, .54, .53), (.54, .53, .52)); return P

# ---------------------------------------------------------------- the pageant
@cast
def choreographer():
    """The Choreographer. Five, six, seven, WRONG. Leg warmers, off-shoulder sweatshirt, glitter grudge."""
    P = Person("choreographer", "f", bones=dict(Arm=.90, UpLeg=1.08, Leg=1.08, neck=1.2), skin="deep", body=dict(slim=.45, muscle=.25, butt=.4, bust=.3), head=dict(w=.93, cheek=1.35, nose=(1., 1.15, 0, .3), lips=1.3), seed=91)
    P.head(eyes=dict(open=.95, tilt=.7, shadow=(.45, .14, .38)), brows=dict(col=(.05, .04, .04), thick=.7, angle=.5, arch=1.7, y=.003), mouth="shout", lip=(.48, .10, .24)); P.hair(lambda H: (H.swept(length=.08, r=.009, lift=.004, up=0, n=120, jitter=.02), H.curls(60, r=.020, out=.036, where=lambda q: (q[:, 1] > .10) & (q[:, 2] < .0))), (.085, .062, .065)); headband(P, (.52, .15, .36))
    P.top((.52, .15, .36), sleeve=1.5, hem=P.waist - .03, neck="wide", neck_drop=.02, ease=.022, sease=.024, folds=1.4, tris=1800, cuff=(.03, -.004)); P.hands(tris=800, nails=(.5, .12, .3)); P.pants((.13, .12, .15), ease=-.002, thigh=0, hemw=-.004, folds=.3, pockets=False, fly=False, waist=P.waist + .02); warmers(P, (.12, .36, .40)); P.shoes("sneaker", (.55, .54, .53), (.52, .15, .36)); return P
def warmers(P, col):
    for side in SIDES:
        _, k, f = P.b.leg_pts(side); d = f - k; a = k + d * .40; b = f + d * .02
        def g(p, a=a, b=b): t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1); q = np.linalg.norm(p - a - t[:, None] * (b - a), axis=1); s = (p - a) @ unit(b - a); return np.maximum(q - .064 - .006 * np.sin(s * 210) - .008 * t, np.maximum(-s, s - np.linalg.norm(b - a)))
        P.prop("warm" + side, g, box_of([a, b], .09), side + "Leg", lambda p, n: mixc(np.tile(np.array(col), (len(p), 1)), shade(col, .55), (np.sin(np.arctan2(n[:, 0], n[:, 2]) * 22) > .3) * .7), 320, .0050)
@cast
def stage_grandpa():
    """Stage Grandpa. Fought in something. Cardigan, high pants, cane with opinions."""
    P = Person("stage_grandpa", bones=dict(UpLeg=.92, Leg=.92, Arm=.92), skin="pale", body=dict(belly=.45, slim=.25), head=dict(size=1.03, w=.98, age=1.3, nose=(1.4, 1.5, .5, -.6), ear=1.5, jawlen=.006, hairline=.055), seed=92)
    P.head(eyes=dict(open=.65, iris=(.26, .34, .38)), brows=dict(col=(.56, .55, .54), thick=2., angle=.6), mouth="frown", lines=1.2, blush=1.); P.hair(lambda H: H.grow(H.roots(60, lambda q: q[:, 1] < .045), lambda q: np.stack([q[:, 0] * 6, .1 + 0 * q[:, 0], -.6 + 0 * q[:, 0]], 1), .04, .011, .02, jitter=.35, hug=False), (.57, .56, .555), shell=.0, tris=900, dark=(.35, .34, .37)); glasses(P, (.16, .12, .11), "square", size=1.12, thick=.0042)
    P.top((.52, .50, .44), sleeve=0, tuck=True, neck="collar", tris=600); P.collar((.52, .50, .44), h=.03, open=24); bowtie(P, (.17, .28, .20)); P.coat((.36, .235, .125), gap=(.022, .018, .048, .055), hem=P.waist - .075, sleeve=1.93, ease=.024, sease=.020, cuff=(.035, .0), folds=1.2, pattern=lambda s, p, n, a, y, c: _elbow(P, p, _buttons(P, p, n, y, c, .034, np.linspace(P.waist - .05, P.chest - .05, 4), (.16, .10, .06))))
    hold(P, "cane", lambda q: np.minimum(cap(q, v(-.01, .02, 0), v(-.01, -.62, .02), .0105, .009), np.maximum(torus(q, v(-.01, .020, -.030), v(1, 0, 0), .030, .0110), .010 - q[:, 1])), ((-.04, -.64, -.09), (.03, .08, .05)), lambda q, n: mixc(np.tile(np.array([.27, .15, .08]), (len(q), 1)), (.12, .11, .12), (q[:, 1] < -.595) * 1.), "Right", 260); P.hands(tris=620); P.pants((.27, .28, .30), waist=P.waist + .035, crease=True, belt=(.14, .09, .07)); P.shoes("dress", (.20, .12, .08)); return P
def _elbow(P, p, c):
    for side in SIDES: e = P.J[side + "ForeArm"]; d = np.linalg.norm((p - e) * v(1, .8, 1), axis=1); c = mixc(c, (.22, .13, .07), (d < .085) * (p[:, 2] < e[2] - .03) * 1.); c = mixc(c, INK, (np.abs(d - .085) < .002) * (p[:, 2] < e[2] - .03) * .8)
    return c
@cast
def spray_tan():
    """Spray Tan Guy. A shade not found in nature. Open white shirt, sweatband, spray gun."""
    P = Person("spray_tan", bones=dict(Arm=1.04), skin="orange", body=dict(muscle=.7), head=dict(jaw=1.1, square=.4, nose=(1., 1., .1, .2), cheek=1.2), seed=93)
    P.head(eyes=dict(open=.95, iris=(.18, .40, .46)), brows=dict(col=(.35, .20, .07), thick=.9, angle=.2, arch=1.2), mouth="grin", blush=.2, chest=.20); P.hair(lambda H: H.grow(H.roots(110), lambda q: np.stack([q[:, 0] * 2, 1 + 0 * q[:, 0], .35 + 0 * q[:, 0]], 1), .055, .010, .034, jitter=.08, hug=False), (.60, .52, .28), root=(.30, .20, .09)); 
    P.top(tuple(P.skin), sleeve=0, tuck=True, neck="collar", ease=.001, folds=0, tris=700, hem_ink=False, pattern=lambda s, p, n, a, y, c: mixc(c, shade(P.skin, .62), np.maximum(ss(.004, .001, np.abs(p[:, 0])), ss(.004, .001, np.abs(y - P.chest + .045 + .3 * np.abs(p[:, 0]) ** 1.5))) * (n[:, 2] > .2) * .8)); P.coat((.57, .56, .545), gap=(.040, .050, .075, .080), hem=P.crotch - .02, sleeve=1.35, cuff=(.045, .006), ease=.014, sease=.012, folds=1.3, lining=(.44, .43, .45)); P.collar((.57, .56, .545), h=.040, w=.060, open=42, spread=.010); necklace(P, drop=.10, r=.0045, off=.006)
    hold(P, "gun", lambda q: np.minimum.reduce([cap(q, v(-.005, -.03, 0), v(-.005, .035, 0), .012), cap(q, v(-.03, .045, 0), v(.075, .045, 0), .013, .010), np.maximum(np.hypot(q[:, 0] - .010, q[:, 2]) - .024, np.abs(q[:, 1] - .090) - .032)]), ((-.06, -.06, -.04), (.11, .14, .04)), lambda q, n: mixc(np.tile(np.array([.50, .50, .52]), (len(q), 1)), (.55, .28, .09), (q[:, 1] > .060) * 1.), "Right", 260); P.hands(tris=900); P.pants((.55, .54, .53), hemw=-.002, thigh=.0, belt=(.30, .18, .10)); P.shoes("flat", (.34, .20, .11), (.20, .12, .08)); return P
@cast
def the_mc():
    """The MC. Ladies and gentlemen and lawsuits. Sequin jacket, silver pompadour, microphone."""
    P = Person("the_mc", bones=dict(UpLeg=1.03, Leg=1.03), skin="tan", body=dict(belly=.25), head=dict(jaw=1.05, nose=(1.1, .95, .2, .2), cheek=1.2, chin=1.2, age=.3), seed=94)
    P.head(eyes=dict(open=1., iris=(.20, .32, .42)), brows=dict(col=(.24, .22, .23), thick=1., angle=-.2, arch=1.6, y=.004), mouth="grin", lines=.4); P.hair(lambda H: H.swept(length=.12, r=.013, lift=.045, up=2.2, n=95, jitter=.05), (.50, .50, .53), dark=(.24, .24, .28))
    spark = lambda c1, c2: (lambda s, p, n, a, y, c: mixc(mixc(c, c1, (np.sin(p[:, 0] * 420) * np.sin(p[:, 1] * 420) * np.sin(p[:, 2] * 420) > .30) * 1.), c2, (noise(p, 330, 7) > .72) * 1.)); P.top((.57, .56, .55), sleeve=0, tuck=True, neck="collar", tris=600); P.collar((.57, .56, .55), h=.034, open=16); bowtie(P, (.10, .09, .11), w=.050); P.coat((.40, .10, .30), gap=(.085, .060, .050, .042), hem=P.crotch - .04, lapel="shawl", sleeve=1.97, cuff=(.022, -.004), cufft=(.57, .56, .55), pattern=spark((.55, .22, .44), (.64, .60, .50)))
    hold(P, "mic", lambda q: np.minimum(cap(q, v(-.01, -.05, 0), v(-.01, .060, 0), .010, .014), np.linalg.norm(q - v(-.01, .080, 0), axis=1) - .023), ((-.05, -.08, -.04), (.04, .12, .04)), lambda q, n: mixc(np.tile(np.array([.12, .11, .13]), (len(q), 1)), (.50, .50, .52), (q[:, 1] > .060) * 1.), "Right", 160); P.hands(tris=620); P.pants((.125, .115, .14), crease=True, belt=None, side_stripe=(.20, .18, .22), pockets=False); P.shoes("dress", (.10, .09, .11)); return P

# ---------------------------------------------------------------- the tower
@cast
def the_doorman():
    """The Doorman. Not on the list. Long bottle-green coat, gold braid, hands like doors."""
    P = Person("the_doorman", bones=dict(Arm=1.16, neck=.85, UpLeg=1.06, Leg=1.06), skin="brown", body=dict(muscle=.8, fat=.35, neck=1.15), head=dict(jaw=1.15, square=.7, nose=(1., 1.35, 0, 0), age=.4), seed=95)
    g = (.58, .46, .16); P.head(eyes=dict(open=.7), brows=dict(col=(.10, .08, .08), thick=1.3, angle=.4), mouth="flat", lines=.5); moustache(P, (.14, .12, .12), w=.040, droop=.004, r=.0095, curl=.012); P.hair(lambda H: None, (.10, .085, .085), buzz=True, shell=.006, tris=450, dark=(.05, .045, .045)); peaked(P, (.10, .24, .185), badge_=g, band=(.36, .08, .09))
    P.top((.10, .24, .185), sleeve=1.93, hem=P.J["LeftLeg"][1] + .06, neck="collar", ease=.022, sease=.018, flare=.035, tris=2700, trim=g, cuff=(.045, .003), pattern=lambda s, p, n, a, y, c: _brass(P, p, n, y, c, g)); P.collar((.36, .08, .09), h=.040, w=.014, open=24, spread=.014, tris=260)
    for s in (1, -1): c = P.J["LeftArm"] * v(s, 1, 1) + v(s * -.015, .085, .0); P.prop("epaul", lambda p, c=c, s=s: rbox(p, c, v(.052, .008, .034), .006, rot(z=-14 * s)), (c - .08, c + .08), ("Left" if s > 0 else "Right") + "Shoulder", lambda p, n, c=c: mixc(np.tile(np.array(g), (len(p), 1)), shade(g, .5), (np.sin(p[:, 0] * 500) > .3) * .8), 90)
    P.hands(tris=700, glove=(.56, .55, .53)); P.pants((.12, .12, .145), side_stripe=g, crease=True); P.shoes("boot", (.095, .085, .095), (.07, .06, .07), lace=(.095, .085, .095)); return P
def _brass(P, p, n, y, c, g):
    for x in (.055, -.055): c = _buttons(P, p, n, y, c, x, np.linspace(P.waist - .04, P.chest + .02, 4), g, .0100)
    return mixc(c, INK, (n[:, 2] > .1) * (np.abs(p[:, 0] - .080) < .0016) * .7)
@cast
def the_super():
    """The Super, the Neighbor. It's on the list. It's always been on the list. Work shirt, tool belt, ring of keys."""
    P = Person("the_super", bones=dict(Arm=1.04, neck=.95), skin="olive", body=dict(fat=.45, belly=.75, muscle=.3), head=dict(w=1.02, jaw=1.08, age=.6, nose=(1.1, 1.5, .4, -.2), hairline=.02), seed=96)
    P.head(eyes=dict(open=.65), brows=dict(col=(.13, .11, .11), thick=1.7, angle=.2), mouth="frown", lines=.7, beard=beardpaint("stubble", (.22, .20, .20), 1.2)); P.hair(lambda H: H.curls(80, r=.012, out=.006, where=lambda q: q[:, 1] < .08), (.22, .20, .205), shell=.006, tris=900); moustache(P, (.17, .15, .15), w=.042, droop=.010, r=.0110)
    shirt(P, (.25, .31, .36), sleeve=1.35, cuff=(.045, .006), folds=1.2, open=34); badge(P, x=.080, col=(.55, .54, .51), y=P.chest - .005, off=.020, w=.026, h=.012); P.pants((.215, .235, .27), folds=1.3, thigh=.012, hemw=.012); toolbelt(P); P.hands(tris=850, hair=.7); P.shoes("boot", (.33, .21, .11), (.14, .10, .08), lace=(.42, .34, .2)); return P
def toolbelt(P, col=(.36, .22, .11)):
    y = P.waist - .035; overlay(P, "belt", lambda p: np.abs(p[:, 1] - y) - .020, .020, .010, lambda p, n: mixc(np.tile(np.array(col), (len(p), 1)), (.55, .54, .50), (np.abs(p[:, 0]) < .022) * (n[:, 2] > 0) * 1.), 300, "all", legs=False)
    for x, ang in ((.150, 40), (-.150, -40)): c = v(x, y - .055, float(P.b.axis_z(y)) + .085); P.prop("pouch", lambda p, c=c, ang=ang: np.minimum(rbox(p, c, v(.046, .050, .026), .010, rot(y=ang)), cap(p, c + v(0, -.02, 0), c + v(.008, .095, 0), .0095)), (c - .11, c + .13), "Hips", lambda p, n, c=c: mixc(mixc(np.tile(np.array(col), (len(p), 1)), INK, (np.abs(p[:, 1] - c[1] - .022) < .0018) * .8), (.46, .10, .08), (p[:, 1] > c[1] + .052) * 1.), 200)

# ---------------------------------------------------------------- night drives
def _tux(P, col, shirt_, bow, lap): 
    P.top(shirt_, sleeve=0, tuck=False, hem=P.waist - .06, neck="collar", tris=700, folds=1.); P.collar(shirt_, h=.034, open=30); P.coat(col, gap=(.10, .080, .062, .045), hem=P.crotch - .04, lapel="shawl", sleeve=1.97, cuff=(.022, -.004), cufft=shirt_, ease=.020, lining=lap); P.hands(tris=620); P.pants(col, crease=True, side_stripe=lap, pockets=False)
@cast
def the_groom():
    """The Groom. Four hours in. Veil on his head, tie on his wrist, love in his heart, fists out."""
    P = Person("the_groom", bones=dict(Arm=1.02), skin="fair", body=dict(muscle=.4, fat=.15), head=dict(jaw=1.02, nose=(1., 1.1, 0, .4)), seed=97)
    P.head(eyes=dict(open=.6, iris=(.20, .30, .38), tilt=-.6, look=.3), brows=dict(col=(.30, .19, .10), thick=1.1, angle=-.6, arch=1.), mouth="grin", blush=2.2); P.hair(lambda H: H.swept(length=.085, r=.012, lift=.020, up=.8, side=.6, n=95, jitter=.3), (.38, .24, .12)); _tux(P, (.12, .115, .14), (.57, .56, .54), None, (.20, .185, .22))
    from props import _head_part
    def veil(q): r = np.hypot(q[:, 0], q[:, 2] + .015); a = np.arctan2(q[:, 0], q[:, 2] + .015); y = q[:, 1]; rr = np.interp(y, [-.26, -.05, .08, .13, .15], [.165, .135, .110, .070, .02]) + .010 * np.sin(a * 9) * ss(.1, -.2, y); return np.maximum(np.maximum(np.abs(r - rr) - .0045, y - .15), np.maximum(-.26 - y, q[:, 2] - .010)) * .8
    _head_part(P, "veil", veil, (-.20, -.27, -.20), (.20, .17, .03), lambda q, n: mixc(np.tile(np.array([.58, .57, .575]), (len(q), 1)), (.44, .43, .47), ss(.2, .9, -np.sin(np.arctan2(q[:, 0], q[:, 2] + .015) * 9)) * .7), 520, .0050); m = lambda p: np.abs(p[:, 0] - .020 + .35 * (P.neck_y - p[:, 1])) - .008; overlay(P, "untied", lambda p: np.maximum(np.minimum(np.abs(p[:, 0] - .052) - .009, np.abs(p[:, 0] + .050) - .009), np.maximum(P.chest - .03 - p[:, 1], p[:, 1] - P.neck_y - .01)), .030, .005, (.095, .085, .10), 140, legs=False); P.shoes("dress", (.10, .09, .10)); return P
@cast
def best_man():
    """The Best Man. Speech went long. Powder-blue tux, ruffles, somebody's sunglasses."""
    P = Person("best_man", bones=dict(Arm=1.06, neck=.9), skin="deep", body=dict(fat=.5, belly=.5, muscle=.3), head=dict(w=1.02, fat=.3, nose=(1., 1.4, 0, .2), lips=1.25), seed=98)
    P.head(eyes=dict(open=.8), brows=dict(col=(.05, .04, .04), thick=1.2, angle=.2, arch=1.), mouth="shout", beard=beardpaint("full", (.06, .045, .045))); P.hair(lambda H: None, (.075, .058, .058), buzz=True, shell=.009, tris=600, dark=(.04, .03, .03)); glasses(P, (.55, .20, .40), "round", lens=(.45, .16, .34), size=1.1); ru = (.50, .54, .58); _tux(P, (.29, .43, .53), (.55, .55, .55), None, (.17, .28, .38))
    overlay(P, "ruffle", lambda p: np.maximum(np.abs(p[:, 0]) - .042 - .006 * np.sin(p[:, 1] * 160), np.maximum(P.waist - .02 - p[:, 1], p[:, 1] - P.neck_y + .02)), .010, .016, lambda p, n: mixc(np.tile(np.array([.56, .56, .57]), (len(p), 1)), (.24, .37, .47), (np.abs((p[:, 1] / .026 + 6 * np.abs(p[:, 0])) % 1 - .5) < .12) * 1.), 360, legs=False); bowtie(P, (.17, .28, .38), w=.056, off=.026); P.shoes("dress", (.54, .54, .55), (.30, .32, .35)); return P
@cast
def gold_suit():
    """The Gold Suit. Tips in hundreds, apologizes in thousands. All gold, no reasons, dollar-sign lapel pin."""
    P = Person("gold_suit", bones=dict(Arm=.94, UpLeg=1.02, Leg=1.02), skin="olive", body=dict(slim=.2, belly=.2), head=dict(w=.96, nose=(1.2, .95, .4, .1), chin=1.05, cheek=1.2), seed=99)
    P.head(eyes=dict(open=.75, look=.5), brows=dict(col=(.09, .07, .06), thick=1.1, angle=-.1, arch=1.4), mouth="grin", beard=beardpaint("goatee", (.10, .08, .07))); P.hair(lambda H: H.swept(length=.12, r=.010, lift=.012, up=.4, n=120, jitter=.02), (.10, .08, .075), light=(.30, .26, .25)); glasses(P, (.58, .46, .14), "aviator", lens=(.42, .24, .08))
    suit(P, (.55, .41, .115), shirt=(.13, .11, .13), tie_=(.60, .47, .17), lining=(.40, .10, .10), sq=(.12, .11, .13), lapel="wide", shoe=(.52, .40, .13), belt=(.13, .10, .08)); return P

# ---------------------------------------------------------------- Aisle 9
def _tabby(P, base, dark, light):
    """Tabby fur: bent bands round the trunk and limbs, cream down the front."""
    base, dark, light = (np.array(x, float) for x in (base, dark, light))
    def f(s, p, n, a, y, c):
        w = np.sin(p[:, 1] * 74 + 2.6 * noise(p, 9, 3) + 5 * np.abs(p[:, 0])); c = np.tile(base, (len(p), 1)) * (1 + .10 * grain(p, 21, 140))[:, None]
        c = mixc(c, dark, ss(.34, .62, w) * .95)
        belly = ss(.115, .085, np.abs(p[:, 0]) + .018 * noise(p, 40, 9)) * ss(.15, .45, n[:, 2]) * ss(P.crotch - .02, P.crotch + .05, p[:, 1])
        return mixc(c, light, belly)
    return f

@cast
def large_cat():
    """A Very Large Cat. Nobody at Paws & Claws remembers it coming in. It has a bell so you can hear it lose interest in you."""
    from props import _head_part
    G, D, L = (.375, .395, .450), (.165, .170, .225), (.625, .585, .520)
    P = Person("large_cat", bones=dict(Arm=1.02, ForeArm=.96, neck=.55, UpLeg=.86, Leg=.80, Hand=1.12), skin=G, body=dict(fat=1.0, belly=1.0, hand=1.22, neck=1.25), head=dict(size=1.36, w=1.20, jaw=1.05, jawlen=-.012, fat=.9, chin=.4, nose=(.25, .25, 0, 0), ear=.15, brow=.3), seed=90)
    fur = _tabby(P, G, D, L)
    def face(V, P):
        for x, y0, y1, w in ((0, .050, .100, .0052), (.018, .046, .096, .0044), (.036, .040, .086, .0040)):
            for s in ((1,) if x == 0 else (1, -1)): V.line([(s * x, y0), (s * (x + .004), y1)], w, D)
        for s in (1, -1):
            for y in (-.006, -.022, -.038): V.line([(s * .058, y), (s * .078, y + .004), (s * .098, y - .004)], .0042, D)
        for s in (1, -1):  # big round eyes with slits, a little bored
            V.oval((s * .035, .006), .0235, .0205, INK); V.oval((s * .035, .006), .0208, .0178, (.50, .60, .17)); V.oval((s * .035, .003), .0190, .0130, (.60, .68, .24)); V.oval((s * .036, .005), .0052, .0165, INK); V.dot((s * .036 - .007, .012), .0034, (.72, .72, .70))
            V.poly([(s * .008, .022), (s * .034, .030), (s * .062, .025), (s * .060, .016), (s * .034, .0185), (s * .010, .012)], G); V.line([(s * .011, .013), (s * .034, .0185), (s * .060, .016)], .0042, INK)
    P.head(eyes=dict(style="closed"), brows=dict(thick=0), mouth="flat", lip=(.375, .395, .450), blush=0, extra=face)
    A = lambda q: np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1)
    def ear(q):
        q = A(q); d = cap(q, v(.056, .066, -.012), v(.086, .150, -.014), .042, .006); return np.maximum(d, .006 - (q[:, 2] + .022) - .0)
    def earpaint(q, n): c = np.tile(np.array(G), (len(q), 1)); q = A(q); return mixc(mixc(c, (.56, .33, .33), ss(.024, .016, np.linalg.norm((q - v(.066, .108, 0))[:, :2] / v(.8, 1.7), axis=1)) * (n[:, 2] > .3)), D, ss(.142, .152, q[:, 1]))
    _head_part(P, "ears", ear, (-.13, .03, -.06), (.13, .18, .05), earpaint, 420)
    def muzzle(q):
        a = A(q); d = smin(ell(a, v(.019, -.046, .098), (.026, .020, .024)), ell(a, v(0, -.066, .088), (.020, .015, .020)), .008); return smin(d, ell(a, v(0, -.030, .108), (.0125, .0085, .011)), .003)
    def muzpaint(q, n):
        a = A(q); c = np.tile(np.array(L), (len(q), 1)); c = mixc(c, (.50, .26, .28), ss(.0145, .0125, np.linalg.norm((a - v(0, -.029, .114)) / v(1, .72, 1), axis=1)))
        c = mixc(c, INK, ss(.0020, .0008, a[:, 0]) * (q[:, 1] < -.036) * (q[:, 1] > -.056) * .95); c = mixc(c, INK, ss(.0024, .0010, np.abs(q[:, 1] + .057 - .22 * a[:, 0])) * (a[:, 0] < .032) * .95)
        return mixc(c, D, ss(.0022, .0014, np.min([np.hypot(a[:, 0] - x, q[:, 1] - y) for x, y in ((.022, -.043), (.030, -.049), (.021, -.052))], axis=0)) * .9)
    _head_part(P, "muzzle", muzzle, (-.055, -.090, .060), (.055, -.012, .130), muzpaint, 520, vox=.0030, texel=1.8)
    _head_part(P, "cheeks", lambda q: np.minimum.reduce([cap(A(q), v(.066 - .010 * i, -.030 - .022 * i, .022), v(.128 - .016 * i, -.056 - .028 * i, .006), .030, .003) for i in range(3)]), (-.15, -.16, -.05), (.15, .02, .07), lambda q, n: mixc(np.tile(np.array(G), (len(q), 1)), D, ss(.35, .6, np.sin(q[:, 1] * 150 + 1.)) * ss(.070, .085, np.abs(q[:, 0])) * .95), 420)
    _head_part(P, "whiskers", lambda q: np.minimum.reduce([cap(A(q), v(.030, -.046 - .006 * i, .112), v(.128, -.030 - .020 * i, .085), .0021, .0014) for i in range(3)]), (-.14, -.09, .06), (.14, -.01, .13), (.66, .64, .60), 260, vox=.0024)
    P.top(G, sleeve=1.84, tuck=True, hem=P.crotch + .02, ease=.012, sease=.016, neck="turtle", folds=0, sfold=0, tris=2600, pattern=fur, hem_ink=False, seam=False)
    P.hands(tris=760, glove=L, thick=1.18); P.pants(G, length=1.9, ease=.016, thigh=.012, hemw=.002, folds=0, pockets=False, fly=False, pattern=fur); P.shoes("boot", L, L, lace=L)
    ny = P.neck_y + .030; cz = float(P.b.axis_z(P.neck_y)); R = .128
    ring = lambda p: torus(p, v(0, ny, cz + .012), unit(v(0, 1, .28)), R, .0150)
    P.prop("collar", ring, (v(-.16, ny - .08, cz - .16), v(.16, ny + .08, cz + .18)), "neck" if "neck" in P.J else "Neck", (.56, .12, .11), 420)
    bell = v(0, ny - .050, cz + .012 + R + .004)
    P.prop("bell", lambda p: np.linalg.norm(p - bell, axis=1) - .025, (bell - .035, bell + .035), "neck" if "neck" in P.J else "Neck", lambda p, n: mixc(np.tile(np.array([.62, .47, .13]), (len(p), 1)), INK, np.maximum(ss(.0030, .0016, np.abs(p[:, 1] - bell[1] + .003)), (p[:, 1] < bell[1] - .003) * ss(.0032, .0018, np.abs(p[:, 0] - bell[0]))) * (n[:, 2] > 0)), 160)
    ty = P.crotch + .075; bz = float(P.b.axis_z(ty)) - .13; T = [v(0, ty, bz), v(.05, ty - .16, bz - .15), v(.17, ty - .20, bz - .27), v(.29, ty - .06, bz - .31), v(.31, ty + .12, bz - .27), v(.25, ty + .22, bz - .22)]
    def tail(p):
        d = np.full(len(p), 9.)
        for i in range(len(T) - 1): d = smin(d, cap(p, T[i], T[i + 1], .036 - .001 * i, .035 - .001 * i), .012)
        return d
    P.prop("tail", tail, (v(-.06, ty - .27, bz - .37), v(.38, ty + .28, bz + .06)), "Hips", lambda p, n: mixc(np.tile(np.array(G), (len(p), 1)), D, np.maximum(ss(.25, .55, np.sin((p[:, 0] * 1.4 + p[:, 1] * .5 - p[:, 2]) * 46)), ss(ty + .15, ty + .18, p[:, 1]) * (p[:, 0] > .2)) * .95), 520, vox=.0052)
    return P
