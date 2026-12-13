"""W02 Oak Rod (Common) - straight lathe-turned oak, two cut grooves on the grip, domed iron butt cap,
iron ferrule at the tip holding a small clear quartz nub.

Run:  python Tools/Blender/bl.py 9884 Tools/Wands/wands/W02_OakRod.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W02_OakRod"
INFO = {"name": "Oak Rod", "tier": "Common", "element": "Arcane",
        "blurb": "A plain, honest rod of turned oak with an iron cap and a quartz nub that holds a faint spark."}
FX = {
    "light": {"color": "#DDEBFF", "brightness": 0.4, "range": 3, "at": "Tip"},
    "emitters": [
        {"preset": "Sparkle", "at": "Tip", "color": "#E8F4FF", "rate": 2, "size": 0.8},
    ],
}


def build():
    K.begin(WAND_ID)
    K.PALETTE["OakBurn"] = ("#2E1E14", "Wood", 0.8, 0, 0, 0)   # burnt line in the cut grooves
    # domed iron butt cap (the oak sits inside its rim), with a small turned finial on the dome
    K.lathe("ButtCap", [(0.0, -0.605), (0.03, -0.602), (0.058, -0.592), (0.078, -0.576), (0.09, -0.558),
                        (0.096, -0.542), (0.098, -0.53), (0.094, -0.524), (0.085, -0.524)], "Iron", segs=20)
    K.lathe("CapFinial", [(0.0, -0.622), (0.012, -0.62), (0.02, -0.612), (0.02, -0.604), (0.016, -0.598)],
            "IronDark", segs=12)
    K.torus("CapRim", 0.094, 0.006, "IronDark", z=-0.531, segs=20, rsegs=4)
    # the oak body, one turned piece: swelled butt, grip with two cut grooves, collar bead, tapering shaft
    prof = [
        (0.0, -0.528), (0.087, -0.528),
        (0.091, -0.505), (0.093, -0.47), (0.091, -0.43),        # gentle swell above the cap
        (0.087, -0.38), (0.085, -0.28),
        (0.084, -0.236), (0.072, -0.229), (0.07, -0.22), (0.072, -0.211), (0.083, -0.204),   # groove 1
        (0.083, -0.05), (0.082, 0.1),
        (0.081, 0.204), (0.07, 0.211), (0.068, 0.22), (0.07, 0.229), (0.08, 0.236),          # groove 2
        (0.079, 0.33),
        (0.083, 0.35), (0.088, 0.368), (0.087, 0.386), (0.079, 0.4),                        # collar bead
        (0.066, 0.418), (0.06, 0.45),                                                          # cove
        (0.057, 0.56), (0.051, 0.74), (0.044, 0.92), (0.037, 1.08), (0.032, 1.18), (0.03, 1.215), (0.0, 1.215),
    ]
    K.lathe("Body", prof, "WoodOak", segs=18, caps=False, sharp_angle=35)
    # burnt lines in the bottom of both grooves
    for zc, r in ((-0.22, 0.0705), (0.22, 0.0685)):
        K.lathe("Burn", [(r - 0.001, zc - 0.007), (r + 0.0015, zc - 0.005), (r + 0.0015, zc + 0.005),
                         (r - 0.001, zc + 0.007)], "OakBurn", segs=18, caps=False)
    # thin burn line under the collar bead
    K.lathe("Burn", [(0.077, 0.335), (0.0805, 0.337), (0.0815, 0.343), (0.079, 0.346)], "OakBurn", segs=18,
            caps=False)
    # iron ferrule at the tip: sleeve with a rolled lip, waist, then a cup with four prongs for the quartz
    K.lathe("Ferrule", [(0.029, 1.17), (0.034, 1.172), (0.037, 1.18), (0.037, 1.196), (0.033, 1.204),
                        (0.031, 1.24), (0.034, 1.248), (0.039, 1.258), (0.039, 1.27), (0.033, 1.276),
                        (0.022, 1.28), (0.0, 1.28)], "Iron", segs=18, sharp_angle=30)
    K.torus("FerruleRing", 0.0325, 0.0035, "IronDark", z=1.222, segs=16, rsegs=4)
    # small clear quartz nub, seated in the ferrule cup, held by four short prongs
    K.crystal("Quartz", 0.021, 0.12, "GlassClear", loc=(0, 0, 1.262), sides=6, point=0.45, base_point=0.08)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        pts = [(0.034 * math.cos(a), 0.034 * math.sin(a), 1.268), (0.025 * math.cos(a), 0.025 * math.sin(a), 1.29),
               (0.018 * math.cos(a), 0.018 * math.sin(a), 1.305)]
        K.tube("Prong", pts, lambda t: 0.0055 - 0.002 * t, "Iron", segs=5)
    # the faint spark inside the quartz
    K.sphere("Spark", 0.008, "GlowWhite", loc=(0, 0, 1.31), segs=8, rings=5)
    K.marker("Tip", (0, 0, 1.39), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
