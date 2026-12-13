"""W03 Ash Apprentice (Common) - light ash with a turned bead-and-cove handle, a brass ferrule where handle meets
shaft, a brass ring pommel, and a tapered fluted tip.

Run:  python Tools/Blender/bl.py 9884 Tools/Wands/wands/W03_AshApprentice.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W03_AshApprentice"
INFO = {"name": "Ash Apprentice", "tier": "Common", "element": "Arcane",
        "blurb": "A neat apprentice's wand of turned ash and brass, with a ring at the butt to hang it from a belt."}
FX = {
    "light": {"color": "#9FD4FF", "brightness": 0.45, "range": 3, "at": "Tip"},
    "emitters": [
        {"preset": "Motes", "at": "Tip", "color": "#BFE6FF", "rate": 2, "size": 0.7},
    ],
}


def build():
    K.begin(WAND_ID)
    # brass ring pommel: end cap with a lug, and a ring hanging from the lug
    K.lathe("EndCap", [(0.0, -0.585), (0.03, -0.583), (0.055, -0.575), (0.072, -0.56), (0.08, -0.54),
                       (0.081, -0.522), (0.085, -0.518), (0.085, -0.51), (0.077, -0.506), (0.07, -0.506)],
            "Brass", segs=18, sharp_angle=30)
    K.lathe("Lug", [(0.0, -0.614), (0.011, -0.613), (0.017, -0.605), (0.019, -0.592), (0.024, -0.58)], "Brass",
            segs=10)
    K.torus("Ring", 0.045, 0.0095, "Brass", loc=(0, 0, -0.65), rot=(math.pi / 2, 0, 0), segs=16, rsegs=6)
    # the handle: one turned ash piece, bead-and-cove profile
    prof = [
        (0.0, -0.51), (0.07, -0.51),
        (0.085, -0.5), (0.094, -0.482), (0.09, -0.462),          # big bead at the butt
        (0.072, -0.445), (0.066, -0.42), (0.07, -0.395),          # cove
        (0.085, -0.378), (0.088, -0.362), (0.08, -0.348),         # bead
        (0.08, -0.33), (0.081, -0.13),                            # plain grip (lower)
        (0.087, -0.115), (0.09, -0.1), (0.087, -0.085),           # mid bead (for the fingers)
        (0.08, -0.07), (0.0795, 0.06), (0.079, 0.19),                           # plain grip (upper)
        (0.086, 0.208), (0.09, 0.224), (0.085, 0.24),             # bead
        (0.07, 0.262), (0.065, 0.29), (0.07, 0.318),              # cove
        (0.081, 0.332), (0.083, 0.345), (0.076, 0.356),           # small bead
        (0.082, 0.366), (0.085, 0.378), (0.078, 0.392),           # small bead
        (0.062, 0.4), (0.0, 0.4),                                 # shoulder into the ferrule
    ]
    K.lathe("Handle", prof, "WoodAsh", segs=16, caps=False, sharp_angle=35)
    # brass ferrule where the handle meets the shaft: lip, waist, small flared collar
    K.lathe("Ferrule", [(0.06, 0.386), (0.074, 0.388), (0.079, 0.396), (0.079, 0.412), (0.068, 0.418),
                        (0.061, 0.43), (0.06, 0.446), (0.066, 0.452), (0.066, 0.462), (0.058, 0.47),
                        (0.049, 0.474)], "Brass", segs=18, sharp_angle=30)
    # plain shaft, tapering
    K.shaft("Shaft", 0.465, 1.0, 0.05, 0.032, "WoodAsh", segs=14, steps=6, ease=1.1)
    # small brass collar that starts the fluted tip
    K.lathe("TipCollar", [(0.03, 0.984), (0.037, 0.988), (0.039, 0.996), (0.039, 1.01), (0.036, 1.018),
                          (0.03, 1.022)], "Brass", segs=14, sharp_angle=30)
    # tapered fluted tip, with a slight twist, ending in a point
    K.shaft("FlutedTip", 1.015, 1.37, 0.038, 0.004, "WoodAsh", segs=24, steps=10, flutes=6, flute_depth=0.3,
            twist=0.18, ease=1.5)
    K.marker("Tip", (0, 0, 1.38), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
