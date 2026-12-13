"""W18 Wyrmscale (Legendary) - shaft covered in overlapping dark-red scales, a gold claw grips an ember orb, two curved
horn spikes sweep up beside it; embers and heat smoke.

Run:  python Tools/Blender/bl.py 9887 Tools/Wands/wands/W18_Wyrmscale.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
from mathutils import Matrix, Vector

# The preview studio only knows one light: show the first one of our light list in the renders.
_studio_orig = K._studio
K._studio = lambda fx: _studio_orig(dict(fx, light=fx["light"][0]) if isinstance((fx or {}).get("light"), list) else fx)

WAND_ID = "W18_Wyrmscale"
INFO = {"name": "Wyrmscale", "tier": "Legendary", "element": "Fire",
        "blurb": "Clad in wyrm scales; a gold talon clutches a living ember between two swept horns."}
FX = {
    "light": [
        {"color": "#FF7A2E", "brightness": 1.1, "range": 7, "at": "Tip", "flicker": 0.25},
        {"color": "#FF3326", "brightness": 0.35, "range": 3, "at": "FX_Wrist", "flicker": 0.15},
    ],
    "emitters": [
        {"preset": "Flare", "at": "Tip", "color": "#FF8A3D", "rate": 2, "size": 1.0},
        {"preset": "Embers", "at": "Tip", "color": "#FFB347", "color2": "#C8102E", "rate": 8},
        {"preset": "Smoke", "at": "FX_Smoke", "color": "#2A1E1A", "rate": 3, "size": 0.8},
        {"preset": "Rays", "at": "Tip", "color": "#FF9A4A", "color2": "#FF3326", "rate": 1, "size": 0.8},
        {"preset": "Embers", "at": "FX_HornA", "color": "#FF6A1F", "color2": "#3A1A10", "rate": 2, "size": 0.6},
    ],
    "trail": {"color": "#FF6A1F", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [
        {"material": "GlowEmber", "speed": 1.4, "min": 0.0, "max": 0.4},
        {"material": "GlowAmber", "speed": 0.9, "min": 0.0, "max": 0.3},
    ],
}


# ---------------------------------------------------------------------------
# local helpers (ornament)
# ---------------------------------------------------------------------------
def track_euler(direction):
    return Vector(direction).normalized().to_track_quat("Z", "Y").to_euler()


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


def scale_outline(L, w):
    """Shield-shaped scale: root at y=0, free point at y=-L."""
    return [(-w / 2, 0.0), (-w * 0.5, -0.4 * L), (-w * 0.36, -0.72 * L), (0.0, -L), (w * 0.36, -0.72 * L),
            (w * 0.5, -0.4 * L), (w / 2, 0.0), (0.0, 0.12 * L)]


def scale_matrix(angle, r, z, lift):
    """Scale lying on the shaft at (angle, r, z), its free end pointing to the butt and lifted by `lift` rad."""
    sb, cb = math.sin(lift), math.cos(lift)
    B = Matrix(((0, -sb, cb, 0), (1, 0, 0, 0), (0, cb, sb, 0), (0, 0, 0, 1)))
    return Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((r, 0, z)) @ B


def horn(name, p0, p1, p2, p3, r0, material, steps=12, segs=6):
    pts = K.bezier_pts(p0, p1, p2, p3, steps=steps)
    return K.tube(name, pts, lambda t: r0 * (1 - t) ** 0.9 + 0.0015, material, segs=segs)


# ---------------------------------------------------------------------------
def build():
    K.begin(WAND_ID)
    K.PALETTE["WyrmScale"] = ("#4A140F", "Slate", 0.35, 0, 0.3, 0)
    K.PALETTE["WyrmBelly"] = ("#3A1512", "Slate", 0.6, 0, 0.1, 0)
    K.PALETTE["Horn"] = ("#2B211C", "Marble", 0.35, 0, 0, 0)
    K.PALETTE["LeatherRed"] = ("#4E1C17", "Leather", 0.75, 0, 0, 0)

    # ---------------- pommel: black-gold tail cap with three swept tail spikes and a red gem ----------------
    K.lathe("Pommel", [(0.0, -0.64), (0.028, -0.637), (0.055, -0.626), (0.08, -0.607), (0.098, -0.585),
                       (0.104, -0.565), (0.1, -0.545), (0.09, -0.53), (0.084, -0.512), (0.09, -0.496),
                       (0.096, -0.484), (0.092, -0.47), (0.086, -0.46)], "BlackGold", segs=18)
    K.torus("PommelRing", 0.103, 0.0065, "Gold", z=-0.565, segs=22, rsegs=4)
    K.torus("PommelLip", 0.095, 0.005, "Gold", z=-0.484, segs=18, rsegs=3)
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        c, s = math.cos(a), math.sin(a)
        horn("TailSpike", (0.07 * c, 0.07 * s, -0.56), (0.11 * c, 0.11 * s, -0.585), (0.135 * c, 0.135 * s, -0.62),
             (0.13 * c, 0.13 * s, -0.68), 0.016, "Horn", steps=8, segs=5)
        K.torus("TailSpikeBand", 0.017, 0.003, "Gold", loc=(0.082 * c, 0.082 * s, -0.565),
                rot=track_euler((c, s, -0.4)), segs=10, rsegs=3)
    K.gem("ButtGem", 0.036, "GlassRed", loc=(0, 0, -0.642), direction=(0, 0, -1), facets=8, crown=0.35,
          pavilion=0.45, table=0.6)
    K.ico("ButtCore", 0.016, "GlowEmber", loc=(0, 0, -0.638), subdiv=1)
    K.torus("ButtBezel", 0.037, 0.006, "Gold", z=-0.64, segs=14, rsegs=3)

    # ---------------- grip: red leather in ridged belly-plates, gold wire ----------------
    prof = [(0.0, -0.47), (0.08, -0.47)]
    n = 11
    for k in range(n):
        z = -0.46 + k * (0.85 / n)
        r = 0.083 - 0.004 * k / n
        prof += [(r - 0.004, z + 0.004), (r + 0.003, z + 0.012), (r + 0.002, z + 0.074)]
    prof += [(0.076, 0.4), (0.0, 0.4)]
    K.lathe("Grip", prof, "LeatherRed", segs=14, caps=False, sharp_angle=50)
    K.helix("GripWire", -0.45, 0.38, lambda t: 0.0865 - 0.004 * t, 3, 0.0032, "Gold", segs=3, steps=36)
    K.helix("GripWire", -0.45, 0.38, lambda t: 0.0865 - 0.004 * t, 3, 0.0032, "Gold", phase=math.pi, segs=3,
            steps=36)
    for zc, r in ((-0.455, 0.094), (0.39, 0.09)):
        K.lathe("GripBand", [(r - 0.012, zc - 0.02), (r - 0.002, zc - 0.016), (r, zc), (r - 0.002, zc + 0.016),
                             (r - 0.012, zc + 0.02)], "BlackGold", segs=18, caps=False)
        bead_ring("GripBandBead", zc, r + 0.002, 0.0055, 8, "Gold")

    # ---------------- ferrule: black-gold collar with gold claws holding three red gems ----------------
    K.lathe("Ferrule", [(0.078, 0.405), (0.092, 0.42), (0.104, 0.445), (0.108, 0.47), (0.102, 0.5),
                        (0.088, 0.53), (0.074, 0.56), (0.066, 0.585), (0.064, 0.6), (0.0, 0.6)], "BlackGold", segs=18,
            sharp_angle=30)
    K.torus("FerruleRing", 0.107, 0.006, "Gold", z=0.47, segs=22, rsegs=4)
    for i in range(3):
        a = i * 2 * math.pi / 3
        set_gem("FerruleGem", 0.47, 0.104, a, 0.019, "GlassRed", "GlowEmber", "Gold")
        for da in (-0.32, 0.32):  # two small gold talons over each gem
            c, s = math.cos(a + da), math.sin(a + da)
            horn("FerruleTalon", (0.09 * c, 0.09 * s, 0.53), (0.11 * c, 0.11 * s, 0.51),
                 (0.118 * c, 0.118 * s, 0.49), (0.114 * c, 0.114 * s, 0.475), 0.006, "Gold", steps=5, segs=4)

    # ---------------- shaft: dark core covered in overlapping wyrm scales ----------------
    z0, z1 = 0.58, 1.5
    rf = lambda z: 0.056 - 0.02 * (z - z0) / (z1 - z0)
    K.shaft("ShaftCore", z0, z1, 0.05, 0.032, "WyrmBelly", segs=12, steps=4)
    rows = 20
    for i in range(rows):
        z = z1 - 0.01 - i * (z1 - z0 - 0.02) / rows
        r = rf(z)
        per = 7 if r > 0.046 else 6
        L = 0.075 * (r / 0.056) ** 0.5
        w = 2 * math.pi * r / per * 1.25
        for j in range(per):
            a = 2 * math.pi * j / per + (i % 2) * math.pi / per
            sc = K.blade("Scale", scale_outline(L, w), 0.012, "WyrmScale", edge_thin=1.0)
            sc.data.transform(scale_matrix(a, r - 0.006, z, math.radians(9)))
    # a collar of larger gold scales where the scaled shaft leaves the ferrule
    for j in range(6):
        sc = K.blade("CollarScale", scale_outline(0.07, 0.05), 0.012, "Gold", edge_thin=1.0)
        sc.data.transform(scale_matrix(j * math.pi / 3 + math.pi / 6, 0.058, 0.665, math.radians(14)))
    # ember veins: tiny glowing slivers peeking between the scale rows (a few)
    for i in range(6):
        z = z0 + 0.1 + i * 0.14
        a = i * 2.4
        r = rf(z) - 0.004
        K.ico("EmberVein", 0.0075, "GlowEmber", loc=(r * math.cos(a), r * math.sin(a), z), subdiv=1)

    # ---------------- wrist: black-gold cuff with gold ridges, two swept horns ----------------
    K.lathe("Wrist", [(0.03, 1.48), (0.042, 1.49), (0.05, 1.51), (0.058, 1.535), (0.066, 1.56), (0.07, 1.58),
                      (0.064, 1.6), (0.05, 1.61), (0.0, 1.61)], "BlackGold", segs=18, sharp_angle=30)
    K.torus("WristRing", 0.066, 0.006, "Gold", z=1.56, segs=20, rsegs=4)
    K.torus("WristRing2", 0.046, 0.0045, "Gold", z=1.5, segs=16, rsegs=3)
    for side in (1, -1):
        horn("Horn", (0.0, side * 0.05, 1.54), (0.0, side * 0.16, 1.55), (0.0, side * 0.25, 1.7),
             (0.0, side * 0.19, 1.89), 0.03, "Horn", steps=14, segs=7)
        for t_band, rr in ((0.12, 0.024), (0.2, 0.022)):
            p = K.bezier_pts((0.0, side * 0.05, 1.54), (0.0, side * 0.16, 1.55), (0.0, side * 0.25, 1.7),
                             (0.0, side * 0.19, 1.89), steps=50)
            k = int(t_band * 50)
            d = p[k + 1] - p[k]
            K.torus("HornBand", 0.03 * (1 - t_band) ** 0.9 + 0.005, 0.0035, "Gold", loc=tuple(p[k]),
                    rot=track_euler(d), segs=12, rsegs=3)
        # ridge spurs on the outer curve of each horn
        for t_sp in (0.35, 0.55):
            p = K.bezier_pts((0.0, side * 0.05, 1.54), (0.0, side * 0.16, 1.55), (0.0, side * 0.25, 1.7),
                             (0.0, side * 0.19, 1.89), steps=40)
            q = p[int(t_sp * 40)]
            K.crystal("HornSpur", 0.008, 0.045, "Horn", loc=tuple(q), direction=(0, side * 1.0, -0.4), sides=4,
                      point=0.7)
    K.marker("FX_HornA", (0.0, 0.19, 1.89))
    K.marker("FX_Wrist", (0, 0, 1.56))

    # ---------------- gold claw: four talons with knuckles gripping the ember orb ----------------
    oz = 1.72
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        p0 = (0.05 * c, 0.05 * s, 1.59)
        p1 = (0.13 * c, 0.13 * s, 1.63)
        p2 = (0.115 * c, 0.115 * s, 1.8)
        p3 = (0.035 * c, 0.035 * s, 1.83)
        pts = K.bezier_pts(p0, p1, p2, p3, steps=12)
        K.tube("Talon", pts, lambda t: 0.017 * (1 - t) ** 0.7 + 0.002, "Gold", segs=6)
        for kk in (3, 7):
            K.ico("Knuckle", 0.016 - kk * 0.001, "Gold", loc=tuple(pts[kk]), subdiv=1, smooth=True)
        # dark claw-nail at the talon point
        d = (pts[-1] - pts[-2]).normalized()
        K.crystal("Nail", 0.006, 0.03, "Horn", loc=tuple(pts[-2]), direction=tuple(d), sides=4, point=0.7)

    # ---------------- the ember orb: glass shell, molten core (turning), floating cinders ----------------
    K.sphere("OrbShell", 0.078, "GlassAmber", loc=(0, 0, oz), segs=16, rings=10)
    ember = [K.ico("EmberCore", 0.03, "GlowEmber", loc=(0, 0, oz), subdiv=2, smooth=True)]
    for i in range(3):
        a = i * 2 * math.pi / 3
        ember.append(K.crystal("EmberFlame", 0.009, 0.075, "GlowAmber",
                               loc=(0.012 * math.cos(a), 0.012 * math.sin(a), oz - 0.035),
                               direction=(math.cos(a) * 0.6, math.sin(a) * 0.6, 1), sides=4, point=0.6,
                               base_point=0.2))
    K.spin(ember, "Ember", speed=50.0, center=(0, 0, oz), bob=0.008, bob_speed=1.5)

    cinders = []
    for i in range(3):
        a = i * 2 * math.pi / 3
        p = (0.16 * math.cos(a), 0.16 * math.sin(a), oz + 0.02 * math.sin(3 * a))
        cinders.append(K.crystal("Cinder", 0.011, 0.075, "Obsidian", loc=(p[0], p[1], p[2] - 0.04), sides=4,
                                 point=0.45, base_point=0.35, twist=0.4))
        cinders.append(K.ico("CinderGlow", 0.011, "GlowEmber", loc=(p[0], p[1], p[2] + 0.002), subdiv=1))
    K.spin(cinders, "Cinders", speed=70.0, center=(0, 0, oz), bob=0.02, bob_speed=0.9)

    plates = []
    for i in range(8):
        a = i * math.pi / 4
        b = K.blade("FloatScale", scale_outline(0.06, 0.036), 0.01, "Gold", edge_thin=1.0)
        b.data.transform(scale_matrix(a, 0.066, 1.47, math.radians(28)))
        plates.append(b)
    K.spin(plates, "ScaleRing", speed=-35.0, center=(0, 0, 1.44), bob=0.01, bob_speed=0.7)

    # ---------------- markers ----------------
    K.marker("FX_Smoke", (0, 0, oz + 0.1))
    K.marker("FX_TrailBase", (0, 0, 1.52))
    K.marker("Tip", (0, 0, oz), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
