"""W10 Stormspire (Rare, Lightning) - dark iron shaft with silver rune bands; at the head three twisted iron prongs
cage a pale-blue crystal, and tiny arcs jump between the prongs.

Run:  python Tools/Blender/bl.py 9885 Tools/Wands/wands/W10_Stormspire.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
import bmesh
from mathutils import Vector, Matrix

WAND_ID = "W10_Stormspire"
INFO = {"name": "Stormspire", "tier": "Rare", "element": "Lightning",
        "blurb": "Dark iron bound with silver runes; three twisted prongs cage a storm crystal that crackles between them."}
FX = {
    "light": {"color": "#9FD4FF", "brightness": 0.8, "range": 5, "at": "FX_Core", "flicker": 0.25},
    "emitters": [
        {"preset": "Flare", "at": "FX_Core", "color": "#BFE3FF", "rate": 1, "size": 0.8},
        {"preset": "Sparkle", "at": "Tip", "color": "#DDF0FF", "color2": "#9FD4FF", "rate": 5},
        {"preset": "Orbit", "at": "FX_Core", "color": "#9FD4FF", "rate": 3, "radius": 0.14, "count": 3},
    ],
    "beams": [
        {"preset": "Arc", "a": "FX_A", "b": "FX_B", "color": "#9FD4FF"},
        {"preset": "Arc", "a": "FX_B", "b": "FX_C", "color": "#9FD4FF"},
        {"preset": "Arc", "a": "FX_C", "b": "FX_A", "color": "#9FD4FF"},
    ],
    "trail": {"color": "#8FC8FF", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [{"material": "GlowStorm", "speed": 2.0, "min": 0.0, "max": 0.4}],
}

K.PALETTE["GlassStorm"] = ("#A9D8F5", "Glass", 0.02, 0, 0, 0.4)   # pale storm-blue crystal

SH_Z0, SH_Z1, SH_R0, SH_R1 = 0.40, 1.37, 0.056, 0.034


def shaft_r(z):
    t = min(1.0, max(0.0, (z - SH_Z0) / (SH_Z1 - SH_Z0)))
    return SH_R0 + (SH_R1 - SH_R0) * t


def twisted_bar(name, points, radius, material, turns=2.0, sides=4):
    """A square (sides=4) bar swept along a path and twisted `turns` times: forged twisted iron."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    rad = radius if callable(radius) else (lambda t, r=radius: r)
    tang = []
    for i in range(n):
        d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        tang.append(d.normalized())
    up = Vector((0, 0, 1)) if abs(tang[0].z) < 0.9 else Vector((1, 0, 0))
    nrm = tang[0].cross(up).normalized()
    bm = bmesh.new()
    rings = []
    for i in range(n):
        if i > 0:
            nrm = (tang[i - 1].rotation_difference(tang[i]) @ nrm).normalized()
        bin_ = tang[i].cross(nrm).normalized()
        t = i / (n - 1)
        r = max(rad(t), 1e-4)
        off = 2 * math.pi * turns * t
        ring = []
        for k in range(sides):
            a = off + 2 * math.pi * k / sides
            ring.append(bm.verts.new(pts[i] + (nrm * math.cos(a) + bin_ * math.sin(a)) * r))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return K.mesh_obj(name, bm, material, smooth=True, sharp_angle=50)


def rune_band(z, r):
    """Silver band with small glowing rune ticks inlaid in it."""
    K.lathe("RuneBand", [(r - 0.004, z - 0.026), (r + 0.004, z - 0.022), (r + 0.005, z - 0.012),
                         (r + 0.003, z), (r + 0.005, z + 0.012), (r + 0.004, z + 0.022),
                         (r - 0.004, z + 0.026)], "Silver", segs=16)
    n = 6
    for i in range(n):
        a = i * 2 * math.pi / n
        tall = i % 2 == 0
        h = 0.026 if tall else 0.014
        K.box("Rune", (0.006, 0.0035, h), "GlowStorm", loc=((r + 0.004) * math.cos(a), (r + 0.004) * math.sin(a), z),
              rot=(0, 0, a + math.pi / 2), bevel=0.0)
        if not tall:  # a small cross stroke on the short runes
            K.box("Rune", (0.014, 0.0035, 0.004), "GlowStorm",
                  loc=((r + 0.004) * math.cos(a), (r + 0.004) * math.sin(a), z + 0.009),
                  rot=(0, 0, a + math.pi / 2), bevel=0.0)


def build():
    K.begin(WAND_ID)
    # --- pommel: faceted dark iron with a small storm gem on the end
    K.lathe("Pommel", [(0.0, -0.62), (0.045, -0.618), (0.075, -0.605), (0.106, -0.575), (0.11, -0.555),
                       (0.096, -0.53), (0.088, -0.51), (0.092, -0.495), (0.09, -0.48)], "IronDark", segs=8,
            smooth=False)
    K.gem("PommelGem", 0.032, "GlassStorm", loc=(0, 0, -0.617), direction=(0, 0, -1), facets=8, crown=0.35,
          pavilion=0.5)
    K.sphere("PommelCore", 0.013, "GlowStorm", loc=(0, 0, -0.622), segs=8, rings=4)
    for i in range(8):  # small rivets around the pommel
        a = i * math.pi / 4 + math.pi / 8
        K.sphere("Rivet", 0.008, "Silver", loc=(0.104 * math.cos(a), 0.104 * math.sin(a), -0.567), segs=6, rings=4)
    # --- grip: dark blue leather with a silver wire spiral, silver end caps
    K.lathe("Grip", [(0.08, -0.49), (0.088, -0.47), (0.09, -0.3), (0.092, -0.05), (0.089, 0.15), (0.084, 0.33),
                     (0.08, 0.36)], "LeatherBlue", segs=16)
    K.helix("GripWire", -0.45, 0.33, lambda t: 0.092 - 0.008 * t ** 2, 4.0, 0.0045, "Silver", segs=4, steps=80)
    K.lathe("GripCapLo", [(0.086, -0.5), (0.096, -0.49), (0.096, -0.462), (0.088, -0.452)], "Silver", segs=16)
    K.lathe("GripCapHi", [(0.083, 0.33), (0.09, 0.34), (0.09, 0.37), (0.078, 0.39), (0.068, 0.41),
                          (0.06, 0.425)], "Silver", segs=16)
    # --- dark iron shaft, lightly fluted, with three silver rune bands
    K.shaft("Shaft", SH_Z0, SH_Z1, SH_R0, SH_R1, "Iron", segs=16, steps=8, flutes=8, flute_depth=0.08, twist=0.0)
    for z in (0.66, 0.93, 1.17):
        rune_band(z, shaft_r(z))
    # --- head collar
    K.lathe("Collar", [(0.03, 1.33), (0.038, 1.345), (0.05, 1.37), (0.062, 1.395), (0.064, 1.41),
                       (0.05, 1.42), (0.03, 1.425)], "IronDark", segs=8, smooth=False)
    K.marker("FX_TrailBase", (0, 0, 1.38))
    # --- three twisted iron prongs caging the crystal
    mids = []
    for i in range(3):
        az = i * 2 * math.pi / 3 + math.pi / 2
        rz = K.bezier_pts((0.045, 1.395), (0.15, 1.44), (0.125, 1.6), (0.026, 1.675), steps=30)
        pts = [(p.x * math.cos(az), p.x * math.sin(az), p.y) for p in rz]
        twisted_bar("Prong", pts, lambda t: 0.016 * (1 - 0.55 * t) + 0.002, "IronDark", turns=3.0)
        K.sphere("ProngTip", 0.008, "IronDark", loc=pts[-1], segs=6, rings=4)
        # silver binding ring where each prong leaves the collar
        p0 = Vector(pts[3])
        d = (Vector(pts[4]) - Vector(pts[2])).normalized()
        K.torus("ProngRing", 0.019, 0.005, "Silver", loc=p0,
                rot=Vector((0, 0, 1)).rotation_difference(d).to_euler(), segs=10, rsegs=4)
        # arc anchor on the outer swell of the prong
        m = rz[14]
        mids.append((m.x * math.cos(az), m.y * 0 + m.x * math.sin(az), m.y))
    for name, p in zip(("FX_A", "FX_B", "FX_C"), mids):
        K.marker(name, p)
    # --- pale storm crystal (double-terminated) with a bright core
    K.crystal("StormCrystal", 0.05, 0.29, "GlassStorm", loc=(0, 0, 1.40), sides=6, point=0.3, base_point=0.2)
    K.crystal("StormCore", 0.02, 0.19, "GlowStorm", loc=(0, 0, 1.45), sides=6, point=0.3, base_point=0.2)
    # crown ring where the prong tips meet; the crystal point pokes through it
    K.torus("CrownRing", 0.026, 0.0065, "Silver", z=1.676, segs=16, rsegs=5)
    K.marker("FX_Core", (0, 0, 1.53))
    K.marker("Tip", (0, 0, 1.69), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
