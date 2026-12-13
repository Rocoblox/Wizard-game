"""Owner-fix meshes (2026-12-10, Docs/VfxReference/OWNER_FIXES_BRIEF.md): new looks for the Rare reactions Ink
(Water + Shadow) and Mud (Earth + Water), so the two no longer share MudBlob / MudSplat and look nothing alike.
Built with the helpers in vfxkit.py.

  Ink = thin, sharp, glossy black liquid: spiky radial splatter, needle-thin crown horns with beads, a viscous
        glob with a stretched tail and hanging strings, curling tendrils, a billowing squid-ink cloud.
  Mud = thick, round, heavy earth: fat pancake puddles with a raised rim, lumpy clods with stones stuck in them,
        a sagging sheet with fat drips, a lumpy sleeve of mud for legs, heavy teardrop drips.

Exported alone as Assets/Export/VfxMeshes/VfxKitRInkMud.fbx (+ VfxKitRInkMud.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_inkmud.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z). Every mesh is centred on its bounding box.

Meshes (Roblox axes):
  InkGlob      a viscous glob of ink in flight: a round head FORWARD (-Z), a body that necks and stretches back
               into a thin tail (+Z), three thin strings hanging under it ending in beads; ~1.5 x 1.6 x 3.2.
  InkTendril   a thin curling tendril (ink curling in water): rises along +Y, bends over, curls at the tip, base
               at -Y/2.
  InkBillow    a squid-ink cloud: a flattened cluster of 8 overlapping billows with three small curling wisps.
  InkSplatter  a flat high-speed splatter: a small central pool, ~26 needle rays of mixed length with beads at
               their tips, tear drops pointing outward and 4 long thin streaks; lies in XZ, radius ~1.
  InkCrown     a splash crown: a thin low wall (radius ~0.7) rising into 16 needle horns that lean out, each with a
               bead on its tip; base at -Y/2.
  InkRun       a drip running down a surface: a thin streak (top +Y) widening into a fat bead at the bottom; flat in
               XY (thin along Z).
  MudPuddle    a thick pancake of mud: 6 fat round lobes, a raised rounded rim, lumpy top, 6 fat round blobs round
               it (no spikes); lies in XZ, radius ~1, ~0.22 tall.
  MudClumpA/B  a heavy wet clod (flattened, lumpy, folded) with 3-4 small angular stones half sunk in it.
  MudSheet     a heavy tongue of mud thrown forward: a thick curved slab sagging down toward its front lip (-Z),
               five fat drips hanging off the lip; ~2 wide.
  MudCake      a lumpy sleeve of mud round a leg: an open tube (inner radius ~0.8, axis Y) with lumps, a ragged
               lower edge and 4 heavy drips hanging under it.
  MudDrip      one heavy falling drip: a round bottom with a pointed neck at the top (+Y).
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau


def bake(ob, loc=(0, 0, 0), rot=None):
    """Apply a location / rotation into the mesh data."""
    ob.location = loc
    if rot:
        ob.rotation_euler = rot
    bpy.context.view_layer.update()
    ob.data.transform(ob.matrix_world)
    ob.matrix_world.identity()
    return ob


def blob(name, r, loc, scale=(1, 1, 1), seed=1, amt=0.12, subdiv=2):
    ob = K.ico(name, subdiv, lambda d: 1.0 + amt * K.n1(d.x * 3.1 + d.y * 2.3 + d.z * 2.7, seed),
               smooth=True, scale=(r * scale[0], r * scale[1], r * scale[2]))
    return bake(ob, loc)


def strand(name, pts, r0, r1, nr=8, bead=None, seed=0.0):
    """A thin tube along the points pts (Vectors), radius r0 -> r1; bead = radius of a round drop at the end."""
    n = len(pts) - 1

    def center(u):
        x = u * n
        i = min(int(x), n - 1)
        return pts[i].lerp(pts[i + 1], x - i)

    def radius(u, a):
        return (r0 + (r1 - r0) * u) * (1 + 0.08 * K.n1(u * 6 + a * 3, seed))

    parts = [K.tube(name, center, radius, max(n * 3, 6), nr, smooth=True)]
    if bead:
        parts.append(blob(name + "_bead", bead, pts[-1], (1, 1, 1.15), seed=seed + 3, amt=0.06))
    return parts


# ============================================================ INK

def ink_glob(name, seed=201):
    rng = random.Random(seed)
    length = 3.1

    # along Blender +Y: head at y = -length/2 (Roblox forward), tail at +length/2
    def center(u):
        return (0.03 * math.sin(u * 5), -length / 2 + u * length, -0.12 * u ** 2)

    def radius(u, a):
        # a round head, then the body necks smoothly into a long thin tail (a stretched teardrop)
        if u < 0.22:
            r = 0.72 * math.sqrt(max(0.0, 1 - ((u - 0.22) / 0.22) ** 2))
        else:
            r = 0.7 * math.exp(-(((u - 0.22) / 0.38) ** 1.5)) + 0.02
        r = max(r, 0.015)
        wob = 1 + 0.07 * K.n1(a * 5 + u * 4, seed) + 0.04 * K.n1(a * 11 + u * 9, seed + 2)
        return r * wob

    parts = [K.tube(name + "_body", center, radius, 64, 20, smooth=True)]
    # strings hanging under it, swept back
    for i in range(3):
        y0 = -length / 2 + rng.uniform(0.45, 1.3)
        x0 = rng.uniform(-0.25, 0.25)
        ln = rng.uniform(0.45, 0.85)
        pts = [Vector((x0, y0, -0.45 + 0.1 * i))]
        for k in range(1, 6):
            t = k / 5
            pts.append(Vector((x0 + 0.03 * math.sin(t * 4 + i), y0 + t * ln * 0.55, -0.45 - t * ln)))
        parts += strand("%s_s%d" % (name, i), pts, 0.06, 0.018, nr=7, bead=rng.uniform(0.055, 0.08), seed=i + 4)
    return K.join(name, parts)


def ink_tendril(name, seed=211):
    return K.shadow_tendril(name, seed=seed, length=5.2, base_r=0.15, nu=56, nr=10)


def ink_billow(name, seed=221):
    rng = random.Random(seed)
    parts = [blob(name + "_core", 0.8, (0, 0, 0), (1.1, 1.0, 0.72), seed=1, amt=0.14, subdiv=3)]
    for i in range(8):
        a = i / 8 * TAU + rng.uniform(-0.3, 0.3)
        r = rng.uniform(0.55, 0.9)
        s = rng.uniform(0.38, 0.6)
        parts.append(blob("%s_b%d" % (name, i), s, (math.cos(a) * r, math.sin(a) * r, rng.uniform(-0.25, 0.3)),
                          (1, 1, 0.8), seed=i + 7, amt=0.16))
    for i in range(3):  # small curling wisps peeling off the top
        a = i / 3 * TAU + 0.4
        base = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 0.3))
        pts = []
        for k in range(10):
            t = k / 9
            ang = a + t * 2.4
            rr = 0.6 + t * 0.55 - t * t * 0.3
            pts.append(Vector((math.cos(ang) * rr, math.sin(ang) * rr, 0.3 + math.sin(t * math.pi) * 0.55 - t * 0.1)))
        pts[0] = base
        parts += strand("%s_w%d" % (name, i), pts, 0.12, 0.015, nr=8, seed=i + 20)
    return K.join(name, parts)


def flat_outline(b, outline, n, h_rim, h_mid, h_top, mid_k=0.55, lump=None):
    """A flat closed splat from an outline radius function: top dome, rim walls, flat bottom."""
    top_c = b.v((0, 0, h_top))
    bot_c = b.v((0, 0, -h_rim))
    rim_t, rim_b, mid_t = [], [], []
    for k in range(n):
        a = k / n * TAU
        r = outline(a)
        x, y = math.cos(a) * r, math.sin(a) * r
        rim_t.append(b.v((x, y, h_rim * 0.4)))
        rim_b.append(b.v((x, y, -h_rim)))
        rm = r * mid_k if lump is None else min(r * mid_k, lump)
        mid_t.append(b.v((math.cos(a) * rm, math.sin(a) * rm, h_mid * (1 + 0.25 * K.n1(a * 3, 5)))))
    for k in range(n):
        k2 = (k + 1) % n
        b.f([top_c, mid_t[k], mid_t[k2]], None, [1.0, 0.92, 0.92])
        b.f([mid_t[k], rim_t[k], rim_t[k2], mid_t[k2]], None, [0.92, 0.75, 0.75, 0.92])
        b.f([bot_c, rim_b[k2], rim_b[k]], None, [0.5] * 3)
        b.f([rim_t[k], rim_b[k], rim_b[k2], rim_t[k2]], None, [0.65] * 4)


def ink_splatter(name, seed=231, rays=26):
    rng = random.Random(seed)
    b = K.Builder()
    centres = [k / rays * TAU + rng.uniform(-0.08, 0.08) for k in range(rays)]
    lens = [rng.uniform(0.15, 0.55) if k % 3 else rng.uniform(0.5, 0.85) for k in range(rays)]
    widths = [rng.uniform(0.025, 0.05) for _ in range(rays)]

    def outline(a):
        r = 0.32 * (1 + 0.15 * K.n1(a * 3.3, 3))
        for c0, ln, w in zip(centres, lens, widths):
            d = math.atan2(math.sin(a - c0), math.cos(a - c0))
            r += ln * math.exp(-abs(d) / w)  # a sharp needle, not a round lobe
        return r

    flat_outline(b, outline, 520, 0.02, 0.05, 0.065, mid_k=0.35, lump=0.3)
    parts = [b.build(name + "_body", smooth=True)]
    for i, (c0, ln) in enumerate(zip(centres, lens)):  # beads on the needle tips
        if i % 2 == 0:
            r = 0.32 + ln + 0.05
            s = rng.uniform(0.03, 0.05)
            parts.append(blob("%s_bd%d" % (name, i), s, (math.cos(c0) * r, math.sin(c0) * r, 0), (1, 1, 0.5),
                              seed=i, amt=0.05, subdiv=1))
    for i in range(14):  # tear drops flung further, pointing outward
        a = rng.uniform(0, TAU)
        r = rng.uniform(0.75, 1.25)
        s = rng.uniform(0.025, 0.05)
        d = K.ico("%s_t%d" % (name, i), 2, lambda v: 1.0 + 0.6 * max(0.0, v.x) ** 3, smooth=True,
                  scale=(s * 1.8, s, s * 0.45))
        parts.append(bake(d, (math.cos(a) * r, math.sin(a) * r, 0), (0, 0, a)))
    for i in range(4):  # long thin streaks
        a = rng.uniform(0, TAU)
        r0, r1 = rng.uniform(0.6, 0.8), rng.uniform(1.1, 1.35)
        st = K.ico("%s_st%d" % (name, i), 2, lambda v: 1.0, smooth=True,
                   scale=((r1 - r0) / 2, 0.018, 0.012))
        parts.append(bake(st, (math.cos(a) * (r0 + r1) / 2, math.sin(a) * (r0 + r1) / 2, 0), (0, 0, a)))
    return K.join(name, parts)


def ink_crown(name, seed=241, horns=16):
    rng = random.Random(seed)

    def wall(u, v):
        a = u * TAU
        r = 0.62 + 0.22 * v + 0.03 * K.n1(a * 5, 2)
        return (math.cos(a) * r, math.sin(a) * r, v * (0.42 + 0.12 * K.n1(a * 7, 4)))

    parts = [K.sheet(name + "_wall", wall, 64, 4, lambda u, v: 0.04 * (1 - 0.6 * v), closed_u=True, smooth=True,
                     col=lambda u, v: 0.7 + 0.3 * v)]
    for i in range(horns):
        a = i / horns * TAU + rng.uniform(-0.1, 0.1)
        h = rng.uniform(0.45, 1.35) if i % 3 else rng.uniform(1.2, 1.6)
        lean = rng.uniform(0.2, 0.6)
        pts = []
        for k in range(8):
            t = k / 7
            rr = 0.82 + lean * t + 0.15 * t * t
            pts.append(Vector((math.cos(a) * rr, math.sin(a) * rr, 0.38 + h * t)))
        parts += strand("%s_h%d" % (name, i), pts, rng.uniform(0.06, 0.09), 0.012, nr=7,
                        bead=rng.uniform(0.045, 0.08) if i % 4 else None, seed=i + 30)
    return K.join(name, parts)


def ink_run(name, seed=251):
    def fn(u, v):  # u across (x), v down the run (z from +1 to -1)
        w = 0.06 + 0.04 * v + 0.03 * K.n1(v * 5, seed)
        return ((u - 0.5) * 2 * w, 0, 1 - v * 1.7)

    run = K.sheet(name + "_run", fn, 4, 24, lambda u, v: 0.03, smooth=True, col=lambda u, v: 1 - 0.3 * v)
    bead = blob(name + "_bead", 0.16, (0, 0, -0.78), (1, 0.35, 1.2), seed=4, amt=0.05)
    return K.join(name, [run, bead])


# ============================================================ MUD

def mud_puddle(name, seed=301, lobes=6):
    rng = random.Random(seed)
    b = K.Builder()
    centres = [k / lobes * TAU + rng.uniform(-0.3, 0.3) for k in range(lobes)]
    lens = [rng.uniform(0.12, 0.25) for _ in range(lobes)]

    def outline(a):
        r = 0.72 * (1 + 0.06 * K.n1(a * 2.2, 2))
        for c0, ln in zip(centres, lens):
            d = math.atan2(math.sin(a - c0), math.cos(a - c0))
            r += ln * math.exp(-(d / 0.42) ** 2)  # fat round lobes
        return r

    n = 160
    rings = 7
    top_c = b.v((0, 0, 0.11))
    bot_c = b.v((0, 0, -0.05))
    # radial rings: sunken middle, raised rounded rim, rounded edge rolling down to the floor
    prof = [(0.0, 0.11), (0.3, 0.12), (0.55, 0.13), (0.78, 0.17), (0.9, 0.19), (0.97, 0.13), (1.0, 0.02)]
    grid = []
    for (k_r, hz) in prof[1:]:
        ring = []
        for k in range(n):
            a = k / n * TAU
            r = outline(a) * k_r
            lump = 0.025 * K.n1(math.cos(a) * r * 6 + math.sin(a) * r * 4, 7)
            ring.append(b.v((math.cos(a) * r, math.sin(a) * r, hz + lump)))
        grid.append(ring)
    bottom = [b.v((math.cos(k / n * TAU) * outline(k / n * TAU), math.sin(k / n * TAU) * outline(k / n * TAU),
                   -0.05)) for k in range(n)]
    cols = [0.9, 0.92, 0.95, 1.0, 0.85, 0.6]
    for k in range(n):
        k2 = (k + 1) % n
        b.f([top_c, grid[0][k], grid[0][k2]], None, [0.9] * 3)
        for j in range(len(grid) - 1):
            b.f([grid[j][k], grid[j + 1][k], grid[j + 1][k2], grid[j][k2]], None,
                [cols[j], cols[j + 1], cols[j + 1], cols[j]])
        b.f([grid[-1][k], bottom[k], bottom[k2], grid[-1][k2]], None, [0.55] * 4)
        b.f([bot_c, bottom[k2], bottom[k]], None, [0.5] * 3)
    del rings
    parts = [b.build(name + "_body", smooth=True)]
    for i in range(6):  # fat round blobs thrown round it
        a = rng.uniform(0, TAU)
        r = rng.uniform(1.0, 1.25)
        s = rng.uniform(0.07, 0.13)
        parts.append(blob("%s_b%d" % (name, i), s, (math.cos(a) * r, math.sin(a) * r, 0.02), (1.2, 1, 0.55),
                          seed=i + 3, amt=0.1))
    return K.join(name, parts)


def stone(name, r, loc, seed):
    rng = random.Random(seed)
    ob = K.ico(name, 1, lambda d: 1.0 + 0.25 * K.n1(d.x * 2 + d.y * 3 + d.z, seed), smooth=False,
               scale=(r * rng.uniform(0.8, 1.3), r * rng.uniform(0.7, 1.1), r * rng.uniform(0.6, 1.0)))
    for p in ob.data.polygons:  # stones read darker / greyer than the mud through vertex colour
        for li in p.loop_indices:
            ob.data.color_attributes["Col"].data[li].color = (0.55, 0.55, 0.55, 1)
    return bake(ob, loc, (rng.uniform(0, 6), rng.uniform(0, 6), rng.uniform(0, 6)))


def mud_clump(name, seed):
    rng = random.Random(seed)
    body = K.ico(name + "_body", 4, lambda d: 1.0 + 0.2 * K.n1(d.x * 2.2 + d.y * 1.6 + d.z * 2.9, seed)
                 + 0.08 * K.n1(d.x * 6 + d.z * 5 + d.y * 4, seed + 1) + 0.03 * K.n1(d.x * 15 + d.y * 13, seed + 2),
                 smooth=True, scale=(1.0, 0.85, 0.66))
    parts = [body]
    for i in range(2):  # folds of mud slumped onto it
        a = rng.uniform(0, TAU)
        parts.append(blob("%s_f%d" % (name, i), 0.45, (math.cos(a) * 0.62, math.sin(a) * 0.55, rng.uniform(0, 0.3)),
                          (1.3, 0.9, 0.55), seed=seed + i + 5, amt=0.18))
    for i in range(rng.randint(3, 4)):  # stones half sunk in it
        a = rng.uniform(0, TAU)
        z = rng.uniform(-0.35, 0.45)
        rr = 0.9 * math.sqrt(max(0.1, 1 - (z / 0.7) ** 2))
        parts.append(stone("%s_r%d" % (name, i), rng.uniform(0.17, 0.27), (math.cos(a) * rr, math.sin(a) * rr * 0.85, z),
                           seed + 10 + i))
    return K.join(name, parts)


def mud_sheet(name, seed=321):
    rng = random.Random(seed)

    # u across (x, -1..1), v forward (Blender -y) from 0 at the back to 1 at the lip; it sags down at the front
    def fn(u, v):
        x = (u - 0.5) * 2.0 * (0.8 + 0.25 * v)
        y = 1.0 - v * 2.0
        z = 0.35 * math.sin(v * math.pi * 0.9) - 0.55 * v ** 2.2 - 0.25 * (2 * u - 1) ** 2 * v
        z += 0.04 * K.n1(u * 5 + v * 3, seed)
        return (x, y, z)

    def thick(u, v):
        edge = math.sin(math.pi * u) ** 0.4
        lump = 1 + 0.35 * K.n1(u * 7 + v * 5, seed + 3)
        return (0.2 + 0.3 * v ** 3) * (0.55 + 0.45 * edge) * lump

    parts = [K.sheet(name + "_slab", fn, 28, 20, thick, smooth=True, col=lambda u, v: 0.75 + 0.25 * (1 - v))]
    for i in range(4):
        p = Vector(fn(rng.uniform(0.12, 0.88), 1.0))
        ln = rng.uniform(0.15, 0.6)
        pts = [p + Vector((0, 0, -0.05)), p + Vector((0, -0.04, -ln * 0.5)), p + Vector((0, -0.05, -ln))]
        parts += strand("%s_d%d" % (name, i), pts, rng.uniform(0.1, 0.15), 0.08, nr=8, bead=rng.uniform(0.11, 0.16),
                        seed=i + 40)
    return K.join(name, parts)


def mud_cake(name, seed=331):
    rng = random.Random(seed)

    def fn(u, v):
        a = u * TAU
        rag = 0.12 * K.n1(a * 3, seed) * (1 - v)
        z = -1 + v * 2 + rag
        r = 0.9 + 0.1 * K.n1(a * 2.2 + v * 1.7, seed + 1) + 0.03 * K.n1(a * 5 + v * 4, seed + 2) + 0.08 * (1 - v)
        return (math.cos(a) * r, math.sin(a) * r, z)

    parts = [K.sheet(name + "_sleeve", fn, 40, 10, lambda u, v: 0.2 * (0.6 + 0.4 * (1 - v)), closed_u=True,
                     smooth=True, col=lambda u, v: 0.75 + 0.25 * v)]
    for i in range(4):  # lumps slumped onto it
        a = rng.uniform(0, TAU)
        parts.append(blob("%s_l%d" % (name, i), rng.uniform(0.3, 0.42),
                          (math.cos(a) * 0.92, math.sin(a) * 0.92, rng.uniform(-0.7, 0.5)), (1, 1, 0.75), seed=i + 50,
                          amt=0.2))
    for i in range(3):  # heavy drips under the lower edge
        a = i / 4 * TAU + rng.uniform(-0.3, 0.3)
        r = 1.0
        ln = rng.uniform(0.15, 0.55)
        p = Vector((math.cos(a) * r, math.sin(a) * r, -1.0))
        parts += strand("%s_d%d" % (name, i), [p + Vector((0, 0, 0.1)), p + Vector((0, 0, -ln * 0.5)),
                                                p + Vector((0, 0, -ln))], 0.13, 0.08, nr=8,
                        bead=rng.uniform(0.11, 0.15), seed=i + 60)
    return K.join(name, parts)


def mud_drip(name, seed=341):
    def center(u):
        return (0, 0, -1 + u * 2)

    def radius(u, a):  # a round bottom tapering smoothly up to a point (a falling teardrop)
        if u < 0.3:
            r = 0.55 * math.sqrt(max(0.0, 1 - ((u - 0.3) / 0.3) ** 2))
        else:
            r = 0.55 * (1 - (u - 0.3) / 0.7) ** 1.6
        return max(r, 0.01) * (1 + 0.04 * K.n1(a * 5 + u * 3, seed))

    return K.tube(name, center, radius, 40, 16, smooth=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "InkGlob": ink_glob("InkGlob"),
        "InkTendril": ink_tendril("InkTendril"),
        "InkSplatter": ink_splatter("InkSplatter"),
        "InkCrown": ink_crown("InkCrown"),
        "InkRun": ink_run("InkRun"),
        "MudPuddle": mud_puddle("MudPuddle"),
        "MudClumpA": mud_clump("MudClumpA", 311),
        "MudClumpB": mud_clump("MudClumpB", 317),
        "MudSheet": mud_sheet("MudSheet"),
        "MudCake": mud_cake("MudCake"),
        "MudDrip": mud_drip("MudDrip"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
            "centre_z_was": round(c[2], 4),
        }
        print("[rInkMud] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitRInkMud.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitRInkMud.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    # preview sheet: ink row (glossy black) over mud row (brown)
    scene = bpy.context.scene
    ink = bpy.data.materials.new("Ink")
    ink.diffuse_color = (0.08, 0.06, 0.12, 1)
    ink.roughness = 0.05
    mud = bpy.data.materials.new("Mud")
    mud.diffuse_color = (0.45, 0.3, 0.16, 1)
    names = list(objs)
    for i, name in enumerate(names):
        ob = objs[name]
        ob.data.materials.append(ink if name.startswith("Ink") else mud)
        row = 0 if name.startswith("Ink") else 1
        col = names.index(name) - (0 if row == 0 else 5)
        ob.location = (col * 3.2, 0, -row * 3.4)
        flat = name in ("InkSplatter", "MudPuddle")
        ob.rotation_euler = (math.radians(50 if flat else 12), 0, math.radians(-30))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 20
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (8.0, -20, -1.7)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.display.shading.show_specular_highlight = True
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 760
    scene.render.filepath = os.path.join(K.RENDER_DIR, "r_inkmud_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitRInkMud.blend"))


if __name__ == "__main__":
    main()
