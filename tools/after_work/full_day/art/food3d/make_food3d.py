"""Builds the 3D work-view food and hand props for the full-day kitchen (Blender 4.2, headless).

Everything here is modelled and painted by this script: no downloaded, generated or paid assets.
  blender -b --python tools/after_work/full_day/art/food3d/make_food3d.py -- <out.glb> [<sheet.png>]
Units are metres, origin at the bottom centre of each piece, +Z up (glTF export turns it to +Y).
Sizes are honest kitchen sizes, with the patty a touch generous (14 cm) so it reads on a phone.
"""
import bpy, bmesh, sys, math, random
import numpy as np
from mathutils import Vector, Matrix

TEX = 256


def up(g, n):
    m = g.shape[0]; x = np.linspace(0, m - 1, n); i = np.floor(x).astype(int).clip(0, m - 2); f = x - i
    r = g[i, :] * (1 - f)[:, None] + g[i + 1, :] * f[:, None]
    return r[:, i] * (1 - f)[None, :] + r[:, i + 1] * f[None, :]


def fbm(rng, base=4, octaves=5, n=TEX):
    out = np.zeros((n, n)); amp = 1.0; total = 0.0
    for o in range(octaves):
        m = base * 2 ** o + 1
        out += up(rng.random((m, m)), n) * amp; total += amp; amp *= .55
    out /= total
    return (out - out.min()) / (out.max() - out.min())


def mix(a, b, t):
    return np.asarray(a)[None, None, :] * (1 - t[..., None]) + np.asarray(b)[None, None, :] * t[..., None]


def blend(img, colour, mask):
    return img * (1 - mask[..., None]) + np.asarray(colour)[None, None, :] * mask[..., None]


def grid():
    y, x = np.mgrid[0:TEX, 0:TEX] / (TEX - 1.0) - .5
    return x, y, np.sqrt(x * x + y * y) * 2.0  # r: 0 centre .. 1 edge of the piece (uv pad 1.08)


def soft(v, lo, hi):
    return np.clip((v - lo) / (hi - lo), 0, 1)


def marks(rng, angle, spacing=.2, width=.045):
    x, y, _ = grid(); d = (x * math.cos(angle) + y * math.sin(angle)) / spacing
    line = np.abs((d % 1.0) - .5)
    wob = fbm(rng, 6, 3)
    return (1 - soft(line, width, width + .05)) * soft(wob, .18, .45)


def tex_raw(seed):
    rng = np.random.default_rng(seed); x, y, r = grid()
    img = mix((.78, .30, .30), (.58, .15, .17), fbm(rng, 6, 5))
    grain = fbm(rng, 48, 2)  # ground-meat pebbling
    img = blend(img, (.50, .11, .13), soft(grain, .58, .78) * .55)
    img = blend(img, (.95, .82, .78), soft(fbm(rng, 40, 2), .70, .80) * .85)  # fat flecks
    img = blend(img, (.66, .21, .22), soft(r, .86, .96) * .6)
    return img, .55


def tex_cooked(seed, angle, char=0.0):
    rng = np.random.default_rng(seed); x, y, r = grid()
    img = mix((.46, .27, .14), (.24, .12, .06), fbm(rng, 5, 5))
    img = blend(img, (.15, .08, .04), soft(fbm(rng, 28, 2), .60, .82) * .7)  # crust
    img = blend(img, (.66, .46, .24), soft(fbm(rng, 44, 2), .74, .84) * .6)  # rendered fat
    img = blend(img, (.06, .035, .025), marks(rng, angle) * .92)
    img = blend(img, (.40, .27, .19), soft(r, .88, .97) * .8)  # cooked-through side
    if char > 0:
        img = blend(img, (.10, .08, .07), np.clip(fbm(rng, 5, 4) * .9 + char * .25, 0, .92))
        img = blend(img, (.46, .43, .40), soft(fbm(rng, 36, 2), .66, .80) * .7)  # ash
    return img, (.5 if char == 0 else .9)


def tex_bun_cut(seed):
    rng = np.random.default_rng(seed); x, y, r = grid()
    img = mix((.96, .88, .68), (.90, .78, .55), fbm(rng, 10, 4))
    img = blend(img, (.80, .62, .36), soft(fbm(rng, 30, 2), .62, .80) * .35)  # toasted crumb
    img = blend(img, (.74, .46, .17), soft(r, .80, .90))
    return img, .8


def tex_bun_top(seed):
    rng = np.random.default_rng(seed); x, y, r = grid()
    img = mix((.82, .52, .18), (.66, .36, .10), fbm(rng, 4, 4))
    img = blend(img, (.93, .70, .32), (1 - soft(r, .0, .55)) * .35)  # sheen on the crown
    img = blend(img, (.58, .30, .09), soft(r, .78, .98) * .7)
    seeds = np.zeros((TEX, TEX))
    for _ in range(70):
        a = rng.random() * math.tau; rad = math.sqrt(rng.random()) * .36; cx = math.cos(a) * rad; cy = math.sin(a) * rad
        t = rng.random() * math.pi; dx = (x - cx) * math.cos(t) + (y - cy) * math.sin(t); dy = -(x - cx) * math.sin(t) + (y - cy) * math.cos(t)
        seeds = np.maximum(seeds, 1 - soft((dx / .020) ** 2 + (dy / .010) ** 2, .7, 1.0))
    img = blend(img, (.97, .92, .76), seeds)
    return img, .45


def tex_fries(seed):
    rng = np.random.default_rng(seed)
    img = mix((1.0, .95, .80), (.92, .80, .58), fbm(rng, 8, 4))
    img = blend(img, (.78, .58, .34), soft(fbm(rng, 30, 2), .70, .85) * .5)
    return img, .6


def tex_plate(seed, dirty):
    rng = np.random.default_rng(seed); x, y, r = grid()
    img = mix((.96, .95, .92), (.90, .89, .86), fbm(rng, 3, 3))
    img = blend(img, (.80, .80, .78), (1 - soft(np.abs(r - .66), .0, .03)) * .5)  # well edge
    if dirty:
        img = blend(img, (.52, .20, .08), soft(fbm(rng, 5, 4), .52, .64) * (1 - soft(r, .55, .8)) * .9)  # sauce
        img = blend(img, (.80, .62, .18), soft(fbm(rng, 9, 3), .66, .74) * (1 - soft(r, .6, .85)) * .9)  # mustard
        img = blend(img, (.30, .20, .10), soft(fbm(rng, 40, 2), .76, .84) * .7)  # crumbs
    return img, (.25 if not dirty else .5)


def tex_greens(seed):
    rng = np.random.default_rng(seed)
    img = mix((.36, .62, .18), (.16, .40, .10), fbm(rng, 6, 5))
    img = blend(img, (.72, .84, .42), soft(fbm(rng, 22, 2), .68, .80) * .6)  # ribs
    return img, .6


def material(name, tex, metallic=0.0):
    img_rgb, rough = tex
    px = np.concatenate([np.clip(img_rgb, 0, 1), np.ones((TEX, TEX, 1))], axis=2)  # byte image: values stay sRGB
    img = bpy.data.images.new(name, TEX, TEX, alpha=False)
    img.pixels.foreach_set(px.astype(np.float32).ravel()); img.pack()
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img
    m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metallic
    return m


def flat(name, colour, rough=.5, metallic=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in colour], 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    return m


def finish(name, bm, mat, smooth=True):
    me = bpy.data.meshes.new(name); bm.normal_update(); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = smooth
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    return ob


def puck(name, mat, R, H, seed, e=.5, dome=False, wobble=.03, bump=.0015, under="mirror", seg=44, rings=14):
    """Rounded puck (superellipse profile) with a hand-formed edge and a pebbled top; planar UV from above."""
    rnd = random.Random(seed); ph = [rnd.uniform(0, math.tau) for _ in range(8)]
    bm = bmesh.new(); uv = bm.loops.layers.uv.new(); rows = []; uvs = {}
    lo = 0 if dome else -rings // 2
    for j in range(lo, rings // 2 + 1):
        phi = (math.pi / 2) * j / (rings // 2); c = max(0.0, math.cos(phi)); s = math.sin(phi)
        row = []
        for i in range(seg):
            th = math.tau * i / seg
            w = 1 + wobble * (math.sin(3 * th + ph[0]) * .5 + math.sin(7 * th + ph[1]) * .3 + math.sin(13 * th + ph[2]) * .2)
            rr = R * (c ** e) * w
            if dome: z = H * (abs(s) ** .8)
            else: z = H / 2 + (H / 2) * math.copysign(abs(s) ** e, s)
            x = rr * math.cos(th); y = rr * math.sin(th)
            if s > .3: z += bump * abs(s) * (math.sin(x * 190 + ph[3]) * math.sin(y * 170 + ph[4]) + .6 * math.sin(x * 410 + ph[5]) * math.sin(y * 380 + ph[6]))
            v = bm.verts.new((x, y, z)); row.append(v)
            if under == "edge" and j < 0: uvs[v] = (.5 + math.cos(th) * .45, .5 + math.sin(th) * .45)
            else: uvs[v] = (.5 + x / (2 * R * 1.08), .5 + y / (2 * R * 1.08))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(seg):
            if (a[i].co - a[(i + 1) % seg].co).length < 1e-7:
                bm.faces.new((a[i], b[(i + 1) % seg], b[i]))
            elif (b[i].co - b[(i + 1) % seg].co).length < 1e-7:
                bm.faces.new((a[i], a[(i + 1) % seg], b[i]))
            else: bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    if dome:
        centre = bm.verts.new((0, 0, 0)); uvs[centre] = (.5, .95)
        for i in range(seg):
            bm.faces.new((centre, rows[0][(i + 1) % seg], rows[0][i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    for f in bm.faces:
        for l in f.loops: l[uv].uv = uvs.get(l.vert, (.5, .5))
    return finish(name, bm, mat)


def lathe(name, mat, profile, seg=40, cap_uv=1.0):
    """Revolve (radius, height) pairs round Z. UV is planar from above, so one painted disc covers it."""
    R = max(p[0] for p in profile) * cap_uv
    bm = bmesh.new(); uv = bm.loops.layers.uv.new(); rows = []
    for r, z in profile:
        rows.append([bm.verts.new((r * math.cos(math.tau * i / seg), r * math.sin(math.tau * i / seg), z)) for i in range(seg)])
    for a, b in zip(rows, rows[1:]):
        for i in range(seg): bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        for l in f.loops: l[uv].uv = (.5 + l.vert.co.x / (2 * R * 1.08), .5 + l.vert.co.y / (2 * R * 1.08))
    return finish(name, bm, mat)


def add_box(bm, size, mat4):
    r = bmesh.ops.create_cube(bm, size=1.0); bmesh.ops.scale(bm, vec=size, verts=r["verts"]); bmesh.ops.transform(bm, matrix=mat4, verts=r["verts"])
    return r["verts"]


def fries(name, mat, count, spread, seed, heap=.03):
    rnd = random.Random(seed); bm = bmesh.new(); uv = bm.loops.layers.uv.new()
    for n in range(count):
        length = rnd.uniform(.055, .085); w = rnd.uniform(.008, .0105)
        before = set(bm.verts)
        r = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(length, w, w), verts=r["verts"])
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if all(v in r["verts"] for v in e.verts)], offset=w * .16, segments=1, affect='EDGES')
        mine = [v for v in bm.verts if v not in before]
        a = rnd.uniform(0, math.tau); rad = math.sqrt(rnd.random()) * spread
        h = w * .6 + heap * (1 - rad / spread) * rnd.uniform(.3, 1.0)
        m = Matrix.Translation((math.cos(a) * rad, math.sin(a) * rad, h)) @ Matrix.Rotation(rnd.uniform(0, math.tau), 4, 'Z') @ Matrix.Rotation(rnd.uniform(-.5, .5), 4, 'Y') @ Matrix.Rotation(rnd.uniform(0, 1.5), 4, 'X')
        bmesh.ops.transform(bm, matrix=m, verts=mine)
        low = min(v.co.z for v in mine)
        if low < .001: bmesh.ops.translate(bm, vec=(0, 0, .001 - low), verts=mine)
        u0 = rnd.uniform(.1, .7); v0 = rnd.uniform(.1, .9)
        for f in bm.faces:
            if all(v in mine for v in f.verts):
                for k, l in enumerate(f.loops): l[uv].uv = (u0 + .2 * (k % 2), v0 + .04 * (k // 2))
    return finish(name, bm, mat, smooth=False)


def basket(name, mat, dark):
    """Fryer basket: wire cage 18 x 13 x 11 cm, long handle toward -Y (the cook's side)."""
    bm = bmesh.new(); W, D, Hh, t = .18, .13, .11, .004
    for i in range(7):
        x = -W / 2 + W * i / 6
        add_box(bm, (t, D, t), Matrix.Translation((x, 0, t / 2)))
        for y in (-D / 2, D / 2): add_box(bm, (t, t, Hh), Matrix.Translation((x, y, Hh / 2)))
    for i in range(6):
        y = -D / 2 + D * i / 5
        add_box(bm, (W, t, t), Matrix.Translation((0, y, t / 2)))
        for x in (-W / 2, W / 2): add_box(bm, (t, t, Hh), Matrix.Translation((x, y, Hh / 2)))
    for z in (Hh * .5, Hh):
        for y in (-D / 2, D / 2): add_box(bm, (W + t, t * 1.4, t * 1.4), Matrix.Translation((0, y, z)))
        for x in (-W / 2, W / 2): add_box(bm, (t * 1.4, D + t, t * 1.4), Matrix.Translation((x, 0, z)))
    add_box(bm, (.012, .20, .008), Matrix.Translation((0, -D / 2 - .10, Hh + .012)) @ Matrix.Rotation(-.18, 4, 'X'))
    ob = finish(name, bm, mat, smooth=False)
    bm = bmesh.new(); add_box(bm, (.024, .12, .02), Matrix.Translation((0, -D / 2 - .23, Hh + .036)) @ Matrix.Rotation(-.18, 4, 'X'))
    grip = finish(name + "_grip", bm, dark, smooth=False); grip.parent = ob
    return ob


def spatula(name, steel, dark):
    """Grill turner, grip at the origin, blade out along +Y (the hand bone's finger direction)."""
    bm = bmesh.new()
    add_box(bm, (.085, .11, .0025), Matrix.Translation((0, .285, -.035)) @ Matrix.Rotation(.10, 4, 'X'))
    add_box(bm, (.014, .16, .005), Matrix.Translation((0, .155, -.016)) @ Matrix.Rotation(-.20, 4, 'X'))
    ob = finish(name, bm, steel, smooth=False)
    bm = bmesh.new(); add_box(bm, (.028, .13, .022), Matrix.Translation((0, .02, 0)))
    grip = finish(name + "_grip", bm, dark, smooth=False); grip.parent = ob
    return ob


def greens(name, mat, seed):
    rnd = random.Random(seed); bm = bmesh.new(); uv = bm.loops.layers.uv.new()
    for n in range(16):
        r = bmesh.ops.create_grid(bm, x_segments=4, y_segments=3, size=.5)
        vs = r["verts"]; w = rnd.uniform(.05, .08); l = rnd.uniform(.06, .10)
        for v in vs:
            v.co.z = .012 * math.sin(v.co.x * 9 + n) + .02 * (v.co.y ** 2) * 4 + rnd.uniform(-.003, .003)
            v.co.x *= w * (1 - abs(v.co.y) * .7) * 2; v.co.y *= l * 2
        a = rnd.uniform(0, math.tau); rad = math.sqrt(rnd.random()) * .075
        m = Matrix.Translation((math.cos(a) * rad, math.sin(a) * rad, .02 + rnd.uniform(0, .04) * (1 - rad / .075))) @ Matrix.Rotation(rnd.uniform(0, math.tau), 4, 'Z') @ Matrix.Rotation(rnd.uniform(-.6, .6), 4, 'X') @ Matrix.Rotation(rnd.uniform(-.6, .6), 4, 'Y')
        bmesh.ops.transform(bm, matrix=m, verts=vs)
        u0 = rnd.uniform(0, .6); v0 = rnd.uniform(0, .6)
        for f in bm.faces:
            if all(v in vs for v in f.verts):
                for l_ in f.loops: l_[uv].uv = (u0 + (l_.vert.index % 5) * .08, v0 + (l_.vert.index // 5 % 4) * .1)
    return finish(name, bm, mat)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    out = []
    R, H = .070, .024
    out.append(puck("patty_raw", material("patty_raw", tex_raw(11)), R * 1.04, H * 1.05, 3, wobble=.035, bump=.0012))
    out.append(puck("patty_seared", material("patty_seared", tex_cooked(12, .7)), R, H, 3, wobble=.04, bump=.0018))
    out.append(puck("patty_done", material("patty_done", tex_cooked(13, -.7)), R * .97, H, 3, wobble=.04, bump=.0018))
    out.append(puck("patty_burnt", material("patty_burnt", tex_cooked(14, .7, char=.55)), R * .93, H * .95, 3, wobble=.05, bump=.0024))
    out.append(puck("bun_bottom", material("bun_cut", tex_bun_cut(21)), .078, .026, 5, e=.62, wobble=.012, bump=.0006, under="edge"))
    out.append(puck("bun_top", material("bun_top", tex_bun_top(22)), .080, .052, 6, e=.55, dome=True, wobble=.012, bump=.0))
    fr = material("fries", tex_fries(31))
    out.append(fries("fries_basket", fr, 30, .050, 41, heap=.05))
    out.append(fries("fries_plate", fr, 26, .075, 42, heap=.035))
    plate_profile = [(0, .004), (.085, .004), (.10, .008), (.135, .020), (.137, .022), (.135, .018), (.10, .003), (.07, 0), (0, 0)]
    out.append(lathe("plate", material("plate", tex_plate(51, False)), plate_profile))
    out.append(lathe("plate_dirty", material("plate_dirty", tex_plate(52, True)), plate_profile))
    steel = flat("steel", (.74, .75, .77), .42, .55); dark = flat("grip", (.08, .08, .09), .7)
    out.append(basket("basket", steel, dark))
    out.append(spatula("spatula", steel, dark))
    bowl_profile = [(0, .006), (.05, .008), (.085, .03), (.10, .065), (.103, .068), (.10, .060), (.08, .022), (.045, 0), (0, 0)]
    out.append(lathe("bowl", flat("bowl", (.80, .81, .83), .38, .55), bowl_profile))
    out.append(greens("greens", material("greens", tex_greens(61)), 62))
    bm = bmesh.new(); add_box(bm, (.11, .075, .035), Matrix.Translation((0, 0, .0175)))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.008, segments=2, affect='EDGES')
    out.append(finish("sponge", bm, flat("sponge", (.93, .80, .22), .95)))
    return out


def sheet(objs, path):
    """Validation render of every piece, side by side (Cycles CPU: this container has no GL)."""
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'
    sc.render.resolution_x = 1500; sc.render.resolution_y = 620
    tops = [o for o in objs if o.parent is None]
    for n, o in enumerate(tops): o.location = ((n % 7 - 3) * .27, (n // 7) * -.36, 0)
    bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, -.001)); floor = bpy.context.object
    floor.data.materials.append(flat("slab", (.30, .30, .32), .6))
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN')); sun.data.energy = 3.5; sun.data.angle = .3
    sun.rotation_euler = (math.radians(42), 0, math.radians(30)); sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("w"); world.use_nodes = True; world.node_tree.nodes["Background"].inputs[1].default_value = .7; sc.world = world
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = (0, -1.9, 1.6); cam.data.lens = 44
    cam.rotation_euler = (Vector((0, -.20, 0)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(floor)
    for o in tops: o.location = (0, 0, 0)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    objs = build()
    if len(args) > 1: sheet(objs, args[1])
    for o in bpy.data.objects:
        if o.type in ('LIGHT', 'CAMERA'): bpy.data.objects.remove(o)
    bpy.ops.export_scene.gltf(filepath=args[0], export_format='GLB', export_apply=True, export_yup=True, export_image_format='AUTO')
    print("FOOD3D wrote", args[0], "objects", len(objs))
