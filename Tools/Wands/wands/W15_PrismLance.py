"""W15 Prism Lance (Epic, Light) - faceted crystal shaft segments joined by gold bands, a light core running
through them; the head is a long prism point in a gold crown, circled by a spinning gold ring set with gems
in many colours (no pink).

Run:  python Tools/Blender/bl.py 9886 Tools/Wands/wands/W15_PrismLance.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import importlib
import wandkit as K
importlib.reload(K)

WAND_ID = "W15_PrismLance"
INFO = {"name": "Prism Lance", "tier": "Epic", "element": "Light",
        "blurb": "Crystal segments bound in gold; a long prism point with a spinning ring of coloured gems."}
FX = {
    "light": {"color": "#FFF2D0", "brightness": 1.0, "range": 6, "at": "Tip", "flicker": 0.0},
    "emitters": [
        {"preset": "Sparkle", "at": "Tip", "color": "#FFFFFF", "color2": "#9FD4FF", "rate": 5},
        {"preset": "Flare", "at": "Tip", "color": "#FFF2D0", "rate": 1, "size": 0.8},
        {"preset": "Orbit", "at": "FX_Ring", "color": "#BFE6FF", "rate": 3, "radius": 0.2, "count": 3},
        {"preset": "Motes", "at": "FX_Ring", "color": "#FFE7A8", "color2": "#8FD0FF", "rate": 3},
    ],
    "trail": {"color": "#FFF2D0", "from": "Tip", "to": "FX_TrailBase"},
    "pulse": [{"material": "GlowWhite", "speed": 1.6, "min": 0.0, "max": 0.35}],
}

RING_GEMS = ["GlassBlue", "GlassGreen", "GlassAmber", "GlassViolet", "GlassAqua", "GlassGold"]


def see_through(name, alpha=0.4):
    """Preview only: let the Blender render show what is inside a glass part (Roblox Glass does this itself)."""
    m = K.mat(name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Alpha"].default_value = alpha
    bsdf.inputs["Transmission Weight"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.05
    try:
        m.surface_render_method = "BLENDED"
    except AttributeError:
        m.blend_method = "BLEND"


def gold_band(z, r, h=0.035):
    K.lathe("Band", [(r - 0.004, z - h / 2), (r + 0.006, z - h / 2 + 0.006), (r + 0.008, z), (r + 0.006, z + h / 2 - 0.006),
                     (r - 0.004, z + h / 2)], "Gold", segs=20)


def build():
    K.begin(WAND_ID)
    see_through("GlassClear", 0.38)
    # --- pommel: gold cap with a downward crystal point and a light spark inside
    K.lathe("PommelCap", [(0.045, -0.50), (0.068, -0.495), (0.082, -0.48), (0.082, -0.462), (0.074, -0.45),
                          (0.08, -0.438), (0.075, -0.425)], "Gold", segs=20)
    K.crystal("PommelPoint", 0.052, 0.14, "GlassClear", loc=(0, 0, -0.48), direction=(0, 0, -1), sides=6, point=0.5,
              base_point=0.05)
    K.ico("PommelSpark", 0.016, "GlowWhite", loc=(0, 0, -0.53), subdiv=1)
    # --- grip: white cloth wrap with crossed gold wire, gold rings
    K.shaft("Grip", -0.44, 0.38, 0.072, 0.068, "ClothWhite", segs=16, steps=6)
    K.helix("Wrap", -0.42, 0.36, lambda t: 0.072 - 0.004 * t, 8.0, 0.0065, "ClothWhite", segs=4, steps=96)
    for ph, tw in ((0.0, 2.0), (math.pi, -2.0)):
        K.helix("GoldWire", -0.40, 0.34, lambda t: 0.0745 - 0.004 * t, tw, 0.0032, "Gold", phase=ph, segs=4, steps=48)
    for z in (-0.43, 0.37):
        K.torus("GripRing", 0.077, 0.01, "Gold", z=z, segs=20, rsegs=6)
    # --- crystal shaft: three faceted segments with gold bands, a thin light core runs through them
    segs = [(0.42, 0.73, 0.058, 0.05), (0.73, 1.03, 0.05, 0.042), (1.03, 1.30, 0.042, 0.035)]
    for z0, z1, r0, r1 in segs:
        K.lathe("CrystalSeg", [(r0 * 0.9, z0), (r0 * 1.04, z0 + 0.04), (r1 * 1.04, z1 - 0.04), (r1 * 0.9, z1)],
                "GlassClear", segs=6, smooth=False)
    K.tube("LightCore", [(0, 0, 0.42), (0, 0, 1.40)], 0.0085, "GlowWhite", segs=6)
    K.lathe("Ferrule", [(0.068, 0.37), (0.075, 0.39), (0.072, 0.41), (0.058, 0.43), (0.054, 0.445)], "Gold", segs=20)
    gold_band(0.73, 0.05)
    gold_band(1.03, 0.042)
    # --- crown collar holding the prism
    K.lathe("Crown", [(0.03, 1.27), (0.04, 1.285), (0.046, 1.30), (0.042, 1.31), (0.05, 1.33), (0.062, 1.355),
                      (0.058, 1.365), (0.045, 1.37)], "Gold", segs=24)
    # --- the prism point: long six-sided crystal with a light core inside
    K.crystal("Prism", 0.048, 0.48, "GlassClear", loc=(0, 0, 1.30), sides=6, point=0.36, base_point=0.06)
    K.crystal("PrismCore", 0.016, 0.36, "GlowWhite", loc=(0, 0, 1.36), sides=6, point=0.4, base_point=0.1)
    # six gold claws up the prism's edges, each ending in a small bead
    for i in range(6):
        a = 2 * math.pi * i / 6
        ca, sa = math.cos(a), math.sin(a)
        pts = [(r * ca, r * sa, z) for r, z in ((0.056, 1.35), (0.054, 1.40), (0.05, 1.46), (0.049, 1.50))]
        K.tube("Claw", pts, lambda t: 0.0075 * (1 - 0.35 * t), "Gold", segs=5)
        K.sphere("ClawBead", 0.0085, "Gold", loc=(0.049 * ca, 0.049 * sa, 1.505), segs=8, rings=5)
    # gold collar band higher up the prism
    K.torus("PrismBand", 0.049, 0.0055, "Gold", z=1.565, segs=6, rsegs=4, rot=(0, 0, 0))
    # --- spinning gold ring with six coloured gems (the many-coloured glints)
    ring_z, ring_r = 1.48, 0.17
    ring = [K.torus("Ring", ring_r, 0.0115, "Gold", z=ring_z, segs=36, rsegs=6),
            K.torus("RingInner", ring_r - 0.018, 0.0045, "Gold", z=ring_z, segs=36, rsegs=4)]
    for i in range(6):
        a = 2 * math.pi * i / 6
        ca, sa = math.cos(a), math.sin(a)
        ring.append(K.box("Spoke", (0.026, 0.007, 0.007), "Gold", loc=((ring_r - 0.009) * ca, (ring_r - 0.009) * sa, ring_z),
                          rot=(0, 0, a), bevel=0.0015))
        ring.append(K.lathe("GemCup", [(0.0, -0.006), (0.023, -0.006), (0.026, 0.005), (0.021, 0.01)], "Gold", segs=10,
                            loc=((ring_r + 0.004) * ca, (ring_r + 0.006) * sa, ring_z), rot=(0, math.pi / 2, a)))
        ring.append(K.gem("RingGem", 0.022, RING_GEMS[i], loc=((ring_r + 0.018) * ca, (ring_r + 0.018) * sa, ring_z),
                          direction=(ca, sa, 0), facets=6, crown=0.45, pavilion=0.6))
    K.spin(ring, "Ring", speed=70.0, center=(0, 0, ring_z), bob=0.015, bob_speed=1.0)
    # three small crystal glints drifting around the point, turning the other way
    glints = []
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        ca, sa = math.cos(a), math.sin(a)
        glints.append(K.crystal("Glint", 0.011, 0.075, "GlassClear", loc=(0.11 * ca, 0.11 * sa, 1.62 + 0.03 * i),
                                direction=(0.25 * ca, 0.25 * sa, 1), sides=4, point=0.45, base_point=0.4))
        glints.append(K.ico("GlintSpark", 0.0055, "GlowWhite", loc=(0.11 * ca + 0.0055 * ca, 0.11 * sa + 0.0055 * sa, 1.655 + 0.03 * i), subdiv=1))
    K.spin(glints, "Glints", speed=-110.0, center=(0, 0, 1.65), bob=0.02, bob_speed=1.3)
    K.marker("FX_Ring", (0, 0, ring_z), group="Ring")
    K.marker("FX_TrailBase", (0, 0, 1.35))
    K.marker("Tip", (0, 0, 1.785), "tip")
    return K.finish(WAND_ID, INFO, FX)


result = build()
