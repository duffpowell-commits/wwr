"""Octavia's movements, age by age. clips(age) -> {name: (seconds, pose(t))}. Small on purpose: she's a kid at home."""
import numpy as np

from pose import curve

ZERO = (0, 0, 0)


def arm(u, f, h=None, roll=0, wrist=0):
    """Where the upper arm, forearm and hand point (x outward, y up, z front), and how far each half is rolled."""
    return np.array([*u, *f, *(h or f), roll, wrist], float)


def part(keys, length=None, lags=(0, .05, .10)):
    """An arm's curve, with the forearm and the hand trailing the upper arm a little."""
    f = curve(keys, length)
    end = keys[-1][0]

    def g(t):
        a, b, c = (f(t - x if length else max(min(t, end) - x * min(1, 3 * max(0, end - t)), 0)) for x in lags)
        return np.concatenate([a[0:3], b[3:6], c[6:9], a[9:10], b[10:11]])
    return g


def wave(t, seconds, beats=1.0, phase=0.0):
    return np.sin(2 * np.pi * (beats * t / seconds + phase))


# ---------------------------------------------------------------- the ways each age stands
REST_ARM = {
    "toddler": arm((.50, -1, .02), (.42, -1, .42), (.30, -1, .45)),
    "adolescent": arm((.27, -1, -.02), (.20, -1, .24), (.10, -1, .26)),
    "teen": arm((.24, -1, -.03), (.16, -1, .22), (.06, -1, .24)),
}


def baby_idle():
    L = 8.0
    up = arm((1, -.25, .30), (.30, .62, .62), (.10, .7, .6), 0, 0)
    out = arm((1, -.55, .42), (.35, .15, .95), (.1, .1, 1), 0, 0)
    high = arm((1, .05, .35), (.10, .85, .45), (-.1, .9, .3), 0, 0)
    left = part([(0, up), (1.1, out), (1.7, up), (2.3, high), (3.4, up), (5.6, out), (6.3, high), (7.0, up)], L)
    right = part([(0, up), (.8, high), (2.2, up), (3.6, out), (4.2, high), (4.8, out), (5.6, up)], L)
    #      thigh                shin             foot
    bent = (.55, -.95, .62, .02, -1, -.42, -8)
    kick = (.42, -1, .42, .10, -1, .12, 14)
    tuck = (.62, -.80, 1.0, -.05, -1, -.40, -4)
    lleg = curve([(0, bent), (1.5, bent), (1.9, tuck), (2.2, kick), (2.6, tuck), (2.9, kick), (3.7, bent), (6.4, bent), (7.0, tuck), (7.5, bent)], L)
    rleg = curve([(0, bent), (.7, tuck), (1.3, bent), (3.6, bent), (4.1, tuck), (4.4, kick), (4.9, tuck), (5.2, kick), (6.0, bent)], L)
    look = curve([(0, (0, 4, 0)), (1.2, (2, 20, 3)), (2.6, (1, 18, 2)), (3.8, (4, -6, 0)), (4.8, (2, -22, -3)), (6.4, (1, -18, -2)), (7.4, (0, 2, 0))], L)

    def pose(t):
        n = look(t)
        return {"breath": .010 + .010 * wave(t, L, 4), "pelvis": (0, 0, 1.6 * wave(t, L, 1)), "spine": (0, 0, -1.2 * wave(t, L, 1)),
                "chest": (0, n[1] * .08, 0), "neck": n * .3, "head": n * .7, "LeftArm": left(t), "RightArm": right(t),
                "LeftLimb": lleg(t), "RightLimb": rleg(t)}
    return L, pose


def idle(age):
    """Standing: breathing, the weight going from one leg to the other, a look round. The feet stay put."""
    tod = age == "toddler"
    L = {"toddler": 6.0, "adolescent": 7.5, "teen": 8.0}[age]
    side = {"toddler": .026, "adolescent": .030, "teen": .032}[age]
    lean = {"toddler": 2.4, "adolescent": 1.7, "teen": 1.8}[age]
    sway = curve([(0, 0), (.9, 1), (2.2, .75), (3.0, -.7), (3.7, -1), (4.8, .5), (5.4, .55)] if tod
                 else [(0, .55), (1.0, .9), (2.8, 1), (4.2, -.85), (5.6, -1), (L - .9, -.6)], L)
    look = curve([(0, (0, 0, 0)), (.8, (0, 3, 0)), (1.5, (-3, 24, -3)), (2.5, (-4, 22, -4)), (3.3, (5, -8, 3)), (4.0, (7, -20, 4)), (4.7, (5, -17, 3)), (5.6, (0, 0, 0))] if tod
                 else [(0, (0, 0, 0)), (1.6, (1, 3, 1)), (2.3, (-1, 17, 2)), (3.5, (-1, 15, 2)), (4.4, (2, -4, -1)), (5.4, (3, -13, -3)), (6.3, (2, -11, -2)), (L - .5, (0, 0, 0))], L)
    a = REST_ARM[age]

    def pose(t):
        x = sway(t)
        late = sway(t - .22)
        breath = wave(t, L, 3 if tod else 2)
        n = look(t)
        dip = .010 + .006 * abs(x) + (.005 * wave(t, L, 4) if tod else 0)
        swing = .055 * late if tod else .03 * late
        l, r = a.copy(), a.copy()
        for q, m in ((l, 1), (r, -1)):
            q[0] += .02 * breath + m * swing
            q[3] += .02 * breath + m * swing * 1.4
            q[5] += .03 * breath + (.10 * wave(t, L, 2, .1 * m) if tod else .04 * late * m)
            q[8] += .06 * late * m
        return {"hips": (side * x, -dip, .004 * breath), "pelvis": (0, 2.0 * x, 1.3 * lean * x * (.6 if tod else 1)),
                "spine": (.4 * breath, -.8 * late, -lean * x), "chest": (-1.1 * breath, -1.0 * late + n[1] * .08, -.55 * lean * late),
                "neck": n * .35 + (.6 * breath, 0, .3 * lean * late), "head": n * .57 + (0, 0, .35 * lean * late),
                "breath": .004 * breath, "LeftShrug": (0, 0, 1.0 * breath), "RightShrug": (0, 0, 1.0 * breath),
                "LeftArm": l, "RightArm": r}
    return L, pose


def start(age):
    return idle(age)[1](0.0)


def over(base, keys, end):
    """A clip that leaves the idle's first pose and comes back to it: keys {part: [(t, value)]}, None = as it stands."""
    f = {}
    for k in set(keys) | set(base):
        b = np.atleast_1d(np.asarray(base.get(k, np.zeros(5) if k.endswith("Foot") else np.zeros(3)), float))
        ks = [(t, b if v is None else (b + np.asarray(v, float) if not k.endswith("Arm") else np.asarray(v, float))) for t, v in keys.get(k, [])]
        if not ks or ks[0][0] > 0:
            ks = [(0, b)] + ks
        if ks[-1][0] < end:
            ks = ks + [(end, ks[-1][1])]
        f[k] = part(ks) if k.endswith("Arm") else curve(ks)
    return lambda t: {k: g(t) for k, g in f.items()}


def hello(age):
    """A wave: the hand comes up beside her, three or four swings from the elbow, and down."""
    tod = age == "toddler"
    a = REST_ARM[age]
    if tod:
        E, n, t0, gap = 2.6, 4, .55, .19
        inn = arm((1, -.42, .42), (.24, 1, .34), (.06, 1, .20), -28, -58)
        out = arm((1, -.42, .42), (.85, 1, .30), (1.05, 1, .22), -28, -58)
        up = arm((1, -.55, .45), (.60, .7, .5), (.6, .8, .5), -20, -40)
    else:
        E, n, t0, gap = 2.7, 3, .60, .22
        inn = arm((.85, -.62, .38), (.10, 1, .34), (-.08, 1, .20), -28, -56)
        out = arm((.85, -.62, .38), (.52, 1, .34), (.70, 1, .26), -28, -56)
        up = arm((.70, -.85, .42), (.50, .45, .75), (.4, .5, .7), -18, -34)
    hand = [(0, a), (.12, a), (.34, up)]
    for i in range(n * 2):
        hand.append((t0 + i * gap, inn if i % 2 == 0 else out))
    last = hand[-1][0]
    hand += [(last + gap * 1.5, up), (E - .22, a), (E, a)]
    other = a.copy()
    other[0] += .10
    other[2] -= .10
    other[5] += .12
    keys = {"LeftArm": hand, "RightArm": [(0, a), (.5, other), (last, other), (E, a)],
            "hips": [(.35, (-.022, -.012, 0)), (last, (-.020, -.008, 0)), (E, None)],
            "pelvis": [(.40, (0, 0, -2.2)), (last, (0, 0, -2.0)), (E, None)],
            "spine": [(.40, (0, -3, 3.2)), (last, (0, -2, 2.8)), (E, None)],
            "chest": [(.45, (-1.5, -3, 3.0)), (last, (-1.5, -2, 2.4)), (E, None)],
            "neck": [(.45, (0, 3, -3)), (last, (0, 3, -3)), (E, None)],
            "head": [(.50, (-2, 5, -7 if tod else -5)), (last + .1, (-1, 4, -6 if tod else -4)), (E, None)],
            "LeftShrug": [(.45, (0, 0, 9 if tod else 6)), (last, (0, 0, 8 if tod else 5)), (E, None)]}
    if tod:       # her knees go with it
        keys["hips"] = [(.35, (-.02, -.022, 0))] + [(t0 + i * gap, (-.02, -.006 if i % 2 else -.026, 0)) for i in range(n * 2)] + [(E, None)]
    return E, over(start(age), keys, E)


def bounce():
    """The happy little bounce: down, up on her toes, off the floor by a hand's breadth, three times."""
    a = REST_ARM["toddler"]
    down = arm((.62, -1, -.10), (.50, -.8, .75), (.4, -.6, .8))
    flap = arm((1, -.42, .26), (.75, .35, .70), (.7, .7, .5), -12, -30)
    E = 2.5
    hips, feet, arms, chest, head = [], [], [(0, a)], [], []
    for i in range(3):
        t = .10 + i * .60
        hips += [(t + .16, (0, -.060, -.012)), (t + .34, (0, .030, 0)), (t + .43, (0, .046, 0)), (t + .55, (0, .010, 0))]
        feet += [(t + .16, ZERO + (0, 0)), (t + .28, (0, 0, 0, 0, 0)), (t + .43, (0, .056, 0, 16, 0)), (t + .56, (0, 0, 0, 0, 0))]
        arms += [(t + .16, down), (t + .42, flap)]
        chest += [(t + .16, (5, 0, 0)), (t + .42, (-4, 0, 1.5 * (-1) ** i))]
        head += [(t + .18, (3, 0, 0)), (t + .45, (-7, 0, 3.5 * (-1) ** i))]
    hips += [(E - .52, (0, -.040, -.008)), (E - .15, None), (E, None)]
    feet += [(E, (0, 0, 0, 0, 0))]
    arms += [(E - .48, down), (E - .1, a), (E, a)]
    chest += [(E - .5, (3, 0, 0)), (E, None)]
    head += [(E - .45, (2, 0, 0)), (E, None)]
    return E, over(start("toddler"), {"hips": hips, "LeftFoot": feet, "RightFoot": feet, "LeftArm": arms, "RightArm": arms,
                                      "chest": chest, "head": head}, E)


def photo(age):
    """For the camera: a small hop into a proud stance that then breathes. It ends in the stance."""
    a = REST_ARM[age]
    E = 5.0
    hip = arm((.86, -.80, -.30), (-.62, -.78, .34), (-.42, -.42, .55), 12, 12)
    load = arm((.40, -1, -.30), (.30, -1, .10), (.2, -1, .2))
    flung = arm((.80, -.75, .15), (.62, -.62, .60), (.6, -.3, .6))
    kid = age == "adolescent"
    hi = arm((.62, -1, .22), (.16, 1, .34), (.10, 1, .20), -28, -56)      # the teen keeps one hand up
    land, out = .74, (.050 if kid else .034)
    side = 0 if kid else -.034
    foot = [(.30, (0, 0, 0, 0, 0)), (.42, (.2 * out, .045, 0, 14, 0)), (.56, (.8 * out, .060, 0, 8, 6)), (land, (out, 0, .01, 0, 9)), (E, (out, 0, .01, 0, 9))]

    def arms(end):
        return [(0, a), (.26, load), (.54, flung), (.98, end), (E, end)]
    keys = {"hips": [(.26, (0, -.070, -.02)), (.44, (0, .020, 0)), (.56, (side * .5, .040, 0)), (land + .08, (side, -.050, 0)), (1.12, (side, -.012, 0)), (E, (side, -.012, 0))],
            "pelvis": [(.26, (6, 0, 0)), (.56, (-3, 0, 0)), (1.12, (0, 0, 0 if kid else -4)), (E, (0, 0, 0 if kid else -4))],
            "spine": [(.26, (7, 0, 0)), (.56, (-3, 0, 0)), (.84, (3, 0, 0)), (1.2, (-2, 0, 0 if kid else 3)), (E, (-2, 0, 0 if kid else 3))],
            "chest": [(.26, (6, 0, 0)), (.56, (-4, 0, 0)), (.86, (3, 0, 0)), (1.25, (-5, 0, 0 if kid else 3)), (E, (-5, 0, 0 if kid else 3))],
            "neck": [(.26, (-6, 0, 0)), (.86, (2, 0, 0)), (1.3, (2, 0, 3 if kid else -2)), (E, (2, 0, 3 if kid else -2))],
            "head": [(.26, (-7, 0, 0)), (.60, (-3, 0, 0)), (.90, (3, 0, 0)), (1.35, (-1, 0, 5 if kid else -6)), (E, (-1, 0, 5 if kid else -6))],
            "LeftFoot": foot, "RightFoot": foot, "RightArm": arms(hip), "LeftArm": arms(hip if kid else hi),
            "LeftShrug": [(1.0, (0, 0, -2)), (E, (0, 0, -2))], "RightShrug": [(1.0, (0, 0, -2)), (E, (0, 0, -2))]}
    base = over(start(age), keys, E)

    def pose(t):
        p = base(t)
        k = min(max((t - 1.3) / .6, 0), 1) * np.sin(2 * np.pi * (t - 1.3) / 1.85)
        p["breath"] = p["breath"] + .005 * k
        p["chest"] = p["chest"] + np.array([-1.2 * k, 0, 0])
        p["head"] = p["head"] + np.array([.7 * k, 0, .6 * k])
        p["hips"] = p["hips"] + np.array([0, -.003 * k, 0])
        return p
    return E, pose


HUG_STEP = .30      # how far (model units) the hug itself carries her forward before she eases back


def hug(first=None):
    """Steps in, arms up and round, cheek down, a squeeze that rocks, then lets go and steps back to where she was."""
    a = REST_ARM["teen"]
    open_ = arm((.95, -.42, .80), (.40, .05, 1), (.30, .10, 1), 0, 0)
    hold = arm((.62, -.40, 1), (-.62, .06, .80), (-1, .05, .20), 0, 20)
    tight = arm((.52, -.42, 1), (-.72, .08, .74), (-1, .02, .05), 0, 20)
    E, s = 4.8, HUG_STEP
    step_l = [(.10, (0, 0, 0, 0, 0)), (.30, (0, .055, .5 * s, 10, 0)), (.50, (0, 0, s, 0, 0)), (3.72, (0, 0, s, 0, 0)), (3.95, (0, .05, .45 * s, 8, 0)), (4.18, (0, 0, 0, 0, 0)), (E, (0, 0, 0, 0, 0))]
    step_r = [(.44, (0, 0, 0, 0, 0)), (.64, (0, .050, .45 * s, 12, 0)), (.86, (0, 0, .86 * s, 0, 0)), (3.40, (0, 0, .86 * s, 0, 0)), (3.60, (0, .05, .4 * s, 8, 0)), (3.82, (0, 0, 0, 0, 0)), (E, (0, 0, 0, 0, 0))]
    keys = {"hips": [(.30, (0, -.018, .42 * s)), (.62, (0, -.030, .86 * s)), (1.0, (0, -.022, 1.0 * s)), (3.35, (0, -.022, .98 * s)), (3.70, (0, -.028, .52 * s)), (4.15, (0, -.010, .02 * s)), (E, None)],
            "pelvis": [(.9, (3, 0, 0)), (3.3, (3, 0, 0)), (4.1, None), (E, None)],
            "spine": [(.35, (3, 0, 0)), (1.0, (5, 0, 0)), (3.3, (5, 0, 0)), (4.0, (1, 0, 0)), (E, None)],
            "chest": [(.35, (-3, 0, 0)), (1.0, (4, 0, 0)), (3.3, (4, 0, 0)), (4.0, None), (E, None)],
            "neck": [(.4, (-4, 0, 0)), (1.15, (3, 12, 6)), (3.2, (3, 12, 6)), (3.9, (-3, 0, 0)), (E, None)],
            "head": [(.4, (-5, 0, 0)), (1.2, (4, 24, 12)), (3.2, (4, 24, 12)), (3.9, (-5, 0, 0)), (4.4, (-3, 0, 0)), (E, None)],
            "LeftShrug": [(.6, (0, -4, 8)), (1.1, (0, -9, 6)), (3.3, (0, -9, 6)), (3.9, None), (E, None)],
            "RightShrug": [(.6, (0, -4, 8)), (1.1, (0, -9, 6)), (3.3, (0, -9, 6)), (3.9, None), (E, None)],
            "LeftArm": [(0, a), (.10, a), (.58, open_), (1.05, hold), (1.7, tight), (2.6, hold), (3.1, tight), (3.35, hold), (3.70, open_), (4.35, a), (E, a)],
            "RightArm": [(0, a), (.14, a), (.62, open_), (1.12, hold), (1.7, tight), (2.6, hold), (3.1, tight), (3.35, hold), (3.74, open_), (4.40, a), (E, a)],
            "LeftFoot": step_l, "RightFoot": step_r}
    base = over(first or start("teen"), keys, E)
    hush = curve([(0, 0), (1.1, 0), (1.6, 1), (3.0, 1), (3.4, 0), (E, 0)])

    def pose(t):
        p = base(t)
        k = hush(t) * np.sin(2 * np.pi * (t - 1.1) / 2.2)
        p["hips"] = p["hips"] + np.array([.014 * k, 0, 0])
        for q, x in (("spine", 1.6), ("chest", 1.2), ("head", -.8)):
            p[q] = p[q] + np.array([0, 0, -x * k])
        return p
    return E, pose


WALK_STRIDE = .90   # model units covered by one full cycle (two steps)


def walk():
    """An easy walk across the grass, for going from one parent to the other."""
    L = .94
    s = WALK_STRIDE / 2
    a = REST_ARM["teen"]
    # planted for 60% of the cycle, straight back at walking speed; then up and through
    foot = curve([(0, (0, 0, .60 * s, -12, 0)), (.08 * L, (0, 0, .44 * s, 0, 0)), (.30 * L, (0, 0, 0, 0, 0)), (.50 * L, (0, .004, -.40 * s, 8, 0)), (.60 * L, (0, .030, -.60 * s, 26, 0)),
                  (.72 * L, (0, .070, -.30 * s, 28, 0)), (.86 * L, (0, .045, .30 * s, 0, 0)), (.95 * L, (0, .020, .58 * s, -14, 0))], L)

    def pose(t):
        p = 2 * np.pi * t / L
        c = np.cos(p)                # + = her left foot is ahead
        l, r = a.copy(), a.copy()
        for q, m in ((l, -1), (r, 1)):
            q[2] += .34 * m * c
            q[5] += .30 * m * np.cos(p - .3) + .12
            q[8] += .26 * m * np.cos(p - .5) + .10
        return {"hips": (.016 * np.sin(p), -.050 - .012 * np.cos(2 * p), 0), "pelvis": (2, -5 * c, -1.8 * np.sin(p)), "spine": (1, 3 * c, 1.0 * np.sin(p)),
                "chest": (1, 6 * c, .8 * np.sin(p)), "neck": (-1, -2 * c, 0), "head": (-1, -2 * c, 0), "LeftArm": l, "RightArm": r,
                "LeftFoot": foot(t), "RightFoot": foot(t + L / 2)}
    return L, pose


def mirrored(p):
    """The same pose, the other way round."""
    other = {"Left": "Right", "Right": "Left"}
    q = {}
    for k, v in p.items():
        side = next((s for s in other if k.startswith(s)), None)
        if side:
            q[other[side] + k[len(side):]] = v       # her sides are written alike, so they just swap
        elif k == "breath":
            q[k] = v
        else:
            q[k] = np.asarray(v) * ([-1, 1, 1] if k == "hips" else [1, -1, -1])
    return q


def hug_right():
    """The hug with her cheek on the other side, from the same first pose."""
    E, fn = hug(mirrored(start("teen")))
    return E, lambda t: mirrored(fn(t))


def clips(age):
    if age == "baby":
        return {"idle": baby_idle()}
    if age == "toddler":
        return {"idle": idle(age), "wave": hello(age), "bounce": bounce()}
    out = {"idle": idle(age), "wave": hello(age), "pose": photo(age)}
    if age == "teen":
        out.update({"hug": hug(), "hug_right": hug_right(), "walk": walk()})
    return out
