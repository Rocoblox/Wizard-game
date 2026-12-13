"""W12 Geode Scepter (Rare, Earth) - slate stone and bronze; a split geode head opened like a book around
an amber crystal spire; a rough stone pommel in a bronze cup.

Run:  python Tools/Blender/bl.py 9886 Tools/Wands/wands/W12_GeodeScepter.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
import bmesh
from mathutils import Matrix, Vector

K.PALETTE["Bronze"] = ("#8E6A3C", "Metal", 0.38, 0, 1.0, 0)
K.PALETTE["AmberDeep"] = ("#6E4318", "Glass", 0.1, 0, 0, 0.0)  # crystal-lined geode cavity
K.PALETTE["SlateDark"] = ("#34373B", "Slate", 0.85, 0, 0, 0)

WAND_ID = "W12_GeodeScepter"
INFO = {"name": "Geode Scepter", "tier": "Rare", "element": "Earth",
        "blurb": "Slate and bronze; a split geode opens around a glowing amber crystal spire."}
FX = {
    "light": {"color": "#FFB347", "brightness": 0.8, "range": 5, "at": "FX_Core", "flicker": 0.05},
    "emitters": [
        {"preset": "Motes", "at": "FX_Core", "color": "#E8C08A", "color2": "#8A7A66", "rate": 4},
        {"preset": "Sparkle", "at": "Tip", "color": "#FFD08A", "rate": 3},
        {"preset": "Flare", "at": "FX_Core", "color": "#FFB347", "rate": 1, "size": 0.8},
    ],
    "trail": {"color": "#FFB347", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [{"material": "GlowAmber", "speed": 0.9, "min": 0.0, "max": 0.3}],
}

GZ = 1.40          # geode centre
GR = 0.118         # geode radius (y), z is stretched
GSZ = 1.18         # z stretch
HINGE_Z = GZ - GR * GSZ + 0.01
TILT = math.radians(33)


def tilt_matrix(side):
    """Open one half outward: rotate about a hinge line (parallel to y) at the bottom of the geode."""
    pivot = Vector((0, 0, HINGE_Z))
    r = Matrix.Rotation(TILT, 4, "Y")
    m = Matrix.Translation(pivot) @ r @ Matrix.Translation(-pivot)
    return Matrix.Rotation(side, 4, "Z") @ m


def half_geode(side):
    objs = []
    # rough stone half shell (x > 0), cut face at x = 0
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=11, radius=GR)
    res = bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), dist=1e-5,
                                 plane_co=(0, 0, 0), plane_no=(-1, 0, 0), clear_outer=True)
    edges = [e for e in bm.edges if e.is_boundary]
    bmesh.ops.holes_fill(bm, edges=edges, sides=0)
    for v in bm.verts:
        if v.co.x > 0.004:
            n = v.co.normalized()
            v.co += n * GR * (random.random() - 0.4) * 0.24
        v.co.z *= GSZ
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bmesh.ops.translate(bm, vec=(0, 0, GZ), verts=bm.verts)
    objs.append(K.mesh_obj("GeodeShell", bm, "Slate", smooth=False))
    # agate band (pale ring) around the cut face, and a darker inner band
    ring = [(-0.002, GR * 0.93 * math.cos(a), GZ + GR * GSZ * 0.93 * math.sin(a))
            for a in [2 * math.pi * i / 28 for i in range(29)]]
    objs.append(K.tube("Agate", ring, 0.011, "Marble", segs=5, caps=False))
    ring2 = [(-0.001, GR * 0.80 * math.cos(a), GZ + GR * GSZ * 0.80 * math.sin(a))
             for a in [2 * math.pi * i / 24 for i in range(25)]]
    objs.append(K.tube("Agate2", ring2, 0.006, "Bronze", segs=4, caps=False))
    # crystal-lined cavity: a deep amber disc inside the agate rings
    cav = [(GR * 0.86 * math.cos(a), GR * GSZ * 0.86 * math.sin(a)) for a in [2 * math.pi * i / 24 for i in range(24)]]
    objs.append(K.blade("Cavity", cav, 0.006, "AmberDeep", loc=(-0.001, 0, GZ), rot=(math.pi / 2, 0, math.pi / 2)))
    # druzy amber crystals lining the cavity
    for i in range(24):
        while True:
            y, z = random.uniform(-1, 1), random.uniform(-1, 1)
            if y * y + z * z < 0.62:
                break
        ln = random.uniform(0.03, 0.065)
        d = (-1, y * 0.5 + random.uniform(-0.2, 0.2), z * 0.5 + random.uniform(-0.2, 0.2))
        mat = "GlowAmber" if i % 6 == 0 else "GlassAmber"
        objs.append(K.crystal("Druzy", random.uniform(0.008, 0.012) * (0.7 if mat == "GlowAmber" else 1), ln, mat,
                              loc=(0.004, y * GR * 0.8, GZ + z * GR * GSZ * 0.8), direction=d, sides=5))
    # bronze strap over the outer back of the half (from the hinge over the top)
    strap = []
    for k in range(15):
        t = 0.25 + k * (2.6 / 14)
        strap.append((GR * 1.07 * math.sin(t), 0.0, GZ - GR * GSZ * 1.04 * math.cos(t)))
    objs.append(K.tube("Strap", strap, 0.011, "Bronze", segs=6))
    for t in (0.9, 1.9):
        objs.append(K.sphere("Rivet", 0.014, "Bronze", loc=(GR * 1.10 * math.sin(t), 0, GZ - GR * GSZ * 1.07 * math.cos(t)),
                             segs=8, rings=5))
    m = tilt_matrix(side)
    for o in objs:
        o.data.transform(m)
    return objs


def build():
    K.begin(WAND_ID)
    # --- pommel: rough stone chunk in a bronze cup
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.092)
    for v in bm.verts:
        v.co *= 1 + (random.random() - 0.5) * 0.22
        v.co.z *= 1.15
    bmesh.ops.translate(bm, vec=(0, 0, -0.53), verts=bm.verts)
    K.mesh_obj("PommelStone", bm, "SlateDark", smooth=False)
    K.lathe("PommelCup", [(0.06, -0.535), (0.085, -0.52), (0.1, -0.495), (0.1, -0.47), (0.088, -0.455),
                          (0.09, -0.44), (0.082, -0.425)], "Bronze", segs=20)
    for i in range(4):
        a = i * math.pi / 2
        K.tube("PommelClaw", [(0.095 * math.cos(a), 0.095 * math.sin(a), -0.47),
                              (0.104 * math.cos(a), 0.104 * math.sin(a), -0.52),
                              (0.09 * math.cos(a), 0.09 * math.sin(a), -0.565)],
               lambda t: 0.012 * (1 - 0.5 * t), "Bronze", segs=6)
    # --- grip: dark slate, wrapped with bronze wire between two bronze rings
    K.shaft("Grip", -0.43, 0.38, 0.076, 0.07, "SlateDark", segs=18, steps=10, flutes=8, flute_depth=0.05)
    K.helix("GripWire", -0.36, 0.30, lambda t: 0.077 - 0.005 * t, 5.0, 0.0045, "Bronze", segs=4, steps=70)
    for z in (-0.39, 0.33):
        K.torus("GripRing", 0.076, 0.009, "Bronze", z=z, segs=20, rsegs=6)
    # --- ferrule + slate shaft with bronze bands
    K.lathe("Ferrule", [(0.07, 0.375), (0.08, 0.39), (0.08, 0.42), (0.066, 0.44), (0.058, 0.47)],
            "Bronze", segs=20)
    K.shaft("Shaft", 0.46, 1.24, 0.056, 0.036, "Slate", segs=14, steps=16, noise=0.03, ease=1.0)
    for z, r in ((0.78, 0.054), (1.05, 0.047)):
        K.lathe("Band", [(r - 0.006, z - 0.02), (r + 0.002, z - 0.012), (r + 0.002, z + 0.012), (r - 0.006, z + 0.02)],
                "Bronze", segs=18)
    # --- bronze cradle under the geode
    K.lathe("Cradle", [(0.04, 1.2), (0.05, 1.215), (0.046, 1.235), (0.06, 1.26), (0.075, HINGE_Z + 0.005),
                       (0.05, HINGE_Z + 0.02)], "Bronze", segs=20)
    # --- the split geode: two halves hinged open
    half_geode(math.pi / 2)
    half_geode(-math.pi / 2)
    # --- amber crystal spire + satellites in the middle
    K.crystal("Spire", 0.042, 0.40, "GlassAmber", loc=(0, 0, 1.27), sides=6, point=0.3, base_point=0.05)
    K.crystal("SpireCore", 0.019, 0.30, "GlowAmber", loc=(0, 0, 1.30), sides=6, point=0.35, base_point=0.05)
    for i, (ang, tilt, ln) in enumerate(((0.0, 0.42, 0.24), (math.pi, 0.48, 0.21),
                                         (0.7, 0.8, 0.15), (math.pi + 0.6, 0.85, 0.14), (-0.5, 0.95, 0.11), (math.pi - 0.4, 0.9, 0.12))):
        d = (math.sin(tilt) * math.cos(ang), math.sin(tilt) * math.sin(ang), math.cos(tilt))
        K.crystal("Sat", 0.026 if ln > 0.18 else 0.02, ln, "GlassAmber", loc=(0, 0, 1.29), direction=d, sides=6, point=0.35)
    K.marker("FX_Core", (0, 0, 1.45))
    K.marker("FX_TrailBase", (0, 0, 1.25))
    K.marker("Tip", (0, 0, 1.68), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
