"""W04 Willow Switch (Common, Wind) - slightly crooked willow, a twine-wrapped grip with knotted ends, a shallow
spiral groove down the shaft, and a split-wood tip pinching a tiny pale stone.

Run:  python Tools/Blender/bl.py 9884 Tools/Wands/wands/W04_WillowSwitch.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W04_WillowSwitch"
INFO = {"name": "Willow Switch", "tier": "Common", "element": "Wind",
        "blurb": "A crooked willow switch bound in twine, its split tip pinching a pale wind-worn stone."}
FX = {
    "light": {"color": "#DFF3EE", "brightness": 0.35, "range": 3, "at": "Tip"},
    "emitters": [
        {"preset": "Motes", "at": "Tip", "color": "#E4F6F1", "rate": 2, "size": 0.7},
    ],
}

S0, S1 = 0.27, 1.2          # shaft from the top of the wrap to the split
R0, R1 = 0.066, 0.03        # shaft radius at both ends


def bend(t):
    """Crooked line: two gentle kinks, mostly sideways (x) with a little lift (y)."""
    return (0.03 * math.sin(t * math.pi * 1.1) - 0.012 * math.sin(t * math.pi * 2.6),
            0.014 * math.sin(t * math.pi * 1.7))


def shaft_pt(z):
    t = (z - S0) / (S1 - S0)
    cx, cy = bend(t)
    return cx, cy, R0 + (R1 - R0) * (t ** 1.2)


def twine_wrap(name, z0, z1, pitch, r_peak, r_valley, material, segs=12):
    """Tight twine wrap as ONE helical ribbed surface: two rings per turn (crest, hollow), each ring's height
    climbs with the angle so the ridge runs as a true spiral. Far cheaper than sweeping a cord."""
    import bmesh
    bm = bmesh.new()
    n = int((z1 - z0) / (pitch / 2)) + 1
    rings = []
    for k in range(n):
        zk = z0 + k * pitch / 2
        r = r_peak if k % 2 == 0 else r_valley
        ring = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), zk + pitch * i / segs)))
        rings.append(ring)
    for k in range(n - 1):
        a, b = rings[k], rings[k + 1]
        for i in range(segs - 1):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
        if k + 3 < n:   # seam: the last vertex of a turn meets the first vertex one turn higher
            bm.faces.new((a[segs - 1], rings[k + 2][0], rings[k + 3][0], b[segs - 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return K.mesh_obj(name, bm, material)


def build():
    K.begin(WAND_ID)
    K.PALETTE["WindStone"] = ("#D6E2E3", "Marble", 0.35, 0, 0, 0)     # pale grey-green, wind-worn
    K.PALETTE["TwinePale"] = ("#BFAE88", "Fabric", 0.95, 0, 0, 0)        # sun-bleached twine
    K.PALETTE["WillowDark"] = ("#5A4630", "Wood", 0.8, 0, 0, 0)        # cut end grain and the split

    # --- butt: natural willow end, lightly knobbly, rounded off by hand ---
    K.shaft("Butt", -0.545, -0.31, 0.068, 0.071, "WoodWillow", segs=12, steps=5, noise=0.05, cap0=False)
    K.lathe("ButtEnd", [(0.0, -0.585), (0.03, -0.582), (0.05, -0.574), (0.063, -0.562), (0.07, -0.548), (0.071, -0.538)],
            "WillowDark", segs=12)

    # --- grip: willow core under a tight twine wrap ---
    K.shaft("GripCore", -0.34, 0.3, 0.07, 0.067, "WoodWillow", segs=10, steps=1, cap0=False, cap1=False)
    w0, w1 = -0.33, 0.235
    twine_wrap("TwinePale", w0, w1, 0.022, 0.0815, 0.0735, "TwinePale", segs=12)
    # knotted ends: a whipping band and a knot at each end of the wrap, one loose tail at the top
    for z, r in ((w0 + 0.004, 0.08), (w1 + 0.02, 0.078)):
        K.torus("Whip", r, 0.0085, "TwinePale", z=z, segs=12, rsegs=4)
    K.sphere("KnotLow", 0.016, "TwinePale", loc=(0.0, -0.088, w0 + 0.004), scale=(1.2, 0.8, 1.0), segs=8, rings=5)
    K.sphere("KnotTop", 0.016, "TwinePale", loc=(0.0, 0.086, w1 + 0.02), scale=(1.2, 0.8, 1.0), segs=8, rings=5)
    K.tube("Tail", [(0.004, 0.094, w1 + 0.02), (0.01, 0.1, w1 + 0.05), (0.012, 0.096, w1 + 0.075),
                    (0.008, 0.09, w1 + 0.092)], lambda t: 0.0055 - 0.002 * t, "TwinePale", segs=4)

    # --- shaft: crooked, tapering, with a shallow two-start spiral groove ---
    K.shaft("Shaft", S0, S1, R0, R1, "WoodWillow", segs=12, steps=20, bend=bend, ease=1.2, flutes=2,
            flute_depth=0.17, twist=1.6, cap0=False)
    # a small knot on the crook
    cx, cy, r = shaft_pt(0.78)
    K.sphere("Knot", 0.016, "WoodWillow", loc=(cx + r * 0.93, cy - 0.005, 0.78), scale=(1, 1, 1.5), segs=8,
             rings=5)

    # --- split tip: twine whipping stops the split, two halves pinch the stone ---
    cx, cy, r = shaft_pt(S1)
    K.torus("TipWhip", r + 0.002, 0.0065, "TwinePale", loc=(cx, cy, S1 - 0.022), segs=12, rsegs=4)
    stone_z = 1.315
    for side in (-1, 1):
        pts = [(cx + side * x, cy, z) for x, z in ((0.011, S1 - 0.012), (0.019, S1 + 0.025), (0.026, S1 + 0.06),
                                                   (0.0285, stone_z - 0.02), (0.027, stone_z + 0.008),
                                                   (0.019, stone_z + 0.032), (0.011, stone_z + 0.048))]
        K.tube("Split", pts, lambda t: 0.0155 - 0.0095 * t, "WoodWillow", segs=7)
    # dark inside of the split, seen between the halves just above the whipping
    K.box("SplitGap", (0.012, 0.024, 0.05), "WillowDark", loc=(cx, cy, S1 + 0.012), bevel=0.003)
    # the pale stone (a smooth pebble), pinched by the two halves
    K.sphere("Stone", 0.0225, "WindStone", loc=(cx, cy, stone_z), scale=(0.95, 0.85, 1.25), segs=10, rings=7,
             rot=(0.2, 0.15, 0))
    K.marker("Tip", (cx, cy, 1.39), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
