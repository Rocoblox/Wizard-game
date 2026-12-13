"""W06 Copperleaf (Uncommon, Earth) - walnut wand wound with copper wire, three copper leaves cupping a green bead.

Run:  python Tools/Blender/bl.py 9885 Tools/Wands/wands/W06_Copperleaf.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
import bmesh
from mathutils import Vector

WAND_ID = "W06_Copperleaf"
INFO = {"name": "Copperleaf", "tier": "Uncommon", "element": "Earth",
        "blurb": "Walnut wound with copper wire; three copper leaves cup a green glass bead with a living lime glow."}
FX = {
    "light": {"color": "#B8F25A", "brightness": 0.55, "range": 4, "at": "Tip", "flicker": 0.0},
    "emitters": [
        {"preset": "Motes", "at": "Tip", "color": "#B8F25A", "color2": "#56E08A", "rate": 3},
        {"preset": "Flare", "at": "FX_Bead", "color": "#9EE86A", "rate": 1, "size": 0.6},
    ],
    "pulse": [{"material": "GlowLime", "speed": 0.9, "min": 0.0, "max": 0.3}],
}

# shaft profile (shared by the shaft and the wire that winds around it)
SH_Z0, SH_Z1, SH_R0, SH_R1, SH_EASE = 0.40, 1.31, 0.060, 0.028, 1.1


def shaft_r(z):
    t = min(1.0, max(0.0, (z - SH_Z0) / (SH_Z1 - SH_Z0)))
    return SH_R0 + (SH_R1 - SH_R0) * t ** SH_EASE


def leaf(name, material, z0, length, width, spine, cup=0.35, thick=0.007, n=12, m=6):
    """Curved, cupped leaf on the +Y side of the axis. spine(t) -> distance from the axis (t = 0 base .. 1 tip).
    Width runs along X, thickness along Y (lens-shaped: thick in the middle, thin edges)."""
    bm = bmesh.new()
    top, bot = [], []
    for i in range(n + 1):
        t = i / n
        w = width * (math.sin(math.pi * min(1.0, t * 1.08)) ** 0.75) * (1 - 0.25 * t)
        y0 = spine(t)
        z = z0 + length * t
        rt, rb = [], []
        for j in range(m + 1):
            u = -1 + 2 * j / m
            x = u * w
            y = y0 - cup * w * u * u      # edges curl in toward the bead
            h = thick * 0.5 * (1 - u * u) * (math.sin(math.pi * t) ** 0.5)
            rt.append(bm.verts.new((x, y + h, z)))
            rb.append(bm.verts.new((x, y - h, z)))
        top.append(rt)
        bot.append(rb)
    for i in range(n):
        for j in range(m):
            bm.faces.new((top[i][j], top[i][j + 1], top[i + 1][j + 1], top[i + 1][j]))
            bm.faces.new((bot[i][j], bot[i + 1][j], bot[i + 1][j + 1], bot[i][j + 1]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.dissolve_degenerate(bm, dist=1e-6, edges=bm.edges)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return K.mesh_obj(name, bm, material, True, 50)


def build():
    K.begin(WAND_ID)
    # --- pommel: copper end cap with a small finial
    K.lathe("Pommel", [(0.0, -0.63), (0.022, -0.628), (0.03, -0.615), (0.024, -0.6), (0.05, -0.595),
                       (0.09, -0.585), (0.106, -0.565), (0.104, -0.545), (0.094, -0.535), (0.094, -0.515)],
            "Copper", segs=24)
    K.torus("PommelBead", 0.1, 0.009, "Copper", z=-0.55, segs=16, rsegs=4)
    # --- grip: turned walnut with a gentle swell
    K.lathe("Grip", [(0.094, -0.52), (0.09, -0.45), (0.088, -0.33), (0.094, -0.15), (0.096, 0.0), (0.092, 0.15),
                     (0.084, 0.3), (0.082, 0.36)], "WoodWalnut", segs=20, caps=True)
    # two thin copper wire bands on the grip
    for z, r in ((-0.44, 0.09), (0.26, 0.087)):
        K.torus("GripBand", r, 0.006, "Copper", z=z, segs=16, rsegs=4)
        K.torus("GripBand", r, 0.006, "Copper", z=z + 0.018, segs=16, rsegs=4)
    # --- ferrule between grip and shaft
    K.lathe("Ferrule", [(0.084, 0.345), (0.09, 0.355), (0.09, 0.372), (0.082, 0.38), (0.072, 0.40),
                        (0.066, 0.425), (0.06, 0.44)], "Copper", segs=20)
    K.torus("FerruleLip", 0.088, 0.007, "Copper", z=0.36, segs=16, rsegs=4)
    # --- shaft
    K.shaft("Shaft", SH_Z0, SH_Z1, SH_R0, SH_R1, "WoodWalnut", segs=12, steps=16, ease=SH_EASE)
    # --- copper wire spiral from the ferrule to the head
    wz0, wz1 = 0.44, 1.30
    K.helix("Wire", wz0, wz1, lambda t: shaft_r(wz0 + (wz1 - wz0) * t) + 0.0045, 6.5, 0.006, "Copper",
            segs=4, steps=72)
    # --- head collar: a small copper cup the leaves grow out of
    K.lathe("Collar", [(0.03, 1.29), (0.036, 1.30), (0.036, 1.315), (0.033, 1.325), (0.04, 1.34), (0.045, 1.35),
                       (0.03, 1.355)], "Copper", segs=20)
    # --- three copper leaves cupping the bead
    spine = lambda t: (0.034 + 0.052 * math.sin(math.pi * min(1.0, t * 0.95)) - 0.014 * t
                       + 0.02 * max(0.0, t - 0.8) / 0.2)  # tips flick outward
    lv = leaf("Leaf", "Copper", 1.335, 0.235, 0.044, spine, cup=0.5, n=10, m=6)
    K.around(lv, 3, start=math.pi / 2)
    # midrib on each leaf (aged copper vein)
    pts = [(0, spine(t) + 0.003, 1.335 + 0.235 * t) for t in [i / 8 for i in range(0, 8)]]
    rib = K.tube("Rib", pts, lambda t: 0.004 * (1 - 0.7 * t), "CopperAged", segs=5)
    K.around(rib, 3, start=math.pi / 2)
    # three small patinated under-leaves between the big ones, flaring outward over the collar
    spine2 = lambda t: 0.03 + 0.05 * t - 0.01 * t * t
    lv2 = leaf("LeafSmall", "CopperAged", 1.318, 0.105, 0.022, spine2, cup=0.3, thick=0.006, n=6, m=4)
    K.around(lv2, 3, start=math.pi / 2 + math.pi / 3)
    # --- the bead: green glass with a lime core
    K.ico("Bead", 0.066, "GlassGreen", loc=(0, 0, 1.462), subdiv=2, smooth=True)
    K.sphere("Core", 0.032, "GlowLime", loc=(0, 0, 1.462), segs=10, rings=6)
    K.marker("FX_Bead", (0, 0, 1.462))
    K.marker("Tip", (0, 0, 1.535), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
