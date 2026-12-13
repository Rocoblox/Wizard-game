"""Frost Reaction meshes for the Rare tier (Docs/VfxReference/PHASE_E_BRIEF.md "Wave 2", 2026-12-10): solid ice
with baked bright edges, the same CrystalLook texture and UV layout as CrystalArm / CrystalSpireB / IceLance
(vfxkit_overhaul1.py crystal()), so the game's emissive trick (Fx/Frost.luau: EmissiveMaskContent = the colour map,
white facet edges glow most) works on them too.

Built from vfxkit.py's Builder and vfxkit_overhaul1.py's crystal(). Exported alone so the upload doesn't touch the
rest of the kit.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_frost.py
Output: Assets/Export/VfxMeshes/VfxKitRFrost.fbx + VfxKitRFrost.json (Roblox sizes, tris, pivots),
Assets/Blender/VfxMeshes/VfxKitRFrost.blend.

Axes: Blender +Z = Roblox +Y (up); the importer turns the mesh 180 degrees about Y (Roblox X = -Blender x,
Roblox Z = +Blender y). Meshes are centred on their bounding box; "pivot" in the JSON is the base point in Roblox
studs from the centre (the Studio script sets PivotOffset + attribute PivotFrac, like the other crystals).

Meshes (all with a <Name>_Look SurfaceAppearance template in Studio):
  GlacierSpike   Glacier. A huge glacier spike: one massive 8-sided spike leaning a little, grown through with a
                 second slimmer spike (crossing facets = inner fracture lines), three big buttress crystals
                 round its foot and a skirt of broken shelf chips. Base = pivot at -Y.
  ShockCrystal   Crystal Shock. A quartz cluster: seven clean hexagonal prisms with short pyramid points fanning out
                 of one base (the tallest in the middle), plus small seed crystals at the foot. Base = pivot.
  PrismCrystal   Prism. A double-terminated crystal: a long clean hexagonal prism pointed at both ends, two small
                 twin crystals grown out of its waist. Hovers: pivot = centre.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402
import vfxkit_overhaul1 as O  # noqa: E402

TAU = math.tau
crystal = O.crystal


# ---------------------------------------------------------------------------------------------- meshes

def glacier_spike(name):
    b = K.Builder()
    rng = random.Random(301)
    # the massive main spike, leaning a little, and a slimmer one grown through it
    crystal(b, (0, 0, 0), (0.07, 0.03, 1), 4.4, 0.62, 0.52, sides=8, tip=0.3, seed=31.0, bend=(0.05, -0.02))
    crystal(b, (0.08, -0.05, 0.35), (0.12, -0.05, 1), 3.6, 0.36, 0.3, sides=6, tip=0.34, seed=32.0, roll=0.7)
    # three big buttress crystals round the foot, leaning out
    for i in range(3):
        az = i / 3 * TAU + rng.uniform(-0.3, 0.3)
        tilt = rng.uniform(0.35, 0.6)
        d = Vector((math.cos(az) * math.sin(tilt), math.sin(az) * math.sin(tilt), math.cos(tilt)))
        base = Vector((math.cos(az) * 0.35, math.sin(az) * 0.35, 0.0))
        crystal(b, base, d, rng.uniform(1.7, 2.4), 0.32, 0.26, sides=6, tip=0.3, seed=40 + i, roll=az)
    # medium crystals between the buttresses, higher up the body
    for i in range(4):
        az = (i + 0.5) / 4 * TAU + rng.uniform(-0.2, 0.2)
        h = rng.uniform(0.4, 1.4)
        tilt = rng.uniform(0.6, 0.95)
        d = Vector((math.cos(az) * math.sin(tilt), math.sin(az) * math.sin(tilt), math.cos(tilt)))
        base = Vector((math.cos(az) * 0.4, math.sin(az) * 0.4, h))
        crystal(b, base, d, rng.uniform(0.8, 1.3), 0.17, 0.13, sides=5, tip=0.34, seed=50 + i)
    # a skirt of broken shelf chips flat round the foot
    for i in range(9):
        az = rng.uniform(0, TAU)
        r = rng.uniform(0.55, 0.95)
        d = Vector((math.cos(az), math.sin(az), rng.uniform(0.15, 0.55)))
        crystal(b, (math.cos(az) * r, math.sin(az) * r, -0.03), d, rng.uniform(0.35, 0.7), 0.13, 0.08, sides=5,
                tip=0.42, seed=60 + i)
    return b.build(name, smooth=False)


def shock_crystal(name):
    b = K.Builder()
    rng = random.Random(402)
    # the tallest prism in the middle, then six fanning round it (quartz: 6 sides, short pyramid point)
    crystal(b, (0, 0, 0), (0.03, 0.02, 1), 2.6, 0.24, 0.24, sides=6, tip=0.16, seed=71.0)
    for i in range(6):
        az = i / 6 * TAU + rng.uniform(-0.25, 0.25)
        tilt = rng.uniform(0.25, 0.7)
        d = Vector((math.cos(az) * math.sin(tilt), math.sin(az) * math.sin(tilt), math.cos(tilt)))
        base = Vector((math.cos(az) * 0.12, math.sin(az) * 0.12, 0.0))
        L = rng.uniform(1.1, 2.0) * (1.15 - tilt * 0.35)
        w = rng.uniform(0.13, 0.19)
        crystal(b, base, d, L, w, w, sides=6, tip=0.17, seed=72 + i, roll=az)
    # small seed crystals at the foot
    for i in range(7):
        az = rng.uniform(0, TAU)
        r = rng.uniform(0.3, 0.55)
        d = Vector((math.cos(az), math.sin(az), rng.uniform(0.5, 1.2)))
        crystal(b, (math.cos(az) * r, math.sin(az) * r, -0.02), d, rng.uniform(0.25, 0.5), 0.06, 0.06, sides=6,
                tip=0.22, seed=80 + i)
    return b.build(name, smooth=False)


def prism_crystal(name):
    b = K.Builder()
    # one long clean hexagonal prism pointed at both ends (two crystals back to back from the centre)
    # (overlapping by a third, so the join reads as one straight column, not a waist)
    crystal(b, (0, 0, -0.55), (0, 0, 1), 2.25, 0.34, 0.34, sides=6, tip=0.3, seed=91.0)
    crystal(b, (0, 0, 0.55), (0, 0, -1), 2.25, 0.34, 0.34, sides=6, tip=0.3, seed=91.0)
    # two small twins out of the waist
    crystal(b, (0.15, 0.05, 0.1), (0.8, 0.25, 0.55), 0.9, 0.13, 0.13, sides=6, tip=0.3, seed=93.0)
    crystal(b, (-0.12, -0.08, -0.15), (-0.75, -0.3, -0.5), 0.75, 0.11, 0.11, sides=6, tip=0.3, seed=94.0)
    return b.build(name, smooth=False)


# ---------------------------------------------------------------------------------------------- main

def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "GlacierSpike": glacier_spike("GlacierSpike"),
        "ShockCrystal": shock_crystal("ShockCrystal"),
        "PrismCrystal": prism_crystal("PrismCrystal"),
    }
    based = ("GlacierSpike", "ShockCrystal")  # the prism keeps its centre
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up; Roblox X = -Blender x, Z = +Blender y",
              "pivot": "Roblox studs from the bounding-box centre (set as PivotOffset; PivotFrac = pivot / Size)",
              "texture": "CrystalLook (asset 95880762032759), template <Name>_Look",
              "meshes": {}}
    for name, ob in objs.items():
        zmin = min(v.co.z for v in ob.data.vertices)
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        entry = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        if name in based:
            entry["pivot"] = O.to_roblox(Vector((0, 0, zmin)) - c)
        report["meshes"][name] = entry
        print("[rfrost] %-13s tris %5d  size %.2f x %.2f x %.2f  pivot %s" % (
            name, tris, size[0], size[2], size[1], entry.get("pivot")))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitRFrost.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitRFrost.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitRFrost.blend"))


if __name__ == "__main__":
    main()
