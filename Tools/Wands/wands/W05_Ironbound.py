"""W05 Ironbound (Common, Earth) - dark walnut shaft held by three hammered iron bands with rivets, a square-ish
iron pommel and an iron-shod point. A heavier "practice" wand.

Run:  python Tools/Blender/bl.py 9884 Tools/Wands/wands/W05_Ironbound.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W05_Ironbound"
INFO = {"name": "Ironbound", "tier": "Common", "element": "Earth",
        "blurb": "A heavy practice wand of dark walnut, banded and shod in hammered iron. Built to take a beating."}
FX = {
    "light": {"color": "#FFD9A0", "brightness": 0.35, "range": 3, "at": "Tip"},
    "emitters": [
        {"preset": "Motes", "at": "Tip", "color": "#D9C49A", "rate": 2, "size": 0.7},
    ],
}

# the walnut body as (radius, z), butt side to tip side
WOOD = [
    (0.0, -0.485), (0.088, -0.485), (0.094, -0.47), (0.096, -0.44), (0.095, -0.3), (0.093, -0.1), (0.092, 0.0),
    (0.091, 0.1), (0.089, 0.3), (0.086, 0.37), (0.074, 0.43), (0.07, 0.5), (0.064, 0.65),
    (0.057, 0.8), (0.05, 0.95), (0.042, 1.1), (0.038, 1.18), (0.0, 1.18),
]


def wood_r(z):
    pts = [p for p in WOOD if p[0] > 0]
    for (r0, z0), (r1, z1) in zip(pts, pts[1:]):
        if z0 <= z <= z1:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return pts[-1][0]


def band(name, zc, width=0.05, thick=0.011, rivets=3, phase=0.0):
    """A hammered iron band: an uneven, slightly faceted ring with rolled edges and round rivet heads."""
    r = wood_r(zc) + thick
    K.shaft(name, zc - width / 2, zc + width / 2, r, wood_r(zc + width / 2) + thick, "Iron", segs=10, steps=3,
            noise=0.045)
    # rolled edges, a touch proud of the band
    for z in (zc - width / 2, zc + width / 2):
        K.torus(name + "Edge", wood_r(z) + thick * 0.75, thick * 0.55, "Iron", z=z, segs=12, rsegs=4)
    for i in range(rivets):
        a = phase + 2 * math.pi * i / rivets
        rr = (r + wood_r(zc + width / 2) + thick) / 2
        K.sphere(name + "Rivet", 0.011, "Steel", loc=(rr * math.cos(a), rr * math.sin(a), zc),
                 scale=(1, 1, 1), segs=8, rings=4)


def build():
    K.begin(WAND_ID)
    # square-ish iron pommel: a bevelled block, a low pyramid end and a round neck into the wood
    K.box("Pommel", (0.15, 0.15, 0.095), "IronDark", loc=(0, 0, -0.565), bevel=0.018)
    end = K.crystal("PommelEnd", 0.098, 0.05, "IronDark", loc=(0, 0, -0.6), direction=(0, 0, -1), sides=4,
                    point=0.75, base_point=0.0)
    K.rotate_about_axis(end, math.pi / 4)          # line the pyramid's edges up with the block's corners
    K.lathe("PommelNeck", [(0.07, -0.52), (0.088, -0.518), (0.098, -0.508), (0.098, -0.492), (0.09, -0.48),
                           (0.084, -0.476)], "Iron", segs=16, sharp_angle=30)
    # pyramid-headed rivets on the pommel's four faces
    for i in range(4):
        a = i * math.pi / 2
        d = (math.cos(a), math.sin(a), 0)
        stud = K.crystal("PommelStud", 0.016, 0.014, "Steel", loc=(0.072 * d[0], 0.072 * d[1], -0.565),
                         direction=d, sides=4, point=0.7, base_point=0.0)
    # the walnut body
    K.lathe("Wood", WOOD, "WoodWalnut", segs=16, caps=False, sharp_angle=35)
    # three hammered iron bands holding the shaft
    band("Band1", 0.4, width=0.06, rivets=3, phase=0.3)
    band("Band2", 0.74, width=0.045, rivets=3, phase=1.3)
    band("Band3", 1.0, width=0.045, rivets=3, phase=2.3)
    # iron-shod point: a round socket over the wood with a rolled rim, a collar, then a square forged point
    r = wood_r(1.13)
    K.lathe("Shoe", [(r + 0.003, 1.11), (r + 0.011, 1.114), (r + 0.012, 1.126), (r + 0.007, 1.132),
                     (0.043, 1.17), (0.043, 1.19), (0.048, 1.196), (0.048, 1.21), (0.04, 1.216), (0.0, 1.216)],
            "Iron", segs=12, sharp_angle=30)
    K.lathe("Point", [(0.0, 1.205), (0.052, 1.208), (0.052, 1.23), (0.03, 1.31), (0.0, 1.39)], "Iron", segs=4,
            rot=(0, 0, math.pi / 4), smooth=False)
    K.marker("Tip", (0, 0, 1.41), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
