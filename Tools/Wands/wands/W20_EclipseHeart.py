"""W20 Eclipse Heart (Mythic) - black-gold shaft with red veins; at the tip a dark eclipse disc with a red corona
floats in front of a crimson heart-stone held by three gold arms; rune tablets orbit it.

Run:  python Tools/Blender/bl.py 9887 Tools/Wands/wands/W20_EclipseHeart.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
from mathutils import Matrix, Vector

# The preview studio only knows one light: show the first one of our light list in the renders.
_studio_orig = K._studio
K._studio = lambda fx: _studio_orig(dict(fx, light=fx["light"][0]) if isinstance((fx or {}).get("light"), list) else fx)

WAND_ID = "W20_EclipseHeart"
INFO = {"name": "Eclipse Heart", "tier": "Mythic", "element": "Shadow / Fire",
        "blurb": "A black sun eclipses a burning heart-stone; its red corona flares while runes circle in the dark."}
FX = {
    "light": [
        {"color": "#FF2A1F", "brightness": 1.3, "range": 9, "at": "FX_Core", "flicker": 0.12},
        {"color": "#C8102E", "brightness": 0.6, "range": 5, "at": "Tip", "flicker": 0.2},
    ],
    "emitters": [
        {"preset": "Rays", "at": "FX_Core", "color": "#FF5A3C", "color2": "#C8102E", "rate": 2, "size": 1.2},
        {"preset": "Flare", "at": "Tip", "color": "#FF3326", "rate": 2, "size": 1.1},
        {"preset": "Void", "at": "Tip", "color": "#1A0A10", "rate": 8, "size": 0.9},
        {"preset": "Embers", "at": "FX_Core", "color": "#FF6A1F", "color2": "#3A0A0A", "rate": 6, "size": 0.8},
        {"preset": "Smoke", "at": "FX_Disc", "color": "#120A0C", "rate": 3, "size": 0.9},
        {"preset": "Orbit", "at": "FX_Core", "color": "#FF3326", "rate": 3, "radius": 0.3, "count": 3},
    ],
    "beams": [
        {"preset": "Arc", "a": "FX_ArmA", "b": "FX_ArmB", "color": "#FF4A3A"},
    ],
    "trail": {"color": "#C8102E", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [
        {"material": "GlowCrimson", "speed": 0.9, "min": 0.0, "max": 0.4},
        {"material": "GlowRed", "speed": 1.6, "min": 0.0, "max": 0.35},
    ],
}


# ---------------------------------------------------------------------------
# local helpers
# ---------------------------------------------------------------------------
def track_euler(direction):
    return Vector(direction).normalized().to_track_quat("Z", "Y").to_euler()


def zigzag(name, z0, z1, r, n, wire, material, phase=0.0):
    pts = []
    for i in range(2 * n + 1):
        a = phase + math.pi * i / n
        pts.append((r * math.cos(a), r * math.sin(a), z0 if i % 2 == 0 else z1))
    return K.tube(name, pts, wire, material, segs=4)


def bead_ring(name, z, r, bead, n, material):
    for i in range(n):
        a = 2 * math.pi * i / n
        K.sphere(name, bead, material, loc=(r * math.cos(a), r * math.sin(a), z), segs=5, rings=3)


def set_gem(name, z, r_surface, angle, size, glass, glow, metal):
    d = Vector((math.cos(angle), math.sin(angle), 0))
    c = Vector((0, 0, z)) + d * (r_surface + size * 0.15)
    K.gem(name, size, glass, loc=tuple(c), direction=tuple(d), facets=6, crown=0.4, pavilion=0.7)
    K.ico(name + "Core", size * 0.45, glow, loc=tuple(c - d * size * 0.15), subdiv=1)
    K.torus(name + "Bezel", size * 1.05, size * 0.2, metal, loc=tuple(c - d * size * 0.05),
            rot=track_euler(d), segs=8, rsegs=3)


def flame_outline(L, w):
    half = [(w, 0.0), (w * 0.9, 0.25 * L), (w * 0.55, 0.45 * L), (w * 0.62, 0.6 * L), (w * 0.25, 0.82 * L)]
    left = [(-x, y) for x, y in half]
    return half + [(0.0, L)] + list(reversed(left))


def corona_matrix(angle, r0, z0, back):
    """Flame in the disc plane pointing outward (local Y -> radial, tipped back toward the hand by `back`)."""
    sb, cb = math.sin(back), math.cos(back)
    # columns: X -> tangent (0,1,0); Y -> (cb, 0, -sb); Z -> X x Y
    B = Matrix(((0, cb, -sb, 0), (1, 0, 0, 0), (0, -sb, -cb, 0), (0, 0, 0, 1)))
    return Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((r0, 0, z0)) @ B


# ---------------------------------------------------------------------------
def build():
    K.begin(WAND_ID)
    random.seed(20)
    K.PALETTE["MagicShellCrimson"] = ("#C81E16", "ForceField", 0.1, 0, 0, 0)

    # ---------------- pommel: black-gold with a small eclipse at the butt ----------------
    K.lathe("Pommel", [(0.0, -0.628), (0.05, -0.628), (0.075, -0.622), (0.096, -0.606), (0.106, -0.585),
                       (0.106, -0.565), (0.097, -0.548), (0.086, -0.532), (0.082, -0.512), (0.088, -0.497),
                       (0.094, -0.484), (0.091, -0.471), (0.085, -0.46)], "BlackGold", segs=18)
    K.torus("PommelRing", 0.106, 0.0065, "Gold", z=-0.575, segs=22, rsegs=4)
    K.torus("PommelLip", 0.093, 0.005, "Gold", z=-0.484, segs=18, rsegs=3)
    zigzag("PommelFiligree", -0.56, -0.538, 0.094, 8, 0.003, "Gold")
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        K.crystal("PommelRay", 0.008, 0.045 if i % 2 == 0 else 0.03, "Gold",
                  loc=(0.08 * math.cos(a), 0.08 * math.sin(a), -0.615),
                  direction=(math.cos(a), math.sin(a), -0.7), sides=4, point=0.7, base_point=0.05)
    # butt eclipse: a dark gold disc inside a crimson ring
    K.lathe("ButtDisc", [(0.0, -0.646), (0.04, -0.643), (0.05, -0.634), (0.05, -0.628)], "BlackGold", segs=18)
    K.torus("ButtCorona", 0.056, 0.0055, "GlowCrimson", z=-0.633, segs=20, rsegs=4)
    for i in range(3):
        set_gem("PommelGem", -0.575, 0.1, i * 2 * math.pi / 3, 0.017, "GlassRed", "GlowCrimson", "Gold")

    # ---------------- grip: dark leather wrap, gold wire, gold stud rows ----------------
    K.shaft("Grip", -0.47, 0.40, 0.083, 0.079, "LeatherDark", segs=14, steps=4)
    K.helix("GripWrap", -0.44, 0.37, lambda t: 0.0835 - 0.004 * t, 8, 0.011, "LeatherDark", segs=3, steps=88)
    # gold lattice over the wrap, with studs where the wires cross
    for sgn in (1, -1):
        for ph in (0.0, math.pi):
            K.helix("GripLattice", -0.44, 0.37, lambda t: 0.0905 - 0.004 * t, 2.5 * sgn, 0.0032, "Gold", phase=ph,
                    segs=3, steps=30)
    for k in range(10):
        t = (k + 0.5) / 10
        z = -0.44 + 0.81 * t
        r = 0.093 - 0.004 * t
        for j in range(2):
            a = 2 * math.pi * 2.5 * t + j * math.pi
            K.ico("LatticeStud", 0.0068, "Gold", loc=(r * math.cos(a), r * math.sin(a), z), subdiv=1)
    for zc, r in ((-0.452, 0.096), (0.39, 0.092)):
        K.lathe("GripBand", [(r - 0.012, zc - 0.022), (r - 0.002, zc - 0.018), (r, zc), (r - 0.002, zc + 0.018),
                             (r - 0.012, zc + 0.022)], "Gold", segs=18, caps=False)
        K.torus("GripBandRed", r + 0.0005, 0.0028, "GlowCrimson", z=zc, segs=18, rsegs=3)

    # ---------------- ferrule: gold bell, black-gold bands, four red gems, gold claws ----------------
    K.lathe("Ferrule", [(0.08, 0.405), (0.094, 0.42), (0.107, 0.445), (0.112, 0.47), (0.106, 0.5),
                        (0.09, 0.53), (0.073, 0.56), (0.063, 0.59), (0.058, 0.615), (0.063, 0.628),
                        (0.057, 0.64), (0.0, 0.64)], "Gold", segs=18, sharp_angle=30)
    K.lathe("FerruleBand", [(0.1, 0.445), (0.1125, 0.455), (0.1125, 0.485), (0.1, 0.495)], "BlackGold", segs=18,
            caps=False)
    K.torus("FerruleRing", 0.064, 0.0045, "BlackGold", z=0.628, segs=16, rsegs=3)
    for i in range(4):
        set_gem("FerruleGem", 0.47, 0.108, i * math.pi / 2 + math.pi / 4, 0.019, "GlassRed", "GlowCrimson", "Gold")
    for i in range(4):
        a = i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        K.tube("FerruleClaw", K.bezier_pts((0.064 * c, 0.064 * s, 0.6), (0.085 * c, 0.085 * s, 0.56),
                                           (0.098 * c, 0.098 * s, 0.53)), lambda t: 0.007 - 0.004 * t, "BlackGold",
               segs=4)

    # ---------------- shaft: glossy black-gold with branching crimson veins ----------------
    z0, z1 = 0.62, 1.52
    rf = lambda z: 0.052 - 0.02 * (z - z0) / (z1 - z0)
    K.shaft("Shaft", z0, z1, 0.052, 0.032, "BlackGold", segs=16, steps=8)

    def vein(a0, za, zb, wander, steps):
        pts = []
        a = a0
        for k in range(steps + 1):
            z = za + (zb - za) * k / steps
            a += wander * (random.random() - 0.5)
            r = rf(z) + 0.0004
            pts.append((r * math.cos(a), r * math.sin(a), z))
        return pts, a
    for v in range(4):
        a0 = v * math.pi / 2 + 0.3
        pts, _ = vein(a0, z0 + 0.03, z1 - 0.05, 0.5, 22)
        K.tube("Vein", pts, lambda t: 0.0036 - 0.0016 * t, "GlowCrimson", segs=3)
        for b in range(2):  # side branches
            k = 5 + b * 8 + v % 3
            px, py, pz = pts[k]
            a = math.atan2(py, px)
            sgn = 1 if (b + v) % 2 else -1
            bp = []
            for j in range(6):
                z = pz + 0.018 * j
                aa = a + sgn * 0.09 * j
                r = rf(z) + 0.0004
                bp.append((r * math.cos(aa), r * math.sin(aa), z))
            K.tube("VeinBranch", bp, lambda t: 0.0026 - 0.0014 * t, "GlowCrimson", segs=3)
    for z in (0.92, 1.24):
        r = rf(z) + 0.004
        K.lathe("ShaftRing", [(r - 0.006, z - 0.013), (r, z - 0.008), (r + 0.002, z), (r, z + 0.008),
                              (r - 0.006, z + 0.013)], "Gold", segs=14, caps=False)
        bead_ring("ShaftRingBead", z, r + 0.003, 0.004, 6, "GlowCrimson")

    # ---------------- neck + cradle: three gold arms around the heart-stone ----------------
    K.lathe("Neck", [(0.03, 1.5), (0.04, 1.52), (0.037, 1.535), (0.045, 1.555), (0.06, 1.58), (0.068, 1.6),
                     (0.062, 1.615), (0.04, 1.62), (0.0, 1.62)], "Gold", segs=18, sharp_angle=30)
    K.torus("NeckRing", 0.067, 0.005, "BlackGold", z=1.598, segs=18, rsegs=3)
    cz = 1.75
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        c, s = math.cos(a), math.sin(a)
        pts = K.bezier_pts((0.05 * c, 0.05 * s, 1.6), (0.14 * c, 0.14 * s, 1.64), (0.13 * c, 0.13 * s, 1.8),
                           (0.075 * c, 0.075 * s, 1.865), steps=12)
        K.tube("Arm", pts, lambda t: 0.015 * (1 - t) ** 0.6 + 0.003, "Gold", segs=6)
        K.tube("ArmInlay", pts[2:10], 0.0045, "BlackGold", segs=3)
        K.ico("ArmBead", 0.011, "GlowCrimson", loc=tuple(pts[-1]), subdiv=1)
        K.crystal("ArmSpur", 0.007, 0.05, "Gold", loc=tuple(pts[4]), direction=(c, s, -0.5), sides=4, point=0.7)
        K.marker("FX_Arm" + "ABC"[i], tuple(pts[-1]))

    # ---------------- the heart-stone: faceted crimson core in a red glass shell (turns) ----------------
    core = [
        K.ico("HeartStone", 0.047, "GlowCrimson", loc=(0, 0, cz), subdiv=1, scale=(1, 1, 1.2)),
        K.sphere("HeartShell", 0.066, "GlassRed", loc=(0, 0, cz), segs=16, rings=10),
    ]
    K.spin(core, "Heart", speed=35.0, center=(0, 0, cz), bob=0.008, bob_speed=1.0)
    K.marker("FX_Core", (0, 0, cz))

    # ---------------- the eclipse: dark disc, gold rim, red corona ring, corona flames, force halo ----------------
    dz = 1.93
    ecl = [
        K.lathe("EclipseDisc", [(0.0, dz - 0.022), (0.06, dz - 0.02), (0.1, dz - 0.012), (0.114, dz),
                                (0.1, dz + 0.01), (0.06, dz + 0.016), (0.0, dz + 0.018)], "VoidBlack", segs=28),
        K.torus("EclipseRim", 0.114, 0.0065, "BlackGold", z=dz, segs=32, rsegs=4),
        K.torus("Corona", 0.126, 0.0075, "GlowRed", z=dz - 0.004, segs=32, rsegs=4),
    ]
    # the force halo is a cone-shaped band behind the flames (built as a lathe so it has a hole)
    ecl.append(K.lathe("CoronaHalo", [(0.128, dz - 0.012), (0.16, dz - 0.026), (0.188, dz - 0.04),
                                      (0.184, dz - 0.044), (0.156, dz - 0.032), (0.128, dz - 0.018)],
                       "MagicShellCrimson", segs=28, caps=False))
    for i in range(12):
        a = i * math.pi / 6
        long_f = (i % 2 == 0)
        L = 0.1 if long_f else 0.065
        w = 0.022 if long_f else 0.017
        M = corona_matrix(a, 0.118, dz - 0.004, math.radians(22))
        f = K.blade("CoronaFlame", flame_outline(L, w), 0.012, "BlackGold", edge_thin=1.0)
        f.data.transform(M)
        ecl.append(f)
        g = K.blade("CoronaFlameGlow", flame_outline(L * 0.75, w * 0.35), 0.017, "GlowRed", edge_thin=1.0)
        g.data.transform(M @ Matrix.Translation((0, L * 0.08, 0)))
        ecl.append(g)
    K.spin(ecl, "Eclipse", speed=-18.0, center=(0, 0, dz), bob=0.012, bob_speed=0.6)
    K.marker("FX_Disc", (0, 0, dz + 0.03))

    # ---------------- orbiting rune tablets ----------------
    runes = []
    strokes = [
        [((-0.012, -0.02), (-0.012, 0.02)), ((-0.012, 0.0), (0.014, 0.018))],
        [((0.0, -0.022), (0.0, 0.022)), ((-0.014, 0.008), (0.014, -0.008))],
        [((-0.013, 0.02), (0.013, -0.02)), ((0.013, 0.02), (0.0, 0.0))],
        [((-0.012, -0.02), (0.012, 0.02)), ((-0.012, 0.02), (-0.012, -0.004))],
        [((0.0, -0.022), (0.0, 0.01)), ((-0.014, 0.022), (0.014, 0.022))],
    ]
    rr = 0.24
    for i in range(5):
        a = i * 2 * math.pi / 5
        zt = cz + 0.03 * math.sin(2 * a)
        R = Matrix.Translation((0, 0, zt)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((rr, 0, 0))
        tab = K.box("RuneTablet", (0.012, 0.054, 0.08), "BlackGold", bevel=0.004)
        tab.data.transform(R)
        runes.append(tab)
        for (p, q) in strokes[i]:
            pa = R @ Vector((0.0075, p[0] * 1.3, p[1] * 1.3))
            pb = R @ Vector((0.0075, q[0] * 1.3, q[1] * 1.3))
            runes.append(K.tube("RuneGlyph", [tuple(pa), tuple(pb)], 0.0042, "GlowRed", segs=3, smooth=False))
    K.spin(runes, "Runes", speed=40.0, center=(0, 0, cz), bob=0.015, bob_speed=0.8)

    K.marker("FX_TrailBase", (0, 0, 1.55))
    K.marker("Tip", (0, 0, 1.99), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
