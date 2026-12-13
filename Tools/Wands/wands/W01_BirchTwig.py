"""W01 Birch Twig (Common) - the starter wand. Template for every other wand script.

Run:  python Tools/Blender/bl.py 9884 Tools/Wands/wands/W01_BirchTwig.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W01_BirchTwig"
INFO = {"name": "Birch Twig", "tier": "Common", "element": "Arcane",
        "blurb": "A pale birch branch, bark still on the grip, a faint blue spark at the tip."}
FX = {
    "light": {"color": "#8FD0FF", "brightness": 0.6, "range": 4, "at": "Tip"},
    "emitters": [
        {"preset": "Sparkle", "at": "Tip", "color": "#BFE6FF", "rate": 3},
    ],
}


def build():
    K.begin(WAND_ID)
    # handle: bark-covered birch, slightly knobbly, thicker at the butt
    K.shaft("Grip", -0.56, 0.36, 0.092, 0.08, "WoodPale", segs=14, steps=18, noise=0.06)
    K.lathe("ButtCap", [(0.0, -0.585), (0.06, -0.58), (0.088, -0.565), (0.095, -0.545)], "WoodBirchBark", segs=14)
    # bark ring where the peeled part starts
    K.lathe("BarkEdge", [(0.081, 0.34), (0.088, 0.36), (0.082, 0.385), (0.072, 0.39)], "WoodBirchBark", segs=14)
    # peeled pale shaft, gently bent, tapering to the tip
    bend = lambda t: (0.025 * math.sin(t * math.pi * 1.2), 0.018 * math.sin(t * math.pi * 2.1))
    K.shaft("Shaft", 0.36, 1.36, 0.074, 0.026, "WoodBirch", segs=12, steps=26, bend=bend, noise=0.03, ease=1.3)
    # two small knots on the shaft
    for z, a in ((0.72, 0.6), (1.05, 3.4)):
        cx, cy = bend((z - 0.36) / 1.0)
        r = 0.074 + (0.026 - 0.074) * ((z - 0.36) / 1.0) ** 1.3
        K.sphere("Knot", 0.02, "WoodBirch", loc=(cx + r * math.cos(a), cy + r * math.sin(a), z),
                 scale=(1, 1, 1.6), segs=8, rings=6)
    # black bark marks across the grip (birch lenticels)
    for i, z in enumerate((-0.4, -0.25, -0.05, 0.12, 0.27)):
        a = i * 2.1
        K.box("Mark", (0.012, 0.075, 0.016), "WoodBirchBark",
              loc=(0.085 * math.cos(a), 0.085 * math.sin(a), z), rot=(0, 0, a), bevel=0.004)
    # the tip: a tiny glowing bead
    cx, cy = bend(1.0)
    K.sphere("TipGlow", 0.026, "GlowArcane", loc=(cx, cy, 1.375), segs=10, rings=6)
    K.marker("Tip", (cx, cy, 1.39), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
