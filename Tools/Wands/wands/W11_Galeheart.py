"""W11 Galeheart (Rare, Wind) - pale wood, silver grip; four swept fin-vanes behind a white wind orb, a floating ring.

Run:  python Tools/Blender/bl.py 9886 Tools/Wands/wands/W11_Galeheart.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
K.PALETTE["SilverSatin"] = ("#CDD3DB", "Metal", 0.38, 0, 1.0, 0)  # satin silver: reads brighter than mirror silver

WAND_ID = "W11_Galeheart"
INFO = {"name": "Galeheart", "tier": "Rare", "element": "Wind",
        "blurb": "Pale wood and silver; four swept vanes hold a white wind orb, a silver ring drifts around them."}
FX = {
    "light": {"color": "#DDF2FF", "brightness": 0.8, "range": 5, "at": "Tip", "flicker": 0.0},
    "emitters": [
        {"preset": "Orbit", "at": "FX_Orb", "color": "#E8F4FF", "rate": 3, "radius": 0.3, "count": 3},
        {"preset": "Motes", "at": "Tip", "color": "#CFEFFF", "color2": "#8FD0FF", "rate": 4},
        {"preset": "Sparkle", "at": "FX_Ring", "color": "#F2FAFF", "rate": 3},
    ],
    "trail": {"color": "#CFEFFF", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [{"material": "GlowWhite", "speed": 1.4, "min": 0.0, "max": 0.35}],
}

ORB_Z = 1.52


def vane(angle):
    """One swift-wing vane: root at the orb collar, sweeping out and back, slightly pitched like a turbine fin."""
    # outline in (radial, along-axis) coords, relative to ORB_Z
    lead = K.bezier_pts((0.045, 0.035), (0.21, 0.05), (0.275, -0.36), steps=12)      # leading (upper/outer) edge
    trail = K.bezier_pts((0.255, -0.375), (0.15, -0.14), (0.055, -0.08), steps=10)     # trailing (inner) edge
    outline = [(p.x, p.y) for p in lead] + [(p.x, p.y) for p in trail]
    v = K.blade("Vane", outline, 0.018, "SilverSatin", loc=(0, 0, ORB_Z), rot=(math.pi / 2 + 0.28, 0, 0),
                edge_thin=0.55)
    K.rotate_about_axis(v, angle)
    # thin glowing inlay line along the vane
    pts = [(p.x * 0.93 + 0.004, 0.0, ORB_Z + p.y * 0.9 - 0.012) for p in K.bezier_pts((0.075, 0.005), (0.20, -0.01), (0.25, -0.31), steps=10)]
    # follow the vane pitch: rotate the points the same way the blade was rotated (around the radial x axis)
    c, s = math.cos(0.28), math.sin(0.28)
    pts2 = []
    for x, y, z in pts:
        dz = z - ORB_Z
        pts2.append((x, -dz * s - 0.0105 * c, ORB_Z + dz * c - 0.0105 * s))
    ln = K.tube("VaneLine", pts2, lambda t: 0.0045 * (1 - 0.5 * t), "GlowFrost", segs=5)
    K.rotate_about_axis(ln, angle)
    return v, ln


def build():
    K.begin(WAND_ID)
    # --- pommel: silver, a flared knob with a small clear gem on the end
    K.lathe("Pommel", [(0.0, -0.585), (0.05, -0.58), (0.09, -0.565), (0.112, -0.54), (0.108, -0.515),
                       (0.085, -0.50), (0.094, -0.485), (0.094, -0.47), (0.082, -0.455), (0.084, -0.44)],
            "SilverSatin", segs=24)
    K.gem("PommelGem", 0.042, "GlassClear", loc=(0, 0, -0.59), direction=(0, 0, -1), facets=8, crown=0.3, pavilion=0.5)
    # --- silver grip: a sleeve with raised rings and an engraved wire spiral
    K.lathe("GripSleeve", [(0.078, -0.45), (0.080, -0.30), (0.077, 0.0), (0.072, 0.30), (0.072, 0.37)],
            "SilverSatin", segs=24, caps=False)
    for z, r in ((-0.43, 0.087), (-0.15, 0.085), (0.13, 0.081), (0.35, 0.080)):
        K.torus("GripRing", r - 0.006, 0.0085, "SilverSatin", z=z, segs=20, rsegs=6)
    K.helix("GripWire", -0.42, 0.34, lambda t: 0.080 - 0.007 * t + 0.002, 4.0, 0.0045, "Steel", segs=4)
    # --- ferrule into the wood
    K.lathe("Ferrule", [(0.072, 0.36), (0.082, 0.375), (0.082, 0.40), (0.072, 0.415), (0.064, 0.45), (0.059, 0.46)],
            "SilverSatin", segs=24)
    # --- pale wood shaft, smooth, slight flute twist near the head
    K.shaft("Shaft", 0.44, 1.38, 0.06, 0.032, "WoodPale", segs=16, steps=24, flutes=4, flute_depth=0.08,
            twist=0.6, ease=1.1)
    # silver band with a tiny pale gem a third up the shaft
    K.lathe("Band", [(0.05, 0.80), (0.058, 0.81), (0.058, 0.845), (0.05, 0.855)], "SilverSatin", segs=20)
    K.lathe("Band2", [(0.042, 1.18), (0.049, 1.19), (0.049, 1.205), (0.042, 1.215)], "SilverSatin", segs=20)
    # --- head collar: a silver cup with four claw prongs under the orb
    K.lathe("Collar", [(0.036, 1.33), (0.042, 1.345), (0.05, 1.36), (0.046, 1.37), (0.05, 1.385),
                       (0.062, 1.42), (0.058, 1.435), (0.04, 1.44)], "SilverSatin", segs=24)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        pts = [(r * math.cos(a), r * math.sin(a), z) for r, z in
               ((0.058, 1.43), (0.078, 1.47), (0.079, 1.52), (0.062, 1.56))]
        K.tube("Prong", pts, 0.0075, "SilverSatin", segs=6)
    # --- the wind orb: clear glass shell, small white core
    K.sphere("OrbShell", 0.074, "MagicShell", loc=(0, 0, ORB_Z), segs=20, rings=12)
    K.ico("OrbCore", 0.04, "GlowWhite", loc=(0, 0, ORB_Z), subdiv=2, smooth=True)
    # tiny silver finial on top of the orb
    K.lathe("Finial", [(0.0, 1.588), (0.018, 1.59), (0.014, 1.605), (0.0, 1.64)], "SilverSatin", segs=12)
    # --- four swept vanes (vanes sit between the prongs)
    for i in range(4):
        vane(i * math.pi / 2)
    # --- floating ring around the vanes (spins slowly, bobs)
    ring = [K.torus("Ring", 0.31, 0.012, "SilverSatin", z=1.33, rot=(0.12, 0, 0), segs=32, rsegs=6)]
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        x, y = 0.31 * math.cos(a), 0.31 * math.sin(a)
        z = 1.33 + y * math.sin(0.12)
        ring.append(K.sphere("RingBead", 0.015, "GlowWhite", loc=(x, y, z), segs=8, rings=6))
    K.spin(ring, "Ring", speed=45.0, center=(0, 0, 1.33), bob=0.02, bob_speed=0.8)
    K.marker("FX_Ring", (0.31, 0, 1.33), group="Ring")
    K.marker("FX_Orb", (0, 0, ORB_Z))
    K.marker("FX_TrailBase", (0, 0, 1.2))
    K.marker("Tip", (0, 0, 1.645), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
