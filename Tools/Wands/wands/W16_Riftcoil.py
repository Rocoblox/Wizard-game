"""W16 Riftcoil (Epic) - steel and copper strands twist in a double helix around a visible glowing energy core;
the tip is a small floating rune cube that turns, cradled by four claws.

Run:  python Tools/Blender/bl.py 9887 Tools/Wands/wands/W16_Riftcoil.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
from mathutils import Matrix, Vector

WAND_ID = "W16_Riftcoil"
INFO = {"name": "Riftcoil", "tier": "Epic", "element": "Arcane",
        "blurb": "Steel and copper coil around a living thread of arcane light; a rune cube turns above the claws."}
FX = {
    "light": {"color": "#7FCBFF", "brightness": 0.9, "range": 6, "at": "Tip", "flicker": 0.05},
    "emitters": [
        {"preset": "Flare", "at": "Tip", "color": "#8FD4FF", "rate": 2, "size": 0.9},
        {"preset": "Sparkle", "at": "Tip", "color": "#CFEFFF", "rate": 5},
        {"preset": "Orbit", "at": "FX_CubeOrbit", "color": "#6FC8FF", "rate": 3, "radius": 0.16, "count": 3},
        {"preset": "Motes", "at": "FX_Core", "color": "#6FC8FF", "color2": "#B06A3E", "rate": 2, "size": 0.6},
    ],
    "beams": [
        {"preset": "Arc", "a": "FX_ClawA", "b": "FX_ClawC", "color": "#9FD4FF"},
        {"preset": "Arc", "a": "FX_CoreTop", "b": "Tip", "color": "#6FC8FF"},
    ],
    "trail": {"color": "#6FC8FF", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [
        {"material": "GlowArcane", "speed": 1.6, "min": 0.0, "max": 0.4},
    ],
}


# ---------------------------------------------------------------------------
# local helpers (ornament)
# ---------------------------------------------------------------------------
def track_euler(direction):
    return Vector(direction).normalized().to_track_quat("Z", "Y").to_euler()


def zigzag(name, z0, z1, r, n, wire, material, phase=0.0):
    """Filigree zig-zag wire running around the axis between z0 and z1 (n peaks)."""
    pts = []
    for i in range(2 * n + 1):
        a = phase + math.pi * i / n
        pts.append((r * math.cos(a), r * math.sin(a), z0 if i % 2 == 0 else z1))
    return K.tube(name, pts, wire, material, segs=4)


def bead_ring(name, z, r, bead, n, material):
    for i in range(n):
        a = 2 * math.pi * i / n
        K.sphere(name, bead, material, loc=(r * math.cos(a), r * math.sin(a), z), segs=5, rings=3)


def set_gem(name, z, r_surface, angle, size, glass, glow, metal, prongs=True):
    """Cut gem set into a surface: bezel ring, four prongs, glowing core."""
    d = Vector((math.cos(angle), math.sin(angle), 0))
    c = Vector((0, 0, z)) + d * (r_surface + size * 0.15)
    K.gem(name, size, glass, loc=tuple(c), direction=tuple(d), facets=8, crown=0.4, pavilion=0.7)
    K.ico(name + "Core", size * 0.45, glow, loc=tuple(c - d * size * 0.15), subdiv=1)
    K.torus(name + "Bezel", size * 1.05, size * 0.18, metal, loc=tuple(c - d * size * 0.05),
            rot=track_euler(d), segs=8, rsegs=3)
    side = d.cross(Vector((0, 0, 1))).normalized()
    up = Vector((0, 0, 1))
    for v in ((side, -side, up, -up) if prongs else ()):
        K.sphere(name + "Prong", size * 0.2, metal, loc=tuple(c + v * size * 0.95 + d * size * 0.2), segs=4, rings=3)


def cube_matrix(center, size):
    """Cube standing on a corner (corner-to-corner along the wand axis)."""
    return (Matrix.Translation(Vector(center)) @ Matrix.Rotation(math.radians(54.7356), 4, "X")
            @ Matrix.Rotation(math.radians(45), 4, "Z"))


# ---------------------------------------------------------------------------
def build():
    K.begin(WAND_ID)
    K.PALETTE["SteelDark"] = ("#5A626C", "Metal", 0.35, 0, 1.0, 0)

    # ---------------- pommel: steel cap, copper ring, gem at the butt, four side gems ----------------
    K.lathe("Pommel", [(0.0, -0.648), (0.035, -0.648), (0.062, -0.64), (0.09, -0.622), (0.114, -0.6),
                       (0.126, -0.578), (0.126, -0.56), (0.116, -0.54), (0.098, -0.522), (0.09, -0.505),
                       (0.094, -0.49), (0.1, -0.478), (0.098, -0.466), (0.09, -0.455)], "Steel", segs=18)
    K.torus("PommelRing", 0.124, 0.008, "Copper", z=-0.569, segs=24, rsegs=4)
    K.torus("PommelLip", 0.1, 0.006, "Copper", z=-0.478, segs=20, rsegs=4)
    zigzag("PommelFiligree", -0.612, -0.592, 0.108, 8, 0.0035, "Copper")
    K.gem("ButtGem", 0.036, "GlassBlue", loc=(0, 0, -0.652), direction=(0, 0, -1), facets=8, crown=0.35, pavilion=0.5)
    K.ico("ButtCore", 0.016, "GlowArcane", loc=(0, 0, -0.645), subdiv=1)
    K.torus("ButtBezel", 0.038, 0.006, "Copper", z=-0.648, segs=14, rsegs=4)
    for i in range(4):
        set_gem("PommelGem", -0.567, 0.118, math.pi / 4 + i * math.pi / 2, 0.019, "GlassBlue", "GlowArcane", "Copper", prongs=False)

    # ---------------- grip: dark leather wrap with copper wire, filigree end bands ----------------
    K.shaft("GripCore", -0.46, 0.40, 0.084, 0.08, "LeatherDark", segs=14, steps=4)
    K.helix("GripWrap", -0.43, 0.37, lambda t: 0.085 - 0.004 * t, 8, 0.0115, "LeatherDark", segs=3, steps=88)
    for ph in (0.0, math.pi):
        K.helix("GripWire", -0.43, 0.37, lambda t: 0.091 - 0.004 * t, -4, 0.0032, "Copper", phase=ph, segs=3,
                steps=32)
    K.lathe("GripBandLo", [(0.088, -0.46), (0.1, -0.455), (0.102, -0.44), (0.1, -0.425), (0.088, -0.42)],
            "Steel", segs=18, caps=False)
    bead_ring("GripBandLoBead", -0.44, 0.102, 0.006, 8, "Copper")
    K.lathe("GripBandHi", [(0.083, 0.37), (0.095, 0.375), (0.098, 0.39), (0.096, 0.405), (0.085, 0.41)],
            "Steel", segs=18, caps=False)
    bead_ring("GripBandHiBead", 0.39, 0.098, 0.006, 8, "Copper")

    # ---------------- ferrule: engraved steel bell with copper rings and four set gems ----------------
    K.lathe("Ferrule", [(0.085, 0.405), (0.098, 0.42), (0.112, 0.445), (0.118, 0.47), (0.114, 0.5),
                        (0.098, 0.53), (0.08, 0.56), (0.068, 0.59), (0.064, 0.62), (0.07, 0.635),
                        (0.066, 0.65), (0.05, 0.655)], "Steel", segs=18, sharp_angle=30)
    K.torus("FerruleRingA", 0.117, 0.006, "Copper", z=0.462, segs=24, rsegs=4)
    K.torus("FerruleRingB", 0.069, 0.005, "Copper", z=0.635, segs=16, rsegs=4)
    K.torus("FerruleGroove", 0.1, 0.004, "SteelDark", z=0.52, segs=20, rsegs=3)
    zigzag("FerruleFiligree", 0.53, 0.59, 0.085, 8, 0.0032, "Copper", phase=math.pi / 8)
    for i in range(4):
        set_gem("FerruleGem", 0.48, 0.113, i * math.pi / 2, 0.017, "GlassBlue", "GlowArcane", "Copper", prongs=False)

    # ---------------- the coil: glowing core in a glass sleeve, steel + copper double helix ----------------
    z0, z1 = 0.64, 1.42
    K.shaft("Core", z0, z1 + 0.04, 0.012, 0.009, "GlowArcane", segs=8, steps=2)
    K.shaft("CoreShell", z0, z1, 0.03, 0.023, "MagicShell", segs=12, steps=2)
    hr = lambda t: 0.052 - 0.014 * t
    for ph, m in ((0.0, "Steel"), (math.pi, "Copper")):
        K.helix("Coil" + m, z0, z1, hr, 3.0, lambda t: 0.0135 - 0.003 * t, m, phase=ph, segs=5, steps=54)
    # spacer collars where the strands are pinned
    for z in (0.9, 1.16):
        t = (z - z0) / (z1 - z0)
        r = hr(t) + 0.012
        K.lathe("Collar", [(r - 0.006, z - 0.012), (r, z - 0.008), (r + 0.002, z), (r, z + 0.008),
                           (r - 0.006, z + 0.012)], "Steel", segs=12, caps=False)

    # ---------------- head: open copper bowl + four claws cradling the floating rune cube ----------------
    K.lathe("HeadCup", [(0.026, 1.4), (0.05, 1.415), (0.07, 1.44), (0.081, 1.468), (0.079, 1.482),
                        (0.068, 1.478), (0.045, 1.462), (0.0, 1.455)], "Copper", segs=16, sharp_angle=30)
    K.torus("HeadCupRim", 0.08, 0.006, "Steel", z=1.476, segs=20, rsegs=4)
    K.sphere("CoreBloom", 0.024, "GlowArcane", loc=(0, 0, 1.478), segs=10, rings=6)
    K.crystal("CoreSpark", 0.014, 0.07, "GlowArcane", loc=(0, 0, 1.47), sides=4, point=0.5, base_point=0.3)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        mat = "Steel" if i % 2 == 0 else "Copper"
        pts = K.bezier_pts((0.07 * c, 0.07 * s, 1.45), (0.16 * c, 0.16 * s, 1.5), (0.165 * c, 0.165 * s, 1.68),
                           (0.11 * c, 0.11 * s, 1.77), steps=11)
        K.tube("Claw", pts, lambda t: 0.015 - 0.011 * t, mat, segs=5)
        K.crystal("ClawBarb", 0.008, 0.05, mat, loc=(0.155 * c, 0.155 * s, 1.56), direction=(c, s, 0.6), sides=4,
                  point=0.6)
        K.ico("ClawBead", 0.01, "GlowArcane", loc=(0.108 * c, 0.108 * s, 1.775), subdiv=1)
        K.marker("FX_Claw" + "ABCD"[i], (0.108 * c, 0.108 * s, 1.775))

    # ---------------- the rune cube (spins, bobs) ----------------
    cz = 1.68
    M = cube_matrix((0, 0, cz), 0.0)
    h = 0.058
    cube = []
    g = K.box("RuneCube", (2 * h, 2 * h, 2 * h), "GlassBlue", bevel=0.008)
    g.data.transform(M)
    cube.append(g)
    core = K.box("RuneCubeCore", (0.05, 0.05, 0.05), "GlowArcane", bevel=0.006)
    core.data.transform(M)
    cube.append(core)
    corners = [Vector((x, y, z)) for x in (-h, h) for y in (-h, h) for z in (-h, h)]
    for i, p in enumerate(corners):
        for j, q in enumerate(corners):
            if j > i and sum(1 for k in range(3) if abs(p[k] - q[k]) > 1e-6) == 1:
                cube.append(K.tube("CubeEdge", [tuple(M @ p), tuple(M @ q)], 0.006, "Steel", segs=5))
    for p in corners:
        cube.append(K.ico("CubeCorner", 0.011, "Copper", loc=tuple(M @ p), subdiv=1))
    glyphs = [
        [((-0.024, -0.024), (0.024, -0.024)), ((0.0, -0.024), (0.0, 0.026)), ((-0.018, 0.012), (0.018, 0.012))],
        [((-0.024, 0.024), (0.024, -0.024)), ((-0.024, -0.024), (0.0, 0.0)), ((0.024, 0.024), (0.024, 0.0))],
        [((-0.024, 0.0), (0.024, 0.0)), ((-0.012, -0.024), (-0.012, 0.024)), ((0.012, -0.024), (0.012, 0.024))],
    ]
    faces = [(Vector((0, 0, 1)), Vector((1, 0, 0))), (Vector((0, 0, -1)), Vector((1, 0, 0))),
             (Vector((1, 0, 0)), Vector((0, 1, 0))), (Vector((-1, 0, 0)), Vector((0, 1, 0))),
             (Vector((0, 1, 0)), Vector((0, 0, 1))), (Vector((0, -1, 0)), Vector((0, 0, 1)))]
    for fi, (n, u) in enumerate(faces):
        v = n.cross(u)
        for (pa2, pb2) in glyphs[fi % 3][:2]:
            pa = n * (h + 0.002) + u * pa2[0] + v * pa2[1]
            pb = n * (h + 0.002) + u * pb2[0] + v * pb2[1]
            cube.append(K.tube("Rune", [tuple(M @ pa), tuple(M @ pb)], 0.0038, "Copper", segs=4, smooth=False))
    K.spin(cube, "Cube", speed=60.0, center=(0, 0, cz), bob=0.02, bob_speed=1.2)

    # ---------------- floating orbit ring around the cube (counter-spin) ----------------
    ring = [K.torus("OrbitRing", 0.19, 0.0055, "Steel", z=0, segs=32, rsegs=4)]
    for i in range(3):
        a = i * 2 * math.pi / 3
        ring.append(K.ico("OrbitNode", 0.014, "GlowArcane", loc=(0.19 * math.cos(a), 0.19 * math.sin(a), 0),
                          subdiv=1))
        ring.append(K.torus("OrbitNodeCage", 0.018, 0.003, "Copper",
                            loc=(0.19 * math.cos(a), 0.19 * math.sin(a), 0),
                            rot=(0, math.pi / 2, a), segs=8, rsegs=3))
    tilt = Matrix.Translation((0, 0, cz)) @ Matrix.Rotation(math.radians(18), 4, "X")
    for o in ring:
        o.data.transform(tilt)
    K.spin(ring, "Halo", speed=-45.0, axis=(0, -math.sin(math.radians(18)), math.cos(math.radians(18))),
           center=(0, 0, cz))
    K.marker("FX_CubeOrbit", (0, 0, cz))

    # ---------------- markers ----------------
    K.marker("FX_Core", (0, 0, 1.0))
    K.marker("FX_CoreTop", (0, 0, 1.49))
    K.marker("FX_TrailBase", (0, 0, 1.42))
    K.marker("Tip", (0, 0, cz), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
