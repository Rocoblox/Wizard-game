"""Legendary A1 Seraph's Verdict meshes (vault Wizard Legendary Abilities.md, look target from the owner's reels:
the Unity reel's gold winged sword (~51 s) and gold ground burst (~41.5 s), the fighter reel's light pillar).
Built with the helpers in vfxkit.py. Exported alone as Assets/Export/VfxMeshes/VfxKitSeraph.fbx
(+ VfxKitSeraph.json: Roblox sizes, and for multi-part pieces the offset of each part from its group origin).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_legend_seraph.py

Units: Blender units = studs (Studio divides the imported sizes by 100 like the rest of the kit).
Axes: Blender +Z = Roblox up; the importer turns meshes 180 degrees about Y (Roblox X = -Blender x,
Roblox Z = +Blender y). Offsets in the JSON are already in Roblox axes.

Meshes:
  Sword group (origin = the centre of the crossguard; the blade points up +Y, its flat faces toward +-Z):
    SeraphBlade      dark steel: a lozenge greatsword blade 7 long with a central ridge and a fuller, the grip
                     with wrapped ridges, a faceted pommel stone. Drawn dark metal.
    SeraphBladeEdge  the two cutting edges and the fuller line as thin bands just proud of the steel, joined at
                     the tip. Drawn Neon gold (the white-hot edge of the reel's sword).
    SeraphGuard      the crossguard with flared ends, a sunburst halo ring standing in the blade's plane behind
                     the guard, and two fans of golden feathers sweeping up and out from the guard. Drawn gold.
  SeraphWingL / SeraphWingR  big back wings (span ~7, height ~6.5), three layers of feathers (coverts,
                     secondaries, long primaries) on a curved arm; the root at the inner bottom corner. L sits on
                     the caster's left (Roblox -X), R on the right. Root offsets in the JSON.
  SeraphHalo         a thin double ring with 36 fine rays and 6 small diamond studs, lying flat (XZ), radius 1.
  SeraphSigil        the ground warning, flat (XZ), radius 1: an outer double ring, a band of angular glyph bars,
                     12 long feather blades and 48 thin rays, an inner ring with ticks, a small centre ring.
                     No stars, crosses or pentagrams (kids' game).
  SeraphCracks       a flat web of jagged glowing cracks radiating from the centre to radius 1 with branches,
                     thick at the centre, hair-thin at the ends. Drawn Neon gold, cooled to ember by the game.
  SeraphSlab1-3 + SeraphSeam1-3  jagged leaning rock slabs (base at -Y) and, in the same group, the glowing seam
                     cracks running up their faces (offsets in the JSON). Slab drawn as rock, seam Neon gold.
  SeraphCrown        the impact's crown of light: 22 jagged spikes in a ring leaning outward plus a tall
                     centre spike, base at -Y. Drawn Neon (white core copy inside a gold copy).
  SeraphFeather      one feather (1 long) with a quill and a vane, for drifting feathers.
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


def to_roblox(v):
    """A Blender offset -> Roblox axes (X = -x, Y = z, Z = y)."""
    return [round(-v[0], 4), round(v[2], 4), round(v[1], 4)]


def quad_solid(b, pts_top, pts_bot, cols=None):
    """A closed solid between two matching outlines (top and bottom loops)."""
    n = len(pts_top)
    c = cols or [1.0] * n
    top = [b.v(p) for p in pts_top]
    bot = [b.v(p) for p in pts_bot]
    b.f(top, [(i / n, 1) for i in range(n)], c)
    b.f(bot[::-1], [(i / n, 0) for i in range(n)][::-1], c[::-1])
    for i in range(n):
        i2 = (i + 1) % n
        b.f([top[i], bot[i], bot[i2], top[i2]], [(i / n, 1), (i / n, 0), (i2 / n, 0), (i2 / n, 1)],
            [c[i], c[i], c[i2], c[i2]])


def feather(b, root, d, s, length, width, thick, curve=0.12, col0=1.0, col1=0.55, notches=3, seed=0):
    """A feather: a vane outline (rounded root, widest at 35%, pointed tip, a few notches on the trailing side)
    bent slightly along s, from root along d (unit), flat in the d/s plane, thickness thick."""
    rng = random.Random(seed)
    n = d.cross(s).normalized()
    m = 10
    left, right = [], []
    for i in range(m + 1):
        t = i / m
        w = width * (K.sinpi(t ** 0.6) ** 0.8) * (0.35 + 0.65 * K.smoothstep(0.0, 0.12, t))
        bend = s * curve * length * t * t
        p = root + d * (length * t) + bend
        notch = 1.0
        if 0.3 < t < 0.9 and notches and rng.random() < notches / m:
            notch = 0.55
        left.append((p + s * w * 0.75, t))
        right.append((p - s * w * notch, t))
    outline = [q for q, _ in left] + [q for q, _ in right[::-1]]
    ts = [t for _, t in left] + [t for _, t in right[::-1]]
    cols = [col0 + (col1 - col0) * t for t in ts]
    h = thick / 2
    quad_solid(b, [p + n * h for p in outline], [p - n * h for p in outline], cols)
    # the quill: one thin raised spine along the middle (root to 85%, bent like the vane)
    q = width * 0.06
    mid = root + d * length * 0.45 + s * curve * length * 0.2
    tip = root + d * length * 0.85 + s * curve * length * 0.72
    hi = n * h * 1.7
    quad_solid(b, [root + s * q + hi, mid + s * q * 0.7 + hi, tip + hi, mid - s * q * 0.7 + hi, root - s * q + hi],
               [root + s * q, mid + s * q * 0.7, tip, mid - s * q * 0.7, root - s * q], [col0] * 5)


# ===== the sword =====

BLADE_LEN = 7.0
BLADE_W = 0.62


def blade_width(t):
    """Half width of the blade at t (0 = guard, 1 = tip)."""
    w = BLADE_W * (1.0 - 0.18 * t)
    if t > 0.82:
        w *= max(0.0, 1 - (t - 0.82) / 0.18) ** 0.9
    return max(w, 0.0)


def seraph_blade(name):
    b = K.Builder()
    m = 40
    ridge = 0.13
    # blade: lozenge section (left edge, front ridge, right edge, back ridge), Blender: width along x, flat
    # faces toward +-y, length along +z (= Roblox up)
    rings = []
    for i in range(m + 1):
        t = i / m
        w = blade_width(t)
        z = 0.25 + BLADE_LEN * t
        r = ridge * (1 - t * 0.6) if w > 0 else 0
        rings.append([b.v((-w, 0, z)), b.v((0, -r, z)), b.v((w, 0, z)), b.v((0, r, z))])
    for i in range(m):
        t0, t1 = i / m, (i + 1) / m
        for k in range(4):
            k2 = (k + 1) % 4
            col = 0.55 + 0.45 * (k % 2)
            b.f([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]],
                [(t0, k / 4), (t0, k2 / 4), (t1, k2 / 4), (t1, k / 4)], [col] * 4)
    b.f([rings[0][3], rings[0][2], rings[0][1], rings[0][0]], None, [0.5] * 4)
    # grip: a tube with wrapped ridges, then the pommel stone
    blade = b.build(name + "_b", smooth=False)

    def gc(u):
        return (0, 0, -0.2 - 1.7 * u)

    def gr(u, _a):
        return 0.16 + 0.025 * math.sin(u * TAU * 9) + 0.03 * (1 - K.smoothstep(0.0, 0.1, u))

    grip = K.tube(name + "_g", gc, gr, 72, 10, smooth=True)
    pommel = K.ico(name + "_p", 1, lambda d: 0.3 * (1 + 0.25 * abs(d.z)), smooth=False, scale=(1, 0.75, 1.3))
    pommel.location = (0, 0, -2.15)
    bpy.context.view_layer.update()
    for v in pommel.data.vertices:
        v.co.z -= 2.15
    pommel.location = (0, 0, 0)
    return K.join(name, [blade, grip, pommel])


def seraph_blade_edge(name):
    b = K.Builder()
    m = 40
    band = 0.1
    proud = 0.045
    for side in (-1, 1):
        outer, inner = [], []
        for i in range(m + 1):
            t = i / m
            w = blade_width(t)
            z = 0.25 + BLADE_LEN * t
            outer.append((side * (w + proud), z))
            inner.append((side * max(w - band * (1 - t * 0.7), 0.0), z))
        for i in range(m):
            t0, t1 = i / m, (i + 1) / m
            h0, h1 = 0.05 * (1 - t0 * 0.6), 0.05 * (1 - t1 * 0.6)
            a, c = outer[i], outer[i + 1]
            d0, e = inner[i], inner[i + 1]
            col0, col1 = 1.0 - 0.2 * t0, 1.0 - 0.2 * t1
            quad_solid(b, [(a[0], h0, a[1]), (c[0], h1, c[1]), (e[0], h1, e[1]), (d0[0], h0, d0[1])],
                       [(a[0], -h0, a[1]), (c[0], -h1, c[1]), (e[0], -h1, e[1]), (d0[0], -h0, d0[1])],
                       [col0, col1, col1, col0])
    # the fuller line: a thin glowing groove down the middle of both faces
    for face in (-1, 1):
        z0, z1 = 0.6, 0.25 + BLADE_LEN * 0.74
        y = face * 0.125
        quad_solid(b, [(-0.045, y + face * 0.02, z0), (-0.02, y * 0.5 + face * 0.02, z1),
                       (0.02, y * 0.5 + face * 0.02, z1), (0.045, y + face * 0.02, z0)],
                   [(-0.045, y - face * 0.02, z0), (-0.02, y * 0.5 - face * 0.02, z1),
                    (0.02, y * 0.5 - face * 0.02, z1), (0.045, y - face * 0.02, z0)])
    return b.build(name, smooth=False)


def seraph_guard(name, seed=101):
    rng = random.Random(seed)
    b = K.Builder()
    # crossguard: a flat bar flaring at both ends, slightly swept up
    pts = []
    for i in range(13):
        s = -1 + 2 * i / 12
        x = s * 1.25
        z = 0.1 * s * s
        hgt = 0.16 + 0.14 * K.smoothstep(0.6, 1.0, abs(s))
        pts.append((x, z, hgt))
    top_pts, bot_pts = [], []
    for x, z, hgt in pts:
        top_pts.append((x, z + hgt))
    for x, z, hgt in pts[::-1]:
        bot_pts.append((x, z - hgt * 0.7))
    outline = top_pts + bot_pts
    quad_solid(b, [(x, 0.2, z) for x, z in outline], [(x, -0.2, z) for x, z in outline])
    # the sunburst halo standing in the blade's plane (Blender XZ), centred a little above the guard
    cz = 0.75
    n = 72
    for r0, w in ((1.05, 0.07), (1.2, 0.035)):
        o, inn = [], []
        for k in range(n):
            a = k / n * TAU
            o.append((math.cos(a) * (r0 + w / 2), math.sin(a) * (r0 + w / 2)))
            inn.append((math.cos(a) * (r0 - w / 2), math.sin(a) * (r0 - w / 2)))
        for k in range(n):
            k2 = (k + 1) % n
            quad_solid(b, [(o[k][0], 0.03, cz + o[k][1]), (o[k2][0], 0.03, cz + o[k2][1]),
                           (inn[k2][0], 0.03, cz + inn[k2][1]), (inn[k][0], 0.03, cz + inn[k][1])],
                       [(o[k][0], -0.03, cz + o[k][1]), (o[k2][0], -0.03, cz + o[k2][1]),
                        (inn[k2][0], -0.03, cz + inn[k2][1]), (inn[k][0], -0.03, cz + inn[k][1])])
    for k in range(28):
        a = k / 28 * TAU
        L = 0.28 if k % 2 == 0 else 0.16
        p0 = Vector((math.cos(a) * 1.23, 0, cz + math.sin(a) * 1.23))
        d = Vector((math.cos(a), 0, math.sin(a)))
        s = Vector((-math.sin(a), 0, math.cos(a)))
        feather(b, p0, d, s, L, 0.035, 0.03, curve=0.0, notches=0, seed=k)
    # two big wings of golden feathers sweeping up and out from the guard beside the blade (the reel's sword)
    for side in (-1, 1):
        for row, (count, L0, L1, a0, a1, wd, ly) in enumerate(((11, 1.6, 3.4, 12, 78, 0.24, -0.06),
                                                               (8, 0.9, 1.7, 20, 70, 0.2, 0.06))):
            for i in range(count):
                f = i / (count - 1)
                ang = math.radians(a0 + (a1 - a0) * f)
                d = Vector((side * math.cos(ang), 0, math.sin(ang)))
                s_ = Vector((-d.z * side, 0, d.x * side)).normalized()
                length = L0 + (L1 - L0) * math.sin(math.pi * (0.15 + 0.7 * f)) + rng.uniform(-0.1, 0.1)
                root = Vector((side * (0.45 + 0.2 * f), ly + rng.uniform(-0.02, 0.02), 0.2 + 0.15 * f))
                feather(b, root, d, s_ * -1, length, wd, 0.05, curve=0.18, col0=1.0, col1=0.7,
                        notches=2, seed=side * 10 + i + row * 40)
    return b.build(name, smooth=False)


# ===== back wings =====

def seraph_wing(name, side, seed=111):
    """side = +1: built along Blender +x (the importer mirrors x, so +1 ends on Roblox -X = the caster's left)."""
    rng = random.Random(seed)
    b = K.Builder()
    # the arm: a curve from the root up and out, then sweeping out and slightly down to the wrist
    def arm(u):
        x = side * (0.3 + 3.0 * u)
        z = 0.2 + 2.6 * math.sin(math.pi * 0.62 * u) - 0.4 * u * u
        y = 0.35 * u  # swept back a little (Roblox +Z = behind the caster)
        return Vector((x, y, z))

    rows = (
        # (count, from u, to u, base length, extra, width, angle from down (deg), layer y, colour)
        (14, 0.05, 1.0, 1.2, 0.5, 0.34, 200, -0.05, 1.0),   # coverts, short, near the arm
        (12, 0.0, 0.78, 2.6, 0.9, 0.38, 195, 0.0, 0.92),    # secondaries
        (9, 0.72, 1.0, 3.6, 1.4, 0.36, 160, 0.05, 0.85),    # primaries, long, at the wing tip
    )
    for count, u0, u1, L, extra, wdt, ang0, ly, col in rows:
        for i in range(count):
            f = i / max(count - 1, 1)
            u = u0 + (u1 - u0) * f
            root = arm(u) + Vector((0, ly + rng.uniform(-0.02, 0.02), 0))
            # pointing down and out; the primaries fan from down-out to out
            a = math.radians(ang0 - 70 * f * (1 if ang0 < 180 else 0.6))
            d = Vector((side * math.sin(a) * -1 if False else side * abs(math.sin(a)) * (0.25 + 0.75 * f),
                        0.08, -abs(math.cos(a)))).normalized()
            if ang0 < 180:  # primaries: from pointing down-out to pointing out
                k = f
                d = Vector((side * (0.35 + 0.65 * k), 0.08, -(1 - 0.85 * k))).normalized()
            s = Vector((0, 1, 0)).cross(d).normalized() * side
            length = L + extra * math.sin(math.pi * (0.2 + 0.7 * f)) + rng.uniform(-0.1, 0.1)
            feather(b, root, d, s, length, wdt, 0.06, curve=0.1, col0=col, col1=col * 0.65, notches=3,
                    seed=int(seed + i * 7 + L * 13))
    # the arm itself: a tapering tube covered by the coverts
    def ac(u):
        return arm(u)

    def ar(u, _a):
        return 0.22 * (1 - 0.6 * u) + 0.03

    # a row of small scale-like coverts over the top edge (instead of a bare arm)
    for i in range(18):
        f = i / 17
        u = 0.02 + 0.95 * f
        root = arm(u) + Vector((0, -0.09, 0.18))
        d = Vector((side * 0.35, 0.05, -1)).normalized()
        sv = Vector((0, 1, 0)).cross(d).normalized() * side
        feather(b, root, d, sv, 0.75 - 0.25 * f, 0.3, 0.06, curve=0.05, col0=1.0, col1=0.85, notches=0,
                seed=seed + 500 + i)
    return b.build(name, smooth=False)


# ===== halo, sigil, cracks =====

def flat_ring(b, r, w, h, n=96, col=1.0):
    o, inn = [], []
    for k in range(n):
        a = k / n * TAU
        o.append((math.cos(a) * (r + w / 2), math.sin(a) * (r + w / 2)))
        inn.append((math.cos(a) * (r - w / 2), math.sin(a) * (r - w / 2)))
    for k in range(n):
        k2 = (k + 1) % n
        quad_solid(b, [(o[k][0], o[k][1], h), (o[k2][0], o[k2][1], h), (inn[k2][0], inn[k2][1], h),
                       (inn[k][0], inn[k][1], h)],
                   [(o[k][0], o[k][1], -h), (o[k2][0], o[k2][1], -h), (inn[k2][0], inn[k2][1], -h),
                    (inn[k][0], inn[k][1], -h)], [col] * 4)


def flat_blade(b, p0, d, s, length, width, h, col0=1.0, col1=0.5):
    n = Vector((0, 0, 1))
    prof = [p0, p0 + d * length * 0.2 + s * width, p0 + d * length, p0 + d * length * 0.2 - s * width]
    quad_solid(b, [p + n * h for p in prof], [p - n * h for p in prof], [col0, col0, col1, col0])


def seraph_halo(name):
    b = K.Builder()
    flat_ring(b, 1.0, 0.05, 0.02, 96)
    flat_ring(b, 0.88, 0.025, 0.015, 96, 0.8)
    for k in range(36):
        a = k / 36 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-math.sin(a), math.cos(a), 0))
        L = 0.3 if k % 3 == 0 else 0.16
        flat_blade(b, d * 1.02, d, s, L, 0.018, 0.012, 1.0, 0.4)
    for k in range(6):
        a = k / 6 * TAU + TAU / 12
        c = Vector((math.cos(a), math.sin(a), 0)) * 0.94
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-math.sin(a), math.cos(a), 0))
        quad_solid(b, [c + d * 0.09 + Vector((0, 0, 0.03)), c + s * 0.05 + Vector((0, 0, 0.03)),
                       c - d * 0.09 + Vector((0, 0, 0.03)), c - s * 0.05 + Vector((0, 0, 0.03))],
                   [c + d * 0.09, c + s * 0.05, c - d * 0.09, c - s * 0.05])
    return b.build(name, smooth=False)


def seraph_sigil(name, seed=121):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.006
    flat_ring(b, 1.0, 0.018, h, 160)
    flat_ring(b, 0.955, 0.008, h, 160, 0.8)
    flat_ring(b, 0.78, 0.008, h, 128, 0.8)
    flat_ring(b, 0.74, 0.014, h, 128)
    flat_ring(b, 0.3, 0.012, h, 96)
    flat_ring(b, 0.12, 0.01, h, 64)
    # the glyph band between 0.78 and 0.955: angular bars in 48 cells (no stars, crosses or pentagrams)
    cells = 48
    for k in range(cells):
        a0 = k / cells * TAU
        da = TAU / cells
        kind = rng.randrange(4)
        def P(r, a):
            return Vector((math.cos(a) * r, math.sin(a) * r, 0))
        bars = []
        if kind == 0:
            bars = [(P(0.80, a0 + da * 0.2), P(0.93, a0 + da * 0.2)), (P(0.93, a0 + da * 0.2), P(0.93, a0 + da * 0.7))]
        elif kind == 1:
            bars = [(P(0.81, a0 + da * 0.5), P(0.93, a0 + da * 0.5)), (P(0.93, a0 + da * 0.2), P(0.93, a0 + da * 0.8))]
        elif kind == 2:
            bars = [(P(0.80, a0 + da * 0.25), P(0.92, a0 + da * 0.75)), (P(0.82, a0 + da * 0.75), P(0.90, a0 + da * 0.55))]
        else:
            bars = [(P(0.80, a0 + da * 0.3), P(0.80, a0 + da * 0.7)), (P(0.80, a0 + da * 0.5), P(0.93, a0 + da * 0.5)),
                    (P(0.93, a0 + da * 0.3), P(0.93, a0 + da * 0.7))]
        for p, q in bars:
            d = (q - p)
            if d.length < 1e-4:
                continue
            s = Vector((-d.y, d.x, 0)).normalized() * 0.0065
            quad_solid(b, [p + s + Vector((0, 0, h)), q + s + Vector((0, 0, h)), q - s + Vector((0, 0, h)),
                           p - s + Vector((0, 0, h))], [p + s, q + s, q - s, p - s], [0.9] * 4)
    # 12 long feather blades from the inner ring out to the glyph ring, 48 thin rays between
    for k in range(12):
        a = k / 12 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-math.sin(a), math.cos(a), 0))
        flat_blade(b, d * 0.31, d, s, 0.42, 0.035, h, 1.0, 0.6)
    for k in range(48):
        if k % 4 == 0:
            continue
        a = k / 48 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-math.sin(a), math.cos(a), 0))
        flat_blade(b, d * 0.32, d, s, 0.2 + 0.12 * (k % 2), 0.008, h, 0.9, 0.4)
    # ticks on the inner ring
    for k in range(24):
        a = k / 24 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-math.sin(a), math.cos(a), 0))
        flat_blade(b, d * 0.13, d, s, 0.1, 0.01, h, 0.9, 0.6)
    return b.build(name, smooth=False)


def seraph_cracks(name, seed=131, mains=14):
    rng = random.Random(seed)
    b = K.Builder()

    def crack(p, ang, length, width, depth):
        pts = [p]
        steps = max(4, int(length / 0.06))
        a = ang
        for i in range(steps):
            a += rng.uniform(-0.45, 0.45)
            a = ang + max(-0.5, min(0.5, a - ang))
            pts.append(pts[-1] + Vector((math.cos(a), math.sin(a), 0)) * (length / steps))
        for i in range(len(pts) - 1):
            t0, t1 = i / (len(pts) - 1), (i + 1) / (len(pts) - 1)
            p0, p1 = pts[i], pts[i + 1]
            d = (p1 - p0).normalized()
            s = Vector((-d.y, d.x, 0))
            w0, w1 = width * (1 - t0) ** 1.2 + 0.003, width * (1 - t1) ** 1.2 + 0.003
            hz = 0.008
            quad_solid(b, [p0 + s * w0 + Vector((0, 0, hz)), p1 + s * w1 + Vector((0, 0, hz)),
                           p1 - s * w1 + Vector((0, 0, hz)), p0 - s * w0 + Vector((0, 0, hz))],
                       [p0 + s * w0, p1 + s * w1, p1 - s * w1, p0 - s * w0],
                       [1 - 0.5 * t0, 1 - 0.5 * t1, 1 - 0.5 * t1, 1 - 0.5 * t0])
            if depth > 0 and 0.15 < t0 < 0.8 and rng.random() < 0.12:
                side = rng.choice((-1, 1))
                crack(p0, math.atan2(d.y, d.x) + side * rng.uniform(0.4, 0.9), length * (1 - t0) * 0.45,
                      w0 * 0.6, depth - 1)
        return pts

    for k in range(mains):
        a = k / mains * TAU + rng.uniform(-0.15, 0.15)
        crack(Vector((math.cos(a), math.sin(a), 0)) * 0.04, a, rng.uniform(0.82, 0.98), 0.03, 2)
    # a short ring of crushed cracks round the centre
    for k in range(10):
        a = k / 10 * TAU
        crack(Vector((math.cos(a), math.sin(a), 0)) * 0.12, a + math.pi / 2, 0.11, 0.012, 0)
    return b.build(name, smooth=False)


# ===== slabs, seams, crown, feather =====

def slab_pair(i, seed):
    """A jagged leaning slab (base at z=0) and its glowing seam cracks; returns (slab, seam)."""
    rng = random.Random(seed)
    b = K.Builder()
    n = 9
    w, dep, hgt = 1.0, 0.7, 2.2 + 0.4 * i
    levels = 6
    lean = Vector((0.15, -0.1, 0))
    angs = [k / n * TAU + rng.uniform(-0.2, 0.2) for k in range(n)]
    rad = [rng.uniform(0.8, 1.1) for _ in range(n)]
    rings = []
    for lv in range(levels):
        f = lv / (levels - 1)
        z = -0.3 + (hgt * 0.92 + 0.3) * f
        shrink = 1.0 - 0.6 * f ** 1.3
        ring = []
        for k in range(n):
            r = rad[k] * shrink * rng.uniform(0.88, 1.08)
            ring.append(b.v((math.cos(angs[k]) * w * r + lean.x * f, math.sin(angs[k]) * dep * r + lean.y * f,
                             z + (rng.uniform(-0.12, 0.25) * f if lv == levels - 1 else rng.uniform(-0.05, 0.05)))))
        rings.append(ring)
    peak = b.v((lean.x + rng.uniform(-0.15, 0.2), lean.y + rng.uniform(-0.08, 0.05), hgt * 1.08))
    base = [b.verts[i] for i in rings[0]]
    top = [b.verts[i] for i in rings[1]]
    for lv in range(levels - 1):
        for k in range(n):
            k2 = (k + 1) % n
            c = 0.5 + 0.4 * rng.random()
            b.f([rings[lv][k], rings[lv][k2], rings[lv + 1][k2], rings[lv + 1][k]], None, [c] * 4)
    for k in range(n):
        k2 = (k + 1) % n
        b.f([rings[-1][k], rings[-1][k2], peak], None, [0.9, 0.9, 1.0])
    b.f([rings[0][k] for k in range(n)][::-1], None, [0.4] * n)
    top = [b.verts[i] for i in rings[-1]]
    slab = b.build("SeraphSlab%d" % i, smooth=False)
    # seams: 2-3 jagged cracks climbing the front faces (toward Blender -y = Roblox +Z... the game faces it)
    sb = K.Builder()
    for c in range(rng.randint(2, 3)):
        k = rng.randrange(n)
        k2 = (k + 1) % n
        f0 = rng.uniform(0.25, 0.75)
        p = base[k].lerp(base[k2], f0)
        q = top[k].lerp(top[k2], f0)
        nrm = (base[k2] - base[k]).cross(q - p).normalized()
        steps = 9
        prev = p
        for sidx in range(1, steps + 1):
            t = sidx / steps
            nxt = p.lerp(q, t) + (base[k2] - base[k]).normalized() * rng.uniform(-0.1, 0.1)
            d = (nxt - prev)
            s = d.cross(nrm).normalized()
            wd = 0.05 * (1 - t * 0.7)
            off = nrm * 0.035
            quad_solid(sb, [prev + s * wd + off * 2, nxt + s * wd * 0.8 + off * 2, nxt - s * wd * 0.8 + off * 2,
                            prev - s * wd + off * 2],
                       [prev + s * wd, nxt + s * wd * 0.8, nxt - s * wd * 0.8, prev - s * wd], [1 - 0.5 * t] * 4)
            prev = nxt
    seam = sb.build("SeraphSeam%d" % i, smooth=False)
    return slab, seam


def seraph_crown(name, seed=141):
    rng = random.Random(seed)
    b = K.Builder()

    def spike(base, d, length, width, col=1.0):
        s = Vector((0, 0, 1)).cross(d)
        if s.length < 1e-3:
            s = Vector((1, 0, 0))
        s.normalize()
        n = d.cross(s).normalized()
        # a jagged spike: 5-point outline with a kink, thin along n
        pts = [base + s * width, base + d * length * 0.45 + s * width * 0.5 + n * 0.02,
               base + d * length * 0.55 - s * width * 0.15, base + d * length, base - s * width]
        quad_solid(b, [p + n * width * 0.25 for p in pts], [p - n * width * 0.25 for p in pts],
                   [col, col * 0.9, col * 0.8, col * 0.5, col])

    for k in range(22):
        a = k / 22 * TAU + rng.uniform(-0.08, 0.08)
        out = Vector((math.cos(a), math.sin(a), 0))
        lean = rng.uniform(0.25, 0.7)
        d = (out * lean + Vector((0, 0, 1))).normalized()
        spike(out * rng.uniform(0.35, 0.55), d, rng.uniform(0.9, 2.0), rng.uniform(0.07, 0.13))
    for k in range(5):
        a = k / 5 * TAU
        d = (Vector((math.cos(a), math.sin(a), 0)) * 0.12 + Vector((0, 0, 1))).normalized()
        spike(Vector((0, 0, 0)), d, 2.8 + 0.4 * (k % 2), 0.12)
    return b.build(name, smooth=False)


def seraph_feather(name):
    b = K.Builder()
    feather(b, Vector((0, 0, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)), 1.0, 0.16, 0.02, curve=0.15,
            col0=1.0, col1=0.7, notches=3, seed=7)
    return b.build(name, smooth=False)


# ===== main =====

def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)

    groups = {}   # group name -> {part: object} (offsets kept)
    singles = {}  # object centred on its own box
    groups["Sword"] = {
        "SeraphBlade": seraph_blade("SeraphBlade"),
        "SeraphBladeEdge": seraph_blade_edge("SeraphBladeEdge"),
        "SeraphGuard": seraph_guard("SeraphGuard"),
    }
    groups["WingL"] = {"SeraphWingL": seraph_wing("SeraphWingL", 1, seed=111)}
    groups["WingR"] = {"SeraphWingR": seraph_wing("SeraphWingR", -1, seed=111)}
    for i in range(1, 4):
        slab, seam = slab_pair(i, 150 + i * 11)
        groups["Slab%d" % i] = {"SeraphSlab%d" % i: slab, "SeraphSeam%d" % i: seam}
    singles["SeraphHalo"] = seraph_halo("SeraphHalo")
    singles["SeraphSigil"] = seraph_sigil("SeraphSigil")
    singles["SeraphCracks"] = seraph_cracks("SeraphCracks")
    singles["SeraphCrown"] = seraph_crown("SeraphCrown")
    singles["SeraphFeather"] = seraph_feather("SeraphFeather")

    report = {
        "axes": "Roblox size (X, Y, Z) = Blender (x, z, y); offsets already in Roblox axes",
        "meshes": {},
        "groups": {},
    }
    all_objs = []
    for gname, parts in groups.items():
        report["groups"][gname] = {}
        for pname, ob in parts.items():
            size, c = K.centre(ob)  # the part's box centre, measured from the group origin (Blender 0,0,0)
            tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
            report["meshes"][pname] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
                                       "tris": tris}
            report["groups"][gname][pname] = to_roblox(c)
            all_objs.append(ob)
            print("[seraph] %-16s tris %5d size %.2f x %.2f x %.2f offset %s" % (
                pname, tris, size[0], size[2], size[1], to_roblox(c)))
    for name, ob in singles.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        all_objs.append(ob)
        print("[seraph] %-16s tris %5d size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))

    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in all_objs:
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitSeraph.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitSeraph.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    preview(groups, singles, report)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitSeraph.blend"))


def preview(groups, singles, report):
    """EEVEE preview: the sword assembled, the wings on a stand-in body, the halo, then the ground pieces."""
    scene = bpy.context.scene
    world = bpy.data.worlds.new("w")
    world.color = (0.02, 0.025, 0.035)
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

    def metal(name, color, rough=0.35):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (*color, 1)
        bsdf.inputs["Metallic"].default_value = 0.9
        bsdf.inputs["Roughness"].default_value = rough
        return m

    gold = emit("gold", (1.0, 0.72, 0.25), 6)
    white = emit("white", (1.0, 0.95, 0.8), 10)
    steel = metal("steel", (0.12, 0.12, 0.14))
    goldm = metal("goldm", (1.0, 0.75, 0.3), 0.25)
    rock = metal("rock", (0.25, 0.23, 0.22), 0.9)
    rock.node_tree.nodes.get("Principled BSDF").inputs["Metallic"].default_value = 0.0

    def place(ob, mat, loc, rot=(0, 0, 0)):
        ob.data.materials.clear()
        ob.data.materials.append(mat)
        ob.location = loc
        ob.rotation_euler = [math.radians(r) for r in rot]

    sword = groups["Sword"]
    base = Vector((0, 0, 3))
    for pname, ob in sword.items():
        off = report["groups"]["Sword"][pname]
        boff = Vector((-off[0], off[2], off[1]))
        mat = {"SeraphBlade": steel, "SeraphBladeEdge": white, "SeraphGuard": goldm}[pname]
        place(ob, mat, base + boff)
    x = 7
    for side, g in (("L", "WingL"), ("R", "WingR")):
        ob = groups[g]["SeraphWing" + side]
        off = report["groups"][g]["SeraphWing" + side]
        place(ob, goldm, Vector((x, 0, 1.5)) + Vector((-off[0], off[2], off[1])))
    halo = singles["SeraphHalo"]
    place(halo, gold, (x, 0, 7.5), (75, 0, 0))
    halo.scale = (0.9, 0.9, 0.9)
    gx = 18
    place(singles["SeraphSigil"], gold, (gx, 2, 0.5), (0, 0, 0))
    singles["SeraphSigil"].scale = (4, 4, 4)
    place(singles["SeraphCracks"], white, (gx + 9, 2, 0.5))
    singles["SeraphCracks"].scale = (4, 4, 4)
    for i in range(1, 4):
        g = groups["Slab%d" % i]
        for pname, ob in g.items():
            off = report["groups"]["Slab%d" % i][pname]
            place(ob, gold if "Seam" in pname else rock,
                  Vector((gx - 3 + i * 2.6, -3, 0.0)) + Vector((-off[0], off[2], off[1])))
    place(singles["SeraphCrown"], white, (gx + 13, -2, 1.6))
    place(singles["SeraphFeather"], gold, (gx + 15.5, -2, 1))
    singles["SeraphFeather"].scale = (2, 2, 2)

    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 38
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (16, -40, 22)
    cam.rotation_euler = (math.radians(62), 0, 0)
    scene.camera = cam
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(50), math.radians(20), math.radians(30))
    scene.collection.objects.link(so)
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [
        e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    try:
        scene.eevee.use_bloom = True
    except AttributeError:
        pass
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 900
    scene.render.filepath = os.path.join(K.RENDER_DIR, "seraph_meshes.png")
    bpy.ops.render.render(write_still=True)
    # close-ups: the sword (front), the wings and halo (front), the ground pieces (from above at an angle)
    for fname, loc, rot, scale in (("seraph_sword.png", (0, -30, 6.5), (90, 0, 0), 11),
                                   ("seraph_wings.png", (7, -30, 5), (90, 0, 0), 12),
                                   ("seraph_ground.png", (26, -18, 14), (55, 0, 0), 18)):
        cam.location = loc
        cam.rotation_euler = [math.radians(r) for r in rot]
        cam_data.ortho_scale = scale
        scene.render.resolution_x = 1200
        scene.render.resolution_y = 900
        scene.render.filepath = os.path.join(K.RENDER_DIR, fname)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
