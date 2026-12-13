"""Legendary batch 3 meshes (vault Wizard Legendary Abilities.md "Batch 3", W-071): A7 Halo of Judgement, D6 Hellfire
Lash, A8 Mercy's Radiance, D7 Pact of Embers. Same helpers and conventions as vfxkit_legend_batch1/2.py.
Each Legendary is exported alone: Assets/Export/VfxMeshes/VfxKit<Halo|Lash|Mercy|Pact>.fbx (+ .json: Roblox sizes and
group offsets, Roblox axes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_legend_batch3.py

Units: Blender units = studs. Axes: Roblox X = -Blender x, Roblox Y = Blender z, Roblox Z = Blender y.
Held weapons: origin = the right-hand grip, long axis +Y. Flat pieces lie in Blender xy (Roblox XZ).
No stars, crosses or pentagrams anywhere (kids' game); demons menacing but stylised, no gore.

Halo of Judgement (Angel: white, gold, white fire)
  HaloRing      the chakram, flat, radius 1: a broad band with 24 swept teeth outward and an inner lip.
  HaloFire      its engraved runes and edges (Neon), the same size.
Hellfire Lash (Demon: black iron, fire)
  LashHandle    the whip's black-iron handle (~1.9): spiked pommel, wrapped grip, a flared collar the fire leaves
                from (+Y).  (the whip itself is drawn in the game as burning segments)
  LashTip       the barbed tip on the end of the whip (long axis +Y, hooks swept back).
  LashWingL/R   bat-like wings: finger bones and a scalloped membrane.  LashWingGlowL/R: the ember veins (Neon).
Mercy's Radiance (Angel: white, gold, sky blue)
  MercySceptre  a white-gold sceptre (~3.6) with bands; MercyHead: the cup of gold sepals at its top.
  MercyPetal    one petal of light (long axis +Y, base at the origin), used for the bloom and falling petals.
  MercyWingL/R  soft rounded wings of broad feathers.
  MercyFan      the warning cone, flat: an 80° fan of radius 1 pointing forward (Roblox -Z), petal arcs inside.
                Group offset = the fan's point (the caster) from the mesh centre.
Pact of Embers (Demon: black iron, embers)
  PactDagger    a wavy cursed dagger (~2.9) with a curled guard.  PactEdge: its ember edges and rune (Neon).
  PactHorn      one curled ram horn on the left of the head (origin = the head's centre).
  PactMask      a cracked half mask over the right of the face (origin = the head's centre). PactMaskCracks (Neon).
  PactBrand     the curse brand, flat, radius 1: a ring of flame tongues round a slanted dagger.
"""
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
from vfxkit_legend_batch2 import bar, cone  # noqa: E402
from vfxkit_legend_seraph import feather, flat_blade, flat_ring, quad_solid  # noqa: E402


def moved(ob, offset):
    """Bake a translation into a mesh (so the object origin stays the grip / head centre)."""
    ob.location = offset
    bpy.context.view_layer.update()
    ob.data.transform(ob.matrix_world)
    ob.location = (0, 0, 0)
    return ob


# ======================================================================================================
# Halo of Judgement
# ======================================================================================================

HALO_IN, HALO_OUT, HALO_TEETH = 0.64, 0.86, 24


def halo_ring(name):
    b = K.Builder()
    h = 0.05
    flat_ring(b, (HALO_IN + HALO_OUT) / 2, HALO_OUT - HALO_IN, h, 120)
    flat_ring(b, HALO_IN - 0.025, 0.05, h * 1.4, 120, 0.85)  # the raised inner lip
    for k in range(HALO_TEETH):
        a0 = k / HALO_TEETH * TAU
        a1 = (k + 0.8) / HALO_TEETH * TAU
        # a saw tooth swept back against the spin: rising slope then a sharp drop
        tri_solid(b, P(HALO_OUT - 0.01, a0), P(1.0, a1 - 0.02), P(HALO_OUT - 0.01, a1), UP, h * 0.7,
                  (0.9, 1.0, 0.9))
    return b.build(name, smooth=False)


def halo_fire(name, seed=501):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.062
    flat_ring(b, HALO_OUT - 0.012, 0.016, h, 120)
    flat_ring(b, HALO_IN + 0.02, 0.014, h, 120)
    # engraved runes round the band: short angular glyphs (bars, chevrons, hooks; no crosses)
    n = 30
    r0, r1 = HALO_IN + 0.05, HALO_OUT - 0.05
    for k in range(n):
        a = (k + 0.5) / n * TAU
        w = TAU / n * 0.32
        kind = rng.randrange(4)
        lo, hi = P(r0, a), P(r1, a)
        if kind == 0:  # an upright bar
            flat_bar(b, lo, hi, 0.008, h)
        elif kind == 1:  # a chevron pointing along the spin
            flat_bar(b, P(r0, a - w), P((r0 + r1) / 2, a + w), 0.008, h)
            flat_bar(b, P((r0 + r1) / 2, a + w), P(r1, a - w), 0.008, h)
        elif kind == 2:  # a hook
            flat_bar(b, P(r0, a), P(r1, a), 0.008, h)
            flat_bar(b, P(r1, a), P(r1 - 0.04, a + w), 0.008, h)
        else:  # two short slanted dashes
            flat_bar(b, P(r0, a - w), P(r0 + 0.07, a), 0.008, h)
            flat_bar(b, P(r1 - 0.07, a), P(r1, a + w), 0.008, h)
    # the white fire along each tooth's cutting slope
    for k in range(HALO_TEETH):
        a0 = k / HALO_TEETH * TAU
        a1 = (k + 0.8) / HALO_TEETH * TAU
        flat_bar(b, P(HALO_OUT, a0 + 0.01), P(0.99, a1 - 0.025), 0.01, h * 0.8)
    return b.build(name, smooth=False)


# ======================================================================================================
# Hellfire Lash
# ======================================================================================================


def lash_handle(name):
    grip = ringed_tube(name + "_g", -0.55, 0.95, 0.085,
                       [(0.0, 0.04, 0.04), (0.62, 0.035, 0.03), (1.0, 0.07, 0.05)], wrap=(0.08, 0.58, 7), nu=60, nr=9)
    collar = K.tube(name + "_c", lambda u: Vector((0, 0, 0.95 + 0.4 * u)),
                    lambda u, a: 0.12 + 0.09 * u ** 1.5 + 0.03 * max(0.0, math.cos(a * TAU * 5)) * u, 10, 20,
                    smooth=False, cap1=False)
    parts = [grip, collar]
    for j in range(5):  # claws round the collar's rim, curling up
        a = j / 5 * TAU
        parts.append(cone(name + "_k%d" % j, P(0.19, a, 1.3), P(0.3, a, 1.62), 0.045, 5))
    pommel = moved(K.ico(name + "_o", 1, lambda d: 0.13, scale=(1, 1, 1.2)), (0, 0, -0.68))
    parts.append(pommel)
    for j in range(4):
        a = j / 4 * TAU + math.pi / 4
        parts.append(cone(name + "_s%d" % j, P(0.08, a, -0.7), P(0.3, a, -0.85), 0.05, 5))
    parts.append(cone(name + "_b", Vector((0, 0, -0.78)), Vector((0, 0, -1.08)), 0.07, 5))
    return K.join(name, parts)


def lash_tip(name):
    core = K.tube(name + "_t", lambda u: Vector((0, 0, 1.0 * u)), lambda u, a: 0.11 * (1 - u) ** 0.8 + 0.008, 16, 6,
                  smooth=False)
    parts = [core]
    b = K.Builder()
    for k in range(3):  # three hooks swept back toward the whip
        a = k / 3 * TAU
        d, n = P(1, a), P(1, a + math.pi / 2)
        for z in (0.35, 0.62):
            tri_solid(b, d * 0.05 + UP * (z + 0.12), d * (0.34 - 0.08 * z) + UP * (z - 0.22), d * 0.06 + UP * z, n,
                      0.022, (1.0, 0.7, 0.85))
    parts.append(b.build(name + "_h", smooth=False))
    return K.join(name, parts)


def lash_finger(side, i, n):
    """Finger bone i of n: from the wrist out and down, fanning (Blender: x out, y back, z up)."""
    wrist = Vector((side * 1.55, 0.55, 1.2))
    f = i / (n - 1)
    tip = Vector((side * (1.9 + 1.7 * (1 - f) ** 0.7), 0.9 + 0.5 * f, 1.35 - 2.8 * f ** 0.9))
    return wrist, tip


def lash_arm(side):
    return lambda u: Vector((side * (0.2 + 1.35 * u), 0.15 + 0.4 * u, 0.25 + 0.95 * math.sin(math.pi * 0.5 * u)))


def lash_wing(name, side):
    b = K.Builder()
    n = 4
    arm = lash_arm(side)
    fingers = [lash_finger(side, i, n) for i in range(n)]
    # the membrane: between the arm and the first finger, between fingers, and from the last finger to the body;
    # every trailing edge scalloped (curving in between the bone tips)
    edges = [(arm(0.0), arm(1.0), fingers[0][1])]
    edge_pts = [arm(0.0)] + [f[1] for f in fingers] + [Vector((side * 0.3, 0.25, -0.35))]
    wrist = fingers[0][0]
    thick = 0.018
    nrm_ref = Vector((0, 1, 0))
    for i in range(len(edge_pts) - 1):
        a, c = edge_pts[i], edge_pts[i + 1]
        steps = 10
        for k in range(steps):
            t0, t1 = k / steps, (k + 1) / steps
            mid0 = a.lerp(c, t0)
            mid1 = a.lerp(c, t1)
            sag = (wrist - (a + c) / 2) * 0.28
            p0 = mid0 + sag * math.sin(math.pi * t0)
            p1 = mid1 + sag * math.sin(math.pi * t1)
            hn = nrm_ref * thick
            quad_solid(b, [wrist + hn, p0 + hn, p1 + hn], [wrist - hn, p0 - hn, p1 - hn], [0.8, 0.95, 0.95])
    del edges
    # the arm (in front of the membrane's top edge) and the finger bones with a claw at the wrist
    parts = [b.build(name + "_m", smooth=False)]
    parts.append(K.tube(name + "_a", arm, lambda u, a: 0.09 * (1 - 0.5 * u) + 0.03, 24, 7, smooth=True))
    for i, (w, t) in enumerate(fingers):
        parts.append(K.tube(name + "_f%d" % i, lambda u, w=w, t=t: w.lerp(t, u) + Vector((0, -0.03, 0)),
                            lambda u, a: 0.05 * (1 - u) + 0.012, 12, 6, smooth=True))
    parts.append(cone(name + "_c", wrist, wrist + Vector((side * 0.25, -0.1, 0.42)), 0.06, 5))
    return K.join(name, parts)


def lash_wing_glow(name, side, seed=511):
    rng = random.Random(seed)
    b = K.Builder()
    n = 4
    fingers = [lash_finger(side, i, n) for i in range(n)]
    nrm = Vector((0, -1, 0))
    for w, t in fingers:
        # an ember vein down each bone, just in front of it
        pts = [w.lerp(t, k / 10) + Vector((0, -0.075, 0)) for k in range(11)]
        for p, q in zip(pts, pts[1:]):
            bar(b, p, q, 0.014, nrm)
        # side veins branching into the membrane
        for k in range(3):
            u = 0.25 + 0.22 * k
            root = w.lerp(t, u) + Vector((0, -0.04, 0))
            d = Vector((rng.uniform(-0.5, 0.5) * side, 0, -1)).normalized()
            jag = [root + d * (0.12 * j) + Vector((side * rng.uniform(-0.04, 0.04), -0.02, 0)) for j in range(4)]
            for p, q in zip(jag, jag[1:]):
                bar(b, p, q, 0.008, nrm)
    return b.build(name, smooth=False)


# ======================================================================================================
# Mercy's Radiance
# ======================================================================================================

SC_TOP = 2.7


def mercy_sceptre(name):
    pole = ringed_tube(name + "_p", -0.9, SC_TOP, 0.07,
                       [(0.0, 0.05, 0.02), (0.3, 0.03, 0.012), (0.36, 0.03, 0.012), (0.8, 0.035, 0.015),
                        (0.97, 0.06, 0.025)], taper=0.1, wrap=(0.05, 0.27, 5), nu=90, nr=10)
    pommel = moved(K.ico(name + "_o", 2, lambda d: 0.12, scale=(1, 1, 1.3)), (0, 0, -1.02))
    return K.join(name, [pole, pommel])


def mercy_head(name):
    b = K.Builder()
    for k in range(6):  # gold sepals cupping the bud, curling out at the tips
        a = k / 6 * TAU
        d = (P(0.55, a) + UP * 0.84).normalized()
        s = P(1, a + math.pi / 2)
        feather(b, P(0.08, a, SC_TOP + 0.05), d, s, 0.62, 0.15, 0.03, curve=0.0, col0=1.0, col1=0.85, notches=0,
                seed=520 + k)
    collar = K.tube(name + "_c", lambda u: P(0.11, u * TAU, SC_TOP + 0.02), lambda u, a: 0.035, 36, 6,
                    smooth=True, cap0=False, cap1=False)
    return K.join(name, [b.build(name + "_s", smooth=False), collar])


def mercy_petal(name):
    b = K.Builder()
    m = 14
    left, right = [], []
    for i in range(m + 1):
        t = i / m
        w = 0.36 * K.sinpi(t ** 0.75) ** 0.9 + 0.005
        z = t
        cup = 0.1 * K.sinpi(t)  # a slight cup toward -y
        left.append(Vector((w, -cup + 0.06 * (w / 0.36) ** 2, z)))
        right.append(Vector((-w, -cup + 0.06 * (w / 0.36) ** 2, z)))
    outline = left + right[::-1][1:-1]
    hn = Vector((0, 0.012, 0))
    quad_solid(b, [p + hn for p in outline], [p - hn for p in outline], [1.0] * len(outline))
    return b.build(name, smooth=False)


def mercy_wing(name, side, seed=531):
    rng = random.Random(seed)
    b = K.Builder()

    def arm(u):
        return Vector((side * (0.2 + 2.6 * u), 0.2 + 0.45 * u, 0.2 + 1.5 * math.sin(math.pi * 0.62 * u) - 0.2 * u))

    # broad rounded primaries, the outer ones longest, all soft (no notches)
    n_f = 10
    for i in range(n_f):
        f = i / (n_f - 1)
        root = arm(0.1 + 0.9 * f)
        d = Vector((side * (0.1 + 0.6 * f), 0.25, -(0.95 - 0.45 * f))).normalized()
        s = UP.cross(d).normalized() * side
        length = 1.2 + 1.3 * f ** 1.2 + rng.uniform(-0.05, 0.05)
        feather(b, root, d, s, length, 0.32, 0.05, curve=0.08, col0=1.0, col1=0.8, notches=0, seed=seed + i)
    # two rows of round coverts over the arm
    for row, (L, W, du) in enumerate(((0.85, 0.26, -0.05), (0.5, 0.2, 0.06))):
        for i in range(9):
            f = i / 8
            root = arm(0.04 + 0.9 * f) + Vector((0, -0.05 - 0.04 * row, 0.08 + du))
            d = Vector((side * 0.2, 0.2, -0.95)).normalized()
            s = UP.cross(d).normalized() * side
            feather(b, root, d, s, L * (1 - 0.25 * f), W, 0.05, curve=0.03, col0=1.0, col1=0.92, notches=0,
                    seed=seed + 50 + row * 20 + i)
    arm_tube = K.tube(name + "_a", arm, lambda u, a: 0.08 * (1 - 0.5 * u) + 0.02, 30, 7, smooth=True)
    return K.join(name, [b.build(name + "_f", smooth=False), arm_tube])


FAN_HALF = math.radians(40)


def mercy_fan(name, seed=541):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.006
    fwd = -math.pi / 2  # Blender -y = Roblox -Z (forward)
    a0, a1 = fwd - FAN_HALF, fwd + FAN_HALF

    def arc(r, w, col=1.0, gaps=0.0):
        n = 48
        for k in range(n):
            if gaps and rng.random() < gaps:
                continue
            t0, t1 = k / n, (k + 1) / n
            flat_bar(b, P(r, a0 + (a1 - a0) * t0), P(r, a0 + (a1 - a0) * t1), w, h, col)

    arc(1.0, 0.012)
    arc(0.96, 0.005, 0.8)
    arc(0.66, 0.008, 0.9)
    arc(0.36, 0.008, 0.9, 0.2)
    for a in (a0, a1):
        flat_bar(b, P(0.02, a), P(1.0, a), 0.01, h)
    # rays of light from the point
    for k in range(9):
        a = a0 + (a1 - a0) * (k + 0.5) / 9
        flat_bar(b, P(0.08, a), P(0.33, a), 0.005, h, 0.7)
    # petal outlines between the arcs (two rows), opening outward
    for row, (r_in, r_out, cnt) in enumerate(((0.38, 0.64, 5), (0.68, 0.94, 8))):
        for k in range(cnt):
            a = a0 + (a1 - a0) * (k + 0.5) / cnt
            half = (a1 - a0) / cnt * 0.38
            base, tip = P(r_in, a), P(r_out, a)
            mid_l, mid_r = P((r_in + r_out) * 0.52, a - half), P((r_in + r_out) * 0.52, a + half)
            for p, q in ((base, mid_l), (mid_l, tip), (base, mid_r), (mid_r, tip)):
                flat_bar(b, p, q, 0.005, h, 0.9)
            flat_bar(b, base, base.lerp(tip, 0.7), 0.003, h, 0.7)
    return b.build(name, smooth=False)


# ======================================================================================================
# Pact of Embers
# ======================================================================================================

PD_Z0, PD_LEN = 0.38, 2.0


def pd_centre(t):
    """The wavy blade's centre line (x) at t: five waves, calming toward the tip."""
    return 0.07 * math.sin(t * math.pi * 5) * (1 - 0.6 * t)


def pd_width(t):
    return 0.17 * (1 - t) ** 0.65 * (0.6 + 0.4 * K.smoothstep(0.0, 0.1, t)) + 0.006


def pact_dagger(name):
    b = K.Builder()
    m = 80
    for face in (1, -1):
        for side in (-1, 1):
            for i in range(m):
                t0, t1 = i / m, (i + 1) / m
                e0 = Vector((pd_centre(t0) + side * pd_width(t0), 0, PD_Z0 + PD_LEN * t0))
                e1 = Vector((pd_centre(t1) + side * pd_width(t1), 0, PD_Z0 + PD_LEN * t1))
                r0 = Vector((pd_centre(t0), face * (0.04 * (1 - t0) + 0.005), PD_Z0 + PD_LEN * t0))
                r1 = Vector((pd_centre(t1), face * (0.04 * (1 - t1) + 0.005), PD_Z0 + PD_LEN * t1))
                if side * face > 0:
                    b.f([b.v(e0), b.v(e1), b.v(r1), b.v(r0)], None, [0.95] * 4)
                else:
                    b.f([b.v(e0), b.v(r0), b.v(r1), b.v(e1)], None, [0.95] * 4)
    blade = b.build(name + "_b", smooth=False)
    grip = ringed_tube(name + "_g", -0.55, 0.3, 0.065, [(0.0, 0.03, 0.05), (0.5, 0.015, 0.06), (1.0, 0.03, 0.05)],
                       wrap=(0.1, 0.9, 6), nu=30, nr=8)
    parts = [blade, grip]
    for side in (-1, 1):  # the guard: two hooks curling down toward the hand
        parts.append(K.tube(name + "_h%d" % side,
                            lambda u, side=side: Vector((side * (0.05 + 0.32 * math.sin(u * 2.1)), 0,
                                                         0.34 + 0.12 * math.sin(u * 1.6) - 0.32 * u ** 2)),
                            lambda u, a: 0.05 * (1 - u) + 0.012, 16, 6, smooth=True))
    parts.append(moved(K.ico(name + "_o", 1, lambda d: 0.1, scale=(1, 1, 1.25)), (0, 0, -0.65)))
    return K.join(name, parts)


def pact_edge(name):
    b = K.Builder()
    m = 50
    for side in (-1, 1):
        pts = [Vector((pd_centre(i / m) + side * (pd_width(i / m) + 0.002), 0, PD_Z0 + PD_LEN * i / m))
               for i in range(m + 1)]
        for p, q in zip(pts, pts[1:]):
            bar(b, p, q, 0.01, Vector((0, 1, 0)))
    for face in (1, -1):  # a rune line burning down the middle of each face
        pts = [Vector((pd_centre(t), face * (0.04 * (1 - t) + 0.01), PD_Z0 + 0.12 + (PD_LEN - 0.5) * t))
               for t in (i / 30 for i in range(31))]
        band_along(b, pts, lambda p, face=face: Vector((0, face, 0)), 0.012, 0.005)
    return b.build(name, smooth=False)


def pact_horn(name):
    # out of the LEFT temple (Roblox -X = Blender +x), back and round in a ram's curl
    def c(u):
        a = u * math.pi * 1.55
        r = 0.42 * (1 - 0.45 * u)
        return Vector((0.38 + 0.12 * u + 0.05 * math.sin(a), 0.05 + r * math.sin(a), 0.42 + r * (1 - math.cos(a)) * 0.9
                       - 0.35 * u ** 2))

    def r(u, a):
        return 0.16 * (1 - u) ** 0.85 + 0.015 + 0.012 * max(0.0, math.sin(u * TAU * 9))

    return K.tube(name, c, r, 36, 10, smooth=True)


MASK_R = 0.66


def mask_point(a, z, r=MASK_R):
    return Vector((math.cos(a) * r, math.sin(a) * r, z))


def mask_t(a):
    return (a - MASK_A0) / (MASK_A1 - MASK_A0)


def mask_bottom(a):
    """The mask's jagged lower edge: low at the cheek, rising to a point at the ear."""
    t = mask_t(a)
    return -0.42 + 0.62 * t ** 1.3 + 0.045 * abs(math.sin(t * 19))


def mask_top(a):
    t = mask_t(a)
    return 0.44 - 0.2 * t ** 1.5


def mask_r(a):
    return MASK_R * (1 - 0.06 * mask_t(a))


MASK_A0, MASK_A1 = math.radians(-82), math.radians(-178)  # from just past the nose to the right ear


def pact_mask(name):
    b = K.Builder()
    n, m = 26, 16
    eye_a, eye_z = math.radians(-118), 0.1
    rows = []
    for i in range(n + 1):
        a = MASK_A0 + (MASK_A1 - MASK_A0) * i / n
        col = []
        for j in range(m + 1):
            z = mask_bottom(a) + (mask_top(a) - mask_bottom(a)) * j / m
            bulge = 0.02 * math.cos((z - 0.0) * 2)
            col.append((a, z, bulge))
        rows.append(col)
    for i in range(n):
        for j in range(m):
            cells = [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]]
            ca = sum(c[0] for c in cells) / 4
            cz = sum(c[1] for c in cells) / 4
            # the eye hole: a slanted almond
            if ((ca - eye_a) / 0.24) ** 2 + ((cz - eye_z - (ca - eye_a) * 0.25) / 0.085) ** 2 < 1:
                continue
            outer = [mask_point(a, z, mask_r(a) + bz + 0.035) for a, z, bz in cells]
            inner = [mask_point(a, z, mask_r(a) + bz - 0.01) for a, z, bz in cells]
            quad_solid(b, outer, inner, [0.9] * 4)
    # a ridge over the brow
    pts = [mask_point(MASK_A0 + (MASK_A1 - MASK_A0) * k / 20, mask_top(MASK_A0 + (MASK_A1 - MASK_A0) * k / 20) - 0.04,
                      mask_r(MASK_A0 + (MASK_A1 - MASK_A0) * k / 20) + 0.05) for k in range(21)]
    ridge = K.tube(name + "_r", lambda u: pts[min(int(u * 20), 19)].lerp(pts[min(int(u * 20), 19) + 1],
                                                                          u * 20 - min(int(u * 20), 19)),
                   lambda u, a: 0.03, 40, 5, smooth=True)
    return K.join(name, [b.build(name + "_m", smooth=False), ridge])


def pact_mask_cracks(name, seed=551):
    rng = random.Random(seed)
    b = K.Builder()
    for k in range(4):
        a = MASK_A0 + (MASK_A1 - MASK_A0) * rng.uniform(0.05, 0.7)
        z = rng.uniform(-0.3, 0.38)
        pts = []
        for j in range(7):
            pts.append((a, z))
            a += (MASK_A1 - MASK_A0) * rng.uniform(-0.06, 0.06)
            z += rng.uniform(-0.12, 0.12)
            z = max(mask_bottom(a) + 0.03, min(mask_top(a) - 0.05, z))
        world = [mask_point(aa, zz, mask_r(aa) + 0.06) for aa, zz in pts]
        for p, q in zip(world, world[1:]):
            n = Vector((p.x + q.x, p.y + q.y, 0)).normalized()
            bar(b, p, q, 0.006, n)
    # a burning rim round the eye hole
    eye_a, eye_z = math.radians(-118), 0.1
    ring = []
    for k in range(25):
        t = k / 24 * TAU
        aa = eye_a + 0.25 * math.cos(t)
        ring.append(mask_point(aa, eye_z + 0.09 * math.sin(t) + (aa - eye_a) * 0.25, mask_r(aa) + 0.06))
    for p, q in zip(ring, ring[1:]):
        bar(b, p, q, 0.008, Vector((p.x, p.y, 0)).normalized())
    return b.build(name, smooth=False)


def pact_brand(name, seed=561):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.015
    flat_ring(b, 0.8, 0.05, h, 96)
    flat_ring(b, 0.68, 0.015, h, 96, 0.8)
    # 14 flame tongues licking outward, each bent like a flame
    for k in range(14):
        a = k / 14 * TAU
        d, s = P(1, a), P(1, a + math.pi / 2)
        L = rng.uniform(0.15, 0.22)
        root = d * 0.82
        tip = d * (0.84 + L) + s * 0.05
        tri_solid(b, root + s * 0.05, tip, root - s * 0.05, UP, h * 0.8, (1.0, 0.6, 1.0))
    # jagged inner ring
    pts = [P(0.5 + (0.04 if k % 2 else -0.03), k / 36 * TAU) for k in range(37)]
    for p, q in zip(pts, pts[1:]):
        flat_bar(b, p, q, 0.01, h, 0.9)
    # a slanted dagger in the middle, point down-left
    d = Vector((-0.6, -0.8, 0)).normalized()
    s = Vector((-d.y, d.x, 0))
    flat_blade(b, -d * 0.18, d, s, 0.55, 0.08, h, 1.0, 0.7)
    flat_bar(b, -d * 0.18, -d * 0.4, 0.03, h, 0.8)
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

    # Halo of Judgement
    s = {"HaloRing": halo_ring("HaloRing"), "HaloFire": halo_fire("HaloFire")}
    export_kit("Halo", {}, s)
    hide_all()
    place(s["HaloRing"], M["white"], (0, 0, 0), (60, 0, 0), 3.5)
    place(s["HaloFire"], M["goldglow"], (0, 0, 0), (60, 0, 0), 3.5)
    show(list(s.values()))
    render("halo_meshes.png", (0, -30, 0), (90, 0, 0), 9)

    # Hellfire Lash
    g = {"Handle": {"LashHandle": lash_handle("LashHandle")},
         "WingL": {"LashWingL": lash_wing("LashWingL", 1), "LashWingGlowL": lash_wing_glow("LashWingGlowL", 1)},
         "WingR": {"LashWingR": lash_wing("LashWingR", -1), "LashWingGlowR": lash_wing_glow("LashWingGlowR", -1)}}
    s = {"LashTip": lash_tip("LashTip")}
    rep = export_kit("Lash", g, s)
    hide_all()
    assemble({"LashHandle": (g["Handle"]["LashHandle"], M["iron"])}, rep["groups"]["Handle"], M, Vector((-6, 0, 0)))
    for side in ("L", "R"):
        assemble({"LashWing" + side: (g["Wing" + side]["LashWing" + side], M["iron"]),
                  "LashWingGlow" + side: (g["Wing" + side]["LashWingGlow" + side], M["ember"])},
                 rep["groups"]["Wing" + side], M, Vector((1, 0, 0)))
    place(s["LashTip"], M["ember"], (-4, 0, 0))
    show(list(g["Handle"].values()) + list(g["WingL"].values()) + list(g["WingR"].values()) + list(s.values()))
    render("lash_meshes.png", (-1, -30, 1), (90, 0, 0), 14)

    # Mercy's Radiance
    g = {"Sceptre": {"MercySceptre": mercy_sceptre("MercySceptre"), "MercyHead": mercy_head("MercyHead")},
         "WingL": {"MercyWingL": mercy_wing("MercyWingL", 1)}, "WingR": {"MercyWingR": mercy_wing("MercyWingR", -1)},
         "Fan": {"MercyFan": mercy_fan("MercyFan")}}
    s = {"MercyPetal": mercy_petal("MercyPetal")}
    rep = export_kit("Mercy", g, s)
    hide_all()
    assemble({"MercySceptre": (g["Sceptre"]["MercySceptre"], M["white"]),
              "MercyHead": (g["Sceptre"]["MercyHead"], M["gold"])}, rep["groups"]["Sceptre"], M, Vector((-7, 0, -1)))
    assemble({"MercyWingL": (g["WingL"]["MercyWingL"], M["sky"])}, rep["groups"]["WingL"], M, Vector((0, 0, 0)))
    assemble({"MercyWingR": (g["WingR"]["MercyWingR"], M["sky"])}, rep["groups"]["WingR"], M, Vector((0, 0, 0)))
    assemble({"MercyFan": (g["Fan"]["MercyFan"], M["goldglow"])}, rep["groups"]["Fan"], M, Vector((7, 0, 0)))
    g["Fan"]["MercyFan"].scale = (4, 4, 4)
    g["Fan"]["MercyFan"].location = Vector((7, 3, 2))
    g["Fan"]["MercyFan"].rotation_euler = (math.radians(70), 0, 0)
    place(s["MercyPetal"], M["goldglow"], (-4, 0, 2))
    show(list(g["Sceptre"].values()) + [g["WingL"]["MercyWingL"], g["WingR"]["MercyWingR"], g["Fan"]["MercyFan"]]
         + list(s.values()))
    render("mercy_meshes.png", (0, -40, 1), (90, 0, 0), 20)

    # Pact of Embers
    g = {"Dagger": {"PactDagger": pact_dagger("PactDagger"), "PactEdge": pact_edge("PactEdge")},
         "Horn": {"PactHorn": pact_horn("PactHorn")},
         "Mask": {"PactMask": pact_mask("PactMask"), "PactMaskCracks": pact_mask_cracks("PactMaskCracks")}}
    s = {"PactBrand": pact_brand("PactBrand")}
    rep = export_kit("Pact", g, s)
    hide_all()
    assemble({"PactDagger": (g["Dagger"]["PactDagger"], M["iron"]),
              "PactEdge": (g["Dagger"]["PactEdge"], M["ember"])}, rep["groups"]["Dagger"], M, Vector((-3, 0, -1)))
    assemble({"PactHorn": (g["Horn"]["PactHorn"], M["horn"])}, rep["groups"]["Horn"], M, Vector((0, 0, 0)))
    assemble({"PactMask": (g["Mask"]["PactMask"], M["iron"]),
              "PactMaskCracks": (g["Mask"]["PactMaskCracks"], M["ember"])}, rep["groups"]["Mask"], M,
             Vector((0, 0, 0)))
    place(s["PactBrand"], M["ember"], (3.2, 0, 0), (90, 0, 0), 1.2)
    show(list(g["Dagger"].values()) + list(g["Horn"].values()) + list(g["Mask"].values()) + list(s.values()))
    render("pact_meshes.png", (-1, -20, 0.5), (90, 0, 0), 8)
    render("pact_head.png", (-3, -5, 0.6), (85, 0, -32), 2.4)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitBatch3.blend"))


if __name__ == "__main__":
    main()
