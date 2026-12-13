"""W13 Moonsilver (Rare, Light) - silver and white wood; a silver crescent moon (open toward the tip) cradles a
floating pearl orb; a star-cut gem in the pommel.

Run:  python Tools/Blender/bl.py 9886 Tools/Wands/wands/W13_Moonsilver.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

K.PALETTE["SilverSatin"] = ("#CDD3DB", "Metal", 0.38, 0, 1.0, 0)

WAND_ID = "W13_Moonsilver"
INFO = {"name": "Moonsilver", "tier": "Rare", "element": "Light",
        "blurb": "White wood and silver; a crescent moon cradles a floating pearl."}
FX = {
    "light": {"color": "#DCEBFF", "brightness": 0.9, "range": 5, "at": "FX_Orb", "flicker": 0.0},
    "emitters": [
        {"preset": "Flare", "at": "FX_Orb", "color": "#E8F0FF", "rate": 1, "size": 0.9},
        {"preset": "Motes", "at": "FX_Orb", "color": "#EAF2FF", "color2": "#A8C8FF", "rate": 3},
        {"preset": "Sparkle", "at": "FX_HornL", "color": "#F4F8FF", "rate": 2},
    ],
    "trail": {"color": "#D8E6FF", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [{"material": "GlowFrost", "speed": 0.8, "min": 0.0, "max": 0.3}],
}

# crescent: inside circle 1 (centre C, radius R1), outside circle 2 (centre C + D, radius R2), in the wand Y-Z plane
C, R1, R2, D = 1.49, 0.19, 0.163, 0.078


def crescent_outline(r1, r2, d, n=26):
    zc = (r1 * r1 - r2 * r2 + d * d) / (2 * d)
    y = math.sqrt(r1 * r1 - zc * zc)
    a1 = math.atan2(zc, y)           # horn angle on circle 1
    a2 = math.atan2(zc - d, y)       # horn angle on circle 2
    pts = []
    for i in range(n + 1):           # outer arc: right horn -> bottom -> left horn
        a = a1 - (2 * a1 + math.pi) * i / n
        pts.append((r1 * math.cos(a), r1 * math.sin(a)))
    for i in range(1, n):            # inner arc back: left horn -> bottom -> right horn
        a = (math.pi - a2) + (math.pi + 2 * a2) * i / n
        pts.append((r2 * math.cos(a), d + r2 * math.sin(a)))
    return pts, (y, zc)


def build():
    K.begin(WAND_ID)
    # --- pommel: silver cup, four claws, a star-cut gem pointing down
    K.lathe("PommelCup", [(0.04, -0.535), (0.07, -0.53), (0.088, -0.515), (0.092, -0.495), (0.08, -0.48),
                          (0.086, -0.465), (0.086, -0.45), (0.078, -0.44)], "SilverSatin", segs=24)
    K.gem("StarGem", 0.07, "GlassClear", loc=(0, 0, -0.54), direction=(0, 0, -1), facets=10, crown=0.15,
          pavilion=0.9, table=0.45)
    K.gem("StarGemCore", 0.032, "GlowFrost", loc=(0, 0, -0.555), direction=(0, 0, -1), facets=10, crown=0.15,
          pavilion=0.9, table=0.45)
    for i in range(5):
        a = i * 2 * math.pi / 5
        K.tube("Claw", [(0.08 * math.cos(a), 0.08 * math.sin(a), -0.52),
                        (0.075 * math.cos(a), 0.075 * math.sin(a), -0.545),
                        (0.058 * math.cos(a), 0.058 * math.sin(a), -0.57)],
               lambda t: 0.009 * (1 - 0.5 * t), "SilverSatin", segs=5)
    # --- grip: fluted white wood between silver rings, silver filigree wire
    K.shaft("Grip", -0.445, 0.37, 0.078, 0.072, "WoodPale", segs=16, steps=8, flutes=10, flute_depth=0.06)
    for z, r in ((-0.43, 0.082), (-0.06, 0.08), (0.34, 0.078)):
        K.torus("GripRing", r, 0.009, "SilverSatin", z=z, segs=18, rsegs=5)
    for ph in (0.0, math.pi):
        K.helix("Filigree", -0.41, -0.08, 0.079, 1.0, 0.0038, "SilverSatin", phase=ph, segs=4, steps=28)
        K.helix("Filigree", -0.04, 0.32, lambda t: 0.078 - 0.004 * t, -1.0, 0.0038, "SilverSatin", phase=ph, segs=4,
                steps=28)
    # --- ferrule, white shaft with a silver spiral inlay
    K.lathe("Ferrule", [(0.07, 0.36), (0.081, 0.375), (0.081, 0.40), (0.07, 0.42), (0.062, 0.45)],
            "SilverSatin", segs=24)
    K.shaft("Shaft", 0.44, 1.24, 0.058, 0.034, "WoodPale", segs=14, steps=16, ease=1.1)
    shaft_r = lambda z: 0.058 + (0.034 - 0.058) * ((z - 0.44) / 0.8) ** 1.1
    K.tube("Inlay", K.helix_pts(0.5, 1.18, lambda t: shaft_r(0.5 + 0.68 * t) + 0.0005, 1.25, steps=40),
           0.0042, "SilverSatin", segs=4)
    K.lathe("Band", [(0.044, 0.95), (0.05, 0.96), (0.05, 0.985), (0.044, 0.995)], "SilverSatin", segs=20)
    # --- collar that holds the moon
    K.lathe("Collar", [(0.033, 1.2), (0.04, 1.215), (0.04, 1.235), (0.034, 1.245), (0.042, 1.27),
                       (0.05, 1.30), (0.03, 1.318)], "SilverSatin", segs=20)
    # --- the crescent moon (silver, sharpened edges), facing the wand's sides
    pts, (hy, hz) = crescent_outline(R1, R2, D)
    K.blade("Moon", pts, 0.05, "SilverSatin", loc=(0, 0, C), rot=(math.pi / 2, 0, math.pi / 2), bevel=0.007)
    # glowing inlay groove along the middle of the moon on both faces
    mid = []
    for i in range(25):
        a = math.atan2(hz, hy) - (2 * math.atan2(hz, hy) + math.pi) * i / 24
        mid.append((R1 * math.cos(a), R1 * math.sin(a)))
    # build the midline properly: average the outer point with the nearest inner circle point
    line = []
    for (y1, z1) in mid[2:-2]:
        vy, vz = y1, z1 - D
        l = math.hypot(vy, vz)
        y2, z2 = vy / l * R2, D + vz / l * R2
        line.append(((y1 + y2) / 2, (z1 + z2) / 2))
    for side in (1, -1):
        K.tube("MoonLine", [(side * 0.026, y, C + z) for (y, z) in line], 0.0045, "GlowFrost", segs=5)
    # cabochons on both faces at the bottom of the moon, in silver bezels
    for side in (1, -1):
        K.lathe("Bezel", [(0.0, 0.0), (0.03, 0.0), (0.032, 0.008), (0.026, 0.012)], "SilverSatin", segs=16,
                loc=(side * 0.024, 0, C - R1 + 0.048), rot=(0, side * math.pi / 2, 0))
        K.sphere("Cabochon", 0.024, "GlassBlue", loc=(side * 0.034, 0, C - R1 + 0.048), scale=(0.55, 1, 1),
                 segs=12, rings=8)
    # small silver beads on the horn tips
    for s in (1, -1):
        K.sphere("HornBead", 0.012, "SilverSatin", loc=(0, s * hy, C + hz), segs=10, rings=6)
    # --- the floating pearl orb (bobs and turns slowly), with a faint shell
    orb_z = 1.52
    orb = [K.sphere("Pearl", 0.052, "Pearl", loc=(0, 0, orb_z), segs=16, rings=10),
           K.sphere("PearlHalo", 0.064, "MagicShell", loc=(0, 0, orb_z), segs=14, rings=9),
           K.torus("PearlBand", 0.053, 0.0035, "GlowFrost", z=orb_z, rot=(0.4, 0, 0), segs=24, rsegs=4)]
    K.spin(orb, "Orb", speed=30.0, axis=(0, 0, 1), center=(0, 0, orb_z), bob=0.025, bob_speed=0.7)
    K.marker("FX_Orb", (0, 0, orb_z), group="Orb")
    K.marker("FX_HornL", (0, hy, C + hz))
    K.marker("FX_TrailBase", (0, 0, 1.3))
    K.marker("Tip", (0, 0, 1.58), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
