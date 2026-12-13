"""Legendary D1 Reaper's Harvest meshes (vault Wizard Legendary Abilities.md "Legendary 2", W-068). The demon side's
look (crimson, black, ember orange; black iron with molten edges), built with the helpers in vfxkit.py and the
shape helpers of vfxkit_legend_seraph.py. Exported alone as Assets/Export/VfxMeshes/VfxKitReaper.fbx
(+ VfxKitReaper.json: Roblox sizes, and for multi-part pieces the offset of each part from its group origin).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_legend_reaper.py

Units: Blender units = studs. Axes as the Seraph kit: Roblox X = -Blender x, Roblox Y = Blender z, Roblox Z = Blender y.

Meshes:
  Scythe group (origin = where the right hand grips; the shaft runs up +Y, the blade at the top reaches forward -Z
  and curves down, its flat faces toward +-X):
    ReaperShaft   the snath: a long black-iron pole (~9.3) with a slight S bend, iron bands, a spiked butt cap and a
                  collar at the top with two short hooked horns. Drawn dark metal.
    ReaperBlade   the crescent blade (~5 long) with a barbed back spine. Drawn dark metal.
    ReaperEdge    the inner cutting edge as a thin band just proud of the blade, to the tip. Drawn Neon ember.
    ReaperVeins   jagged molten cracks winding up the shaft. Drawn Neon ember.
  ReaperHorns     both horns on one mesh, swept back and up then curling (origin = the head's centre; offset in JSON).
  ReaperWingL / ReaperWingR  tattered membrane wings (span ~6.5): an arm, four finger spokes, torn scalloped membrane
                  panels with holes. Root at the inner bottom corner. Drawn dark smoke with an ember rim by the game.
  ReaperSigil     the ground warning, flat (XZ), radius 1: an outer double ring, 30 jagged teeth pointing INWARD
                  (the pull), a band of hooked angular runes, 6 curved scythe crescents spiralling in, an inner ring.
                  No stars, crosses or pentagrams (kids' game).
  ReaperSpiral    the ash spiral left on the ground: 5 ragged arms spiralling into the centre, flat, radius 1.
  ReaperThorn     one thick hooked black thorn (base at -Y, ~3 tall) with two side barbs, for the reap's burst.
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
from vfxkit_legend_seraph import flat_blade, flat_ring, quad_solid, to_roblox  # noqa: E402

TAU = math.tau


def tri_solid(b, a, c, d, n, h, cols=(1.0, 1.0, 1.0)):
    """A thin triangle a-c-d with thickness 2h along n."""
    quad_solid(b, [a + n * h, c + n * h, d + n * h], [a - n * h, c - n * h, d - n * h], list(cols))


# ===== the scythe =====

SHAFT_BOT = -3.4
SHAFT_TOP = 5.9


def shaft_center(u):
    z = SHAFT_BOT + (SHAFT_TOP - SHAFT_BOT) * u
    # a slight S bend in the y (forward/back) plane, like a real snath
    y = 0.16 * math.sin(u * TAU * 0.9)
    return Vector((0, y, z))


def shaft_radius(u, _a=0.0):
    r = 0.13
    for band in (0.08, 0.36, 0.62, 0.9):
        r += 0.045 * math.exp(-((u - band) / 0.012) ** 2)
    r -= 0.02 * u
    return r


def reaper_shaft(name, seed=201):
    rng = random.Random(seed)
    pole = K.tube(name + "_pole", shaft_center, lambda u, a: shaft_radius(u), 140, 10, smooth=True)
    # the butt: a faceted spike
    b = K.Builder()
    base = shaft_center(0)
    tip = base + Vector((0, 0, -0.75))
    ring = [base + Vector((math.cos(k / 6 * TAU) * 0.18, math.sin(k / 6 * TAU) * 0.18, 0.05)) for k in range(6)]
    for k in range(6):
        k2 = (k + 1) % 6
        b.f([b.v(ring[k]), b.v(tip), b.v(ring[k2])], None, [0.7, 0.4, 0.7])
        b.f([b.v(ring[k2]), b.v(base + Vector((0, 0, 0.25))), b.v(ring[k])], None, [0.8] * 3)
    # the collar at the top and its two short hooked horns (sweeping back, Roblox +Z = Blender +y)
    top = shaft_center(1)
    collar = K.tube(name + "_collar", lambda u: top + Vector((0, 0, -0.35 + 0.55 * u)),
                    lambda u, a: 0.21 + 0.04 * math.sin(u * math.pi), 12, 10, smooth=False)
    horns = []
    for side in (-1, 1):
        def hc(u, side=side):
            return top + Vector((side * (0.15 + 0.35 * u), 0.1 + 0.55 * u * u, 0.15 + 0.5 * math.sin(u * 2.2)))

        horns.append(K.tube(name + "_h%d" % side, hc, lambda u, a: 0.09 * (1 - u) + 0.008, 14, 6, smooth=False))
    cap = b.build(name + "_cap", smooth=False)
    _ = rng
    return K.join(name, [pole, cap, collar] + horns)


BLADE_LEN = 5.0


def blade_spine(t):
    """The blade's back (top) line, from the collar (t = 0) to the tip (t = 1), in Blender (y, z)."""
    y = -BLADE_LEN * t
    z = SHAFT_TOP - 0.15 + 0.55 * math.sin(math.pi * t * 0.8) - 1.5 * t ** 2.2
    return y, z


def blade_width(t):
    return 1.0 * (1 - t) ** 0.75 * (0.6 + 0.4 * K.smoothstep(0.0, 0.08, t)) + 0.02


def blade_edge_pt(t):
    """The inner edge, below the spine (toward -z and back toward the shaft)."""
    y0, z0 = blade_spine(t)
    y1, z1 = blade_spine(min(t + 1e-3, 1))
    dy, dz = y1 - y0, z1 - z0
    ln = math.hypot(dy, dz) or 1
    ny, nz = dz / ln, -dy / ln  # perpendicular, pointing down
    if nz > 0:
        ny, nz = -ny, -nz
    w = blade_width(t)
    return y0 + ny * w, z0 + nz * w


def reaper_blade(name, seed=211):
    rng = random.Random(seed)
    b = K.Builder()
    m = 48
    rings = []
    for i in range(m + 1):
        t = i / m
        ys, zs = blade_spine(t)
        ye, ze = blade_edge_pt(t)
        th = 0.11 * (1 - 0.7 * t) + 0.01
        # section: spine right, edge (sharp), spine left, and a back ridge on top
        rings.append([b.v((th, ys, zs - 0.02)), b.v((0, ye, ze)), b.v((-th, ys, zs - 0.02)),
                      b.v((0, ys, zs + 0.05))])
    for i in range(m):
        t0, t1 = i / m, (i + 1) / m
        for k in range(4):
            k2 = (k + 1) % 4
            col = 0.5 + 0.4 * (k % 2)
            b.f([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]],
                [(t0, k / 4), (t0, k2 / 4), (t1, k2 / 4), (t1, k / 4)], [col] * 4)
    b.f([rings[0][3], rings[0][2], rings[0][1], rings[0][0]], None, [0.5] * 4)
    # barbs along the back: short hooked teeth leaning toward the tip
    for j in range(5):
        t = 0.12 + 0.15 * j + rng.uniform(-0.02, 0.02)
        ys, zs = blade_spine(t)
        y2, z2 = blade_spine(min(t + 0.06, 1))
        root = Vector((0, ys, zs + 0.03))
        fwd = Vector((0, y2 - ys, z2 - zs)).normalized()
        up = Vector((0, -fwd.z, fwd.y))
        if up.z < 0:
            up = -up
        L = 0.38 - 0.05 * j
        tip = root + up * L + fwd * L * 0.8
        a = root - fwd * 0.12
        c = root + fwd * 0.16
        tri_solid(b, a, tip, c, Vector((1, 0, 0)), 0.04, (0.8, 0.5, 0.8))
    return b.build(name, smooth=False)


def reaper_edge(name):
    b = K.Builder()
    m = 48
    band = 0.11
    for i in range(m):
        t0, t1 = i / m, (i + 1) / m
        e0, e1 = blade_edge_pt(t0), blade_edge_pt(t1)
        s0, s1 = blade_spine(t0), blade_spine(t1)

        def toward(e, s, d):
            v = Vector((0, s[0] - e[0], s[1] - e[1]))
            ln = v.length or 1
            return Vector((0, e[0], e[1])) + v / ln * d

        p0, p1 = toward(e0, s0, -0.03), toward(e1, s1, -0.03)  # just proud of the edge
        q0, q1 = toward(e0, s0, band * (1 - 0.6 * t0)), toward(e1, s1, band * (1 - 0.6 * t1))
        h0, h1 = 0.035 * (1 - 0.6 * t0) + 0.006, 0.035 * (1 - 0.6 * t1) + 0.006
        X = Vector((1, 0, 0))
        quad_solid(b, [p0 + X * h0, p1 + X * h1, q1 + X * h1, q0 + X * h0],
                   [p0 - X * h0, p1 - X * h1, q1 - X * h1, q0 - X * h0], [1.0, 1.0 - 0.3 * t1, 0.8, 0.9])
    return b.build(name, smooth=False)


def reaper_veins(name, seed=221):
    """Molten cracks winding up the shaft, just outside its surface."""
    rng = random.Random(seed)
    b = K.Builder()
    for line in range(4):
        a = line / 4 * TAU + rng.uniform(-0.3, 0.3)
        u = 0.03 + rng.uniform(0, 0.05)
        prev = None
        while u < 0.97:
            u2 = min(u + rng.uniform(0.025, 0.05), 0.97)
            a2 = a + rng.uniform(-0.6, 0.9)
            c = shaft_center(u2)
            r = shaft_radius(u2) + 0.012
            p = c + Vector((math.cos(a2) * r, math.sin(a2) * r, 0))
            if prev is not None:
                d = (p - prev)
                out = Vector((math.cos(a2), math.sin(a2), 0))
                s = d.cross(out).normalized() * (0.022 + 0.012 * rng.random())
                quad_solid(b, [prev + s + out * 0.012, p + s + out * 0.012, p - s + out * 0.012, prev - s + out * 0.012],
                           [prev + s, p + s, p - s, prev - s], [1.0, 0.8, 0.8, 1.0])
            prev, u, a = p, u2, a2
    return b.build(name, smooth=False)


# ===== horns and wings =====

def reaper_horns(name, seed=231):
    rng = random.Random(seed)
    parts = []
    for side in (-1, 1):
        def hc(u, side=side):
            # out and up from the top of the head, sweeping back (+y), then curling forward and down at the tip
            x = side * (0.3 + 0.55 * math.sin(u * math.pi * 0.6))
            z = 0.42 + 0.95 * math.sin(u * math.pi * 0.75)
            y = 0.05 + 1.15 * u - 0.55 * u ** 3
            return Vector((x, y, z))

        def hr(u, a):
            ridge = 0.012 * math.sin(u * TAU * 9 + a * TAU * 2)
            return 0.16 * (1 - u) ** 0.9 + 0.012 + ridge

        parts.append(K.tube(name + "_%d" % side, hc, hr, 40, 9, smooth=True))
    _ = rng
    return K.join(name, parts)


def reaper_wing(name, side, seed=241):
    """side = +1: built along Blender +x (the importer mirrors x, so +1 ends on Roblox -X = the caster's left)."""
    rng = random.Random(seed)
    b = K.Builder()

    def arm(u):
        x = side * (0.25 + 2.4 * u)
        z = 0.2 + 2.3 * math.sin(math.pi * 0.6 * u) - 0.3 * u * u
        y = 0.3 * u
        return Vector((x, y, z))

    wrist = arm(1.0)
    # four finger spokes fanning from the wrist: from out-and-up to down-and-in
    tips = []
    for f in range(4):
        k = f / 3
        d = Vector((side * (0.85 - 0.75 * k), 0.12, 0.45 - 1.25 * k)).normalized()
        length = 3.4 - 0.5 * k + rng.uniform(-0.15, 0.15)
        tips.append(wrist + d * length)
    # the arm's root edge down to the body: the last panel closes back to the root
    root_low = arm(0.0) + Vector((side * 0.1, 0.05, -1.2))
    outline_tips = tips + [root_low]
    n = Vector((0, 1, 0))
    h = 0.025
    # membrane panels: wrist -> tip i -> torn scalloped edge -> tip i+1, fan triangles from the wrist
    for i in range(len(outline_tips) - 1):
        p, q = outline_tips[i], outline_tips[i + 1]
        steps = 7
        edge = [p]
        for sidx in range(1, steps):
            t = sidx / steps
            mid = p.lerp(q, t)
            dip = 0.32 * math.sin(math.pi * t)  # the scallop: pulled in toward the wrist
            jag = rng.uniform(-0.12, 0.12) if 0.1 < t < 0.9 else 0
            edge.append(mid.lerp(wrist, dip + jag * 0.5) + Vector((0, rng.uniform(-0.04, 0.04), 0)))
        edge.append(q)
        hole = rng.randrange(1, steps - 1) if rng.random() < 0.6 else -1
        for k in range(len(edge) - 1):
            if k == hole:
                continue  # a tear right through the membrane
            col = 0.55 + 0.25 * rng.random()
            tri_solid(b, wrist, edge[k], edge[k + 1], n, h, (0.9, col, col))
    # the panel from the arm down to the body (between the arm and the last edge back to the root)
    for k in range(8):
        u0, u1 = k / 8, (k + 1) / 8
        tri_solid(b, arm(u0), arm(u1), root_low.lerp(wrist, u1 * 0.5), n, h, (0.85, 0.7, 0.6))
    membrane = b.build(name + "_m", smooth=False)
    # bones: the arm and the four spokes as thin tubes with a claw at each tip
    bones = [K.tube(name + "_arm", arm, lambda u, a: 0.13 * (1 - 0.55 * u) + 0.03, 24, 7, smooth=True)]
    for i, tp in enumerate(tips):
        def sc(u, tp=tp):
            return wrist.lerp(tp, u)

        bones.append(K.tube(name + "_f%d" % i, sc, lambda u, a: 0.06 * (1 - u) + 0.012, 10, 6, smooth=True))
        cb = K.Builder()
        d = (tp - wrist).normalized()
        claw_tip = tp + d * 0.35 + Vector((0, 0, -0.12))
        tri_solid(cb, tp + Vector((0, 0, 0.05)), claw_tip, tp - Vector((0, 0, 0.05)), n, 0.03, (1.0, 0.6, 1.0))
        bones.append(cb.build(name + "_c%d" % i, smooth=False))
    return K.join(name, [membrane] + bones)


# ===== ground pieces =====

def reaper_sigil(name, seed=251):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.006
    up = Vector((0, 0, h))

    def P(r, a):
        return Vector((math.cos(a) * r, math.sin(a) * r, 0))

    def bar(p, q, w=0.0065, col=0.9):
        d = q - p
        if d.length < 1e-4:
            return
        s = Vector((-d.y, d.x, 0)).normalized() * w
        quad_solid(b, [p + s + up, q + s + up, q - s + up, p - s + up], [p + s, q + s, q - s, p - s], [col] * 4)

    flat_ring(b, 1.0, 0.022, h, 160)
    flat_ring(b, 0.965, 0.008, h, 160, 0.8)
    flat_ring(b, 0.82, 0.01, h, 140, 0.85)
    flat_ring(b, 0.6, 0.012, h, 120)
    flat_ring(b, 0.15, 0.012, h, 64)
    # 30 jagged teeth pointing inward from the outer ring (the pull)
    teeth = 30
    for k in range(teeth):
        a = k / teeth * TAU
        da = TAU / teeth
        L = 0.11 if k % 2 == 0 else 0.07
        p1 = P(0.955, a - da * 0.32)
        p2 = P(0.955, a + da * 0.32)
        tip = P(0.955 - L, a + da * 0.12)  # leaning a little: they read as turning inward
        tri_solid(b, p1, tip, p2, Vector((0, 0, 1)), h, (1.0, 0.7, 1.0))
    # the rune band (0.62 .. 0.8): hooked angular marks, every one a little different
    cells = 40
    for k in range(cells):
        a0 = k / cells * TAU
        da = TAU / cells
        kind = rng.randrange(5)
        if kind == 0:  # a hook
            bar(P(0.64, a0 + da * 0.3), P(0.78, a0 + da * 0.3))
            bar(P(0.78, a0 + da * 0.3), P(0.74, a0 + da * 0.75))
        elif kind == 1:  # a zigzag
            bar(P(0.64, a0 + da * 0.2), P(0.71, a0 + da * 0.7))
            bar(P(0.71, a0 + da * 0.7), P(0.78, a0 + da * 0.2))
        elif kind == 2:  # a fang
            tri_solid(b, P(0.78, a0 + da * 0.25), P(0.64, a0 + da * 0.5), P(0.78, a0 + da * 0.75),
                      Vector((0, 0, 1)), h, (0.9, 0.6, 0.9))
        elif kind == 3:  # two short bars and a tick
            bar(P(0.66, a0 + da * 0.25), P(0.66, a0 + da * 0.75))
            bar(P(0.76, a0 + da * 0.25), P(0.76, a0 + da * 0.75))
            bar(P(0.66, a0 + da * 0.5), P(0.76, a0 + da * 0.5))
        else:  # a curl
            pts = [P(0.65 + 0.12 * t, a0 + da * (0.3 + 0.5 * math.sin(t * 2.4))) for t in [i / 5 for i in range(6)]]
            for p, q in zip(pts, pts[1:]):
                bar(p, q)
    # 6 curved scythe crescents spiralling in from the inner ring toward the centre
    for k in range(6):
        a0 = k / 6 * TAU
        m = 16
        outer, inner = [], []
        for i in range(m + 1):
            t = i / m
            r = 0.58 - 0.4 * t
            a = a0 + 1.1 * t
            w = 0.05 * math.sin(math.pi * min(t * 1.15, 1)) + 0.004
            outer.append(P(r + w, a))
            inner.append(P(r - w * 0.3, a + 0.02))
        for i in range(m):
            quad_solid(b, [outer[i] + up, outer[i + 1] + up, inner[i + 1] + up, inner[i] + up],
                       [outer[i], outer[i + 1], inner[i + 1], inner[i]], [1.0, 1.0 - 0.4 * i / m, 0.8, 0.8])
    # ticks on the inner ring
    for k in range(18):
        a = k / 18 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-math.sin(a), math.cos(a), 0))
        flat_blade(b, d * 0.16, d, s, 0.07, 0.012, h, 0.9, 0.6)
    return b.build(name, smooth=False)


def reaper_spiral(name, seed=261):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.008
    up = Vector((0, 0, h))
    for k in range(5):
        a0 = k / 5 * TAU + rng.uniform(-0.1, 0.1)
        m = 30
        left, right = [], []
        for i in range(m + 1):
            t = i / m
            r = 1.0 - 0.95 * t
            a = a0 + 2.6 * t ** 0.85
            w = (0.09 * (1 - t) + 0.01) * (0.7 + 0.6 * rng.random())
            c = Vector((math.cos(a) * r, math.sin(a) * r, 0))
            nrm = Vector((math.cos(a), math.sin(a), 0))
            left.append(c + nrm * w)
            right.append(c - nrm * w * 0.6)
        for i in range(m):
            col = 1.0 - 0.5 * i / m
            quad_solid(b, [left[i] + up, left[i + 1] + up, right[i + 1] + up, right[i] + up],
                       [left[i], left[i + 1], right[i + 1], right[i]], [col] * 4)
    return b.build(name, smooth=False)


def reaper_thorn(name, seed=271):
    rng = random.Random(seed)

    def c(u):
        # up, bending over into a hook near the top
        return Vector((0.55 * u ** 2.2, 0, 3.0 * math.sin(u * math.pi * 0.5)))

    def r(u, a):
        return (0.42 * (1 - u) ** 1.1 + 0.005) * (1 + 0.12 * math.sin(a * TAU * 3 + u * 7))

    main = K.tube(name + "_m", c, r, 24, 6, smooth=False)
    barbs = []
    for j, (u, side) in enumerate(((0.35, 1), (0.6, -1))):
        base = c(u)
        def bc(v, base=base, side=side):
            return base + Vector((side * 0.55 * v, 0.1 * v, 0.35 * v))

        barbs.append(K.tube(name + "_b%d" % j, bc, lambda v, a: 0.14 * (1 - v) + 0.004, 6, 5, smooth=False))
    _ = rng
    return K.join(name, [main] + barbs)


# ===== main =====

def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)

    groups = {}
    singles = {}
    groups["Scythe"] = {
        "ReaperShaft": reaper_shaft("ReaperShaft"),
        "ReaperBlade": reaper_blade("ReaperBlade"),
        "ReaperEdge": reaper_edge("ReaperEdge"),
        "ReaperVeins": reaper_veins("ReaperVeins"),
    }
    groups["Horns"] = {"ReaperHorns": reaper_horns("ReaperHorns")}
    groups["WingL"] = {"ReaperWingL": reaper_wing("ReaperWingL", 1, seed=241)}
    groups["WingR"] = {"ReaperWingR": reaper_wing("ReaperWingR", -1, seed=241)}
    singles["ReaperSigil"] = reaper_sigil("ReaperSigil")
    singles["ReaperSpiral"] = reaper_spiral("ReaperSpiral")
    singles["ReaperThorn"] = reaper_thorn("ReaperThorn")

    report = {
        "axes": "Roblox size (X, Y, Z) = Blender (x, z, y); offsets already in Roblox axes",
        "meshes": {},
        "groups": {},
    }
    all_objs = []
    for gname, parts in groups.items():
        report["groups"][gname] = {}
        for pname, ob in parts.items():
            size, c = K.centre(ob)
            tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
            report["meshes"][pname] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
                                       "tris": tris}
            report["groups"][gname][pname] = to_roblox(c)
            all_objs.append(ob)
            print("[reaper] %-14s tris %5d size %.2f x %.2f x %.2f offset %s" % (
                pname, tris, size[0], size[2], size[1], to_roblox(c)))
    for name, ob in singles.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        all_objs.append(ob)
        print("[reaper] %-14s tris %5d size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))

    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in all_objs:
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitReaper.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitReaper.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    preview(groups, singles, report)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitReaper.blend"))


def preview(groups, singles, report):
    scene = bpy.context.scene
    world = bpy.data.worlds.new("w")
    world.color = (0.03, 0.025, 0.025)
    scene.world = world

    def emit(name, color, strength):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        for nd in list(nt.nodes):
            nt.nodes.remove(nd)
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        e = nt.nodes.new("ShaderNodeEmission")
        e.inputs[0].default_value = (*color, 1)
        e.inputs[1].default_value = strength
        nt.links.new(e.outputs[0], out.inputs[0])
        return m

    def metal(name, color, rough=0.4, metallic=0.9):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (*color, 1)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = rough
        return m

    ember = emit("ember", (1.0, 0.32, 0.08), 8)
    crimson = emit("crimson", (0.85, 0.06, 0.05), 6)
    iron = metal("iron", (0.07, 0.065, 0.07))
    smoke = metal("smoke", (0.05, 0.04, 0.045), 0.9, 0.0)
    horn = metal("horn", (0.12, 0.09, 0.08), 0.5, 0.2)

    def place(ob, mat, loc, rot=(0, 0, 0)):
        ob.data.materials.clear()
        ob.data.materials.append(mat)
        ob.location = loc
        ob.rotation_euler = [math.radians(r) for r in rot]

    base = Vector((0, 0, 4))
    mats = {"ReaperShaft": iron, "ReaperBlade": iron, "ReaperEdge": ember, "ReaperVeins": ember}
    for pname, ob in groups["Scythe"].items():
        off = report["groups"]["Scythe"][pname]
        place(ob, mats[pname], base + Vector((-off[0], off[2], off[1])))
    x = 9
    for side, g in (("L", "WingL"), ("R", "WingR")):
        ob = groups[g]["ReaperWing" + side]
        off = report["groups"][g]["ReaperWing" + side]
        place(ob, smoke, Vector((x, 0, 2)) + Vector((-off[0], off[2], off[1])))
    off = report["groups"]["Horns"]["ReaperHorns"]
    place(groups["Horns"]["ReaperHorns"], horn, Vector((x, 0, 6.5)) + Vector((-off[0], off[2], off[1])))
    gx = 20
    place(singles["ReaperSigil"], crimson, (gx, 2, 0.5))
    singles["ReaperSigil"].scale = (4, 4, 4)
    place(singles["ReaperSpiral"], ember, (gx + 9, 2, 0.5))
    singles["ReaperSpiral"].scale = (4, 4, 4)
    place(singles["ReaperThorn"], iron, (gx + 13.5, -2, 1.5))

    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 40
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (17, -40, 22)
    cam.rotation_euler = (math.radians(62), 0, 0)
    scene.camera = cam
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 4
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(50), math.radians(20), math.radians(30))
    scene.collection.objects.link(so)
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [
        e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 900
    scene.render.filepath = os.path.join(K.RENDER_DIR, "reaper_meshes.png")
    bpy.ops.render.render(write_still=True)
    for fname, loc, rot, scale in (("reaper_scythe.png", (-30, 0, 5), (90, 0, -90), 12),
                                   ("reaper_body.png", (9, -30, 4.5), (90, 0, 0), 11),
                                   ("reaper_ground.png", (28, -18, 14), (55, 0, 0), 18)):
        cam.location = loc
        cam.rotation_euler = [math.radians(r) for r in rot]
        cam_data.ortho_scale = scale
        scene.render.resolution_x = 1200
        scene.render.resolution_y = 900
        scene.render.filepath = os.path.join(K.RENDER_DIR, fname)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
