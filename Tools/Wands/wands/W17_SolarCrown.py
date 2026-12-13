"""W17 Solar Crown (Legendary) - gold filigree wand; the head is a crown of 8 sun-blade rays around a radiant gold
core in a glass shell, with two counter-rotating rings around it and light rays.

Run:  python Tools/Blender/bl.py 9887 Tools/Wands/wands/W17_SolarCrown.py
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

WAND_ID = "W17_SolarCrown"
INFO = {"name": "Solar Crown", "tier": "Legendary", "element": "Light / Fire",
        "blurb": "A gold filigree wand crowned with eight sun-blades around a captive sun; two rings turn against each other."}
FX = {
    "light": [
        {"color": "#FFD27A", "brightness": 1.2, "range": 8, "at": "Tip", "flicker": 0.04},
        {"color": "#FFB347", "brightness": 0.4, "range": 3, "at": "FX_CrownBase"},
    ],
    "emitters": [
        {"preset": "Rays", "at": "Tip", "color": "#FFE3A0", "color2": "#FFB347", "rate": 2, "size": 1.1},
        {"preset": "Flare", "at": "Tip", "color": "#FFD15C", "rate": 2, "size": 1.0},
        {"preset": "Sparkle", "at": "FX_RingA", "color": "#FFF1C4", "rate": 4},
        {"preset": "Embers", "at": "Tip", "color": "#FFD15C", "color2": "#FF6A1F", "rate": 5, "size": 0.7},
        {"preset": "Orbit", "at": "Tip", "color": "#FFD15C", "rate": 3, "radius": 0.28, "count": 4},
    ],
    "trail": {"color": "#FFD15C", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [
        {"material": "GlowGold", "speed": 1.1, "min": 0.0, "max": 0.35},
        {"material": "GlowAmber", "speed": 0.7, "min": 0.0, "max": 0.3},
    ],
}


# ---------------------------------------------------------------------------
# local helpers (ornament)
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
    """Cut gem set into a surface with a bezel ring and a glowing core."""
    d = Vector((math.cos(angle), math.sin(angle), 0))
    c = Vector((0, 0, z)) + d * (r_surface + size * 0.15)
    K.gem(name, size, glass, loc=tuple(c), direction=tuple(d), facets=6, crown=0.4, pavilion=0.7)
    K.ico(name + "Core", size * 0.45, glow, loc=tuple(c - d * size * 0.15), subdiv=1)
    K.torus(name + "Bezel", size * 1.05, size * 0.2, metal, loc=tuple(c - d * size * 0.05),
            rot=track_euler(d), segs=8, rsegs=3)


def flame_outline(L, w):
    """Wavy sun-blade (kris-like) outline, base at y=0, point at y=L."""
    half = [(w, 0.0), (w * 0.95, 0.18 * L), (w * 0.62, 0.34 * L), (w * 0.78, 0.5 * L), (w * 0.4, 0.68 * L),
            (w * 0.45, 0.8 * L), (w * 0.15, 0.92 * L)]
    left = [(-x, y) for x, y in half]
    return half + [(0.0, L)] + list(reversed(left))


def ray_matrix(angle, r0, z0, tilt):
    """Blade local Y -> outward/up direction (tilt from the axis), local X -> tangent, at angle around the axis."""
    st, ct = math.sin(tilt), math.cos(tilt)
    B = Matrix(((0, st, ct, 0), (1, 0, 0, 0), (0, ct, -st, 0), (0, 0, 0, 1)))
    return Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((r0, 0, z0)) @ B


# ---------------------------------------------------------------------------
def build():
    K.begin(WAND_ID)
    K.PALETTE["LeatherCream"] = ("#CDBB93", "Leather", 0.75, 0, 0, 0)
    K.PALETTE["Ivory"] = ("#EDE3CC", "Marble", 0.35, 0, 0, 0)

    # ---------------- pommel: gold sunburst with an amber cabochon ----------------
    K.lathe("Pommel", [(0.0, -0.632), (0.03, -0.63), (0.058, -0.62), (0.085, -0.603), (0.105, -0.582),
                       (0.112, -0.565), (0.106, -0.548), (0.09, -0.532), (0.082, -0.515), (0.086, -0.5),
                       (0.094, -0.488), (0.092, -0.474), (0.086, -0.462)], "Gold", segs=18)
    K.torus("PommelRing", 0.111, 0.007, "GoldDark", z=-0.565, segs=24, rsegs=4)
    K.torus("PommelLip", 0.093, 0.005, "GoldDark", z=-0.488, segs=18, rsegs=3)
    for i in range(8):
        a = i * math.pi / 4
        L = 0.05 if i % 2 == 0 else 0.032
        K.crystal("PommelRay", 0.009, L, "Gold", loc=(0.1 * math.cos(a), 0.1 * math.sin(a), -0.565),
                  direction=(math.cos(a), math.sin(a), -0.35), sides=4, point=0.7, base_point=0.05)
    K.gem("ButtGem", 0.04, "GlassAmber", loc=(0, 0, -0.634), direction=(0, 0, -1), facets=8, crown=0.4,
          pavilion=0.45, table=0.6)
    K.ico("ButtCore", 0.018, "GlowAmber", loc=(0, 0, -0.63), subdiv=1)
    K.torus("ButtBezel", 0.041, 0.006, "Gold", z=-0.632, segs=14, rsegs=3)
    zigzag("PommelFiligree", -0.545, -0.522, 0.093, 8, 0.0032, "GoldDark", phase=math.pi / 8)

    # ---------------- grip: cream leather under a gold filigree lattice ----------------
    K.shaft("Grip", -0.47, 0.40, 0.082, 0.078, "LeatherCream", segs=14, steps=4)
    for sgn in (1, -1):
        for ph in (0.0, math.pi):
            K.helix("GripLattice", -0.44, 0.37, lambda t: 0.0835 - 0.004 * t, 3 * sgn, 0.0034, "Gold", phase=ph,
                    segs=3, steps=30)
    # small gold studs where the lattice wires cross
    for k in range(12):
        t = (k + 0.5) / 12
        z = -0.44 + 0.81 * t
        r = 0.086 - 0.004 * t
        for j in range(2):
            a = 2 * math.pi * 3 * t + j * math.pi
            K.ico("LatticeStud", 0.0065, "Gold", loc=(r * math.cos(a), r * math.sin(a), z), subdiv=1)
    for zc, r in ((-0.45, 0.096), (0.385, 0.092)):
        K.lathe("GripBand", [(r - 0.012, zc - 0.022), (r - 0.002, zc - 0.018), (r, zc), (r - 0.002, zc + 0.018),
                             (r - 0.012, zc + 0.022)], "Gold", segs=18, caps=False)
        bead_ring("GripBandBead", zc, r + 0.002, 0.0055, 8, "GoldDark")

    # ---------------- ferrule: gold bell, engraved rays, four amber gems ----------------
    K.lathe("Ferrule", [(0.08, 0.405), (0.094, 0.42), (0.108, 0.445), (0.112, 0.47), (0.106, 0.5),
                        (0.09, 0.53), (0.072, 0.56), (0.062, 0.59), (0.06, 0.62), (0.066, 0.632),
                        (0.06, 0.645), (0.05, 0.65)], "Gold", segs=18, sharp_angle=30)
    K.torus("FerruleRing", 0.111, 0.006, "GoldDark", z=0.47, segs=22, rsegs=4)
    K.torus("FerruleRing2", 0.065, 0.0045, "GoldDark", z=0.632, segs=16, rsegs=3)
    for i in range(8):  # raised sun-ray ribs on the bell
        a = math.pi / 8 + i * math.pi / 4
        p0 = (0.1 * math.cos(a), 0.1 * math.sin(a), 0.505)
        p1 = (0.066 * math.cos(a), 0.066 * math.sin(a), 0.585)
        K.tube("FerruleRib", [p0, p1], lambda t: 0.006 - 0.004 * t, "GoldDark", segs=4)
    for i in range(4):
        set_gem("FerruleGem", 0.47, 0.108, i * math.pi / 2, 0.018, "GlassAmber", "GlowAmber", "GoldDark")

    # ---------------- shaft: fluted ivory with gold rings and sun beads ----------------
    K.shaft("Shaft", 0.64, 1.5, 0.054, 0.032, "Ivory", segs=16, steps=14, flutes=8, flute_depth=0.1, twist=0.5)
    # gold wire laid in every other flute groove (follows the flute twist)
    for k in range(4):
        K.helix("FluteInlay", 0.64, 1.5, lambda t: (0.054 - 0.022 * t) * 0.9 + 0.0015, -0.5, 0.0042, "Gold",
                phase=2 * math.pi * (2 * k) / 8 + math.pi / 8, segs=3, steps=12)
    for z in (0.86, 1.1, 1.32):
        t = (z - 0.64) / 0.86
        r = 0.054 - 0.022 * t
        K.lathe("ShaftRing", [(r - 0.002, z - 0.012), (r + 0.006, z - 0.006), (r + 0.008, z), (r + 0.006, z + 0.006),
                              (r - 0.002, z + 0.012)], "Gold", segs=14, caps=False)
        for j in range(3):
            a = j * 2 * math.pi / 3 + z
            K.ico("SunBead", 0.006, "GlowGold", loc=((r + 0.008) * math.cos(a), (r + 0.008) * math.sin(a), z),
                  subdiv=1)

    # ---------------- crown: neck, crown cup with gem band, 8 sun-blades ----------------
    K.lathe("Neck", [(0.03, 1.47), (0.04, 1.49), (0.036, 1.51), (0.042, 1.53), (0.058, 1.56), (0.074, 1.585),
                     (0.082, 1.6), (0.08, 1.615), (0.068, 1.62), (0.05, 1.612), (0.0, 1.605)], "Gold", segs=18,
            sharp_angle=30)
    K.torus("NeckRing", 0.04, 0.005, "GoldDark", z=1.51, segs=14, rsegs=3)
    # a ruff of small gold rays under the crown, pointing back down the shaft
    for i in range(8):
        ang = math.pi / 8 + i * math.pi / 4
        K.crystal("NeckRay", 0.008, 0.075, "Gold", loc=(0.05 * math.cos(ang), 0.05 * math.sin(ang), 1.555),
                  direction=(math.cos(ang), math.sin(ang), -1.1), sides=4, point=0.75, base_point=0.05)
    K.torus("CrownRim", 0.08, 0.0055, "GoldDark", z=1.608, segs=20, rsegs=4)
    for i in range(8):
        set_gem("CrownGem", 1.578, 0.066, math.pi / 8 + i * math.pi / 4, 0.011, "GlassAmber", "GlowAmber", "GoldDark")
    for i in range(8):
        a = i * math.pi / 4
        long_ray = (i % 2 == 0)
        L = 0.28 if long_ray else 0.19
        w = 0.046 if long_ray else 0.036
        tilt = math.radians(26 if long_ray else 42)
        M = ray_matrix(a, 0.07, 1.6, tilt)
        b = K.blade("SunBlade", flame_outline(L, w), 0.014, "Gold", edge_thin=1.0)
        b.data.transform(M)
        inl = K.blade("SunBladeInlay", flame_outline(L * 0.8, w * 0.3), 0.024, "GlowGold", edge_thin=1.0)
        inl.data.transform(M @ Matrix.Translation((0, L * 0.06, 0)))
        # a small gold bead where each blade meets the crown
        K.ico("BladeRoot", 0.012, "GoldDark", loc=tuple(M @ Vector((0, 0.008, 0))), subdiv=1)
    K.marker("FX_CrownBase", (0, 0, 1.62))

    # ---------------- the captive sun: gold core in a glass shell, floating and bobbing ----------------
    cz = 1.74
    core = [
        K.sphere("SunCore", 0.034, "GlowGold", loc=(0, 0, cz), segs=12, rings=8),
        K.sphere("SunShell", 0.058, "GlassGold", loc=(0, 0, cz), segs=16, rings=10),
    ]
    # a tiny eight-point star facet set inside the shell, around the core
    for i in range(4):
        a = i * math.pi / 4
        core.append(K.crystal("SunSpike", 0.006, 0.09, "GlowGold",
                              loc=(-0.045 * math.cos(a), -0.045 * math.sin(a), cz), direction=(math.cos(a), math.sin(a), 0),
                              sides=3, point=0.5, base_point=0.5))
    K.spin(core, "Sun", speed=30.0, center=(0, 0, cz), bob=0.015, bob_speed=0.8)

    # ---------------- two counter-rotating rings ----------------
    ringA = [K.torus("RingA", 0.27, 0.0075, "Gold", z=0, segs=40, rsegs=4)]
    for i in range(4):
        a = i * math.pi / 2
        ringA.append(K.crystal("RingAStar", 0.012, 0.05, "GlowGold",
                               loc=(0.27 * math.cos(a) - 0.025 * math.cos(a), 0.27 * math.sin(a) - 0.025 * math.sin(a), 0),
                               direction=(math.cos(a), math.sin(a), 0), sides=4, point=0.5, base_point=0.5))
        ringA.append(K.torus("RingAMount", 0.016, 0.004, "Gold", loc=(0.27 * math.cos(a), 0.27 * math.sin(a), 0),
                             rot=(math.pi / 2, 0, a + math.pi / 2), segs=10, rsegs=3))
    tA = math.radians(14)
    for o in ringA:
        o.data.transform(Matrix.Translation((0, 0, cz)) @ Matrix.Rotation(tA, 4, "X"))
    K.spin(ringA, "RingA", speed=40.0, axis=(0, -math.sin(tA), math.cos(tA)), center=(0, 0, cz))

    ringB = [K.torus("RingB", 0.225, 0.006, "GoldDark", z=0, segs=36, rsegs=4)]
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        ringB.append(K.ico("RingBBead", 0.0085, "GlowAmber",
                           loc=(0.225 * math.cos(a), 0.225 * math.sin(a), 0), subdiv=1))
    tB = math.radians(-12)
    for o in ringB:
        o.data.transform(Matrix.Translation((0, 0, cz + 0.01)) @ Matrix.Rotation(tB, 4, "Y"))
    K.spin(ringB, "RingB", speed=-55.0, axis=(math.sin(tB), 0, math.cos(tB)), center=(0, 0, cz + 0.01))

    # ---------------- markers ----------------
    K.marker("FX_RingA", (0.27, 0, cz), group="RingA")
    K.marker("FX_TrailBase", (0, 0, 1.5))
    K.marker("Tip", (0, 0, cz), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
