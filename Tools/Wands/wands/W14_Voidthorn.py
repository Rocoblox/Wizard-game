"""W14 Voidthorn (Epic, Shadow) - black obsidian shaft with a spiral of thorns, a violet core in a dark-glass head
held by thorned claws, and a ring of five obsidian shards floating and turning around it.

Run:  python Tools/Blender/bl.py 9886 Tools/Wands/wands/W14_Voidthorn.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)
K.PALETTE["GlassVoid"] = ("#4B3B78", "Glass", 0.02, 0, 0, 0.35)  # smoky violet-black glass, lets the core show

WAND_ID = "W14_Voidthorn"
INFO = {"name": "Voidthorn", "tier": "Epic", "element": "Shadow",
        "blurb": "Thorned obsidian; a violet core burns in dark glass while five shards circle it."}
FX = {
    "light": {"color": "#8E5BFF", "brightness": 1.0, "range": 6, "at": "FX_Core", "flicker": 0.08},
    "emitters": [
        {"preset": "Void", "at": "FX_Core", "color": "#2A1A44", "color2": "#8E5BFF", "rate": 8},
        {"preset": "Smoke", "at": "Tip", "color": "#1A1424", "rate": 3},
        {"preset": "Sparkle", "at": "FX_Shard", "color": "#B79BFF", "rate": 3},
        {"preset": "Motes", "at": "FX_Core", "color": "#9C7BFF", "color2": "#3A2466", "rate": 3},
    ],
    "trail": {"color": "#7A4BE0", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [{"material": "GlowViolet", "speed": 1.1, "min": 0.0, "max": 0.4}],
}

SH0, SH1, SR0, SR1 = 0.44, 1.34, 0.058, 0.036


def shaft_r(z):
    t = max(0.0, min(1.0, (z - SH0) / (SH1 - SH0)))
    return SR0 + (SR1 - SR0) * t


def see_through(name, alpha=0.45):
    """Preview only: let the Blender render show what is inside a glass shell (Roblox Glass does this itself)."""
    m = K.mat(name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Alpha"].default_value = alpha
    bsdf.inputs["Transmission Weight"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.05
    try:
        m.surface_render_method = "BLENDED"
    except AttributeError:
        m.blend_method = "BLEND"


def build():
    K.begin(WAND_ID)
    see_through("GlassVoid", 0.55)
    # --- pommel: a downward obsidian point held by three dark claws
    K.lathe("PommelCup", [(0.05, -0.50), (0.072, -0.495), (0.085, -0.48), (0.085, -0.465), (0.076, -0.452),
                          (0.08, -0.44), (0.074, -0.43)], "BlackGold", segs=20)
    K.crystal("PommelPoint", 0.058, 0.15, "Obsidian", loc=(0, 0, -0.47), direction=(0, 0, -1), sides=6, point=0.55,
              base_point=0.05)
    for i in range(3):
        a = i * 2 * math.pi / 3 + 0.5
        K.tube("PommelClaw", [(0.078 * math.cos(a), 0.078 * math.sin(a), -0.48),
                              (0.072 * math.cos(a), 0.072 * math.sin(a), -0.53),
                              (0.04 * math.cos(a), 0.04 * math.sin(a), -0.575)],
               lambda t: 0.011 * (1 - 0.7 * t), "BlackGold", segs=5)
    # --- grip: dark leather, wrapped (raised ridge spiral), dark metal rings at both ends
    K.shaft("Grip", -0.44, 0.38, 0.072, 0.068, "LeatherDark", segs=16, steps=6)
    K.helix("Wrap", -0.42, 0.36, lambda t: 0.072 - 0.004 * t, 9.0, 0.0075, "LeatherDark", segs=4, steps=110)
    for z in (-0.43, 0.37):
        K.torus("GripRing", 0.077, 0.01, "BlackGold", z=z, segs=20, rsegs=6)
    K.lathe("Ferrule", [(0.07, 0.37), (0.078, 0.39), (0.078, 0.41), (0.066, 0.43), (0.058, 0.46)],
            "BlackGold", segs=20)
    # --- obsidian shaft, twisted flutes, thorns in a spiral with a thin violet vein between them
    K.shaft("Shaft", SH0, SH1, SR0, SR1, "Obsidian", segs=14, steps=18)
    n = 13
    for i in range(n):
        t = i / (n - 1)
        z = 0.55 + 0.72 * t
        a = 2 * math.pi * 2.25 * t
        r = shaft_r(z) * 0.85
        ln = 0.075 - 0.03 * t
        d = (math.cos(a), math.sin(a), 0.55)
        K.crystal("Thorn", 0.014 - 0.004 * t, ln, "Obsidian", loc=(r * math.cos(a), r * math.sin(a), z), direction=d,
                  sides=4, point=0.85, base_point=0.04)
    K.tube("Vein", K.helix_pts(0.52, 1.30, lambda t: shaft_r(0.52 + 0.78 * t) + 0.0005, 2.25 * 0.78 / 0.72,
                               phase=-2 * math.pi * 2.25 * (0.03 / 0.72) + math.pi, steps=48),
           0.0035, "GlowViolet", segs=4)
    # --- head collar with a ring of small spikes
    K.lathe("Collar", [(0.034, 1.30), (0.042, 1.315), (0.04, 1.33), (0.05, 1.35), (0.064, 1.385),
                       (0.06, 1.40), (0.045, 1.41)], "BlackGold", segs=20)
    for i in range(6):
        a = i * math.pi / 3
        K.crystal("CollarSpike", 0.008, 0.05, "BlackGold", loc=(0.058 * math.cos(a), 0.058 * math.sin(a), 1.375),
                  direction=(math.cos(a), math.sin(a), -0.4), sides=4, point=0.8)
    # --- the head: dark glass crystal with a violet core
    K.crystal("Shell", 0.06, 0.36, "GlassVoid", loc=(0, 0, 1.39), sides=6, point=0.36, base_point=0.1)
    K.crystal("CoreSpire", 0.018, 0.24, "GlowViolet", loc=(0, 0, 1.43), sides=6, point=0.4, base_point=0.15)
    K.ico("CoreHeart", 0.03, "GlowViolet", loc=(0, 0, 1.52), subdiv=1)
    # three thorned claws hugging the shell
    for i in range(3):
        a = i * 2 * math.pi / 3 + math.pi / 6
        ca, sa = math.cos(a), math.sin(a)
        pts = K.bezier_pts((0.058 * ca, 0.058 * sa, 1.38), (0.085 * ca, 0.085 * sa, 1.48),
                           (0.075 * ca, 0.075 * sa, 1.60), (0.03 * ca, 0.03 * sa, 1.70), steps=12)
        K.tube("Claw", pts, lambda t: 0.012 * (1 - 0.75 * t), "BlackGold", segs=6)
        mid = pts[5]
        K.crystal("ClawThorn", 0.007, 0.05, "BlackGold", loc=tuple(mid), direction=(ca, sa, 0.6), sides=4, point=0.8)
    # --- ring of five floating obsidian shards (turns around the head, bobs gently)
    shards = []
    ring_z, ring_r = 1.50, 0.2
    for i in range(5):
        a = i * 2 * math.pi / 5
        ca, sa = math.cos(a), math.sin(a)
        shards.append(K.crystal("Shard", 0.022, 0.22, "Obsidian", loc=(ring_r * ca, ring_r * sa, ring_z - 0.11),
                                direction=(0.18 * ca - 0.25 * sa, 0.18 * sa + 0.25 * ca, 1), sides=5, point=0.42,
                                base_point=0.32, jitter=0.25))
        shards.append(K.ico("ShardGlow", 0.011, "GlowViolet", loc=(ring_r * ca, ring_r * sa, ring_z - 0.02), subdiv=1))
    # faint violet force ring tying the shards together
    shards.append(K.torus("ShardRing", ring_r, 0.0028, "MagicShellViolet", z=ring_z - 0.045, segs=40, rsegs=4))
    K.spin(shards, "Shards", speed=55.0, center=(0, 0, ring_z), bob=0.02, bob_speed=0.9)
    # small tilted thorn halo near the point of the head, turning the other way
    halo_z = 1.63
    halo = [K.torus("Halo", 0.088, 0.0065, "BlackGold", z=halo_z, rot=(0.35, 0, 0), segs=28, rsegs=5)]
    for i in range(6):
        a = i * math.pi / 3
        ca, sa = math.cos(a), math.sin(a)
        y = 0.088 * sa
        z = halo_z + y * math.sin(0.35)
        y = y * math.cos(0.35)
        halo.append(K.crystal("HaloThorn", 0.007, 0.045, "BlackGold", loc=(0.088 * ca, y, z),
                              direction=(ca, sa * math.cos(0.35), sa * math.sin(0.35) + 0.25), sides=4, point=0.8))
    K.spin(halo, "Halo", speed=-80.0, center=(0, 0, halo_z), bob=0.0)
    K.marker("FX_Shard", (ring_r, 0, ring_z), group="Shards")
    K.marker("FX_Core", (0, 0, 1.52))
    K.marker("FX_TrailBase", (0, 0, 1.3))
    K.marker("Tip", (0, 0, 1.76), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
