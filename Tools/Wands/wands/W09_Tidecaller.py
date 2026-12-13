"""W09 Tidecaller (Uncommon, Water) - bleached driftwood, a spiral sea-shell pommel, an aqua glass droplet at the
tip held by a silver clasp of three curling waves. Drip effect.

Run:  python Tools/Blender/bl.py 9885 Tools/Wands/wands/W09_Tidecaller.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W09_Tidecaller"
INFO = {"name": "Tidecaller", "tier": "Uncommon", "element": "Water",
        "blurb": "Sea-bleached driftwood with a shell pommel; a silver wave holds a droplet of the tide."}
FX = {
    "light": {"color": "#2FD6C8", "brightness": 0.5, "range": 4, "at": "Tip", "flicker": 0.0},
    "emitters": [
        {"preset": "Drip", "at": "Tip", "color": "#8FEDE6", "color2": "#2FD6C8", "rate": 2},
        {"preset": "Mist", "at": "FX_Drop", "color": "#3FD0C9", "rate": 2, "size": 0.6},
    ],
    "pulse": [{"material": "GlowAqua", "speed": 0.8, "min": 0.0, "max": 0.3}],
}

SH_Z0, SH_Z1, SH_R0, SH_R1, SH_EASE = 0.40, 1.30, 0.06, 0.03, 1.1
BEND = lambda t: (0.012 * math.sin(t * math.pi * 1.5), 0.01 * math.sin(t * math.pi * 2.3 + 0.5))


def shaft_r(z):
    t = min(1.0, max(0.0, (z - SH_Z0) / (SH_Z1 - SH_Z0)))
    return SH_R0 + (SH_R1 - SH_R0) * t ** SH_EASE


def build():
    K.begin(WAND_ID)
    # --- spiral sea-shell pommel (a whorl winding down to a point)
    # a tall spire shell: whorls stacked so each one sits on the next, narrowing to a point
    turns, n = 3.6, 76
    rw = lambda t: 0.043 * (1 - 0.86 * t)          # whorl tube radius
    pts = []
    for s_ in range(n + 1):
        t = s_ / n
        a = 2 * math.pi * turns * t
        R = rw(t) * 0.85
        pts.append((R * math.cos(a), R * math.sin(a), -0.49 - 0.165 * t))
    K.tube("Shell", pts, lambda t: rw(t), "Shell", segs=8)
    K.sphere("ShellTip", 0.008, "Shell", loc=pts[-1], segs=6, rings=4)
    K.lathe("ShellCup", [(0.07, -0.51), (0.088, -0.5), (0.094, -0.485), (0.09, -0.47), (0.085, -0.455)],
            "Silver", segs=20)
    # --- grip: driftwood with a blue leather wrap held by silver rings
    K.shaft("Grip", -0.47, 0.38, 0.084, 0.072, "WoodDrift", segs=14, steps=10, noise=0.015)
    K.lathe("Wrap", [(0.078, -0.33), (0.09, -0.32), (0.092, -0.1), (0.09, 0.12), (0.086, 0.22),
                     (0.076, 0.23)], "LeatherBlue", segs=16)
    for zz, r in ((-0.335, 0.09), (0.232, 0.084)):
        K.torus("WrapRing", r, 0.008, "Silver", z=zz, segs=16, rsegs=4)
    # --- ferrule: a silver cap with a small wave edge
    K.lathe("Ferrule", [(0.078, 0.35), (0.084, 0.36), (0.084, 0.385), (0.074, 0.405), (0.067, 0.43), (0.065, 0.44)], "Silver",
            segs=16)
    # --- weathered driftwood shaft: gentle bends, grain grooves slowly twisting
    K.shaft("Shaft", SH_Z0, SH_Z1, SH_R0, SH_R1, "WoodDrift", segs=12, steps=20, ease=SH_EASE, bend=BEND,
            noise=0.04)
    cx, cy = BEND(1.0)
    # --- head: silver collar, three silver waves curling around an aqua glass droplet
    hz = 1.29
    K.lathe("Collar", [(0.028, hz - 0.01), (0.036, hz), (0.042, hz + 0.015), (0.046, hz + 0.03),
                       (0.034, hz + 0.038)], "Silver", segs=16, loc=(cx, cy, 0))
    drop = [(0.0, 1.315), (0.034, 1.322), (0.056, 1.343), (0.065, 1.372), (0.062, 1.402), (0.05, 1.435),
            (0.033, 1.467), (0.015, 1.5), (0.0, 1.528)]
    K.lathe("Droplet", drop, "GlassAqua", segs=16, loc=(cx, cy, 0))
    K.sphere("DropCore", 0.03, "GlowAqua", loc=(cx, cy, 1.38), segs=10, rings=6)
    for i in range(3):
        az0 = i * 2 * math.pi / 3 + 0.3
        rz = []
        # rise up the droplet's side ...
        for p in K.bezier_pts((0.036, hz + 0.02), (0.082, 1.35), (0.076, 1.42), steps=8):
            rz.append((p.x, p.y))
        # ... then break outward over the top and curl down like a wave crest
        c = (0.098, 1.42)
        for k in range(1, 11):
            ang = math.pi - k * (1.45 * math.pi) / 10
            rad = 0.022 * (1 - 0.5 * k / 10)
            rz.append((c[0] + rad * math.cos(ang), c[1] + rad * math.sin(ang)))
        pts = []
        for k, (r, z) in enumerate(rz):
            az = az0 + 0.35 * k / len(rz)   # the waves swirl around the drop as they rise
            pts.append((cx + r * math.cos(az), cy + r * math.sin(az), z))
        K.tube("Wave", pts, lambda t: 0.013 * (1 - 0.72 * t), "Silver", segs=6)
    # a fine silver wire binding at the neck
    hp = []
    for (x, y, z) in K.helix_pts(1.2, 1.285, lambda t: shaft_r(1.2 + 0.085 * t) + 0.003, 3, steps=36):
        bx, by = BEND((z - SH_Z0) / (SH_Z1 - SH_Z0))
        hp.append((x + bx, y + by, z))
    K.tube("NeckWire", hp, 0.004, "Silver", segs=4)
    K.marker("FX_Drop", (cx, cy, 1.39))
    K.marker("Tip", (cx, cy, 1.53), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
