"""W19 Tempest Sovereign (Legendary) - silver and deep-blue; the spear head splits into 3 floating segments with
lightning arcs between them around a storm crystal; a wind swirl ring turns below.

Run:  python Tools/Blender/bl.py 9887 Tools/Wands/wands/W19_TempestSovereign.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
import bmesh
from mathutils import Matrix, Vector

# The preview studio only knows one light: show the first one of our light list in the renders.
_studio_orig = K._studio
K._studio = lambda fx: _studio_orig(dict(fx, light=fx["light"][0]) if isinstance((fx or {}).get("light"), list) else fx)

WAND_ID = "W19_TempestSovereign"
INFO = {"name": "Tempest Sovereign", "tier": "Legendary", "element": "Lightning / Wind",
        "blurb": "A split storm-spear: three floating blades crackle around a captive bolt while the wind turns below."}
FX = {
    "light": [
        {"color": "#9FD4FF", "brightness": 1.1, "range": 8, "at": "Tip", "flicker": 0.3},
        {"color": "#3E8CFF", "brightness": 0.4, "range": 3, "at": "FX_Gale", "flicker": 0.1},
    ],
    "emitters": [
        {"preset": "Flare", "at": "Tip", "color": "#9FD4FF", "rate": 2, "size": 0.9},
        {"preset": "Rays", "at": "Tip", "color": "#CFE8FF", "color2": "#3E8CFF", "rate": 1, "size": 0.9},
        {"preset": "Sparkle", "at": "FX_SegA", "color": "#E8F4FF", "rate": 5},
        {"preset": "Mist", "at": "FX_Gale", "color": "#5F8FD0", "rate": 2, "size": 0.9},
        {"preset": "Orbit", "at": "FX_Gale", "color": "#9FD4FF", "rate": 3, "radius": 0.22, "count": 3},
    ],
    "beams": [
        {"preset": "Arc", "a": "FX_SegA", "b": "FX_SegB", "color": "#BFE2FF"},
        {"preset": "Arc", "a": "FX_SegB", "b": "FX_SegC", "color": "#BFE2FF"},
        {"preset": "Arc", "a": "FX_SegC", "b": "FX_SegA", "color": "#9FD4FF"},
    ],
    "trail": {"color": "#9FD4FF", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [
        {"material": "GlowStorm", "speed": 2.2, "min": 0.0, "max": 0.45},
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


SPEAR = [(0.046, 1.585), (0.072, 1.625), (0.084, 1.67), (0.082, 1.72), (0.07, 1.78), (0.05, 1.84),
         (0.027, 1.9), (0.004, 1.955)]
HALF = math.radians(40)   # half-angle of one segment (3 x 80 deg, 40 deg gaps)
OFFSET = 0.045            # how far each segment floats away from the axis
TILT = math.radians(7)    # segments splay outward at the top


def seg_matrix(angle):
    zb = SPEAR[0][1]
    return (Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((OFFSET, 0, zb)) @ Matrix.Rotation(TILT, 4, "Y")
            @ Matrix.Translation((0, 0, -zb)))


def sector(name, material, prof=SPEAR, half=HALF, m=4):
    """One third of a split spear head (local frame, centred on +X): pie-slice cross-section."""
    bm = bmesh.new()
    rings = []
    for (r, z) in prof:
        ring = [bm.verts.new((-0.006, 0.0, z))]
        for k in range(m + 1):
            a = -half + 2 * half * k / m
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    n = m + 2
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return K.mesh_obj(name, bm, material, smooth=False)


def edge_pts(a_local, prof=SPEAR, grow=0.0):
    return [((r + grow) * math.cos(a_local), (r + grow) * math.sin(a_local), z) for (r, z) in prof]


# ---------------------------------------------------------------------------
def build():
    K.begin(WAND_ID)
    K.PALETTE["StormSteel"] = ("#1E2D5A", "Metal", 0.3, 0, 0.9, 0)
    K.PALETTE["StormEnamel"] = ("#16245A", "SmoothPlastic", 0.25, 0, 0.2, 0)

    # ---------------- pommel: silver with blue enamel and three swept wind fins ----------------
    K.lathe("Pommel", [(0.0, -0.636), (0.03, -0.633), (0.056, -0.622), (0.078, -0.604), (0.092, -0.584),
                       (0.096, -0.566), (0.092, -0.548), (0.084, -0.53), (0.082, -0.512), (0.088, -0.497),
                       (0.093, -0.484), (0.09, -0.471), (0.084, -0.46)], "Silver", segs=18)
    K.lathe("PommelEnamel", [(0.09, -0.578), (0.0985, -0.572), (0.0985, -0.556), (0.09, -0.55)], "StormEnamel",
            segs=18, caps=False)
    K.torus("PommelLip", 0.092, 0.005, "Silver", z=-0.484, segs=18, rsegs=3)
    fin = [(0.0, 0.035), (0.022, 0.022), (0.042, -0.004), (0.054, -0.04), (0.05, -0.082), (0.038, -0.05),
           (0.022, -0.028), (0.0, -0.02)]
    B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        f = K.blade("WindFin", fin, 0.012, "Silver", edge_thin=1.0)
        f.data.transform(Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.078, 0, -0.55)) @ B)
        K.ico("FinStud", 0.009, "GlowStorm", loc=(0.088 * math.cos(a), 0.088 * math.sin(a), -0.553), subdiv=1)
    K.gem("ButtGem", 0.034, "GlassBlue", loc=(0, 0, -0.638), direction=(0, 0, -1), facets=8, crown=0.35,
          pavilion=0.45, table=0.6)
    K.ico("ButtCore", 0.015, "GlowStorm", loc=(0, 0, -0.633), subdiv=1)
    K.torus("ButtBezel", 0.035, 0.0055, "Silver", z=-0.636, segs=14, rsegs=3)

    # ---------------- grip: blue leather wrap, silver wire, silver bands ----------------
    K.shaft("Grip", -0.47, 0.40, 0.083, 0.079, "LeatherBlue", segs=14, steps=4)
    K.helix("GripWrap", -0.44, 0.37, lambda t: 0.0835 - 0.004 * t, 8, 0.011, "LeatherBlue", segs=3, steps=88)
    K.helix("GripWire", -0.44, 0.37, lambda t: 0.0895 - 0.004 * t, -4, 0.003, "Silver", segs=3, steps=36)
    K.helix("GripWire", -0.44, 0.37, lambda t: 0.0895 - 0.004 * t, -4, 0.003, "Silver", phase=math.pi, segs=3,
            steps=36)
    for zc, r in ((-0.452, 0.095), (0.39, 0.091)):
        K.lathe("GripBand", [(r - 0.012, zc - 0.02), (r - 0.002, zc - 0.016), (r, zc), (r - 0.002, zc + 0.016),
                             (r - 0.012, zc + 0.02)], "Silver", segs=18, caps=False)
        zigzag("GripBandZig", zc - 0.009, zc + 0.009, r + 0.0005, 7, 0.0025, "StormEnamel")

    # ---------------- ferrule: silver bell, enamel band, three storm gems ----------------
    K.lathe("Ferrule", [(0.08, 0.405), (0.094, 0.42), (0.106, 0.445), (0.11, 0.47), (0.104, 0.5),
                        (0.088, 0.53), (0.072, 0.56), (0.062, 0.59), (0.058, 0.615), (0.062, 0.628),
                        (0.056, 0.64), (0.0, 0.64)], "Silver", segs=18, sharp_angle=30)
    K.lathe("FerruleEnamel", [(0.1, 0.45), (0.1105, 0.458), (0.1105, 0.482), (0.1, 0.49)], "StormEnamel",
            segs=18, caps=False)
    for i in range(3):
        set_gem("FerruleGem", 0.47, 0.106, math.pi / 2 + i * 2 * math.pi / 3, 0.019, "GlassBlue", "GlowStorm",
                "Silver")
    zigzag("FerruleZig", 0.535, 0.585, 0.077, 6, 0.003, "GlowStorm", phase=math.pi / 6)

    # ---------------- shaft: deep-blue steel, silver spiral flutes, a lightning inlay ----------------
    z0, z1 = 0.62, 1.5
    K.shaft("Shaft", z0, z1, 0.052, 0.032, "StormSteel", segs=18, steps=14, flutes=6, flute_depth=0.12,
            twist=0.75)
    for k in range(3):
        K.helix("FluteSilver", z0 + 0.01, z1 - 0.01, lambda t: 0.052 - 0.02 * t + 0.0005, 0.75, 0.0045, "Silver",
                phase=2 * math.pi * k / 3, segs=3, steps=16)
    # a lightning bolt inlay zig-zagging up one side
    bolt = []
    nb = 9
    for k in range(nb + 1):
        t = k / nb
        z = z0 + 0.06 + (z1 - z0 - 0.14) * t
        r = 0.052 - 0.02 * (z - z0) / (z1 - z0) - 0.002
        a = math.pi / 2 + (0.28 if k % 2 else -0.28) * (1 - 0.4 * t) + math.pi / 6
        bolt.append((r * math.cos(a), r * math.sin(a), z))
    K.tube("BoltInlay", bolt, 0.0052, "GlowStorm", segs=4)
    for z in (0.95, 1.27):
        r = 0.052 - 0.02 * (z - z0) / (z1 - z0) + 0.004
        K.lathe("ShaftRing", [(r - 0.006, z - 0.012), (r, z - 0.007), (r + 0.002, z), (r, z + 0.007),
                              (r - 0.006, z + 0.012)], "Silver", segs=14, caps=False)

    # ---------------- socket: silver crown with three prongs that point at the floating segments ----------------
    K.lathe("Socket", [(0.03, 1.48), (0.04, 1.5), (0.038, 1.515), (0.05, 1.535), (0.064, 1.555), (0.07, 1.57),
                       (0.064, 1.58), (0.03, 1.575), (0.0, 1.57)], "Silver", segs=18, sharp_angle=30)
    K.lathe("SocketEnamel", [(0.058, 1.54), (0.0665, 1.55), (0.07, 1.562), (0.066, 1.566)], "StormEnamel",
            segs=18, caps=False)
    for i in range(3):
        a = i * 2 * math.pi / 3
        c, s = math.cos(a), math.sin(a)
        K.crystal("SocketProng", 0.012, 0.05, "Silver", loc=(0.058 * c, 0.058 * s, 1.555),
                  direction=(c * 0.9, s * 0.9, 1), sides=4, point=0.6)
    K.marker("FX_TrailBase", (0, 0, 1.55))
    # three swept wind fins under the socket (echo the pommel fins), between the segments
    finB = [(0.0, -0.03), (0.022, -0.018), (0.04, 0.006), (0.05, 0.04), (0.046, 0.074), (0.034, 0.046),
            (0.02, 0.026), (0.0, 0.02)]
    for i in range(3):
        a = math.pi / 3 + i * 2 * math.pi / 3
        f = K.blade("NeckFin", finB, 0.01, "Silver", edge_thin=1.0)
        f.data.transform(Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.036, 0, 1.46)) @ B)
        K.ico("NeckFinStud", 0.007, "GlowStorm", loc=(0.044 * math.cos(a), 0.044 * math.sin(a), 1.462), subdiv=1)

    # ---------------- the storm core: a slim bolt crystal turning in the middle ----------------
    core = [
        K.crystal("StormCore", 0.023, 0.38, "GlowStorm", loc=(0, 0, 1.6), sides=6, point=0.3, base_point=0.15),
        K.crystal("StormCoreShell", 0.033, 0.42, "MagicShell", loc=(0, 0, 1.58), sides=6, point=0.3,
                  base_point=0.15),
    ]
    K.spin(core, "Core", speed=-90.0, center=(0, 0, 1.76), bob=0.01, bob_speed=2.0)

    # ---------------- the three floating spear segments (splayed open around the core) ----------------
    seg = []
    for i in range(3):
        a = i * 2 * math.pi / 3
        SM = seg_matrix(a)
        parts = [sector("Segment", "StormSteel")]
        for side in (-1, 1):
            parts.append(K.tube("SegEdge", edge_pts(side * HALF, grow=0.003), 0.0055, "Silver", segs=4))
            # inlaid silver line along each split face
            parts.append(K.tube("SegInner", [((r * 0.5) * math.cos(side * HALF), (r * 0.5) * math.sin(side * HALF), z)
                                             for (r, z) in SPEAR], 0.003, "Silver", segs=3))
        parts.append(K.tube("SegSpine", edge_pts(0.0, grow=0.0015)[:-1], 0.0045, "Silver", segs=4))
        for (za, zb, aa) in ((1.635, 1.7, 0.5), (1.73, 1.81, -0.5)):
            pa = Vector((0.087 * math.cos(aa * HALF), 0.087 * math.sin(aa * HALF), za))
            pb = Vector((0.074 * math.cos(aa * HALF * 0.5), 0.074 * math.sin(aa * HALF * 0.5), zb))
            parts.append(K.tube("SegRune", [tuple(pa), tuple(pb)], 0.0042, "GlowStorm", segs=4))
        parts.append(K.lathe("SegBaseCap", [(0.0, 1.567), (0.024, 1.57), (0.034, 1.579), (0.037, 1.588),
                                            (0.0, 1.588)], "Silver", segs=10, loc=(0.04, 0, 0)))
        parts.append(K.ico("SegBead", 0.01, "GlowStorm", loc=(0.04, 0, 1.562), subdiv=1))
        for o in parts:
            o.data.transform(SM)
        seg += parts
        K.marker("FX_Seg" + "ABC"[i], tuple(SM @ Vector((0.0, 0.0, 1.74))), group="Split")
    K.spin(seg, "Split", speed=25.0, center=(0, 0, 1.75), bob=0.012, bob_speed=1.1)

    # ---------------- wind swirl ring below the head ----------------
    gale = [K.torus("GaleRing", 0.17, 0.004, "Silver", z=0, segs=36, rsegs=3)]
    for i in range(4):
        a0 = i * math.pi / 2
        outline = []
        n = 10
        for k in range(n + 1):
            t = k / n
            a = a0 + t * math.radians(80)
            outline.append((0.205 * math.cos(a), 0.205 * math.sin(a)))
        for k in range(n, -1, -1):
            t = k / n
            a = a0 + t * math.radians(80)
            rr = 0.205 - 0.006 - 0.034 * t ** 0.8
            outline.append((rr * math.cos(a), rr * math.sin(a)))
        gale.append(K.blade("GaleSwoosh", outline, 0.012, "MagicShell", edge_thin=1.0))
    for o in gale:
        o.data.transform(Matrix.Translation((0, 0, 1.56)) @ Matrix.Rotation(math.radians(8), 4, "X"))
    K.spin(gale, "Gale", speed=140.0, axis=(0, -math.sin(math.radians(8)), math.cos(math.radians(8))),
           center=(0, 0, 1.56))
    K.marker("FX_Gale", (0, 0, 1.56))

    K.marker("Tip", (0, 0, 1.76), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
