"""Legendary batch 2 meshes (vault Wizard Legendary Abilities.md "Batch 2", W-070): D2 Chains of the Abyss, A3
Dawnbreaker, D5 Brimstone Trident, A6 Choir of Blades. Same helpers and conventions as vfxkit_legend_batch1.py.
Each Legendary is exported alone: Assets/Export/VfxMeshes/VfxKit<Chains|Dawn|Trident|Choir>.fbx (+ .json: Roblox
sizes, group offsets, and for the bow the string's end points, Roblox axes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_legend_batch2.py

Units: Blender units = studs. Axes: Roblox X = -Blender x, Roblox Y = Blender z, Roblox Z = Blender y.
Held weapons: origin = the right-hand grip, long axis +Y, head toward -Z. Flat pieces lie in Blender xy (Roblox XZ).
No stars, crosses or pentagrams anywhere (kids' game); demons menacing but stylised, no gore.

Chains of the Abyss (Demon: black iron, crimson cracks)
  ChainsSigil   the warning circle, flat, radius 1: jagged cracks out from the centre, a ring of jagged runes.
  ChainsHorns   short thick horns curving up and forward (origin = the head's centre).
  ChainsShackle a heavy spiked iron cuff, flat ring round Blender z, radius 1 (wrists, and round bound victims).
  ChainsBarb    the barbed iron head on the end of each chain that bursts out of the ground (long axis +Y).
  (the chain itself uses the kit's ChainLink)
Dawnbreaker (Angel: white, gold, dawn orange)
  DawnBow       a tall recurve bow of white-gold (~7), riser at the grip.  DawnEdge: its glowing inlays (Neon).
                The json "points" give the string's top and bottom ends (Roblox axes, from the grip).
  DawnArrow     a light arrow (~3.2) along +Y: leaf head, three vanes.
  DawnSun       the sun disc behind the head, flat, radius 1: rings and 36 thin rays.
  DawnWingL/R   a wing drawn in thin light lines: an arm and 11 feather outlines.
  DawnSigil     the rain circle, flat, radius 1: rings, 24 small arrowheads pointing in, dawn arcs.
Brimstone Trident (Demon: black iron, sulphur, lava)
  TridentHaft   a black-iron haft (~6.4) with spiked bands and a butt spike.
  TridentHead   three barbed prongs on a curved crossbar.  TridentEdge: molten veins and tips (Neon).
  TridentCrown  a crown of 7 horns round the head (origin = the head's centre).
  TridentVent + TridentVentGlow (group Vent)  one steaming vent: a cracked rock mound with a crater, and the
                magma glowing inside it and in its cracks.
  TridentSigil  the warning ring, flat, radius 1: a jagged ring, 8 vent rings joined by cracks, rune dashes.
Choir of Blades (Angel: white, gold, sky)
  ChoirBlade    a feather-sword (~5): a feather-shaped blade with swept-back barbs, a V guard of two small wings.
  ChoirEdge     its spine and edges (Neon).
  ChoirMark     the mark over a target's head, flat, radius 1: a ring and a slim blade pointing down.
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
from vfxkit_legend_batch1 import (  # noqa: E402
    P,
    TAU,
    UP,
    assemble,
    band_along,
    export_kit,
    flat_bar,
    hide_all,
    make_mats,
    place,
    render,
    ringed_tube,
    setup_scene,
    show,
    tri_solid,
)
from vfxkit_legend_seraph import feather, flat_blade, flat_ring, quad_solid, to_roblox  # noqa: E402


def bar(b, p, q, w, n, col=1.0):
    """A thin square bar from p to q, w wide, lying flat against normal n."""
    d = q - p
    if d.length < 1e-5:
        return
    s = d.cross(n).normalized() * w
    h = n.normalized() * w * 0.8
    quad_solid(b, [p + s + h, q + s + h, q - s + h, p - s + h], [p + s - h, q + s - h, q - s - h, p - s - h],
               [col] * 4)


def jagged(rng, p, q, steps, amp):
    """Points from p to q (flat, xy) with a zigzag across the line."""
    d = q - p
    s = Vector((-d.y, d.x, 0)).normalized()
    pts = [p]
    for i in range(1, steps):
        t = i / steps
        pts.append(p + d * t + s * amp * rng.uniform(-1, 1))
    pts.append(q)
    return pts


def cone(name, base, tip, r, sides=6):
    d = tip - base
    return K.tube(name, lambda u: base + d * u, lambda u, a: r * (1 - u) + 0.003, 4, sides, smooth=False)


# ======================================================================================================
# Chains of the Abyss
# ======================================================================================================

def chains_sigil(name, seed=401):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.006
    flat_ring(b, 1.0, 0.035, h, 160)
    flat_ring(b, 0.93, 0.012, h, 160, 0.8)
    flat_ring(b, 0.72, 0.016, h, 140)
    flat_ring(b, 0.1, 0.02, h, 40)
    # a ring of 22 jagged runes between 0.75 and 0.9: each a short upright stroke with one or two slanted ticks
    for k in range(22):
        a = k / 22 * TAU
        d, s = P(1, a), P(1, a + math.pi / 2)
        c = d * 0.82
        flat_bar(b, c - d * 0.06 + s * 0.012, c + d * 0.06 - s * 0.012, 0.008, h)
        for j in range(rng.choice((1, 2))):
            o = d * rng.uniform(-0.04, 0.04)
            sg = rng.choice((-1, 1))
            flat_bar(b, c + o, c + o + s * sg * 0.035 + d * 0.025, 0.006, h, 0.85)
    # 9 jagged cracks from the centre out to the inner ring, each with a branch
    for k in range(9):
        a = k / 9 * TAU + rng.uniform(-0.15, 0.15)
        pts = jagged(rng, P(0.11, a), P(0.7, a + rng.uniform(-0.12, 0.12)), 6, 0.035)
        for i, (p, q) in enumerate(zip(pts, pts[1:])):
            flat_bar(b, p, q, 0.016 * (1 - i / len(pts)) + 0.004, h)
        j = rng.randint(2, 4)
        start = pts[j]
        end = start + (P(1, a + rng.choice((-1, 1)) * 0.55)) * rng.uniform(0.15, 0.22)
        br = jagged(rng, start, end, 3, 0.015)
        for p, q in zip(br, br[1:]):
            flat_bar(b, p, q, 0.006, h, 0.85)
    return b.build(name, smooth=False)


def chains_horns(name):
    parts = []
    for side in (-1, 1):
        def hc(u, side=side):
            # out of the temples, up, the tip hooking forward (-y)
            return Vector((side * (0.36 + 0.28 * u - 0.08 * u * u), -0.35 * u ** 2.2, 0.45 + 0.75 * u))

        def hr(u, a):
            return 0.17 * (1 - u) ** 0.9 + 0.012 + 0.014 * max(0.0, math.sin(u * TAU * 7))

        parts.append(K.tube(name + "_%d" % side, hc, hr, 24, 9, smooth=True))
    return K.join(name, parts)


def chains_shackle(name):
    ring = K.tube(name + "_r", lambda u: P(1.0, u * TAU), lambda u, a: 0.13 + 0.035 * math.exp(
        -((math.fmod(u * 6, 1) - 0.5) / 0.12) ** 2), 72, 6, smooth=False, cap0=False, cap1=False)
    spikes = []
    for k in range(6):
        a = k / 6 * TAU
        spikes.append(cone(name + "_s%d" % k, P(1.08, a), P(1.42, a, 0.05), 0.09))
    return K.join(name, [ring] + spikes)


def chains_barb(name):
    b = K.Builder()
    # a three-sided spearhead from z 0 to 1.5, with three hooked barbs swept down
    base = [P(0.2, k / 3 * TAU) for k in range(3)]
    tip = Vector((0, 0, 1.5))
    for k in range(3):
        k2 = (k + 1) % 3
        b.f([b.v(base[k]), b.v(base[k2]), b.v(tip)], None, [0.8, 0.8, 1.0])
    b.f([b.v(base[2]), b.v(base[1]), b.v(base[0])], None, [0.6] * 3)
    for k in range(3):
        a = k / 3 * TAU + TAU / 6
        d = P(1, a)
        n = P(1, a + math.pi / 2)
        tri_solid(b, d * 0.08 + UP * 0.75, d * 0.42 + UP * 0.1, d * 0.12 + UP * 0.35, n, 0.03, (1.0, 0.7, 0.85))
    head = b.build(name + "_h", smooth=False)
    collar = K.tube(name + "_c", lambda u: Vector((0, 0, -0.35 + 0.4 * u)), lambda u, a: 0.16 + 0.05 * K.sinpi(u),
                    4, 8, smooth=False)
    return K.join(name, [head, collar])


# ======================================================================================================
# Dawnbreaker
# ======================================================================================================

RISER = 0.55


def bow_line(u, sgn):
    """The bow's centre line for one limb (sgn 1 up, -1 down), u 0 at the riser, 1 at the tip. Braced: the limbs
    bend back toward the archer (+y), the tips recurve forward (-y)."""
    z = sgn * (RISER + 2.95 * u)
    y = 0.85 * u ** 1.7 - 0.55 * K.smoothstep(0.72, 1.0, u) ** 1.5
    return Vector((0, y, z))


def bow_ellipse(A, B):
    def r(u, a):
        c, s = math.cos(a * TAU), math.sin(a * TAU)
        return 1 / math.sqrt((c / A(u)) ** 2 + (s / B(u)) ** 2)
    return r


def dawn_bow(name):
    parts = []
    for sgn in (-1, 1):
        parts.append(K.tube(name + "_l%d" % sgn, lambda u, sgn=sgn: bow_line(u, sgn),
                            bow_ellipse(lambda u: 0.2 * (1 - 0.65 * u) + 0.03, lambda u: 0.07 * (1 - 0.4 * u) + 0.02),
                            40, 10, smooth=True))
    # the riser: thicker, bulging forward at the grip
    parts.append(K.tube(name + "_r", lambda u: Vector((0, -0.08 * K.sinpi(u), -RISER - 0.05 + (2 * RISER + 0.1) * u)),
                        bow_ellipse(lambda u: 0.16, lambda u: 0.12 + 0.04 * K.sinpi(u)), 16, 10, smooth=True))
    # small feathered flares where the limbs leave the riser (forward side), swept along the limb
    b = K.Builder()
    for sgn in (-1, 1):
        for side in (-1, 1):
            root = Vector((side * 0.1, -0.08, sgn * (RISER - 0.05)))
            d = Vector((side * 0.55, -0.15, sgn * 0.82)).normalized()
            s = Vector((0, 1, 0)).cross(d).normalized()
            feather(b, root, d, s, 0.85, 0.16, 0.04, curve=0.1, col0=1.0, col1=0.7, notches=0, seed=410 + sgn + side)
    parts.append(b.build(name + "_f", smooth=False))
    # nock caps at the tips
    for sgn in (-1, 1):
        t = bow_line(1, sgn)
        parts.append(cone(name + "_n%d" % sgn, t, t + Vector((0, -0.12, sgn * 0.3)), 0.06))
    return K.join(name, parts)


def dawn_edge(name):
    b = K.Builder()
    # a glowing line down the front (-y) of each limb, and short dawn chevrons along it
    for sgn in (-1, 1):
        pts = []
        for i in range(31):
            u = 0.02 + 0.93 * i / 30
            p = bow_line(u, sgn)
            pts.append(p + Vector((0, -(0.07 * (1 - 0.4 * u) + 0.02) - 0.004, 0)))
        band_along(b, pts, lambda p: Vector((0, -1, 0)), 0.03, 0.01)
        for j in range(4):
            u = 0.2 + 0.18 * j
            c = bow_line(u, sgn) + Vector((0, -(0.07 * (1 - 0.4 * u) + 0.02) - 0.008, 0))
            w = 0.16 * (1 - 0.6 * u)
            for side in (-1, 1):
                bar(b, c, c + Vector((side * w, 0, -sgn * 0.1)), 0.012, Vector((0, -1, 0)))
    # a small ring round the grip front
    for k in range(20):
        a0, a1 = k / 20 * TAU, (k + 1) / 20 * TAU
        p = Vector((math.cos(a0) * 0.19, -0.25, math.sin(a0) * 0.19))
        q = Vector((math.cos(a1) * 0.19, -0.25, math.sin(a1) * 0.19))
        bar(b, p, q, 0.016, Vector((0, -1, 0)))
    return b.build(name, smooth=False)


def dawn_arrow(name):
    shaft = K.tube(name + "_s", lambda u: Vector((0, 0, -1.6 + 2.75 * u)), lambda u, a: 0.04, 6, 6, smooth=True)
    b = K.Builder()
    # a leaf head in two planes at 90 deg would read as a cross from the front, so three fins at 120 deg
    for k in range(3):
        d = P(1, k / 3 * TAU)
        n = P(1, k / 3 * TAU + math.pi / 2)
        outline = [Vector((0, 0, 1.1)), d * 0.17 + Vector((0, 0, 1.3)), Vector((0, 0, 1.62)), d * 0.03 + Vector((0, 0, 1.15))]
        quad_solid(b, [p + n * 0.012 for p in outline], [p - n * 0.012 for p in outline], [0.9, 1.0, 1.0, 0.9])
        # a vane at the tail
        vane = [Vector((0, 0, -1.55)), d * 0.18 + Vector((0, 0, -1.6)), d * 0.12 + Vector((0, 0, -1.05)),
                Vector((0, 0, -0.95))]
        quad_solid(b, [p + n * 0.01 for p in vane], [p - n * 0.01 for p in vane], [0.7, 0.6, 0.9, 1.0])
    return K.join(name, [shaft, b.build(name + "_h", smooth=False)])


def dawn_sun(name):
    b = K.Builder()
    h = 0.02
    flat_ring(b, 0.62, 0.07, h, 96)
    flat_ring(b, 0.5, 0.018, h, 96, 0.8)
    flat_ring(b, 0.72, 0.012, h, 96, 0.8)
    for k in range(36):
        a = k / 36 * TAU
        d, s = P(1, a), P(1, a + math.pi / 2)
        L = 0.28 if k % 2 == 0 else 0.17
        flat_blade(b, d * 0.76, d, s, L, 0.022, h * 0.7, 1.0, 0.5)
    return b.build(name, smooth=False)


def dawn_wing(name, side, seed=421):
    rng = random.Random(seed)
    b = K.Builder()

    def arm(u):
        return Vector((side * (0.25 + 3.2 * u), 0.25 + 0.5 * u, 0.2 + 1.9 * math.sin(math.pi * 0.68 * u) - 0.35 * u))

    pts = [arm(i / 30) for i in range(31)]
    for p, q in zip(pts, pts[1:]):
        bar(b, p, q, 0.03, Vector((0, 1, 0)))
    for i in range(11):
        f = i / 10
        root = arm(0.08 + 0.92 * f)
        d = Vector((side * (0.15 + 0.75 * f), 0.25, -(0.95 - 0.55 * f))).normalized()
        s = Vector((0, 1, 0)).cross(d).normalized()
        L = 1.2 + 1.8 * f ** 1.3 + rng.uniform(-0.06, 0.06)
        W = 0.13 + 0.05 * f
        outline = [root, root + d * L * 0.3 + s * W, root + d * L * 0.75 + s * W * 0.6, root + d * L,
                   root + d * L * 0.7 - s * W * 0.7, root + d * L * 0.25 - s * W * 0.8, root]
        n = d.cross(s).normalized()
        for p, q in zip(outline, outline[1:]):
            bar(b, p, q, 0.014, n)
        bar(b, root, root + d * L * 0.82, 0.01, n, 0.8)
    return b.build(name, smooth=False)


def dawn_sigil(name, seed=431):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.006
    flat_ring(b, 1.0, 0.03, h, 160)
    flat_ring(b, 0.95, 0.01, h, 160, 0.8)
    flat_ring(b, 0.7, 0.016, h, 140)
    flat_ring(b, 0.32, 0.014, h, 80)
    # 24 small arrowheads at 0.82 pointing inward
    for k in range(24):
        a = k / 24 * TAU
        d, s = P(1, a), P(1, a + math.pi / 2)
        tri_solid(b, d * 0.9 + s * 0.035, d * 0.76, d * 0.9 - s * 0.035, UP, h, (0.8, 1.0, 0.8))
    # dawn arcs: three rising arcs of different radius between the rings, broken into dashes
    for r in (0.42, 0.5, 0.58):
        for k in range(28):
            if rng.random() < 0.25:
                continue
            a0 = k / 28 * TAU
            flat_bar(b, P(r, a0), P(r, a0 + TAU / 28 * 0.6), 0.008, h, 0.8)
    # 12 short rays inside the inner ring
    for k in range(12):
        a = k / 12 * TAU
        flat_bar(b, P(0.12, a), P(0.26, a), 0.01, h, 0.9)
    return b.build(name, smooth=False)


# ======================================================================================================
# Brimstone Trident
# ======================================================================================================

TRI_BOT, TRI_TOP = -3.0, 3.4


def trident_haft(name):
    pole = ringed_tube(name + "_p", TRI_BOT, TRI_TOP, 0.11,
                       [(0.03, 0.04, 0.015), (0.42, 0.045, 0.012), (0.58, 0.045, 0.012), (0.97, 0.05, 0.02)],
                       taper=0.08, wrap=(0.43, 0.57, 6))
    parts = [pole]
    for k, z in enumerate((TRI_BOT + 0.2, TRI_BOT + 6.4 * 0.42, TRI_BOT + 6.4 * 0.58)):
        for j in range(4):
            a = j / 4 * TAU + math.pi / 4
            parts.append(cone(name + "_s%d%d" % (k, j), P(0.13, a, z), P(0.34, a, z + 0.08), 0.045, 5))
    parts.append(cone(name + "_b", Vector((0, 0, TRI_BOT + 0.05)), Vector((0, 0, TRI_BOT - 0.7)), 0.12))
    return K.join(name, parts)


def prong_line(side, u):
    """side 0 = the middle prong, -1 / 1 the outer ones; u 0 at the crossbar, 1 at the tip."""
    if side == 0:
        return Vector((0, 0, TRI_TOP + 0.25 + 2.5 * u))
    return Vector((side * (0.72 + 0.18 * K.sinpi(u * 0.8) - 0.12 * u), 0, TRI_TOP + 0.5 + 1.9 * u))


def trident_head(name):
    parts = []
    # the curved crossbar (in the x-z plane), its ends turning up into the outer prongs
    parts.append(K.tube(name + "_x", lambda u: Vector((-0.75 + 1.5 * u, 0, TRI_TOP + 0.18 + 0.32 * (2 * u - 1) ** 2)),
                        lambda u, a: 0.11 - 0.03 * K.sinpi(u), 24, 8, smooth=True))
    parts.append(K.tube(name + "_k", lambda u: Vector((0, 0, TRI_TOP - 0.15 + 0.45 * u)),
                        lambda u, a: 0.15 - 0.03 * u, 4, 8, smooth=False))
    for side in (-1, 0, 1):
        L = 1.0 if side == 0 else 0.85
        parts.append(K.tube(name + "_p%d" % side, lambda u, side=side: prong_line(side, u),
                            lambda u, a, L=L: (0.1 * (1 - u) ** 0.7 + 0.008) * L, 24, 4, smooth=False))
    b = K.Builder()
    n = Vector((0, 1, 0))
    for side in (-1, 0, 1):
        tip_u = 0.72
        p = prong_line(side, tip_u)
        for sg in ((-1, 1) if side == 0 else (-side,)):
            # a barb swept back down from below the tip
            tri_solid(b, p + Vector((sg * 0.04, 0, 0.12)), p + Vector((sg * 0.3, 0, -0.32)), p + Vector((sg * 0.05, 0, -0.18)),
                      n, 0.035, (1.0, 0.7, 0.85))
    parts.append(b.build(name + "_b", smooth=False))
    return K.join(name, parts)


def trident_edge(name):
    b = K.Builder()
    for side in (-1, 0, 1):
        L = 1.0 if side == 0 else 0.85
        pts = []
        for i in range(21):
            u = 0.04 + 0.94 * i / 20
            r = (0.1 * (1 - u) ** 0.7 + 0.008) * L
            pts.append(prong_line(side, u) + Vector((0, -r * 0.72 - 0.004, 0)))
        band_along(b, pts, lambda p: Vector((0, -1, 0)), 0.022, 0.008)
    # molten cracks along the crossbar's front
    pts = []
    for i in range(25):
        u = i / 24
        pts.append(Vector((-0.72 + 1.44 * u, -0.1, TRI_TOP + 0.18 + 0.32 * (2 * u - 1) ** 2 + 0.03 * math.sin(u * 30))))
    band_along(b, pts, lambda p: Vector((0, -1, 0)), 0.02, 0.008)
    return b.build(name, smooth=False)


def trident_crown(name, seed=441):
    rng = random.Random(seed)
    parts = []
    for k in range(7):
        a = k / 7 * TAU - math.pi / 2  # k = 0 at the front (-y)
        front = 0.5 + 0.5 * math.cos(a + math.pi / 2)
        L = 0.55 + 0.5 * front + rng.uniform(-0.05, 0.05)
        base = P(0.48, a, 0.42)
        out = P(1, a)

        def hc(u, base=base, out=out, L=L):
            return base + out * (0.35 * u * L) + UP * (L * u) - out * (0.18 * u ** 2 * L)

        parts.append(K.tube(name + "_%d" % k, hc, lambda u, a2: 0.1 * (1 - u) ** 0.9 + 0.008, 14, 7, smooth=True))
    parts.append(K.tube(name + "_band", lambda u: P(0.5, u * TAU, 0.4), lambda u, a: 0.06, 48, 6, smooth=True,
                        cap0=False, cap1=False))
    return K.join(name, parts)


def vent_profile():
    # (radius, height) from the outer foot, over the rim, down into the crater
    return [(1.5, 0.0), (1.25, 0.28), (0.95, 0.58), (0.7, 0.72), (0.52, 0.62), (0.42, 0.35), (0.38, 0.15)]


def trident_vent(name, seed=451):
    rng = random.Random(seed)
    b = K.Builder()
    m = 16
    jit = [[rng.uniform(0.88, 1.12) for _ in range(m)] for _ in vent_profile()]
    rings = []
    for j, (r, z) in enumerate(vent_profile()):
        ring = []
        for k in range(m):
            a = k / m * TAU
            rr = r * (jit[j][k] if 0 < j < 5 else 1.0)
            ring.append(b.v(P(rr, a, z * (jit[j][(k + 3) % m] if j in (2, 3) else 1.0))))
        rings.append(ring)
    for j in range(len(rings) - 1):
        for k in range(m):
            k2 = (k + 1) % m
            c = 0.5 + 0.5 * j / (len(rings) - 1)
            b.f([rings[j][k], rings[j][k2], rings[j + 1][k2], rings[j + 1][k]], None, [c] * 4)
    c = b.v(Vector((0, 0, 0.0)))
    for k in range(m):
        b.f([rings[0][(k + 1) % m], rings[0][k], c], None, [0.4] * 3)
    c2 = b.v(Vector((0, 0, 0.12)))
    for k in range(m):
        b.f([rings[-1][k], rings[-1][(k + 1) % m], c2], None, [0.3] * 3)
    return b.build(name, smooth=False)


def trident_vent_glow(name, seed=461):
    rng = random.Random(seed)
    b = K.Builder()
    # the magma pool in the crater
    pool = [P(0.4, k / 16 * TAU, 0.2) for k in range(16)]
    quad_solid(b, [p + UP * 0.03 for p in pool], [p - UP * 0.03 for p in pool])
    # 6 glowing cracks running down the outer slope
    prof = vent_profile()
    for k in range(6):
        a = k / 6 * TAU + rng.uniform(-0.2, 0.2)
        pts = []
        for j in range(4):
            r, z = prof[3 - j]
            pts.append(P(r * 1.02, a + rng.uniform(-0.08, 0.08), z + 0.02))
        band_along(b, pts, lambda p: Vector((p.x, p.y, 0.6)).normalized(), 0.035, 0.03)
    return b.build(name, smooth=False)


def trident_sigil(name, seed=471):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.006
    # a jagged outer ring
    m = 72
    pts = [P(1.0 + (0.025 if k % 2 == 0 else -0.025) + rng.uniform(-0.01, 0.01), k / m * TAU) for k in range(m)]
    pts.append(pts[0])
    for p, q in zip(pts, pts[1:]):
        flat_bar(b, p, q, 0.02, h)
    flat_ring(b, 0.92, 0.01, h, 140, 0.8)
    flat_ring(b, 0.45, 0.014, h, 100)
    flat_ring(b, 0.2, 0.012, h, 60, 0.8)
    # 8 vent rings at 0.75, joined by jagged cracks
    for k in range(8):
        a = k / 8 * TAU
        c = P(0.75, a)
        for j in range(16):
            flat_bar(b, c + P(0.07, j / 16 * TAU), c + P(0.07, (j + 1) / 16 * TAU), 0.01, h)
        nxt = P(0.75, (k + 1) / 8 * TAU)
        d = (nxt - c).normalized()
        crack = jagged(rng, c + d * 0.08, nxt - d * 0.08, 5, 0.03)
        for p, q in zip(crack, crack[1:]):
            flat_bar(b, p, q, 0.008, h, 0.85)
        # a crack from the vent to the inner ring
        crack = jagged(rng, P(0.67, a), P(0.47, a + rng.uniform(-0.1, 0.1)), 3, 0.025)
        for p, q in zip(crack, crack[1:]):
            flat_bar(b, p, q, 0.007, h, 0.8)
    # rune dashes round the inner ring
    for k in range(30):
        a = k / 30 * TAU
        flat_bar(b, P(0.52, a), P(0.52 + (0.06 if k % 3 == 0 else 0.03), a), 0.007, h, 0.8)
    return b.build(name, smooth=False)


# ======================================================================================================
# Choir of Blades
# ======================================================================================================

CB_Z0, CB_LEN = 0.42, 4.3


def choir_width(t, side):
    """Half-width of the feather blade at t (0 at the guard, 1 at the tip); side 1 = the wide vane."""
    base = 0.3 * (K.sinpi(min(t, 1) ** 0.55) ** 0.75) * (0.4 + 0.6 * K.smoothstep(0.0, 0.08, t))
    saw = 1 - 0.22 * math.fmod(t * 9, 1) if 0.12 < t < 0.85 else 1.0  # barbs swept back toward the guard
    return (base * (1.0 if side > 0 else 0.72)) * saw + 0.004


def choir_blade(name):
    b = K.Builder()
    m = 72
    for face in (1, -1):
        for side in (-1, 1):
            for i in range(m):
                t0, t1 = i / m, (i + 1) / m
                e0 = Vector((side * choir_width(t0, side), 0, CB_Z0 + CB_LEN * t0))
                e1 = Vector((side * choir_width(t1, side), 0, CB_Z0 + CB_LEN * t1))
                r0 = Vector((0, face * (0.06 * (1 - t0) + 0.006), CB_Z0 + CB_LEN * t0))
                r1 = Vector((0, face * (0.06 * (1 - t1) + 0.006), CB_Z0 + CB_LEN * t1))
                if side * face > 0:
                    b.f([b.v(e0), b.v(e1), b.v(r1), b.v(r0)], None, [0.95] * 4)
                else:
                    b.f([b.v(e0), b.v(r0), b.v(r1), b.v(e1)], None, [0.95] * 4)
    # the V guard: two small wings swept up and out
    for side in (-1, 1):
        root = Vector((side * 0.06, 0, 0.34))
        d = Vector((side * 0.62, 0, 0.78)).normalized()
        s = Vector((0, 1, 0)).cross(d).normalized()
        feather(b, root, d, s, 0.75, 0.15, 0.05, curve=-0.12 * side, col0=1.0, col1=0.75, notches=1, seed=480 + side)
    blade = b.build(name + "_b", smooth=False)
    grip = ringed_tube(name + "_g", -0.5, 0.4, 0.06, [(0.0, 0.03, 0.05), (1.0, 0.04, 0.05)], wrap=(0.1, 0.9, 6),
                       nu=24, nr=8)
    pommel = K.ico(name + "_o", 1, lambda d: 0.1, scale=(1, 1, 1.4))
    pommel.location = (0, 0, -0.6)
    bpy.context.view_layer.update()
    pommel.data.transform(pommel.matrix_world)
    pommel.location = (0, 0, 0)
    return K.join(name, [blade, grip, pommel])


def choir_edge(name):
    b = K.Builder()
    m = 36
    for face in (1, -1):
        pts = [Vector((0, face * (0.06 * (1 - i / m) + 0.012), CB_Z0 + 0.05 + (CB_LEN - 0.2) * i / m)) for i in
               range(m + 1)]
        band_along(b, pts, lambda p, face=face: Vector((0, face, 0)), 0.016, 0.006)
    for side in (-1, 1):
        pts = [Vector((side * (choir_width(i / m, side) + 0.003), 0, CB_Z0 + CB_LEN * i / m)) for i in range(m + 1)]
        for p, q in zip(pts, pts[1:]):
            bar(b, p, q, 0.012, Vector((0, 1, 0)))
    return b.build(name, smooth=False)


def choir_mark(name):
    b = K.Builder()
    h = 0.02
    flat_ring(b, 1.0, 0.08, h, 64)
    flat_ring(b, 0.82, 0.025, h, 64, 0.8)
    # a slim blade pointing down (-y in Blender xy is "down" when the mark stands up)
    outline = [Vector((0, 0.62, 0)), Vector((0.1, 0.3, 0)), Vector((0.07, -0.3, 0)), Vector((0, -0.74, 0)),
               Vector((-0.07, -0.3, 0)), Vector((-0.1, 0.3, 0))]
    quad_solid(b, [p + UP * h for p in outline], [p - UP * h for p in outline], [1.0, 0.9, 0.85, 0.7, 0.85, 0.9])
    # two small feathers either side of the hilt, swept up (a V, not a crossguard)
    for side in (-1, 1):
        d = Vector((side * 0.6, 0.8, 0)).normalized()
        flat_blade(b, Vector((side * 0.06, 0.45, 0)), d, Vector((-d.y, d.x, 0)), 0.36, 0.07, h * 0.8, 1.0, 0.6)
    return b.build(name, smooth=False)


# ======================================================================================================
# export + previews
# ======================================================================================================

def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    setup_scene()
    M = make_mats()
    M["dawn"] = M["goldglow"]

    # Chains of the Abyss
    g = {"Horns": {"ChainsHorns": chains_horns("ChainsHorns")}}
    s = {"ChainsSigil": chains_sigil("ChainsSigil"), "ChainsShackle": chains_shackle("ChainsShackle"),
         "ChainsBarb": chains_barb("ChainsBarb")}
    rep = export_kit("Chains", g, s)
    hide_all()
    assemble({"ChainsHorns": (g["Horns"]["ChainsHorns"], M["horn"])}, rep["groups"]["Horns"], M, Vector((0, 0, 3)))
    place(s["ChainsSigil"], M["crimson"], (8, 4, 0), scale=4)
    place(s["ChainsShackle"], M["iron"], (0, 0, 0.5), (25, 0, 0))
    place(s["ChainsBarb"], M["iron"], (3.5, 0, 0))
    show(list(g["Horns"].values()) + list(s.values()))
    render("chains_meshes.png", (5, -30, 16), (62, 0, 0), 16)

    # Dawnbreaker
    g = {"Bow": {"DawnBow": dawn_bow("DawnBow"), "DawnEdge": dawn_edge("DawnEdge")},
         "WingL": {"DawnWingL": dawn_wing("DawnWingL", 1)}, "WingR": {"DawnWingR": dawn_wing("DawnWingR", -1)}}
    s = {"DawnArrow": dawn_arrow("DawnArrow"), "DawnSun": dawn_sun("DawnSun"), "DawnSigil": dawn_sigil("DawnSigil")}
    rep = export_kit("Dawn", g, s)
    top = bow_line(1, 1) + Vector((0, 0.02, -0.05))
    bot = bow_line(1, -1) + Vector((0, 0.02, 0.05))
    rep["points"] = {"StringTop": to_roblox(top), "StringBottom": to_roblox(bot)}
    with open(os.path.join(K.EXPORT_DIR, "VfxKitDawn.json"), "w", encoding="utf-8") as f:
        json.dump(rep, f, indent=1)
    hide_all()
    assemble({"DawnBow": (g["Bow"]["DawnBow"], M["white"]), "DawnEdge": (g["Bow"]["DawnEdge"], M["dawn"])},
             rep["groups"]["Bow"], M, Vector((0, 0, 0)))
    assemble({"DawnWingL": (g["WingL"]["DawnWingL"], M["dawn"])}, rep["groups"]["WingL"], M, Vector((7, 0, 0)))
    assemble({"DawnWingR": (g["WingR"]["DawnWingR"], M["dawn"])}, rep["groups"]["WingR"], M, Vector((7, 0, 0)))
    place(s["DawnArrow"], M["dawn"], (2, 0, 0))
    place(s["DawnSun"], M["dawn"], (7, 0.5, 3.2), (90, 0, 0), 1.2)
    place(s["DawnSigil"], M["dawn"], (16, 2, -2), scale=4)
    show(list(g["Bow"].values()) + [g["WingL"]["DawnWingL"], g["WingR"]["DawnWingR"]] + list(s.values()))
    render("dawn_meshes.png", (8, -40, 8), (80, 0, 0), 26)
    render("dawn_bow_side.png", (12, 0, 0), (90, 0, 90), 9)

    # Brimstone Trident
    g = {"Trident": {"TridentHaft": trident_haft("TridentHaft"), "TridentHead": trident_head("TridentHead"),
                     "TridentEdge": trident_edge("TridentEdge")},
         "Crown": {"TridentCrown": trident_crown("TridentCrown")},
         "Vent": {"TridentVent": trident_vent("TridentVent"), "TridentVentGlow": trident_vent_glow("TridentVentGlow")}}
    s = {"TridentSigil": trident_sigil("TridentSigil")}
    rep = export_kit("Trident", g, s)
    hide_all()
    assemble({"TridentHaft": (g["Trident"]["TridentHaft"], M["iron"]),
              "TridentHead": (g["Trident"]["TridentHead"], M["iron"]),
              "TridentEdge": (g["Trident"]["TridentEdge"], M["magma"])}, rep["groups"]["Trident"], M, Vector((0, 0, 0)))
    assemble({"TridentCrown": (g["Crown"]["TridentCrown"], M["horn"])}, rep["groups"]["Crown"], M, Vector((4, 0, 3)))
    assemble({"TridentVent": (g["Vent"]["TridentVent"], M["rock"]),
              "TridentVentGlow": (g["Vent"]["TridentVentGlow"], M["magma"])}, rep["groups"]["Vent"], M,
             Vector((4, 0, -2)))
    place(s["TridentSigil"], M["ember"], (12, 3, -3), scale=4)
    show(list(g["Trident"].values()) + list(g["Crown"].values()) + list(g["Vent"].values()) + list(s.values()))
    render("trident_meshes.png", (7, -30, 9), (75, 0, 0), 19)

    # Choir of Blades
    g = {"Blade": {"ChoirBlade": choir_blade("ChoirBlade"), "ChoirEdge": choir_edge("ChoirEdge")}}
    s = {"ChoirMark": choir_mark("ChoirMark")}
    rep = export_kit("Choir", g, s)
    hide_all()
    parts = []
    for k in range(8):  # the ring of blades behind the caster, as in the game
        for pname, mat in (("ChoirBlade", M["white"]), ("ChoirEdge", M["goldglow"])):
            ob = g["Blade"][pname] if k == 0 else g["Blade"][pname].copy()
            if k:
                bpy.context.scene.collection.objects.link(ob)
            off = rep["groups"]["Blade"][pname]
            a = math.radians(-70 + 140 * k / 7)
            ob.data.materials.clear()
            ob.data.materials.append(mat)
            ob.rotation_euler = (0, a, 0)
            base = Vector((math.sin(a) * 1.0, 0, math.cos(a) * 1.0))
            from mathutils import Matrix
            ob.location = base + Matrix.Rotation(a, 3, "Y") @ Vector((-off[0], off[2], off[1]))
            parts.append(ob)
    place(s["ChoirMark"], M["goldglow"], (8, 0, 2), (90, 0, 0), 1.2)
    show(parts + [s["ChoirMark"]])
    render("choir_meshes.png", (3, -30, 2.5), (90, 0, 0), 14)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitBatch2.blend"))


if __name__ == "__main__":
    main()
