"""W08 Emberwood (Uncommon, Fire) - charred black wood with thin glowing ember cracks running up the shaft,
a smouldering amber glass point held by blackened iron flame-tongues. Embers rise.

Run:  python Tools/Blender/bl.py 9885 Tools/Wands/wands/W08_Emberwood.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W08_Emberwood"
INFO = {"name": "Emberwood", "tier": "Uncommon", "element": "Fire",
        "blurb": "Charred wood still burning inside: ember cracks glow up the shaft to a smouldering amber point."}
FX = {
    "light": {"color": "#FF8A3A", "brightness": 0.6, "range": 4, "at": "Tip", "flicker": 0.3},
    "emitters": [
        {"preset": "Embers", "at": "Tip", "color": "#FFB347", "color2": "#FF3326", "rate": 5},
        {"preset": "Smoke", "at": "FX_Head", "color": "#2A2422", "rate": 2, "size": 0.7},
    ],
    "pulse": [{"material": "GlowEmber", "speed": 1.6, "min": 0.0, "max": 0.4},
              {"material": "GlowAmber", "speed": 1.1, "min": 0.0, "max": 0.3}],
}

SH_Z0, SH_Z1, SH_R0, SH_R1, SH_EASE = 0.40, 1.30, 0.062, 0.03, 1.1


def shaft_r(z):
    t = min(1.0, max(0.0, (z - SH_Z0) / (SH_Z1 - SH_Z0)))
    return SH_R0 + (SH_R1 - SH_R0) * t ** SH_EASE


def crack(name, z0, z1, a0, wander, rfun, width, steps=26, seed=1):
    """A thin glowing line wandering up the surface (half sunk into it)."""
    rnd = random.Random(seed)
    pts = []
    a = a0
    for s in range(steps + 1):
        t = s / steps
        z = z0 + (z1 - z0) * t
        a += (rnd.random() - 0.5) * wander
        r = rfun(z) - width * 0.45
        pts.append((r * math.cos(a), r * math.sin(a), z))
    K.tube(name, pts, lambda t: width * (0.35 + 0.65 * math.sin(math.pi * t) ** 0.4), "GlowEmber", segs=4)
    return pts


def build():
    K.begin(WAND_ID)
    # --- pommel: blackened iron cap with an amber cabochon on the end
    K.lathe("Pommel", [(0.0, -0.6), (0.05, -0.598), (0.08, -0.588), (0.098, -0.57), (0.104, -0.548),
                       (0.096, -0.53), (0.09, -0.505), (0.09, -0.48)], "IronDark", segs=8, smooth=False)
    K.sphere("PommelStone", 0.036, "GlassAmber", loc=(0, 0, -0.598), scale=(1, 1, 0.55), segs=10, rings=6)
    K.sphere("PommelCore", 0.018, "GlowAmber", loc=(0, 0, -0.6), scale=(1, 1, 0.6), segs=8, rings=4)
    K.torus("PommelRing", 0.093, 0.007, "IronDark", z=-0.49, segs=16, rsegs=4)
    # --- grip: charred wood core wrapped with dark leather, iron rings at both ends
    K.shaft("GripCore", -0.49, 0.38, 0.084, 0.074, "WoodCharred", segs=14, steps=2)
    K.lathe("GripWrap", [(0.08, -0.4), (0.09, -0.39), (0.092, -0.2), (0.093, 0.0), (0.09, 0.2), (0.086, 0.3),
                         (0.078, 0.31)], "LeatherDark", segs=16)
    # leather lacing: an X pattern of thin cord over the wrap
    for turns in (2.0, -2.0):
        K.helix("Lace", -0.38, 0.29, lambda t: 0.093 - 0.006 * t, turns, 0.0045, "IronDark", segs=4, steps=40)
    for zz, r in ((-0.41, 0.093), (0.315, 0.088)):
        K.torus("GripRing", r, 0.009, "IronDark", z=zz, segs=16, rsegs=4)
    # --- ferrule
    K.lathe("Ferrule", [(0.078, 0.36), (0.084, 0.37), (0.084, 0.395), (0.072, 0.41), (0.066, 0.43),
                        (0.062, 0.44)], "IronDark", segs=8, smooth=False)
    # --- charred shaft (slightly lumpy)
    K.shaft("Shaft", SH_Z0, SH_Z1, SH_R0, SH_R1, "WoodCharred", segs=12, steps=18, ease=SH_EASE, noise=0.05)
    # --- ember cracks running up the shaft (with a few short forks)
    for i, a0 in enumerate((0.3, 2.4, 4.4)):
        pts = crack("Crack", 0.46, 1.27, a0, 0.22, shaft_r, 0.0055, seed=11 + i)
        for k, fz in enumerate((0.3, 0.62)):
            p = pts[int(fz * (len(pts) - 1))]
            a = math.atan2(p[1], p[0]) + (0.5 if (i + k) % 2 else -0.5)
            crack("CrackFork", p[2], p[2] + 0.11, a, 0.12, shaft_r, 0.004, steps=6, seed=40 + i * 3 + k)
    # --- head: iron collar with three flame-tongues licking up around an amber glass point
    K.lathe("Collar", [(0.03, 1.26), (0.036, 1.27), (0.05, 1.29), (0.064, 1.305), (0.066, 1.318),
                       (0.05, 1.325)], "IronDark", segs=8, smooth=False)
    # blackened iron flame-tongues: tapered wisps that swell out and lick back in around the point
    for i in range(6):
        big = i % 2 == 0
        az = i * math.pi / 3 + 0.2
        h = 0.2 if big else 0.13
        rmax = 0.085 if big else 0.074
        pts2d = K.bezier_pts((0.056, 1.295), (rmax + 0.012, 1.30 + h * 0.35), (rmax - 0.01, 1.30 + h * 0.7),
                             (0.03 if big else 0.05, 1.30 + h), steps=12)
        ca, sa = math.cos(az), math.sin(az)
        sw = 0.18  # a slight swirl around the axis as it rises
        pts = [(p.x * math.cos(az + sw * k / 12), p.x * math.sin(az + sw * k / 12), p.y) for k, p in enumerate(pts2d)]
        K.tube("Tongue", pts, lambda t, b=big: (0.011 if b else 0.009) * (1 - t) ** 0.8 + 0.0015, "IronDark",
               segs=6)
    # amber glass point (twisted, faceted) with a hot core
    K.lathe("Point", [(0.0, 1.30), (0.035, 1.308), (0.055, 1.34), (0.058, 1.375), (0.047, 1.425),
                      (0.026, 1.48), (0.0, 1.545)], "GlassAmber", segs=8, smooth=False)
    K.lathe("PointCore", [(0.0, 1.325), (0.022, 1.345), (0.027, 1.38), (0.016, 1.43), (0.0, 1.475)],
            "GlowAmber", segs=8, smooth=False)
    K.sphere("HotSpot", 0.012, "GlowEmber", loc=(0, 0, 1.36), segs=8, rings=4)
    K.marker("FX_Head", (0, 0, 1.45))
    K.marker("Tip", (0, 0, 1.53), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
