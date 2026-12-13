"""Battleground portal for the Spawn Alley (W-018): stone ring + spinning violet vortex.

    python Tools/Blender/bl.py 9885 Tools/Portal/portal.py [render] [anim]

Builds Assets/Blender/Portal/Portal.blend as a module (kit rules: 1 unit = 1 stud, front faces -Y,
ground z = 0, one material per mesh, PALETTE names). In the alley it stands on the torii platform,
just behind the torii: hub position (0, 99, 2.53).

HOW THE SPIN WORKS (the same in Blender and Roblox, so the preview shows what the game gets):
  The stone ring never moves. Inside it sit round, flat layers that spin around the portal's axis:
    PortalFX_Tunnel   recessed funnel (real depth), opaque violet tunnel texture, slow spin
    PortalFX_Swirl    3 broad glowing arms, additive, medium spin
    PortalFX_Wisps    thin fast streaks, additive, fast spin
    PortalFX_Counter  faint swirl turning the OTHER way: the two directions churn = "alive"
    PortalFX_Core     bright centre glow that breathes (size + brightness pulse)
  Every layer is round and textured so that turning it never shows an edge. The ring is elliptical, so a
  round layer is bigger than the opening; its excess sits INSIDE the solid stone (each layer lies between the
  ring's front and back faces), so the stone hides it from every angle.
  Spinning counter-clockwise (seen from the front) makes the spiral arms crawl inward: it sucks.
  Extra life (Roblox ParticleEmitters, previewed here with small keyframed meshes):
    motes drifting inward along the spiral, lightning crackles on the inner rim, mist at the foot,
    a pulsing violet PointLight, and an ambient hum Sound.
"""
import importlib
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else None
ROOT_GUESS = r"C:\Users\kenji\Desktop\WIZARD GAME FOLDER"
sys.path.insert(0, os.path.join(ROOT_GUESS, "Tools", "SpawnAlley"))
import kit  # noqa: E402
importlib.reload(kit)

kit.PALETTE.setdefault("PortalRune", ("#8E6BFF", "Neon", 0.5, 2.2, 0))   # glowing rune inlays
kit.PALETTE.setdefault("PortalLip", ("#2A2238", "Slate", 0.8, 0, 0))     # dark inner lip of the ring

BLEND_DIR = os.path.join(kit.ROOT, "Assets", "Blender", "Portal")
RENDER_DIR = os.path.join(BLEND_DIR, "Renders")
TEX_DIR = os.path.join(kit.ROOT, "Assets", "VfxTextures", "Portal")
V = Vector
R = math.radians
rnd = random.Random(42)

# ---- dimensions (studs) ----
A, B = 4.2, 5.8          # opening half-width / half-height (ellipse)
ZC = 5.0                 # ellipse centre height above the platform
DEPTH = 2.4              # ring depth (front y = -1.2, back y = +1.2)
RING = 1.75              # ring block thickness (radial)
PLINTH_TOP = 0.5         # walkable threshold height (one 0.5 step, Roblox walks up it)
NBLOCKS = 19             # odd: the middle one is the keystone
FX_R = 5.8               # radius of the round spinning layers (hidden by the stone beyond the opening)
POS_IN_HUB = (0.0, 99.0, 2.53)

# loop: 72 frames @ 24 fps = 3 s. Turns per loop are multiples of the texture's symmetry (seamless loop).
FPS, LOOP = 24, 72
SPIN = {  # degrees per loop, negative = counter-clockwise seen from the front
    "PortalFX_Tunnel": -90,    # 4 arms -> multiple of 90   (30 deg/s)
    "PortalFX_Swirl": -240,    # 3 arms -> multiple of 120  (80 deg/s)
    "PortalFX_Wisps": -432,    # 5 arms -> multiple of 72   (144 deg/s)
    "PortalFX_Counter": 120,   # 3 arms, other way          (40 deg/s)
}


def ell(t, grow=0.0):
    """Point on the opening ellipse (x, z) grown outward along its normal by `grow`."""
    x, z = A * math.cos(t), B * math.sin(t)
    n = V((math.cos(t) / A, math.sin(t) / B)).normalized()
    return V((x + n.x * grow, ZC + z + n.y * grow))


def finish(name, bm, material, bevel=0.0, smooth=None):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES", profile=0.5,
                        clamp_overlap=True)
    o = kit.mesh_obj(name, bm, material)
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = True
    return o


# ---------------------------------------------------------------------------
# Stone ring
# ---------------------------------------------------------------------------
def voussoir(name, ta, tb, thick, y0, y1, material, sub=4, jitter=0.05):
    """One wedge block of the ring between ellipse parameters ta..tb."""
    bm = bmesh.new()
    rows = []
    for i in range(sub + 1):
        t = ta + (tb - ta) * i / sub
        pi, po = ell(t, 0.0), ell(t, thick)
        rows.append((pi, po))
    def ring(y):
        vs = []
        for pi, po in rows:
            vs.append((pi, po))
        inner = [bm.verts.new((p.x, y, p.y)) for p, _ in vs]
        outer = [bm.verts.new((p.x, y, p.y)) for _, p in vs]
        return inner, outer
    fi, fo = ring(y0)
    bi, bo = ring(y1)
    n = len(rows)
    for i in range(n - 1):
        bm.faces.new((fi[i], fi[i + 1], fo[i + 1], fo[i]))      # front
        bm.faces.new((bo[i], bo[i + 1], bi[i + 1], bi[i]))      # back
        bm.faces.new((bi[i], bi[i + 1], fi[i + 1], fi[i]))      # inner
        bm.faces.new((fo[i], fo[i + 1], bo[i + 1], bo[i]))      # outer
    bm.faces.new((fi[0], fo[0], bo[0], bi[0]))
    bm.faces.new((bi[-1], bo[-1], fo[-1], fi[-1]))
    # hand-cut irregularity
    for v in bm.verts:
        v.co += V((rnd.uniform(-jitter, jitter), rnd.uniform(-jitter, jitter) * 0.5, rnd.uniform(-jitter, jitter)))
    return finish(name, bm, material, bevel=0.09)


def build_ring():
    t0 = math.asin((PLINTH_TOP - 0.45 - ZC) / B)        # start a little below the threshold (buried)
    ta_all, tb_all = t0, math.pi - t0
    span = (tb_all - ta_all) / NBLOCKS
    gap = 0.012
    mats = ["StoneLantern", "StoneMoss", "StoneLantern", "StoneFound", "StoneLantern", "StoneMoss"]
    objs = []
    for i in range(NBLOCKS):
        key = i == NBLOCKS // 2
        ta = ta_all + i * span + gap
        tb = ta_all + (i + 1) * span - gap
        if key:
            ta -= span * 0.12
            tb += span * 0.12
        elif i in (NBLOCKS // 2 - 1, NBLOCKS // 2 + 1):
            if i < NBLOCKS // 2:
                tb -= span * 0.12
            else:
                ta += span * 0.12
        thick = RING + (1.05 if key else (0.28 if i % 2 else 0.0)) + rnd.uniform(-0.08, 0.08)
        front = -DEPTH / 2 - (0.25 if key else rnd.uniform(0.0, 0.12))
        back = DEPTH / 2 + rnd.uniform(0.0, 0.08)
        m = "StoneLantern" if key else mats[i % len(mats)]
        objs.append(voussoir("Ring_Block%02d" % i, ta, tb, thick, front, back, m))
        # rune inlay on every other block (small glowing diamond on the front face)
        if not key and i % 2 == 0 and 1 < i < NBLOCKS - 2:
            tm = (ta + tb) / 2
            c = ell(tm, RING * 0.55)
            bm = bmesh.new()
            s = 0.26
            pts = [(0, s), (s * 0.6, 0), (0, -s), (-s * 0.6, 0)]
            ang = math.atan2(c.y - ZC, c.x)
            ca, sa = math.cos(ang - math.pi / 2), math.sin(ang - math.pi / 2)
            vf = [bm.verts.new((c.x + px * ca - pz * sa, front - 0.03, c.y + px * sa + pz * ca)) for px, pz in pts]
            vb = [bm.verts.new((c.x + px * ca - pz * sa, front + 0.06, c.y + px * sa + pz * ca)) for px, pz in pts]
            bm.faces.new(vf)
            bm.faces.new(list(reversed(vb)))
            for k in range(4):
                j = (k + 1) % 4
                bm.faces.new((vf[k], vf[j], vb[j], vb[k]))
            objs.append(finish("Ring_Rune%02d" % i, bm, "PortalRune"))
    # mortar core: one continuous band inside the blocks (slightly thinner), so block gaps show dark mortar
    bm = bmesh.new()
    segs = 72
    fi_, fo_, bi_, bo_ = [], [], [], []
    for k in range(segs + 1):
        t = ta_all + (tb_all - ta_all) * k / segs
        pi, po = ell(t, 0.06), ell(t, RING - 0.15)
        fi_.append(bm.verts.new((pi.x, -DEPTH / 2 + 0.12, pi.y)))
        fo_.append(bm.verts.new((po.x, -DEPTH / 2 + 0.12, po.y)))
        bi_.append(bm.verts.new((pi.x, DEPTH / 2 - 0.12, pi.y)))
        bo_.append(bm.verts.new((po.x, DEPTH / 2 - 0.12, po.y)))
    for k in range(segs):
        bm.faces.new((fi_[k], fi_[k + 1], fo_[k + 1], fo_[k]))
        bm.faces.new((bo_[k], bo_[k + 1], bi_[k + 1], bi_[k]))
        bm.faces.new((bi_[k], bi_[k + 1], fi_[k + 1], fi_[k]))
        bm.faces.new((fo_[k], fo_[k + 1], bo_[k + 1], bo_[k]))
    objs.append(finish("Ring_Mortar", bm, "PortalLip"))
    # dark inner lip: a thin elliptical band just inside the blocks, front and back (frames the vortex)
    for side, y in (("F", -DEPTH / 2 + 0.25), ("B", DEPTH / 2 - 0.25)):
        bm = bmesh.new()
        segs = 64
        ring_in, ring_out = [], []
        for k in range(segs + 1):
            t = ta_all + (tb_all - ta_all) * k / segs
            pi, po = ell(t, -0.12), ell(t, 0.02)
            ring_in.append(bm.verts.new((pi.x, y - 0.18, pi.y)))
            ring_out.append(bm.verts.new((po.x, y + 0.18, po.y)))
        for k in range(segs):
            bm.faces.new((ring_in[k], ring_in[k + 1], ring_out[k + 1], ring_out[k]))
        objs.append(finish("Ring_Lip" + side, bm, "PortalLip"))
    # keystone emblem: raised shield with a glowing rune ring
    kz = ell(math.pi / 2, RING * 0.62).y
    yk = -DEPTH / 2 - 0.25
    shield = [(-0.75, 0.75), (0.75, 0.75), (0.75, -0.1), (0.0, -0.95), (-0.75, -0.1)]
    o = kit.poly_prism("Key_Shield", [(x, z + kz) for x, z in shield], yk - 0.18, yk + 0.02, "StoneFound")
    objs.append(o)
    rune = kit.lathe("Key_RuneRing", [(0.42, -0.03), (0.52, -0.03), (0.52, 0.03), (0.42, 0.03), (0.42, -0.03)],
                     loc=(0, yk - 0.2, kz + 0.02), material="PortalRune", segs=24, rot=(R(90), 0, 0), caps=False)
    objs.append(rune)
    objs.append(kit.box("Key_RuneBar", (0.1, 0.06, 0.7), (0, yk - 0.21, kz + 0.02), "PortalRune", bevel=0.01))
    objs.append(kit.box("Key_RuneDot", (0.22, 0.06, 0.22), (0, yk - 0.21, kz + 0.02), "PortalRune",
                        rot=(0, R(45), 0), bevel=0.01))
    return objs


# ---------------------------------------------------------------------------
# Base: plinth, threshold, rubble, moss
# ---------------------------------------------------------------------------
def rock(name, loc, size, material, seed):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    off = V((seed * 3.1, seed * 1.7, seed * 2.3))
    for v in bm.verts:
        d = noise.noise(v.co * 1.3 + off)
        v.co *= 1.0 + 0.28 * d
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
        if v.co.z < -size[2] * 0.35:   # flat-ish bottom so it sits on the ground
            v.co.z = -size[2] * 0.35
    bmesh.ops.translate(bm, vec=V(loc), verts=bm.verts)
    return finish(name, bm, material)


def build_base():
    objs = []
    # wide base slab on the platform, then the threshold the players walk over
    objs.append(kit.box_minmax("Base_Slab", (-7.2, -2.6, 0.0), (7.2, 2.0, 0.25), "StoneCurb", bevel=0.07))
    objs.append(kit.box_minmax("Base_Threshold", (-3.4, -2.25, 0.25), (3.4, 1.6, PLINTH_TOP), "StonePaveWarm",
                               bevel=0.05))
    # feet of the ring: chunky pedestals the lowest blocks sit in
    for s in (-1, 1):
        objs.append(kit.box_minmax("Base_Foot%s" % ("L" if s < 0 else "R"),
                                   (min(s * 3.2, s * 6.6), -1.55, 0.25), (max(s * 3.2, s * 6.6), 1.55, 1.25),
                                   "StoneFound", bevel=0.1))
    # rubble piles at both feet (like the reference), kept off the walkway (|x| > 3.4)
    k = 0
    for s in (-1, 1):
        for (x, y, sx, sy, sz, m) in ((6.4, -1.7, 1.25, 0.95, 0.8, "StoneMoss"), (7.2, -0.2, 1.0, 1.1, 0.95, "StoneFound"),
                                      (5.0, -2.05, 0.75, 0.6, 0.5, "StoneLantern"), (6.9, 1.3, 0.9, 0.8, 0.7, "StoneMoss"),
                                      (4.25, -2.2, 0.45, 0.4, 0.32, "StoneFound"), (7.9, -1.4, 0.55, 0.5, 0.42, "StoneLantern"),
                                      (5.7, -2.5, 0.35, 0.3, 0.25, "StoneMoss")):
            objs.append(rock("Rubble%02d" % k, (s * x, y, sz * 0.35 + 0.18), (sx, sy, sz), m, k + 1))
            k += 1
    # moss pads on the rubble tops and foot corners
    for s in (-1, 1):
        objs.append(rock("MossPad%s" % ("L" if s < 0 else "R"), (s * 6.6, -1.5, 1.05), (0.9, 0.6, 0.18), "Moss", 30 + s))
    return objs


# ---------------------------------------------------------------------------
# Spinning layers (exported separately; a client script spins them in Roblox)
# ---------------------------------------------------------------------------
def fx_material(name, image, tint, strength, additive=True):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(TEX_DIR, image), check_existing=True)
    tex.extension = "CLIP"
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = strength
    mix_col = nt.nodes.new("ShaderNodeMixRGB")
    mix_col.blend_type = "MULTIPLY"
    mix_col.inputs["Fac"].default_value = 1.0
    mix_col.inputs["Color2"].default_value = (*kit.hex_rgb(tint), 1)
    nt.links.new(tex.outputs["Color"], mix_col.inputs["Color1"])
    if additive:
        # emission * alpha + transparent = additive glow (like a Roblox particle with LightEmission 1)
        mul = nt.nodes.new("ShaderNodeMixRGB")
        mul.blend_type = "MULTIPLY"
        mul.inputs["Fac"].default_value = 1.0
        nt.links.new(mix_col.outputs["Color"], mul.inputs["Color1"])
        nt.links.new(tex.outputs["Alpha"], mul.inputs["Color2"])
        nt.links.new(mul.outputs["Color"], em.inputs["Color"])
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        add = nt.nodes.new("ShaderNodeAddShader")
        nt.links.new(em.outputs["Emission"], add.inputs[0])
        nt.links.new(tr.outputs["BSDF"], add.inputs[1])
        nt.links.new(add.outputs["Shader"], out.inputs["Surface"])
        try:
            m.surface_render_method = "BLENDED"
        except AttributeError:
            m.blend_method = "BLEND"
        m.use_backface_culling = False
    else:
        nt.links.new(mix_col.outputs["Color"], em.inputs["Color"])
        nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    m["fx_texture"] = image
    m["fx_tint"] = tint
    return m


def disc_or_funnel(name, radius, y_mouth, y_apex, material, segs=64, rings=10):
    """Round layer facing -Y. y_apex != y_mouth makes a funnel (depth). Planar UVs from the front."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    grid = []
    for j in range(rings + 1):
        f = j / rings                   # 0 = centre, 1 = rim
        rr = radius * f
        # funnel profile: deep in the middle, flaring at the rim
        y = y_apex + (y_mouth - y_apex) * (1 - (1 - f) ** 2)
        row = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            row.append(bm.verts.new((rr * math.cos(a), y, ZC + rr * math.sin(a))))
        grid.append(row)
    for j in range(rings):
        for i in range(segs):
            k = (i + 1) % segs
            f = bm.faces.new((grid[j][i], grid[j][k], grid[j + 1][k], grid[j + 1][i]))
    for f in bm.faces:
        for lp in f.loops:
            co = lp.vert.co
            lp[uv].uv = (co.x / (2 * radius) + 0.5, (co.z - ZC) / (2 * radius) + 0.5)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    # faces must point to the front (-Y): Roblox hides back faces
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    me.materials.append(material)
    o.visible_shadow = False
    kit._link(o)
    # pivot on the portal axis so a plain rotation spins it in place
    o.data.transform(__import__("mathutils").Matrix.Translation((0, 0, -ZC)))
    o.location = (0, 0, ZC)
    o["kind"] = "portal_fx"
    return o


def build_fx():
    fx = []
    fx.append(disc_or_funnel("PortalFX_Tunnel", FX_R, -0.05, 1.05,
                             fx_material("FX_Tunnel", "portal_tunnel.png", "#FFFFFF", 0.75, additive=False)))
    fx.append(disc_or_funnel("PortalFX_Counter", FX_R, -0.25, -0.25,
                             fx_material("FX_Counter", "portal_swirl.png", "#6A2EE0", 0.9)))
    fx.append(disc_or_funnel("PortalFX_Swirl", FX_R, -0.45, -0.45,
                             fx_material("FX_Swirl", "portal_swirl.png", "#9A55FF", 1.35)))
    fx.append(disc_or_funnel("PortalFX_Wisps", FX_R * 0.95, -0.62, -0.62,
                             fx_material("FX_Wisps", "portal_wisps.png", "#B48AFF", 1.4)))
    core = disc_or_funnel("PortalFX_Core", 1.9, -0.7, -0.7,
                          fx_material("FX_Core", "portal_swirl.png", "#EEE2FF", 2.4), segs=32, rings=4)
    fx.append(core)
    # counter layer turns the other way: mirror it so its arms curl the other way too
    fx[1].scale.x = -1
    for o in fx:
        o["spin_deg_per_s"] = SPIN.get(o.name, 0) * FPS / LOOP
    return fx


# ---------------------------------------------------------------------------
# Markers (become Roblox objects later)
# ---------------------------------------------------------------------------
def build_markers():
    kit.marker("Portal_Light", (0, -1.6, ZC), "light", color="#8E6BFF", range=22, brightness=3,
               preview_power=900, pulse=True)
    kit.marker("Portal_Sound", (0, 0, ZC), "sound", sound="ambient_hum", roll_off_max=70,
               note="looping deep hum + whoosh; only existing Roblox sound ids")
    kit.marker("Portal_Trigger", (0, 0, PLINTH_TOP + 4.0), "portal_trigger", size=[5.6, 1.2, 8.0],
               note="touching it sends the player to the battleground arrival shrine")
    kit.marker("Portal_Motes", (0, -0.7, ZC), "portal_motes", radius=FX_R, note="Disc emitter, ShapeInOut Inward")
    kit.marker("Portal_Mist", (0, -2.2, PLINTH_TOP + 0.3), "portal_mist", size=[9, 2, 1])
    for i in range(10):
        t = math.radians(-35 + i * 25)
        p = ell(t, -0.05)
        kit.marker("Portal_Spark%02d" % i, (p.x, -0.6, p.y), "portal_spark", note="lightning crackle on the rim")
    for s in (-1, 1):
        kit.marker("COL_PortalSide%s" % ("L" if s < 0 else "R"), (s * 5.4, 0, 6.3), "collision",
                   size=[2.6, DEPTH, 12.6])
    kit.marker("COL_PortalTop", (0, 0, 11.9), "collision", size=[13.0, DEPTH, 2.4])
    kit.marker("COL_PortalBase", (0, -0.3, 0.25), "collision", size=[14.4, 4.6, 0.5])
    kit.marker("COL_PortalBack", (0, 0.9, ZC), "collision", size=[8.4, 0.4, 10.0],
               note="stops players walking through from behind")


# ---------------------------------------------------------------------------
# Preview-only life: motes, lightning, pulsing light (Roblox does these with emitters / scripts)
# ---------------------------------------------------------------------------
def preview_life(fx):
    sc = bpy.context.scene
    sc.render.fps = FPS
    sc.frame_start, sc.frame_end = 1, LOOP
    # spin keyframes, linear, loop-exact
    for o in fx:
        deg = SPIN.get(o.name)
        if deg is None:
            continue
        o.rotation_euler = (0, 0, 0)
        o.keyframe_insert("rotation_euler", index=1, frame=1)
        o.rotation_euler = (0, R(deg), 0)
        o.keyframe_insert("rotation_euler", index=1, frame=LOOP + 1)
    core = bpy.data.objects["PortalFX_Core"]
    for f in range(1, LOOP + 2, 6):
        s = 1.0 + 0.12 * math.sin(2 * math.pi * f / LOOP * 2)
        core.scale = (s, s, s)
        core.keyframe_insert("scale", frame=f)
    life = kit.collection("PortalPreviewLife")
    kit.use_collection(life)
    mote_mat = fx_material("FX_Mote", "portal_wisps.png", "#FFFFFF", 0.0, additive=False)
    em = mote_mat.node_tree.nodes.get("Emission")
    if em:
        em.inputs["Strength"].default_value = 8
        for l in list(mote_mat.node_tree.links):
            if l.to_node == em and l.to_socket.name == "Color":
                mote_mat.node_tree.links.remove(l)
        em.inputs["Color"].default_value = (*kit.hex_rgb("#CBBEFF"), 1)
    for i in range(36):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=rnd.uniform(0.04, 0.09))
        me = bpy.data.meshes.new("Mote%02d" % i)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new("Mote%02d" % i, me)
        me.materials.append(mote_mat)
        o["preview_only"] = True
        kit._link(o)
        ph = rnd.random()
        a0 = rnd.uniform(0, 2 * math.pi)
        y = rnd.uniform(-0.9, -0.5)
        for f in range(1, LOOP + 2, 3):
            t = ((f - 1) / LOOP + ph) % 1.0          # 0 = born at the rim, 1 = swallowed by the core
            rr = FX_R * 0.95 * (1 - t) ** 1.4 + 0.1
            a = a0 + 2.6 * math.log(1.0 / max(rr / FX_R, 0.02))   # follow the spiral inward
            o.location = (rr * math.cos(a) * min(1.0, A / FX_R + 0.25), y, ZC + rr * math.sin(a))
            o.keyframe_insert("location", frame=f)
            sc_ = 1.0 if 0.05 < t < 0.92 else 0.0
            o.scale = (sc_, sc_, sc_)
            o.keyframe_insert("scale", frame=f)
    # lightning crackles on the inner rim: jagged glowing tubes that flash on random frames
    arc_mat = bpy.data.materials.get("FX_Arc") or bpy.data.materials.new("FX_Arc")
    arc_mat.use_nodes = True
    n = arc_mat.node_tree.nodes
    n.clear()
    e = n.new("ShaderNodeEmission")
    e.inputs["Color"].default_value = (*kit.hex_rgb("#E4DCFF"), 1)
    e.inputs["Strength"].default_value = 14
    out = n.new("ShaderNodeOutputMaterial")
    arc_mat.node_tree.links.new(e.outputs[0], out.inputs[0])
    for i in range(7):
        t0 = rnd.uniform(-0.6, math.pi + 0.6)
        pts = []
        for k in range(9):
            t = t0 + k * 0.07
            p = ell(t, -0.15 - rnd.uniform(0, 0.55) - (0.4 * math.sin(k / 8 * math.pi)))
            pts.append((p.x, -0.75 + rnd.uniform(-0.1, 0.1), p.y))
        cu = bpy.data.curves.new("Arc%d" % i, "CURVE")
        cu.dimensions = "3D"
        cu.bevel_depth = 0.035
        sp = cu.splines.new("POLY")
        sp.points.add(len(pts) - 1)
        for k, p in enumerate(pts):
            sp.points[k].co = (*p, 1)
        o = bpy.data.objects.new("Arc%d" % i, cu)
        cu.materials.append(arc_mat)
        o["preview_only"] = True
        kit._link(o)
        on = set()
        f0 = rnd.randint(1, LOOP)
        for d in range(rnd.choice((2, 3))):
            on.add(((f0 + d - 1) % LOOP) + 1)
        f1 = rnd.randint(1, LOOP)
        on.add(f1)
        for f in range(1, LOOP + 1):
            hide = f not in on
            o.hide_render = hide
            o.hide_viewport = hide
            o.keyframe_insert("hide_render", frame=f)
            o.keyframe_insert("hide_viewport", frame=f)
    kit.use_collection(None)
    for o in list(life.objects) + fx:
        ad = o.animation_data
        if ad and ad.action:
            try:
                for fc in ad.action.fcurves:
                    for kp in fc.keyframe_points:
                        kp.interpolation = "LINEAR"
            except AttributeError:
                pass  # Blender 5 layered actions: interpolation set below
    try:
        bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
    except Exception:
        pass


def set_linear_all():
    """Blender 5 layered actions: walk channelbags to force linear keys (spin speed must be constant)."""
    for act in bpy.data.actions:
        fcs = []
        if hasattr(act, "fcurves") and act.fcurves is not None:
            try:
                fcs = list(act.fcurves)
            except Exception:
                fcs = []
        if not fcs and hasattr(act, "layers"):
            for layer in act.layers:
                for strip in layer.strips:
                    for bag in getattr(strip, "channelbags", []):
                        fcs += list(bag.fcurves)
        for fc in fcs:
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR" if fc.data_path != "hide_render" and fc.data_path != "hide_viewport" \
                    else "CONSTANT"


# ---------------------------------------------------------------------------
def build():
    kit.reset_scene()
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    root = kit.collection("PRP_Portal")
    kit.use_collection(root)
    stone = build_ring() + build_base()
    merged = kit.merge_by_material(root, "PRP_Portal")
    fxc = kit.collection("PortalFX")
    kit.use_collection(fxc)
    fx = build_fx()
    kit.use_collection(root)
    build_markers()
    kit.use_collection(None)
    preview_life(fx)
    set_linear_all()
    return {"stone_parts": [o.name for o in merged], "tris_stone": kit.tri_count(merged),
            "fx": [o.name for o in fx]}


def setup_preview_world():
    kit.setup_dusk(strength=0.22, sun_elev_deg=1.0)
    kit.clear_preview_lamps()
    kit.add_lamp("PortalGlowLamp", (0, -1.8, ZC), kit.hex_rgb("#8E6BFF"), 900, radius=2.0)
    kit.add_lamp("Fill", (6, -12, 9), (1.0, 0.7, 0.45), 300, radius=1.0)
    sc = bpy.context.scene
    try:
        sc.eevee.use_bloom = True
    except AttributeError:
        pass
    # ground plane so the base sits on something
    if not bpy.data.objects.get("PreviewGround"):
        kit.use_collection(None)
        g = kit.box("PreviewGround", (40, 40, 0.2), (0, 0, -0.1), "StonePave", bevel=0)
        g["preview_only"] = True


def main(argv):
    info = build()
    os.makedirs(BLEND_DIR, exist_ok=True)
    res = dict(info)
    if "render" in argv or "anim" in argv:
        setup_preview_world()
    res["blend"] = kit.save(os.path.join(BLEND_DIR, "Portal.blend"))
    if "render" in argv:
        bpy.context.scene.frame_set(1)
        res["renders"] = [
            kit.render(os.path.join(RENDER_DIR, "portal_front.png"), (0, -16, 6.5), (0, 0, 6.2), lens=35,
                       res=(1200, 1200), samples=32),
            kit.render(os.path.join(RENDER_DIR, "portal_angle.png"), (-11, -12, 5.0), (0, 0, 6.2), lens=32,
                       res=(1200, 1000), samples=32),
        ]
    return res


if __name__ == "__main__":
    result = main(sys.argv[1:])
