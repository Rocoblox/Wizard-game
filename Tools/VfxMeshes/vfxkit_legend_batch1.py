"""Legendary batch 1 meshes (vault Wizard Legendary Abilities.md "Batch 1", W-069): A2 Heaven's Lance, D4 Cleaver of
Ruin, A4 Throne Hammer, D3 Infernal Frenzy. Built with vfxkit.py and the shape helpers of the Seraph / Reaper kits.
Each Legendary is exported alone: Assets/Export/VfxMeshes/VfxKit<Lance|Cleaver|Hammer|Frenzy>.fbx (+ .json: Roblox
sizes, and for multi-part pieces the offset of each part from its group origin, Roblox axes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_legend_batch1.py

Units: Blender units = studs. Axes as the Seraph kit: Roblox X = -Blender x, Roblox Y = Blender z, Roblox Z = Blender y.
Every held weapon: origin = where the right hand grips, the long axis up +Y, the blade / head facing -Z (Blender -y).
No stars, crosses or pentagrams anywhere (kids' game); demons menacing but stylised, no gore.

Heaven's Lance (Angel: white, gold, sky blue)
  LanceShaft   a slim pale-gold spear shaft (~7.5) with bands, a wrapped grip, a butt spike and a winged collar.
  LanceHead    a long leaf blade with a diamond section and two swept-back side prongs. Drawn polished white metal.
  LanceEdge    the head's edges and a spiral rune line down the shaft. Drawn Neon sky blue / white.
  LanceWingL/R a slim wing (span ~4.6): a thin arm and long narrow feathers swept back (used twice a side).
  LanceVisor   the halo as a visor ring round the head, flat (XZ), radius 1: a smooth wide band at the front, fine
               rays round the back.
  LanceSigil   the target circle, flat, radius 1: double outer ring, 8 chevrons pointing inward, zigzag bolt band,
               48 ticks, an inner ring.
Cleaver of Ruin (Demon: black iron, magma)
  CleaverHaft  a thick black-iron haft (~6.8) with spiked bands and a spiked pommel.
  CleaverHead  a huge bearded axe head (blade forward, a heavy back spike), a wedge section.
  CleaverEdge  the curved cutting edge as a band just proud of the head. Drawn Neon ember.
  CleaverVeins molten cracks on both faces of the head and up the haft. Drawn Neon ember.
  CleaverHorns huge curling ram horns (origin = the head's centre).
  CleaverWall + CleaverMagma (group Wall)  one segment of the lava wall: a jagged volcanic rock block 6 long, 12 high,
               3 thick (base at -Y), and its glowing magma seams on both faces.
Throne Hammer (Angel: silver, gold, storm blue)
  HammerHaft   a gold-banded haft (~6.4) with a wrapped grip and a pommel.
  HammerHead   a massive octagonal hammer head with flared striking faces and a short top spike. Drawn silver.
  HammerTrim   gold rims round both faces and engraved bands along the sides. Drawn Neon gold.
  HammerWingL/R armoured wings: three rows of overlapping metal plates on an arm.
  HammerHalo   a jagged storm ring (lightning zigzag), flat, radius 1.
  HammerSigil  the landing ring, flat, radius 1: a heavy outer ring, 18 wedge blocks pointing inward, a zigzag
               band, inner rings.
Infernal Frenzy (Demon: black iron, ember, crimson)
  FrenzyBlade  one curved blade (used in both hands): a wrapped grip, a hooked guard and a long blade curving forward.
  FrenzyEdge   its cutting edge. Drawn Neon ember.
  FrenzyHorns  sleek horns swept straight back (origin = the head's centre).
  FrenzyMark   the target mark shown over a marked player, flat (XZ), radius 1: a ring with three fangs pointing in.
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
from vfxkit_legend_seraph import feather, flat_blade, flat_ring, quad_solid, to_roblox  # noqa: E402

TAU = math.tau
UP = Vector((0, 0, 1))


def tri_solid(b, a, c, d, n, h, cols=(1.0, 1.0, 1.0)):
    quad_solid(b, [a + n * h, c + n * h, d + n * h], [a - n * h, c - n * h, d - n * h], list(cols))


def P(r, a, z=0.0):
    return Vector((math.cos(a) * r, math.sin(a) * r, z))


def flat_bar(b, p, q, w, h, col=0.9):
    d = q - p
    if d.length < 1e-4:
        return
    s = Vector((-d.y, d.x, 0)).normalized() * w
    up = UP * h
    quad_solid(b, [p + s + up, q + s + up, q - s + up, p - s + up], [p + s - up, q + s - up, q - s - up, p - s - up],
               [col] * 4)


def wedge_plate(b, outline_yz, thick_at, x0=0.0):
    """A plate in the y-z plane from an outline [(y, z)], thickness thick_at(y, z) (full), centred on x0."""
    top = [Vector((x0 + thick_at(y, z) / 2, y, z)) for y, z in outline_yz]
    bot = [Vector((x0 - thick_at(y, z) / 2, y, z)) for y, z in outline_yz]
    quad_solid(b, top, bot)


def band_along(b, pts, normal_fn, w, lift, col=1.0):
    """A thin flat band following a polyline, lying on a surface with normal normal_fn(p), raised by lift."""
    for p, q in zip(pts, pts[1:]):
        n = normal_fn((p + q) / 2)
        d = q - p
        if d.length < 1e-5:
            continue
        s = d.cross(n).normalized() * w
        hi = n * lift
        quad_solid(b, [p + s + hi, q + s + hi, q - s + hi, p - s + hi], [p + s, q + s, q - s, p - s], [col] * 4)


def ringed_tube(name, z0, z1, r0, bands, taper=0.0, nu=90, nr=10, wrap=None):
    """A straight pole along z from z0 to z1, radius r0, raised bands [(u, height, width)], an optional wrapped
    grip wrap = (u0, u1, turns)."""
    def c(u):
        return Vector((0, 0, z0 + (z1 - z0) * u))

    def r(u, a):
        rr = r0 * (1 - taper * u)
        for bu, bh, bw in bands:
            rr += bh * math.exp(-((u - bu) / bw) ** 2)
        if wrap and wrap[0] < u < wrap[1]:
            rr += 0.012 * math.sin((u - wrap[0]) / (wrap[1] - wrap[0]) * TAU * wrap[2] + a * TAU)
        return rr

    return K.tube(name, c, r, nu, nr, smooth=True)


# ======================================================================================================
# Heaven's Lance
# ======================================================================================================

LANCE_BOT, LANCE_TOP = -2.9, 4.6
HEAD_LEN = 2.4


def lance_shaft(name):
    pole = ringed_tube(name + "_p", LANCE_BOT, LANCE_TOP, 0.085,
                       [(0.04, 0.03, 0.012), (0.3, 0.025, 0.01), (0.5, 0.02, 0.008), (0.7, 0.025, 0.01),
                        (0.97, 0.035, 0.015)], taper=0.15, wrap=(0.32, 0.47, 9))
    b = K.Builder()
    # the butt spike
    base = Vector((0, 0, LANCE_BOT))
    tip = base + Vector((0, 0, -0.6))
    ring = [base + P(0.11, k / 6 * TAU, 0.06) for k in range(6)]
    for k in range(6):
        k2 = (k + 1) % 6
        b.f([b.v(ring[k]), b.v(tip), b.v(ring[k2])], None, [0.8, 0.5, 0.8])
        b.f([b.v(ring[k2]), b.v(base + Vector((0, 0, 0.2))), b.v(ring[k])], None, [0.9] * 3)
    # the winged collar: two small swept fins at the base of the head (left and right, Blender +-x)
    top = Vector((0, 0, LANCE_TOP))
    for side in (-1, 1):
        root = top + Vector((side * 0.08, 0, -0.05))
        d = Vector((side * 0.75, 0.0, -0.66)).normalized()
        s = Vector((0, 0, 1)).cross(d).normalized()
        n = d.cross(s).normalized()
        outline = [root, root + d * 0.25 + s * 0.12, root + d * 0.75 + s * 0.05, root + d * 0.95 - s * 0.02,
                   root + d * 0.55 - s * 0.08, root - s * 0.06]
        quad_solid(b, [p + n * 0.025 for p in outline], [p - n * 0.025 for p in outline])
    collar = b.build(name + "_c", smooth=False)
    return K.join(name, [pole, collar])


def lance_head_width(t):
    # leaf: narrow at the socket, widest at 30%, long taper to the point
    return 0.34 * (K.sinpi(min(t, 1) ** 0.62) ** 0.9) * (0.45 + 0.55 * K.smoothstep(0.0, 0.1, t)) + 0.004


def lance_head(name):
    b = K.Builder()
    m = 24
    z0 = LANCE_TOP
    left, right, mid = [], [], []
    for i in range(m + 1):
        t = i / m
        z = z0 + HEAD_LEN * t
        w = lance_head_width(t)
        left.append(Vector((w, 0, z)))
        right.append(Vector((-w, 0, z)))
        mid.append(t)
    # diamond section: a ridge down the middle on both faces (+y and -y)
    for face in (1, -1):
        for i in range(m):
            t0, t1 = i / m, (i + 1) / m
            r0 = Vector((0, face * (0.07 * (1 - t0) + 0.006), z0 + HEAD_LEN * t0))
            r1 = Vector((0, face * (0.07 * (1 - t1) + 0.006), z0 + HEAD_LEN * t1))
            b.f([b.v(left[i]), b.v(left[i + 1]), b.v(r1), b.v(r0)], None, [0.95] * 4)
            b.f([b.v(right[i]), b.v(r0), b.v(r1), b.v(right[i + 1])], None, [0.95] * 4)
    # the socket: a short tapering tube under the head
    sock = K.tube(name + "_s", lambda u: Vector((0, 0, z0 - 0.3 + 0.32 * u)),
                  lambda u, a: 0.1 + 0.03 * u, 6, 10, smooth=True)
    # two swept-back side prongs (partisan ears), in the blade's plane
    for side in (-1, 1):
        root = Vector((side * 0.12, 0, z0 + 0.12))
        d = Vector((side * 0.6, 0, -0.8)).normalized()
        s = Vector((0, 0, 1)) if side > 0 else Vector((0, 0, 1))
        outline = [root, root + Vector((side * 0.35, 0, 0.18)), root + Vector((side * 0.62, 0, 0.0)),
                   root + d * 0.75, root + Vector((side * 0.28, 0, -0.08))]
        _ = s
        quad_solid(b, [p + Vector((0, 0.03, 0)) for p in outline], [p - Vector((0, 0.03, 0)) for p in outline],
                   [1.0, 0.9, 0.8, 0.7, 0.9])
    head = b.build(name + "_h", smooth=False)
    return K.join(name, [head, sock])


def lance_edge(name):
    b = K.Builder()
    m = 24
    z0 = LANCE_TOP
    for side in (-1, 1):
        pts = []
        for i in range(m + 1):
            t = i / m
            pts.append(Vector((side * (lance_head_width(t) + 0.004), 0, z0 + HEAD_LEN * t)))
        for p, q in zip(pts, pts[1:]):
            d = (q - p).normalized()
            out = Vector((side, 0, 0))
            s = out * 0.025
            quad_solid(b, [p + s + Vector((0, 0.02, 0)), q + s + Vector((0, 0.02, 0)), q - s * 0.2 + Vector((0, 0.02, 0)),
                           p - s * 0.2 + Vector((0, 0.02, 0))],
                       [p + s - Vector((0, 0.02, 0)), q + s - Vector((0, 0.02, 0)), q - s * 0.2 - Vector((0, 0.02, 0)),
                        p - s * 0.2 - Vector((0, 0.02, 0))])
            _ = d
    # a thin centre line up both faces of the head
    for face in (1, -1):
        pts = [Vector((0, face * (0.07 * (1 - t) + 0.012), z0 + 0.1 + (HEAD_LEN - 0.3) * t)) for t in
               [i / 12 for i in range(13)]]
        band_along(b, pts, lambda p, face=face: Vector((0, face, 0)), 0.014, 0.006)
    # a spiral rune line down the shaft
    pts = []
    for i in range(160):
        u = i / 159
        z = LANCE_TOP - 0.1 - (LANCE_TOP - 0.1 - 0.9) * u
        a = u * TAU * 4.5
        r = 0.085 * (1 - 0.15 * ((z - LANCE_BOT) / (LANCE_TOP - LANCE_BOT))) + 0.012
        pts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    band_along(b, pts, lambda p: Vector((p.x, p.y, 0)).normalized(), 0.013, 0.004)
    return b.build(name, smooth=False)


def lance_wing(name, side, seed=301):
    """A slim wing: a thin arm reaching out and back, long narrow feathers swept back along it."""
    rng = random.Random(seed)
    b = K.Builder()

    def arm(u):
        return Vector((side * (0.2 + 3.4 * u), 0.2 + 0.6 * u, 0.15 + 1.7 * math.sin(math.pi * 0.7 * u) - 0.3 * u))

    n_f = 11
    for i in range(n_f):
        f = i / (n_f - 1)
        u = 0.08 + 0.92 * f
        root = arm(u)
        d = Vector((side * (0.2 + 0.7 * f), 0.3, -(0.95 - 0.55 * f))).normalized()
        s = UP.cross(d).normalized() * side
        length = 1.3 + 1.9 * f ** 1.4 + rng.uniform(-0.08, 0.08)
        feather(b, root, d, s, length, 0.2, 0.045, curve=0.06, col0=1.0, col1=0.75, notches=1, seed=seed + i)
    # small coverts along the arm
    for i in range(10):
        f = i / 9
        root = arm(0.03 + 0.9 * f) + Vector((0, -0.04, 0.08))
        d = Vector((side * 0.25, 0.25, -0.9)).normalized()
        s = UP.cross(d).normalized() * side
        feather(b, root, d, s, 0.6 - 0.2 * f, 0.17, 0.045, curve=0.04, col0=1.0, col1=0.9, notches=0,
                seed=seed + 100 + i)
    arm_tube = K.tube(name + "_a", arm, lambda u, a: 0.07 * (1 - 0.6 * u) + 0.015, 30, 7, smooth=True)
    return K.join(name, [b.build(name + "_f", smooth=False), arm_tube])


def lance_visor(name):
    b = K.Builder()
    h = 0.03
    m = 96
    for k in range(m):
        a0, a1 = k / m * TAU, (k + 1) / m * TAU
        # the front (toward -y, a = -90 deg) is a wide band, the back a thin ring
        def w(a):
            front = max(0.0, -math.sin(a))
            return 0.05 + 0.16 * front ** 2

        o0, o1 = P(1 + w(a0) * 0.3, a0), P(1 + w(a1) * 0.3, a1)
        i0, i1 = P(1 - w(a0), a0), P(1 - w(a1), a1)
        quad_solid(b, [o0 + UP * h, o1 + UP * h, i1 + UP * h, i0 + UP * h], [o0 - UP * h, o1 - UP * h, i1 - UP * h,
                                                                             i0 - UP * h])
    # fine rays round the back half
    for k in range(21):
        a = math.pi * 0.08 + math.pi * 0.84 * k / 20
        d = P(1, a)
        s = Vector((-d.y, d.x, 0))
        L = 0.22 + 0.16 * (1 - abs(k - 10) / 10)
        flat_blade(b, d * 1.04, d, s, L, 0.025, h * 0.7, 1.0, 0.6)
    return b.build(name, smooth=False)


def lance_sigil(name, seed=311):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.006
    flat_ring(b, 1.0, 0.03, h, 160)
    flat_ring(b, 0.94, 0.01, h, 160, 0.8)
    flat_ring(b, 0.62, 0.014, h, 120)
    flat_ring(b, 0.3, 0.02, h, 80)
    flat_ring(b, 0.08, 0.016, h, 40)
    # 8 chevrons pointing inward (sky marking the strike), between the outer ring and the bolt band
    for k in range(8):
        a = k / 8 * TAU + TAU / 16
        d = P(1, a)
        s = Vector((-d.y, d.x, 0))
        tip = d * 0.66
        for off in (0.0, 0.09):
            p1 = d * (0.84 + off) + s * 0.1
            p2 = d * (0.84 + off) - s * 0.1
            t = d * (0.72 + off)
            flat_bar(b, p1, t, 0.012, h)
            flat_bar(b, t, p2, 0.012, h)
        _ = tip
    # the zigzag bolt band (0.66 .. 0.86 between the chevrons)
    for k in range(8):
        a0 = k / 8 * TAU + TAU / 16 + 0.18
        a1 = (k + 1) / 8 * TAU + TAU / 16 - 0.18
        n = 6
        pts = []
        for i in range(n + 1):
            t = i / n
            pts.append(P(0.7 if i % 2 == 0 else 0.82, a0 + (a1 - a0) * t))
        for p, q in zip(pts, pts[1:]):
            flat_bar(b, p, q, 0.009, h, 0.85)
    # 48 ticks on the inner ring
    for k in range(48):
        a = k / 48 * TAU
        d = P(1, a)
        L = 0.07 if k % 4 == 0 else 0.035
        flat_bar(b, d * 0.6, d * (0.6 - L), 0.006, h, 0.8)
    # three thin curved arcs in the middle, turning
    for k in range(3):
        a0 = k / 3 * TAU
        pts = [P(0.2, a0 + 1.4 * t / 10) for t in range(11)]
        for p, q in zip(pts, pts[1:]):
            flat_bar(b, p, q, 0.012, h)
    _ = rng
    return b.build(name, smooth=False)


# ======================================================================================================
# Cleaver of Ruin
# ======================================================================================================

HAFT_BOT, HAFT_TOP = -2.2, 4.6
AXE_Z0, AXE_Z1 = 2.7, 5.2  # the head's height span on the haft


def cleaver_haft(name):
    pole = ringed_tube(name + "_p", HAFT_BOT, HAFT_TOP, 0.15,
                       [(0.05, 0.05, 0.015), (0.42, 0.045, 0.012), (0.62, 0.04, 0.01), (0.99, 0.06, 0.02)],
                       taper=0.1, wrap=(0.12, 0.36, 12))
    b = K.Builder()
    # spiked pommel
    base = Vector((0, 0, HAFT_BOT))
    for k in range(5):
        a = k / 5 * TAU
        d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, -0.8)).normalized()
        root = base + Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.05))
        tube = K.tube(name + "_s%d" % k, lambda u, root=root, d=d: root + d * 0.45 * u,
                      lambda u, a2: 0.07 * (1 - u) + 0.004, 4, 5, smooth=False)
        b_obj = tube
        if k == 0:
            spikes = [b_obj]
        else:
            spikes.append(b_obj)
    cap = K.tube(name + "_cap", lambda u: base + Vector((0, 0, -0.2 + 0.3 * u)),
                 lambda u, a: 0.2 * math.sin(math.pi * (0.25 + 0.6 * u)), 6, 10, smooth=True)
    # spikes on the bands
    band_spikes = []
    for bu in (0.42, 0.62):
        z = HAFT_BOT + (HAFT_TOP - HAFT_BOT) * bu
        for k in range(4):
            a = k / 4 * TAU + 0.4
            root = Vector((math.cos(a) * 0.17, math.sin(a) * 0.17, z))
            d = Vector((math.cos(a), math.sin(a), 0.25)).normalized()
            band_spikes.append(K.tube(name + "_b%d%d" % (int(bu * 100), k),
                                      lambda u, root=root, d=d: root + d * 0.2 * u,
                                      lambda u, a2: 0.045 * (1 - u) + 0.003, 3, 5, smooth=False))
    _ = b
    return K.join(name, [pole, cap] + spikes + band_spikes)


def axe_outline():
    """The head's outline in Blender (y, z): the blade reaches forward (-y), bearded (the lower point hangs low),
    the edge a big convex curve; the back a heavy hooked spike (+y)."""
    pts = []
    # top of the blade from the haft out to the upper horn of the edge
    for i in range(8):
        t = i / 7
        pts.append((-0.15 - 2.6 * t, AXE_Z1 - 0.1 + 0.55 * t ** 2))
    # the edge: a convex arc from the upper horn down to the beard
    for i in range(1, 17):
        t = i / 16
        a = math.pi * (0.62 - 1.05 * t)
        pts.append((-2.6 - 0.75 * math.cos(a) * 1.1 + 0.25, 3.95 + 1.75 * math.sin(a)))
    # the beard sweeps back up to the haft
    for i in range(1, 9):
        t = i / 8
        pts.append((-2.25 + 2.1 * t, AXE_Z0 - 0.75 + 1.0 * t ** 0.6 - 0.05 * math.sin(t * math.pi)))
    # the back spike
    pts += [(0.15, AXE_Z0 + 0.35), (0.7, AXE_Z0 + 0.55), (1.55, AXE_Z0 + 0.95), (0.75, AXE_Z0 + 1.35),
            (0.15, AXE_Z1 - 0.25)]
    return pts


def axe_thick(y, z):
    # thick at the haft, a wedge to a thin edge
    if y > 0:
        return 0.34 * (1 - 0.55 * min(y / 1.55, 1)) + 0.04
    return 0.4 * (1 - min(-y / 3.2, 1)) ** 1.1 + 0.05


def cleaver_head(name):
    b = K.Builder()
    wedge_plate(b, axe_outline(), axe_thick)
    # a socket round the haft and a few rivets
    sock = K.tube(name + "_s", lambda u: Vector((0, 0, AXE_Z0 - 0.1 + (AXE_Z1 - AXE_Z0 + 0.2) * u)),
                  lambda u, a: 0.24 + 0.03 * math.cos(u * TAU * 2), 10, 10, smooth=True)
    head = b.build(name + "_h", smooth=False)
    return K.join(name, [head, sock])


def cleaver_edge(name):
    b = K.Builder()
    out = axe_outline()
    edge = out[7:25]
    pts = [Vector((0, y, z)) for y, z in edge]
    for p, q in zip(pts, pts[1:]):
        d = q - p
        side = Vector((1, 0, 0)).cross(d).normalized()  # outward-ish in the y-z plane
        if side.y > 0:
            side = -side
        w = 0.1
        quad_solid(b, [p + Vector((0.05, 0, 0)), q + Vector((0.05, 0, 0)), q + side * w + Vector((0.02, 0, 0)),
                       p + side * w + Vector((0.02, 0, 0))],
                   [p - Vector((0.05, 0, 0)), q - Vector((0.05, 0, 0)), q + side * w - Vector((0.02, 0, 0)),
                    p + side * w - Vector((0.02, 0, 0))])
    return b.build(name, smooth=False)


def cleaver_veins(name, seed=321):
    rng = random.Random(seed)
    b = K.Builder()
    # jagged cracks on both faces of the head, from the haft out toward the edge
    for face in (1, -1):
        for line in range(5):
            y, z = -0.3, AXE_Z0 + 0.3 + rng.uniform(0, AXE_Z1 - AXE_Z0 - 0.6)
            pts = []
            while y > -2.4:
                x = face * (axe_thick(y, z) / 2 + 0.006)
                pts.append(Vector((x, y, z)))
                y -= rng.uniform(0.15, 0.3)
                z += rng.uniform(-0.22, 0.22)
                z = min(max(z, AXE_Z0 - 0.4), AXE_Z1 + 0.2)
            band_along(b, pts, lambda p, face=face: Vector((face, 0, 0)), 0.02 + 0.01 * rng.random(), 0.006)
    # cracks winding up the haft
    for line in range(3):
        a = line / 3 * TAU
        u = 0.4
        pts = []
        while u < 0.98:
            z = HAFT_BOT + (HAFT_TOP - HAFT_BOT) * u
            r = 0.15 * (1 - 0.1 * u) + 0.012
            pts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
            u += rng.uniform(0.02, 0.045)
            a += rng.uniform(-0.5, 0.7)
        band_along(b, pts, lambda p: Vector((p.x, p.y, 0)).normalized(), 0.02, 0.004)
    return b.build(name, smooth=False)


def cleaver_horns(name):
    parts = []
    for side in (-1, 1):
        def hc(u, side=side):
            # out of the temples, back and round in a ram's curl, the tip coming forward beside the cheek
            a = u * TAU * 0.92
            r = 0.75 * (1 - 0.45 * u)
            x = side * (0.42 + 0.35 * u)
            y = 0.25 + r * math.sin(a) * 0.9
            z = 0.25 + r * math.cos(a) * 0.9 - 0.2 * u
            return Vector((x, y, z))

        def hr(u, a):
            ridge = 0.018 * max(0.0, math.sin(u * TAU * 14))
            return 0.2 * (1 - u) ** 0.8 + 0.02 + ridge

        parts.append(K.tube(name + "_%d" % side, hc, hr, 60, 10, smooth=True))
    return K.join(name, parts)


WALL_L, WALL_H, WALL_T = 6.0, 12.0, 3.0


def wall_outline(z, rng_vals):
    """The rock's footprint at height z: a rough rounded box, narrowing toward the top."""
    k = z / WALL_H
    hx = WALL_L / 2 * (1 - 0.05 * k)
    hy = WALL_T / 2 * (1 - 0.55 * k ** 1.5)
    pts = []
    n = len(rng_vals)
    for i in range(n):
        a = i / n * TAU
        cx, cy = math.cos(a), math.sin(a)
        # superellipse (boxy)
        sx = math.copysign(abs(cx) ** 0.35, cx)
        sy = math.copysign(abs(cy) ** 0.35, cy)
        jit = 1 + rng_vals[i] * 0.09
        pts.append(Vector((sx * hx * jit, sy * hy * jit, z)))
    return pts


def cleaver_wall(name, seed=331):
    rng = random.Random(seed)
    b = K.Builder()
    n = 24
    levels = 9
    rings = []
    for li in range(levels):
        z = WALL_H * (li / (levels - 1)) ** 0.9
        vals = [rng.uniform(-1, 1) for _ in range(n)]
        ring = wall_outline(z if li < levels - 1 else WALL_H * 0.92, vals)
        rings.append([b.v(p) for p in ring])
    for li in range(levels - 1):
        for i in range(n):
            i2 = (i + 1) % n
            c = 0.7 + 0.3 * rng.random()
            b.f([rings[li][i], rings[li][i2], rings[li + 1][i2], rings[li + 1][i]], None, [c] * 4)
    # bottom cap
    c0 = b.v(Vector((0, 0, 0)))
    for i in range(n):
        b.f([rings[0][(i + 1) % n], rings[0][i], c0], None, [0.5] * 3)
    # a jagged top: 5 peaks along the length
    top = rings[-1]
    centre = b.v(Vector((0, 0, WALL_H * 0.92)))
    peaks = []
    for k in range(5):
        x = -WALL_L / 2 * 0.8 + WALL_L * 0.8 * k / 4
        peaks.append(b.v(Vector((x + rng.uniform(-0.3, 0.3), rng.uniform(-0.2, 0.2), WALL_H + rng.uniform(0, 1.4)))))
    for i in range(n):
        i2 = (i + 1) % n
        p = b.verts[top[i]]
        # the nearest peak
        best = min(peaks, key=lambda pk: abs(b.verts[pk].x - p.x))
        b.f([top[i], top[i2], best], None, [0.6] * 3)
    for k in range(4):
        b.f([peaks[k], peaks[k + 1], centre], None, [0.6] * 3)
        b.f([peaks[k + 1], peaks[k], centre], None, [0.6] * 3)
    return b.build(name, smooth=False)


def cleaver_magma(name, seed=341):
    """Glowing seams down both faces of the wall segment (same frame as CleaverWall: base at z = 0)."""
    rng = random.Random(seed)
    b = K.Builder()
    for face in (1, -1):
        for line in range(4):
            x = -WALL_L / 2 + 0.7 + (WALL_L - 1.4) * (line + rng.uniform(0.1, 0.9)) / 4
            z = WALL_H * rng.uniform(0.75, 0.95)
            pts = []
            while z > 0.2:
                k = z / WALL_H
                y = face * (WALL_T / 2 * (1 - 0.55 * k ** 1.5) * 1.02 + 0.05)
                pts.append(Vector((x, y, z)))
                z -= rng.uniform(0.6, 1.1)
                x += rng.uniform(-0.45, 0.45)
                x = max(-WALL_L / 2 + 0.4, min(WALL_L / 2 - 0.4, x))
            band_along(b, pts, lambda p, face=face: Vector((0, face, 0)), 0.09 + 0.05 * rng.random(), 0.02)
            # a branch
            if len(pts) > 3:
                p0 = pts[len(pts) // 2]
                br = [p0, p0 + Vector((rng.uniform(-1, 1), 0, -rng.uniform(0.6, 1.2)))]
                br[1].y = p0.y
                band_along(b, br, lambda p, face=face: Vector((0, face, 0)), 0.06, 0.02)
    # a glowing seam along the base on both faces
    for face in (1, -1):
        pts = [Vector((-WALL_L / 2 + WALL_L * t / 10, face * (WALL_T / 2 * 1.02 + 0.05), 0.25 + 0.15 * math.sin(t * 2.1)))
               for t in range(11)]
        band_along(b, pts, lambda p, face=face: Vector((0, face, 0)), 0.12, 0.02)
    return b.build(name, smooth=False)


# ======================================================================================================
# Throne Hammer
# ======================================================================================================

HAM_BOT, HAM_TOP = -1.6, 4.3
HEAD_Z = 4.95  # the centre of the hammer head
HEAD_HALF = 1.55  # half its length along y
FACE_R = 0.78


def octagon(r, y, rot=math.pi / 8):
    return [Vector((math.cos(rot + k / 8 * TAU) * r, y, HEAD_Z + math.sin(rot + k / 8 * TAU) * r)) for k in range(8)]


def hammer_haft(name):
    pole = ringed_tube(name + "_p", HAM_BOT, HAM_TOP + 0.3, 0.12,
                       [(0.03, 0.05, 0.015), (0.4, 0.03, 0.01), (0.55, 0.03, 0.01), (0.97, 0.05, 0.02)],
                       taper=0.05, wrap=(0.05, 0.38, 11))
    cap = K.tube(name + "_cap", lambda u: Vector((0, 0, HAM_BOT - 0.35 + 0.4 * u)),
                 lambda u, a: 0.22 * K.sinpi(0.15 + 0.7 * u), 8, 8, smooth=False)
    return K.join(name, [pole, cap])


def hammer_head(name):
    b = K.Builder()
    # the body: octagonal, slightly narrower in the middle, flaring out to the striking faces
    sections = [(-HEAD_HALF, FACE_R), (-HEAD_HALF + 0.18, FACE_R * 0.98), (-HEAD_HALF + 0.3, FACE_R * 0.84),
                (-0.5, FACE_R * 0.7), (0, FACE_R * 0.74), (0.5, FACE_R * 0.7), (HEAD_HALF - 0.3, FACE_R * 0.84),
                (HEAD_HALF - 0.18, FACE_R * 0.98), (HEAD_HALF, FACE_R)]
    rings = [[b.v(p) for p in octagon(r, y)] for y, r in sections]
    for i in range(len(rings) - 1):
        for k in range(8):
            k2 = (k + 1) % 8
            b.f([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]], None, [0.9] * 4)
    for ring, y in ((rings[0], -HEAD_HALF), (rings[-1], HEAD_HALF)):
        c = b.v(Vector((0, y * 1.02, HEAD_Z)))
        for k in range(8):
            b.f([ring[k], ring[(k + 1) % 8], c], None, [1.0] * 3)
    head = b.build(name + "_h", smooth=False)
    # a short faceted spike on top
    spike = K.tube(name + "_s", lambda u: Vector((0, 0, HEAD_Z + FACE_R * 0.65 + 0.9 * u)),
                   lambda u, a: 0.24 * (1 - u) ** 1.2 + 0.01, 8, 6, smooth=False)
    return K.join(name, [head, spike])


def hammer_trim(name):
    b = K.Builder()
    # rims round both striking faces
    for y in (-HEAD_HALF + 0.09, HEAD_HALF - 0.09):
        o = octagon(FACE_R * 1.03, y)
        i = octagon(FACE_R * 0.86, y)
        sgn = 1 if y > 0 else -1
        for k in range(8):
            k2 = (k + 1) % 8
            quad_solid(b, [o[k] + Vector((0, 0.07, 0)), o[k2] + Vector((0, 0.07, 0)), i[k2] + Vector((0, 0.07, 0)),
                           i[k] + Vector((0, 0.07, 0))],
                       [o[k] - Vector((0, 0.07, 0)), o[k2] - Vector((0, 0.07, 0)), i[k2] - Vector((0, 0.07, 0)),
                        i[k] - Vector((0, 0.07, 0))])
        # a ring of small studs on the face
        for k in range(8):
            a = math.pi / 8 + k / 8 * TAU
            p = Vector((math.cos(a) * FACE_R * 0.55, y + sgn * 0.1, HEAD_Z + math.sin(a) * FACE_R * 0.55))
            quad_solid(b, [p + Vector((0.05, 0, 0.05)), p + Vector((-0.05, 0, 0.05)), p + Vector((-0.05, 0, -0.05)),
                           p + Vector((0.05, 0, -0.05))],
                       [p + Vector((0.05, -sgn * 0.08, 0.05)), p + Vector((-0.05, -sgn * 0.08, 0.05)),
                        p + Vector((-0.05, -sgn * 0.08, -0.05)), p + Vector((0.05, -sgn * 0.08, -0.05))])
    # engraved bands along the sides (on the left and right octagon faces), a zigzag of storm light
    for side in (-1, 1):
        x = side * FACE_R * 0.72 * math.cos(math.pi / 8) + side * 0.01
        pts = []
        for k in range(13):
            t = k / 12
            pts.append(Vector((x, -0.95 + 1.9 * t, HEAD_Z + (0.18 if k % 2 == 0 else -0.18))))
        band_along(b, pts, lambda p, side=side: Vector((side, 0, 0)), 0.035, 0.012)
    return b.build(name, smooth=False)


def hammer_wing(name, side, seed=351):
    """Armoured wings: an arm and three rows of overlapping metal plates, long feather-shaped blades."""
    rng = random.Random(seed)
    b = K.Builder()

    def arm(u):
        return Vector((side * (0.3 + 3.1 * u), 0.3 * u, 0.3 + 2.2 * math.sin(math.pi * 0.62 * u) - 0.3 * u * u))

    rows = ((10, 0.05, 1.0, 1.0, 0.36, 0.95), (9, 0.0, 0.8, 2.1, 0.42, 0.85), (6, 0.7, 1.0, 3.0, 0.4, 0.75))
    for ri, (count, u0, u1, L, wdt, col) in enumerate(rows):
        for i in range(count):
            f = i / max(count - 1, 1)
            u = u0 + (u1 - u0) * f
            root = arm(u) + Vector((0, 0.04 * ri, 0))
            if ri == 2:
                d = Vector((side * (0.4 + 0.6 * f), 0.1, -(1 - 0.85 * f))).normalized()
            else:
                d = Vector((side * 0.25 * f, 0.08, -1)).normalized()
            s = Vector((0, 1, 0)).cross(d).normalized() * side
            n = d.cross(s).normalized()
            length = L + rng.uniform(-0.08, 0.08)
            # an angular plate: square root, straight sides, a chisel tip, a raised spine
            outline = [root + s * wdt * 0.5, root + d * length * 0.8 + s * wdt * 0.5, root + d * length,
                       root + d * length * 0.8 - s * wdt * 0.5, root - s * wdt * 0.5]
            quad_solid(b, [p + n * 0.035 for p in outline], [p - n * 0.035 for p in outline],
                       [col, col * 0.85, col * 0.7, col * 0.85, col])
            quad_solid(b, [root + n * 0.06 + s * 0.03, root + d * length * 0.85 + n * 0.06, root + n * 0.06 - s * 0.03],
                       [root + s * 0.03, root + d * length * 0.85, root - s * 0.03], [1.0] * 3)
    arm_tube = K.tube(name + "_a", arm, lambda u, a: 0.16 * (1 - 0.55 * u) + 0.03, 30, 8, smooth=True)
    return K.join(name, [b.build(name + "_p", smooth=False), arm_tube])


def hammer_halo(name, seed=361):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.04
    # a jagged lightning ring: zigzag between two radii
    m = 40
    pts = [P(1.0 + (0.09 if k % 2 == 0 else -0.09) + rng.uniform(-0.03, 0.03), k / m * TAU) for k in range(m)]
    pts.append(pts[0])
    for p, q in zip(pts, pts[1:]):
        flat_bar(b, p, q, 0.035, h)
    # a thin steady ring inside it
    flat_ring(b, 0.86, 0.03, h * 0.8, 96)
    # a few bolts sparking off outward
    for k in range(6):
        a = k / 6 * TAU + rng.uniform(-0.2, 0.2)
        p0 = P(1.05, a)
        p1 = P(1.22, a + 0.06)
        p2 = P(1.3, a - 0.03)
        flat_bar(b, p0, p1, 0.022, h)
        flat_bar(b, p1, p2, 0.016, h)
    return b.build(name, smooth=False)


def hammer_sigil(name):
    b = K.Builder()
    h = 0.006
    flat_ring(b, 1.0, 0.045, h, 160)
    flat_ring(b, 0.93, 0.012, h, 160, 0.8)
    flat_ring(b, 0.58, 0.02, h, 120)
    flat_ring(b, 0.5, 0.008, h, 120, 0.8)
    flat_ring(b, 0.18, 0.02, h, 64)
    # 18 wedge blocks pointing inward
    for k in range(18):
        a = k / 18 * TAU
        da = TAU / 18
        p1, p2 = P(0.91, a - da * 0.22), P(0.91, a + da * 0.22)
        p3, p4 = P(0.78, a + da * 0.12), P(0.78, a - da * 0.12)
        quad_solid(b, [p1 + UP * h, p2 + UP * h, p3 + UP * h, p4 + UP * h], [p1 - UP * h, p2 - UP * h, p3 - UP * h,
                                                                             p4 - UP * h], [1.0, 1.0, 0.7, 0.7])
    # a zigzag band (storm) between the wedges and the inner ring
    m = 54
    pts = [P(0.64 if k % 2 == 0 else 0.73, k / m * TAU) for k in range(m + 1)]
    for p, q in zip(pts, pts[1:]):
        flat_bar(b, p, q, 0.008, h, 0.85)
    # 9 short spokes from the inner ring toward the centre (odd count: no cross)
    for k in range(9):
        a = k / 9 * TAU
        d = P(1, a)
        flat_bar(b, d * 0.48, d * 0.24, 0.01, h, 0.7)
    return b.build(name, smooth=False)


# ======================================================================================================
# Infernal Frenzy
# ======================================================================================================

def frenzy_spine(t):
    """The blade's back line from the guard (t = 0) to the tip (t = 1) in Blender (y, z): up, then curving forward
    (-y) and a little down at the tip."""
    z = 0.62 + 2.5 * math.sin(t * math.pi * 0.5) - 0.25 * t ** 3
    y = -0.15 - 1.35 * t ** 2.1
    return y, z


def frenzy_width(t):
    return 0.32 * (1 - t) ** 0.55 * (0.55 + 0.45 * K.smoothstep(0.0, 0.15, t)) + 0.012


def frenzy_outline():
    pts_back, pts_edge = [], []
    m = 22
    for i in range(m + 1):
        t = i / m
        y0, z0 = frenzy_spine(t)
        y1, z1 = frenzy_spine(min(t + 1e-3, 1))
        dy, dz = y1 - y0, z1 - z0
        ln = math.hypot(dy, dz) or 1
        ny, nz = -dz / ln, dy / ln  # perpendicular toward the inside of the curve (forward / down)
        w = frenzy_width(t)
        pts_back.append((y0, z0))
        pts_edge.append((y0 + ny * w, z0 + nz * w))
    return pts_back, pts_edge


def frenzy_blade(name):
    b = K.Builder()
    back, edge = frenzy_outline()
    outline = back + edge[::-1]

    def thick(y, z):
        return 0.09

    wedge_plate(b, outline, thick)
    # the hooked guard
    g = [(0.25, 0.45), (0.38, 0.7), (0.2, 0.62), (-0.35, 0.62), (-0.55, 0.42), (-0.3, 0.52), (0.1, 0.5)]
    wedge_plate(b, g, lambda y, z: 0.16)
    blade = b.build(name + "_b", smooth=False)
    grip = ringed_tube(name + "_g", -0.55, 0.5, 0.07, [(0.0, 0.04, 0.05), (1.0, 0.03, 0.05)], wrap=(0.1, 0.9, 7),
                       nu=30, nr=8)
    pommel = K.tube(name + "_p", lambda u: Vector((0, 0.05 * u, -0.6 - 0.25 * u)),
                    lambda u, a: 0.09 * (1 - u) + 0.01, 5, 6, smooth=False)
    return K.join(name, [blade, grip, pommel])


def frenzy_edge(name):
    b = K.Builder()
    back, edge = frenzy_outline()
    pts = [Vector((0, y, z)) for y, z in edge]
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        d = q - p
        side = Vector((1, 0, 0)).cross(d).normalized()
        w = 0.045
        quad_solid(b, [p + Vector((0.035, 0, 0)), q + Vector((0.035, 0, 0)), q + side * w, p + side * w],
                   [p - Vector((0.035, 0, 0)), q - Vector((0.035, 0, 0)), q + side * w, p + side * w])
    _ = back
    return b.build(name, smooth=False)


def frenzy_horns(name):
    parts = []
    for side in (-1, 1):
        def hc(u, side=side):
            # from above the brow, swept straight back and a little up, slim and sharp
            return Vector((side * (0.32 + 0.22 * u), 0.05 + 1.6 * u, 0.5 + 0.55 * u - 0.15 * u * u))

        parts.append(K.tube(name + "_%d" % side, hc, lambda u, a: 0.12 * (1 - u) ** 1.1 + 0.008, 28, 8,
                            smooth=True))
    return K.join(name, parts)


def frenzy_mark(name):
    b = K.Builder()
    h = 0.02
    flat_ring(b, 1.0, 0.09, h, 64)
    flat_ring(b, 0.78, 0.03, h, 64, 0.8)
    # three fangs pointing in
    for k in range(3):
        a = k / 3 * TAU + math.pi / 2
        d = P(1, a)
        s = Vector((-d.y, d.x, 0))
        tri_solid(b, d * 0.95 + s * 0.16, d * 0.35, d * 0.95 - s * 0.16, UP, h, (1.0, 0.6, 1.0))
    return b.build(name, smooth=False)


# ======================================================================================================
# export + previews
# ======================================================================================================

def export_kit(kit, groups, singles):
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); offsets already in Roblox axes",
              "meshes": {}, "groups": {}}
    objs = []
    for gname, parts in groups.items():
        report["groups"][gname] = {}
        for pname, ob in parts.items():
            size, c = K.centre(ob)
            report["meshes"][pname] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
                                       "tris": sum(len(p.vertices) - 2 for p in ob.data.polygons)}
            report["groups"][gname][pname] = to_roblox(c)
            objs.append(ob)
    for name, ob in singles.items():
        size, _c = K.centre(ob)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
                                  "tris": sum(len(p.vertices) - 2 for p in ob.data.polygons)}
        objs.append(ob)
    for name, m in report["meshes"].items():
        print("[%s] %-14s tris %5d size %s" % (kit, name, m["tris"], m["size"]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKit%s.fbx" % kit), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKit%s.json" % kit), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    return report


def make_mats():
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

    def metal(name, color, rough=0.35, metallic=0.9):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (*color, 1)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = rough
        return m

    return {
        "gold": metal("gold", (0.9, 0.7, 0.3)),
        "white": metal("white", (0.92, 0.92, 0.95), 0.2, 0.6),
        "silver": metal("silver", (0.75, 0.76, 0.8), 0.25),
        "iron": metal("iron", (0.07, 0.065, 0.07), 0.45),
        "rock": metal("rock", (0.06, 0.05, 0.05), 0.9, 0.0),
        "horn": metal("horn", (0.14, 0.1, 0.08), 0.5, 0.2),
        "sky": emit("sky", (0.55, 0.85, 1.0), 6),
        "goldglow": emit("goldglow", (1.0, 0.78, 0.35), 6),
        "ember": emit("ember", (1.0, 0.32, 0.08), 8),
        "crimson": emit("crimson", (0.85, 0.06, 0.05), 6),
        "magma": emit("magma", (1.0, 0.4, 0.05), 10),
    }


def place(ob, mat, loc, rot=(0, 0, 0), scale=1.0):
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    ob.location = loc
    ob.rotation_euler = [math.radians(r) for r in rot]
    ob.scale = (scale, scale, scale)


def render(path, loc, rot, ortho, res=(1400, 900)):
    scene = bpy.context.scene
    cam = scene.camera
    cam.location = loc
    cam.rotation_euler = [math.radians(r) for r in rot]
    cam.data.ortho_scale = ortho
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = os.path.join(K.RENDER_DIR, path)
    bpy.ops.render.render(write_still=True)


def setup_scene():
    scene = bpy.context.scene
    world = bpy.data.worlds.new("w")
    world.color = (0.03, 0.03, 0.035)
    scene.world = world
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 4
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(50), math.radians(20), math.radians(30))
    scene.collection.objects.link(so)
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [
        e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"


def hide_all():
    for ob in bpy.context.scene.objects:
        if ob.type == "MESH":
            ob.hide_render = True


def show(objs):
    for ob in objs:
        ob.hide_render = False


def assemble(group, report_groups, mats, base):
    """Put a group's parts back at their offsets around `base` (Blender axes)."""
    for pname, (ob, mat) in group.items():
        off = report_groups[pname]
        place(ob, mat, base + Vector((-off[0], off[2], off[1])))


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    setup_scene()
    mats = make_mats()

    kits = {}
    # Heaven's Lance
    g = {"Spear": {"LanceShaft": lance_shaft("LanceShaft"), "LanceHead": lance_head("LanceHead"),
                   "LanceEdge": lance_edge("LanceEdge")},
         "WingL": {"LanceWingL": lance_wing("LanceWingL", 1)}, "WingR": {"LanceWingR": lance_wing("LanceWingR", -1)}}
    s = {"LanceVisor": lance_visor("LanceVisor"), "LanceSigil": lance_sigil("LanceSigil")}
    kits["Lance"] = (g, s, export_kit("Lance", g, s))
    # Cleaver of Ruin
    g = {"Axe": {"CleaverHaft": cleaver_haft("CleaverHaft"), "CleaverHead": cleaver_head("CleaverHead"),
                 "CleaverEdge": cleaver_edge("CleaverEdge"), "CleaverVeins": cleaver_veins("CleaverVeins")},
         "Horns": {"CleaverHorns": cleaver_horns("CleaverHorns")},
         "Wall": {"CleaverWall": cleaver_wall("CleaverWall"), "CleaverMagma": cleaver_magma("CleaverMagma")}}
    kits["Cleaver"] = (g, {}, export_kit("Cleaver", g, {}))
    # Throne Hammer
    g = {"Hammer": {"HammerHaft": hammer_haft("HammerHaft"), "HammerHead": hammer_head("HammerHead"),
                    "HammerTrim": hammer_trim("HammerTrim")},
         "WingL": {"HammerWingL": hammer_wing("HammerWingL", 1)},
         "WingR": {"HammerWingR": hammer_wing("HammerWingR", -1)}}
    s = {"HammerHalo": hammer_halo("HammerHalo"), "HammerSigil": hammer_sigil("HammerSigil")}
    kits["Hammer"] = (g, s, export_kit("Hammer", g, s))
    # Infernal Frenzy
    g = {"Blade": {"FrenzyBlade": frenzy_blade("FrenzyBlade"), "FrenzyEdge": frenzy_edge("FrenzyEdge")},
         "Horns": {"FrenzyHorns": frenzy_horns("FrenzyHorns")}}
    s = {"FrenzyMark": frenzy_mark("FrenzyMark")}
    kits["Frenzy"] = (g, s, export_kit("Frenzy", g, s))

    # previews: each weapon side-on, the body pieces, the ground pieces
    M = mats
    g, s, rep = kits["Lance"]
    hide_all()
    assemble({"LanceShaft": (g["Spear"]["LanceShaft"], M["gold"]), "LanceHead": (g["Spear"]["LanceHead"], M["white"]),
              "LanceEdge": (g["Spear"]["LanceEdge"], M["sky"])}, rep["groups"]["Spear"], M, Vector((0, 0, 0)))
    assemble({"LanceWingL": (g["WingL"]["LanceWingL"], M["white"])}, rep["groups"]["WingL"], M, Vector((7, 0, 1)))
    assemble({"LanceWingR": (g["WingR"]["LanceWingR"], M["white"])}, rep["groups"]["WingR"], M, Vector((7, 0, 1)))
    place(s["LanceVisor"], M["goldglow"], (7, 0, 4), (20, 0, 0))
    place(s["LanceSigil"], M["sky"], (16, 2, 0), scale=4)
    show(list(g["Spear"].values()) + [g["WingL"]["LanceWingL"], g["WingR"]["LanceWingR"], s["LanceVisor"],
                                      s["LanceSigil"]])
    render("lance_meshes.png", (8, -40, 14), (72, 0, 0), 26)

    g, s, rep = kits["Cleaver"]
    hide_all()
    assemble({"CleaverHaft": (g["Axe"]["CleaverHaft"], M["iron"]), "CleaverHead": (g["Axe"]["CleaverHead"], M["iron"]),
              "CleaverEdge": (g["Axe"]["CleaverEdge"], M["ember"]),
              "CleaverVeins": (g["Axe"]["CleaverVeins"], M["ember"])}, rep["groups"]["Axe"], M, Vector((0, 0, 0)))
    assemble({"CleaverHorns": (g["Horns"]["CleaverHorns"], M["horn"])}, rep["groups"]["Horns"], M, Vector((0, 8, 4)))
    assemble({"CleaverWall": (g["Wall"]["CleaverWall"], M["rock"]),
              "CleaverMagma": (g["Wall"]["CleaverMagma"], M["magma"])}, rep["groups"]["Wall"], M,
             Vector((0, 20, -6)))
    show(list(g["Axe"].values()) + list(g["Horns"].values()) + list(g["Wall"].values()))
    render("cleaver_axe.png", (30, 0, 2), (90, 0, 90), 10)
    render("cleaver_horns.png", (0, -10, 4.5), (90, 0, 0), 4)
    render("cleaver_wall.png", (14, -10, 1), (80, 0, 55), 18)

    g, s, rep = kits["Hammer"]
    hide_all()
    assemble({"HammerHaft": (g["Hammer"]["HammerHaft"], M["gold"]),
              "HammerHead": (g["Hammer"]["HammerHead"], M["silver"]),
              "HammerTrim": (g["Hammer"]["HammerTrim"], M["goldglow"])}, rep["groups"]["Hammer"], M, Vector((0, 0, 0)))
    assemble({"HammerWingL": (g["WingL"]["HammerWingL"], M["silver"])}, rep["groups"]["WingL"], M, Vector((8, 0, 0)))
    assemble({"HammerWingR": (g["WingR"]["HammerWingR"], M["silver"])}, rep["groups"]["WingR"], M, Vector((8, 0, 0)))
    place(s["HammerHalo"], M["sky"], (8, 0, 3.5), (15, 0, 0))
    place(s["HammerSigil"], M["goldglow"], (18, 2, -1), scale=4)
    show(list(g["Hammer"].values()) + [g["WingL"]["HammerWingL"], g["WingR"]["HammerWingR"], s["HammerHalo"],
                                       s["HammerSigil"]])
    render("hammer_meshes.png", (9, -40, 12), (75, 0, 0), 28)

    g, s, rep = kits["Frenzy"]
    hide_all()
    assemble({"FrenzyBlade": (g["Blade"]["FrenzyBlade"], M["iron"]), "FrenzyEdge": (g["Blade"]["FrenzyEdge"],
                                                                                    M["ember"])},
             rep["groups"]["Blade"], M, Vector((0, 0, 0)))
    assemble({"FrenzyHorns": (g["Horns"]["FrenzyHorns"], M["horn"])}, rep["groups"]["Horns"], M, Vector((0, 4, 1)))
    place(s["FrenzyMark"], M["crimson"], (0, 8, 1.5), (90, 0, 90))
    show(list(g["Blade"].values()) + [g["Horns"]["FrenzyHorns"], s["FrenzyMark"]])
    render("frenzy_meshes.png", (14, 4, 1.5), (90, 0, 90), 12)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitBatch1.blend"))


if __name__ == "__main__":
    main()
