"""W07 Frostpine (Uncommon, Frost) - frosted blue-grey wood, a cluster of ice crystals at the tip,
a white cloth-wrapped grip and frost crystals on the pommel.

Run:  python Tools/Blender/bl.py 9885 Tools/Wands/wands/W07_Frostpine.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W07_Frostpine"
INFO = {"name": "Frostpine", "tier": "Uncommon", "element": "Frost",
        "blurb": "Frosted pine wrapped in white cloth; a cluster of ice crystals grows from the tip."}
FX = {
    "light": {"color": "#A8E6FF", "brightness": 0.55, "range": 4, "at": "Tip", "flicker": 0.0},
    "emitters": [
        {"preset": "Frost", "at": "Tip", "color": "#DFF4FF", "color2": "#A8E6FF", "rate": 4},
        {"preset": "Mist", "at": "FX_Cluster", "color": "#A8E6FF", "rate": 2, "size": 0.7},
    ],
    "pulse": [{"material": "GlowFrost", "speed": 0.7, "min": 0.0, "max": 0.3}],
}

SH_Z0, SH_Z1, SH_R0, SH_R1, SH_EASE = 0.42, 1.31, 0.058, 0.036, 1.0


def shaft_r(z):
    t = min(1.0, max(0.0, (z - SH_Z0) / (SH_Z1 - SH_Z0)))
    return SH_R0 + (SH_R1 - SH_R0) * t ** SH_EASE


def dirv(tilt_deg, az):
    """Unit direction tilted tilt_deg away from +Z, around the axis at angle az."""
    t = math.radians(tilt_deg)
    return (math.sin(t) * math.cos(az), math.sin(t) * math.sin(az), math.cos(t))


def build():
    K.begin(WAND_ID)
    # --- pommel: silver cap with frost crystals growing back out of it
    K.lathe("Pommel", [(0.0, -0.585), (0.05, -0.582), (0.085, -0.57), (0.1, -0.55), (0.1, -0.53),
                       (0.092, -0.515), (0.09, -0.49)], "Silver", segs=20)
    K.torus("PommelRing", 0.095, 0.007, "Silver", z=-0.505, segs=16, rsegs=4)
    for i, (tilt, ln, r) in enumerate(((150, 0.13, 0.022), (128, 0.10, 0.017), (133, 0.09, 0.016),
                                       (125, 0.085, 0.015), (175, 0.1, 0.02))):
        az = i * 2 * math.pi / 4 + 0.4
        d = K.Vector(dirv(tilt, az))
        base = K.Vector((0.04 * math.cos(az), 0.04 * math.sin(az), -0.56)) if i < 4 else K.Vector((0, 0, -0.575))
        K.crystal("PommelFrost", r, ln, "Ice", loc=tuple(base - d * 0.01), direction=tuple(d), sides=6, point=0.4)
    # --- grip: wooden core with a white cloth wrap (stacked, slightly overlapping turns)
    z = -0.455
    while z < 0.31:
        # each turn of cloth is a slightly tilted band, so the wrap reads as a spiral
        K.lathe("GripWrap", [(0.084, -0.026), (0.091, -0.02), (0.093, 0.012), (0.089, 0.026)], "ClothWhite",
                segs=16, loc=(0, 0, z + 0.026), rot=(0.07, 0, 0), sharp_angle=60)
        z += 0.048
    K.shaft("GripCore", -0.5, 0.38, 0.082, 0.07, "WoodFrost", segs=16, steps=2)
    # silver wire binding at both ends of the wrap
    for zz, r in ((-0.475, 0.09), (-0.458, 0.09), (0.33, 0.088), (0.347, 0.088)):
        K.torus("Binding", r, 0.006, "Silver", z=zz, segs=16, rsegs=4)
    # --- ferrule
    K.lathe("Ferrule", [(0.074, 0.355), (0.086, 0.365), (0.086, 0.385), (0.074, 0.395), (0.068, 0.42),
                        (0.06, 0.44)], "Silver", segs=20)
    # --- frosted shaft
    K.shaft("Shaft", SH_Z0, SH_Z1, SH_R0, SH_R1, "WoodFrost", segs=12, steps=14, ease=SH_EASE, noise=0.02)
    # frost crust creeping down from the head
    # small frost sprigs growing out of the shaft, denser toward the head
    for i, (z0, ln) in enumerate(((0.78, 0.045), (0.97, 0.05), (1.1, 0.06), (1.16, 0.05), (1.22, 0.07),
                                 (1.25, 0.055))):
        az = i * 2.4 + 0.3
        r = shaft_r(z0) - 0.004
        d = K.Vector(dirv(32, az))
        K.crystal("ShaftFrost", 0.009, ln, "Ice", loc=(r * math.cos(az), r * math.sin(az), z0),
                  direction=tuple(d), sides=5, point=0.45)
    # --- head: silver cup collar
    K.lathe("Collar", [(0.046, 1.29), (0.054, 1.30), (0.058, 1.32), (0.05, 1.335), (0.035, 1.34)], "Silver", segs=20)
    # main crystal: clear glass shell with a thin frost-glow core
    K.crystal("MainCrystal", 0.038, 0.25, "GlassBlue", loc=(0, 0, 1.30), sides=6, point=0.32, base_point=0.08)
    K.crystal("MainCore", 0.018, 0.18, "GlowFrost", loc=(0, 0, 1.325), sides=6, point=0.35)
    # 5 side crystals of ice leaning out
    for i, (tilt, ln, r) in enumerate(((22, 0.21, 0.024), (34, 0.16, 0.02), (27, 0.19, 0.022),
                                       (40, 0.13, 0.017), (31, 0.15, 0.019))):
        az = i * 2 * math.pi / 5 + 0.25
        d = K.Vector(dirv(tilt, az))
        base = K.Vector((0.022 * math.cos(az), 0.022 * math.sin(az), 1.315))
        K.crystal("SideCrystal", r, ln, "Ice", loc=tuple(base), direction=tuple(d), sides=6, point=0.38,
                  twist=0.15)
    # short ice buds between the side crystals, spilling over the collar
    for i in range(5):
        az = (i + 0.5) * 2 * math.pi / 5 + 0.25
        d = K.Vector(dirv(58, az))
        K.crystal("IceBud", 0.014, 0.075, "Ice", loc=(0.03 * math.cos(az), 0.03 * math.sin(az), 1.318),
                  direction=tuple(d), sides=5, point=0.45)
    K.marker("FX_Cluster", (0, 0, 1.42))
    K.marker("Tip", (0, 0, 1.54), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
