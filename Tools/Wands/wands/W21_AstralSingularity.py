"""W21 Astral Singularity (Mythic) - dark cosmic-metal shaft with starfield glass windows; the tip is a tiny black
sphere with a spinning gold-red accretion disc, polar jets and two orbiting stars. Strongest FX in the set.

Run:  python Tools/Blender/bl.py 9887 Tools/Wands/wands/W21_AstralSingularity.py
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

WAND_ID = "W21_AstralSingularity"
INFO = {"name": "Astral Singularity", "tier": "Mythic", "element": "Arcane / Cosmic",
        "blurb": "A captive black star: its burning disc turns, two suns orbit it, and the night sky shows through the shaft."}
FX = {
    "light": [
        {"color": "#FFC46B", "brightness": 1.4, "range": 10, "at": "Tip", "flicker": 0.05},
        {"color": "#8E5BFF", "brightness": 0.6, "range": 5, "at": "FX_Jet", "flicker": 0.1},
    ],
    "emitters": [
        {"preset": "Rays", "at": "Tip", "color": "#FFE3A0", "color2": "#FF5A3C", "rate": 2, "size": 1.3},
        {"preset": "Void", "at": "Tip", "color": "#0A0712", "rate": 10, "size": 1.0},
        {"preset": "Flare", "at": "FX_StarA", "color": "#E8F4FF", "rate": 2, "size": 0.7},
        {"preset": "Sparkle", "at": "FX_Jet", "color": "#CDB8FF", "rate": 6},
        {"preset": "Motes", "at": "FX_Neck", "color": "#8E5BFF", "color2": "#6FC8FF", "rate": 4, "size": 0.7},
        {"preset": "Orbit", "at": "Tip", "color": "#FFD15C", "rate": 4, "radius": 0.34, "count": 4},
    ],
    "beams": [
        {"preset": "Arc", "a": "FX_StarA", "b": "Tip", "color": "#CDB8FF"},
        {"preset": "Arc", "a": "FX_StarB", "b": "Tip", "color": "#FFD15C"},
    ],
    "trail": {"color": "#8E5BFF", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [
        {"material": "GlowGold", "speed": 1.3, "min": 0.0, "max": 0.35},
        {"material": "GlowViolet", "speed": 0.8, "min": 0.0, "max": 0.4},
        {"material": "GlowWhite", "speed": 2.4, "min": 0.0, "max": 0.3},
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
        K.ico(name, bead, material, loc=(r * math.cos(a), r * math.sin(a), z), subdiv=1)


def set_gem(name, z, r_surface, angle, size, glass, glow, metal):
    d = Vector((math.cos(angle), math.sin(angle), 0))
    c = Vector((0, 0, z)) + d * (r_surface + size * 0.15)
    K.gem(name, size, glass, loc=tuple(c), direction=tuple(d), facets=6, crown=0.4, pavilion=0.7)
    K.ico(name + "Core", size * 0.45, glow, loc=tuple(c - d * size * 0.15), subdiv=1)
    K.torus(name + "Bezel", size * 1.05, size * 0.2, metal, loc=tuple(c - d * size * 0.05),
            rot=track_euler(d), segs=8, rsegs=3)


def surface_matrix(angle, r, z):
    """Local X -> tangent, local Y -> along the wand, local Z -> outward, at (angle, r, z)."""
    B = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    return Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((r, 0, z)) @ B


def ellipse(w, h, n=12):
    return [(w * math.cos(2 * math.pi * k / n), h * math.sin(2 * math.pi * k / n)) for k in range(n)]


def star4(name, size, material, loc, rot_m=None):
    """A small 4-point star body: glowing ico with four slim spikes."""
    objs = [K.ico(name, size, material, loc=loc, subdiv=1)]
    for d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)):
        dv = Vector(d)
        if rot_m is not None:
            dv = rot_m @ dv
        objs.append(K.crystal(name + "Spike", size * 0.35, size * 2.6, material,
                              loc=tuple(Vector(loc) + dv * size * 0.3), direction=tuple(dv), sides=3, point=0.8,
                              base_point=0.05))
    return objs


# ---------------------------------------------------------------------------
def build():
    K.begin(WAND_ID)
    random.seed(21)
    K.PALETTE["CosmicMetal"] = ("#1B1D2B", "Metal", 0.3, 0, 0.9, 0)
    K.PALETTE["MagicShellAmber"] = ("#FF9A2E", "ForceField", 0.1, 0, 0, 0)

    # ---------------- pommel: cosmic-metal cup holding a ringed violet planet ----------------
    K.lathe("Pommel", [(0.0, -0.58), (0.03, -0.582), (0.06, -0.576), (0.085, -0.562), (0.098, -0.544),
                       (0.096, -0.528), (0.086, -0.515), (0.084, -0.5), (0.09, -0.488), (0.092, -0.474),
                       (0.086, -0.46)], "CosmicMetal", segs=18)
    K.torus("PommelRim", 0.096, 0.006, "Gold", z=-0.55, segs=22, rsegs=4)
    K.torus("PommelLip", 0.091, 0.0045, "Gold", z=-0.481, segs=18, rsegs=3)
    zigzag("PommelFiligree", -0.535, -0.512, 0.088, 7, 0.003, "Gold")
    for i in range(4):  # gold claws reaching down around the planet
        a = math.pi / 4 + i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        K.tube("PommelClaw", K.bezier_pts((0.07 * c, 0.07 * s, -0.57), (0.075 * c, 0.075 * s, -0.6),
                                          (0.05 * c, 0.05 * s, -0.635), steps=6),
               lambda t: 0.0075 - 0.004 * t, "Gold", segs=4)
    K.sphere("Planet", 0.055, "GlassViolet", loc=(0, 0, -0.62), segs=14, rings=9)
    K.ico("PlanetCore", 0.026, "GlowViolet", loc=(0, 0, -0.62), subdiv=1)
    K.torus("PlanetRing", 0.078, 0.004, "Gold", loc=(0, 0, -0.62), rot=(math.radians(22), 0, 0), segs=28, rsegs=3,
            scale=(1, 1, 0.5))

    # ---------------- grip: dark leather wrap with gold constellations ----------------
    K.shaft("Grip", -0.47, 0.40, 0.083, 0.079, "LeatherDark", segs=14, steps=4)
    K.helix("GripWrap", -0.44, 0.37, lambda t: 0.0835 - 0.004 * t, 8, 0.011, "LeatherDark", segs=3, steps=88)
    rg = lambda z: 0.0905 - 0.004 * (z + 0.44) / 0.81
    constellations = [
        [(0.2, -0.36), (0.55, -0.3), (0.45, -0.2), (0.85, -0.16), (1.1, -0.24)],
        [(2.4, -0.1), (2.7, -0.02), (2.5, 0.08), (2.95, 0.12)],
        [(4.3, 0.05), (4.6, 0.14), (4.4, 0.24), (4.85, 0.3), (5.2, 0.22)],
        [(3.4, -0.38), (3.75, -0.32), (3.6, -0.24)],
    ]
    for con in constellations:
        pts = [(rg(z) * math.cos(a), rg(z) * math.sin(a), z) for (a, z) in con]
        for p in pts:
            K.ico("ConStar", 0.009, "Gold", loc=p, subdiv=1)
        K.tube("ConLine", pts, 0.0022, "Gold", segs=3)
    for zc, r in ((-0.452, 0.096), (0.39, 0.092)):
        K.lathe("GripBand", [(r - 0.012, zc - 0.022), (r - 0.002, zc - 0.018), (r, zc), (r - 0.002, zc + 0.018),
                             (r - 0.012, zc + 0.022)], "Gold", segs=18, caps=False)
        bead_ring("GripBandBead", zc, r + 0.002, 0.0055, 8, "GlowViolet")

    # ---------------- ferrule: cosmic metal bell, gold rings, four violet gems ----------------
    K.lathe("Ferrule", [(0.08, 0.405), (0.094, 0.42), (0.107, 0.445), (0.112, 0.47), (0.106, 0.5),
                        (0.09, 0.53), (0.073, 0.56), (0.063, 0.59), (0.06, 0.615), (0.064, 0.628),
                        (0.058, 0.64), (0.0, 0.64)], "CosmicMetal", segs=18, sharp_angle=30)
    K.torus("FerruleRing", 0.111, 0.006, "Gold", z=0.47, segs=22, rsegs=4)
    K.torus("FerruleRing2", 0.065, 0.0045, "Gold", z=0.628, segs=16, rsegs=3)
    zigzag("FerruleFiligree", 0.525, 0.58, 0.08, 6, 0.003, "Gold", phase=math.pi / 6)
    for i in range(4):
        set_gem("FerruleGem", 0.47, 0.108, i * math.pi / 2 + math.pi / 4, 0.019, "GlassViolet", "GlowViolet", "Gold")

    # ---------------- shaft: cosmic metal with starfield windows ----------------
    z0, z1 = 0.62, 1.58
    rf = lambda z: 0.054 - 0.02 * (z - z0) / (z1 - z0)
    K.shaft("Shaft", z0, z1, 0.054, 0.034, "CosmicMetal", segs=16, steps=8, flutes=8, flute_depth=0.06)
    rows = (0.8, 1.06, 1.32)
    for ri, zc in enumerate(rows):
        r = rf(zc)
        w, h = r * 0.42, 0.072 - 0.008 * ri
        for j in range(3):
            a = j * 2 * math.pi / 3 + ri * math.pi / 3
            M = surface_matrix(a, r - 0.002, zc)
            win = K.blade("Window", ellipse(w, h, 12), 0.012, "GlassViolet", edge_thin=1.0)
            win.data.transform(M)
            bez = [tuple(M @ Vector((x * 1.08, y * 1.04, 0.003))) for (x, y) in ellipse(w, h, 12)]
            bez.append(bez[0])
            K.tube("WindowBezel", bez, 0.0035, "Gold", segs=3)
            for k in range(3):  # stars inside the glass
                sx = (random.random() - 0.5) * w * 1.1
                sy = (random.random() - 0.5) * h * 1.3
                K.ico("WindowStar", 0.0032 + 0.0018 * random.random(), "GlowWhite",
                      loc=tuple(M @ Vector((sx, sy, 0.0015))), subdiv=1)
        # gold band between rows
        if ri < 2:
            zb = zc + 0.13
            rb = rf(zb) + 0.002
            K.lathe("ShaftBand", [(rb - 0.006, zb - 0.01), (rb, zb - 0.006), (rb + 0.002, zb), (rb, zb + 0.006),
                                  (rb - 0.006, zb + 0.01)], "Gold", segs=14, caps=False)
    K.torus("ShaftBandLo", rf(0.68) + 0.003, 0.004, "Gold", z=0.68, segs=16, rsegs=3)

    # ---------------- neck + four gold prongs (gravity-lens frame) ----------------
    K.lathe("Neck", [(0.032, 1.56), (0.04, 1.58), (0.037, 1.595), (0.046, 1.615), (0.062, 1.64), (0.07, 1.66),
                     (0.064, 1.675), (0.04, 1.68), (0.0, 1.68)], "CosmicMetal", segs=18, sharp_angle=30)
    K.torus("NeckRing", 0.069, 0.0055, "Gold", z=1.657, segs=18, rsegs=3)
    bead_ring("NeckBead", 1.6, 0.043, 0.006, 6, "GlowViolet")
    K.marker("FX_Neck", (0, 0, 1.64))
    for i in range(4):
        a = i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        pts = K.bezier_pts((0.055 * c, 0.055 * s, 1.655), (0.15 * c, 0.15 * s, 1.67), (0.165 * c, 0.165 * s, 1.74),
                           (0.1 * c, 0.1 * s, 1.77), steps=12)
        K.tube("Prong", pts, lambda t: 0.012 * (1 - t) ** 0.6 + 0.0025, "Gold", segs=5)
        K.ico("ProngStar", 0.008, "GlowWhite", loc=tuple(pts[-1]), subdiv=1)
        # a small violet gem set on the outer curve of each prong
        q = Vector(pts[5])
        d = Vector((c, s, 0.25)).normalized()
        K.gem("ProngGem", 0.014, "GlassViolet", loc=tuple(q + d * 0.012), direction=tuple(d), facets=6, crown=0.4,
              pavilion=0.6)
        K.ico("ProngGemCore", 0.006, "GlowViolet", loc=tuple(q + d * 0.009), subdiv=1)
    # gold spire on the neck, pointing at the singularity
    K.lathe("NeckSpire", [(0.058, 1.676), (0.045, 1.69), (0.026, 1.705), (0.012, 1.722), (0.0, 1.735)], "Gold",
            segs=14)
    K.torus("NeckSpireRing", 0.05, 0.004, "Gold", z=1.684, segs=18, rsegs=3)

    # ---------------- the singularity: black sphere, photon ring, polar jets ----------------
    hz = 1.88
    K.sphere("Singularity", 0.042, "VoidBlack", loc=(0, 0, hz), segs=16, rings=10)
    K.torus("PhotonRing", 0.047, 0.0045, "GlowGold", z=hz, rot=(math.radians(90), 0, 0), segs=24, rsegs=4)
    K.torus("PhotonRing2", 0.049, 0.003, "GlowGold", z=hz, rot=(math.radians(90), 0, math.radians(90)), segs=24,
            rsegs=3)
    K.crystal("JetUp", 0.009, 0.16, "GlowViolet", loc=(0, 0, hz + 0.035), sides=5, point=0.7, base_point=0.1)
    K.crystal("JetDown", 0.008, 0.11, "GlowViolet", loc=(0, 0, hz - 0.035), direction=(0, 0, -1), sides=5,
              point=0.7, base_point=0.1)
    K.marker("FX_Jet", (0, 0, hz + 0.17))

    # ---------------- accretion disc (spins fast): force band + gold/red neon bands + spiral streaks ----------------
    tilt = math.radians(32)
    acc = [
        K.lathe("AccretionDisc", [(0.058, -0.002), (0.15, -0.004), (0.152, 0.0), (0.15, 0.004), (0.058, 0.002)],
                "MagicShellAmber", segs=36, caps=False),
        K.torus("AccInner", 0.06, 0.0055, "GlowGold", z=0, segs=28, rsegs=4),
        K.torus("AccMid", 0.1, 0.003, "GlowGold", z=0, segs=32, rsegs=3),
        K.torus("AccOuter", 0.148, 0.0045, "GlowEmber", z=0, segs=36, rsegs=3),
    ]
    for k in range(4):  # spiral streaks falling inward
        ph = k * math.pi / 2
        pts = []
        for j in range(9):
            t = j / 8
            rr = 0.145 - 0.08 * t
            a = ph + 1.6 * t
            pts.append((rr * math.cos(a), rr * math.sin(a), 0.0035))
        acc.append(K.tube("AccStreak", pts, lambda t: 0.0028 + 0.001 * t, "GlowEmber" if k % 2 else "GlowGold",
                          segs=3))
    for o in acc:
        o.data.transform(Matrix.Translation((0, 0, hz)) @ Matrix.Rotation(tilt, 4, "X"))
    K.spin(acc, "Accretion", speed=150.0, axis=(0, -math.sin(tilt), math.cos(tilt)), center=(0, 0, hz))

    # ---------------- two orbiting stars on a tilted orbit ----------------
    otilt = Matrix.Translation((0, 0, hz)) @ Matrix.Rotation(math.radians(-28), 4, "Y")
    stars = []
    R = 0.27
    for i, (sz, nm) in enumerate(((0.02, "StarA"), (0.014, "StarB"))):
        a = i * math.pi
        loc_local = Vector((R * math.cos(a), R * math.sin(a), 0))
        objs = star4(nm, sz, "GlowWhite", tuple(loc_local))
        for o in objs:
            o.data.transform(otilt)
        stars += objs
        K.marker("FX_" + nm, tuple(otilt @ loc_local), group="Stars")
    ax = otilt.to_3x3() @ Vector((0, 0, 1))
    K.spin(stars, "Stars", speed=60.0, axis=tuple(ax), center=(0, 0, hz))

    # ---------------- an outer belt of violet motes (slow, opposite) ----------------
    belt = []
    for i in range(7):
        a = i * 2 * math.pi / 7 + 0.3
        rr = 0.34 + 0.02 * math.sin(3 * a)
        belt.append(K.ico("BeltMote", 0.009 + 0.004 * (i % 3) / 2, "GlowViolet",
                          loc=(rr * math.cos(a), rr * math.sin(a), hz - 0.06 + 0.03 * math.sin(2 * a)), subdiv=1))
    K.spin(belt, "Belt", speed=-25.0, center=(0, 0, hz), bob=0.02, bob_speed=0.5)

    K.marker("FX_TrailBase", (0, 0, 1.62))
    K.marker("Tip", (0, 0, hz), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
