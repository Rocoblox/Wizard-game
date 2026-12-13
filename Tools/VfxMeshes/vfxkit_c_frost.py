"""Frost meshes for the Phase C roll-out (Docs/VfxReference/PHASE_C_BRIEF.md, frost reel
Docs/VfxReference/frost_breakdown.md, 2026-12-10): solid ice with baked bright edges, the same CrystalLook texture
and UV layout as CrystalArm / CrystalSpireB / CrystalShardC (vfxkit_overhaul1.py), so the game's emissive trick
(EmissiveMaskContent = the colour map: white facet edges glow most) works on them too.

Built from vfxkit.py's Builder and vfxkit_overhaul1.py's crystal(). Exported alone so the upload doesn't touch the
rest of the kit.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_c_frost.py
Output: Assets/Export/VfxMeshes/VfxKitFrostC.fbx + VfxKitFrostC.json (Roblox sizes, tris, pivots),
Assets/Blender/VfxMeshes/VfxKitFrostC.blend.

Axes: Blender +Z = Roblox +Y (up); the importer turns the mesh 180 degrees about Y (Roblox X = -Blender x,
Roblox Z = +Blender y). Meshes are centred on their bounding box; "pivot" in the JSON is the base point in Roblox
studs from the centre (the Studio script sets PivotOffset + attribute PivotFrac, like the overhaul crystals).

Meshes (all with a <Name>_Look SurfaceAppearance template in Studio):
  IceLance      Ice Spear. A long lance pointing +Y (tip up, base = pivot at -Y): a core prism grown through with
                two thinner crystals (their facets cross the surface, so bright edge lines run through it like
                inner refraction planes), a broad flat leaf head, two back-swept barbs, a collar of small shards
                round the tail like fletching, a short tail point. ~0.6 x 4.5 x 0.4.
  IceChainLink  Ice Chain. One link: a faceted (hexagonal) ice loop lying flat (Roblox XZ), long along Z, with
                small frost crystals growing off its outside. Same footprint as ChainLink (~0.7 x 0.2 x 1.1);
                pivot = centre.
  IceChunk      Frost Orb / Ice Wall debris. A chunky broken cluster of four stubby crystals from one base.
                ~1.2 x 1.1 x 1.0, base = pivot.
  IceShell      A frozen-body shell: a hollow ring of tall crystals (radius ~1) leaning in toward a body, with
                splayed shards at its foot. Body-sized ratio ~2.6 x 5 x 2.6; base = pivot. (Freeze-style
                encasing; the code falls back to CrystalArm without it.)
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
BODY_V = O.BODY_V


# ---------------------------------------------------------------------------------------------- meshes

def ice_lance(name):
    b = K.Builder()
    # the core prism and two thinner crystals grown through it (crossing facets = inner refraction lines)
    crystal(b, (0, 0, 0.3), (0, 0, 1), 3.9, 0.12, 0.1, sides=6, tip=0.3, seed=1.0)
    crystal(b, (0.025, 0.0, 0.8), (0.012, 0.004, 1), 3.25, 0.085, 0.07, sides=5, tip=0.36, seed=2.0, roll=0.5)
    crystal(b, (-0.022, 0.012, 1.3), (-0.01, 0.006, 1), 2.8, 0.09, 0.06, sides=5, tip=0.32, seed=3.0, roll=1.3)
    # the broad flat leaf head
    crystal(b, (0, 0, 2.75), (0, 0, 1), 1.55, 0.24, 0.06, sides=6, tip=0.55, seed=4.0)
    # two barbs at the head's base, swept back
    for s in (-1, 1):
        crystal(b, (s * 0.17, 0, 2.95), (s * 0.55, 0.0, -1), 0.55, 0.05, 0.035, sides=5, tip=0.45, seed=5 + s)
    # a collar of small shards round the tail (fletching)
    for i in range(5):
        a = i / 5 * TAU + 0.3
        d = (math.cos(a) * 0.55, math.sin(a) * 0.55, -1)
        crystal(b, (math.cos(a) * 0.07, math.sin(a) * 0.07, 0.75), d, 0.5, 0.045, 0.035, sides=5, tip=0.45,
                seed=8 + i)
    # the tail point
    crystal(b, (0, 0, 0.45), (0, 0, -1), 0.5, 0.07, 0.06, sides=6, tip=0.5, seed=14.0)
    return b.build(name, smooth=False)


def ice_chain_link(name):
    b = K.Builder()
    r, half, bar, n, sides = 0.25, 0.22, 0.075, 28, 6

    def path(u):
        straight = 2 * half
        arc = math.pi * r
        total = 2 * straight + 2 * arc
        d = (u % 1.0) * total
        if d < straight:
            return Vector((r, -half + d, 0))
        d -= straight
        if d < arc:
            a = d / r
            return Vector((r * math.cos(a), half + r * math.sin(a), 0))
        d -= arc
        if d < straight:
            return Vector((-r, half - d, 0))
        d -= straight
        a = math.pi + d / r
        return Vector((r * math.cos(a), -half + r * math.sin(a), 0))

    rings = []
    for i in range(n):
        u = i / n
        p = path(u)
        t = (path(u + 0.002) - path(u - 0.002)).normalized()
        out = t.cross(Vector((0, 0, 1))).normalized()
        if out.dot(Vector((p.x, p.y, 0))) < 0:
            out = -out
        ring = []
        for k in range(sides):
            a = k / sides * TAU + TAU / 12
            ring.append(b.v(p + out * math.cos(a) * bar + Vector((0, 0, 1)) * math.sin(a) * bar * 0.85))
        rings.append(ring)
    # each side facet spans U 0..1 (bright edges between facets); V = mid-crystal band, alternating per segment
    for i in range(n):
        i2 = (i + 1) % n
        v0, v1 = (0.3, 0.55) if i % 2 == 0 else (0.55, 0.3)
        for k in range(sides):
            k2 = (k + 1) % sides
            b.f([rings[i][k], rings[i][k2], rings[i2][k2], rings[i2][k]], [(0, v0), (1, v0), (1, v1), (0, v1)],
                [0.85, 0.85, 0.85, 0.85])
    # frost crystals growing off the outside of the loop
    rng = random.Random(21)
    for j in range(7):
        u = (j + rng.uniform(0.1, 0.9)) / 7
        p = path(u)
        t = (path(u + 0.002) - path(u - 0.002)).normalized()
        out = t.cross(Vector((0, 0, 1))).normalized()
        if out.dot(Vector((p.x, p.y, 0))) < 0:
            out = -out
        d = out + Vector((0, 0, rng.uniform(-0.6, 0.6))) + t * rng.uniform(-0.3, 0.3)
        crystal(b, p + out * bar * 0.4, d, rng.uniform(0.12, 0.2), 0.03, 0.025, sides=5, tip=0.45,
                seed=30 + j)
    return b.build(name, smooth=False)


def ice_chunk(name):
    b = K.Builder()
    crystal(b, (0, 0, 0), (0.12, 0.0, 1), 1.0, 0.3, 0.25, sides=6, tip=0.28, seed=11.0)
    crystal(b, (0.12, 0.05, 0.0), (0.8, 0.2, 0.6), 0.72, 0.2, 0.17, sides=5, tip=0.32, seed=12.0)
    crystal(b, (-0.1, -0.08, 0.0), (-0.6, -0.45, 0.7), 0.62, 0.19, 0.15, sides=5, tip=0.3, seed=13.0)
    crystal(b, (0.0, 0.12, 0.0), (0.1, 0.9, 0.45), 0.52, 0.16, 0.12, sides=5, tip=0.34, seed=14.0)
    return b.build(name, smooth=False)


def ice_shell(name):
    b = K.Builder()
    rng = random.Random(55)
    n = 11
    for i in range(n):
        a = i / n * TAU + rng.uniform(-0.15, 0.15)
        rad = 1.0 + rng.uniform(-0.08, 0.08)
        base = Vector((math.cos(a) * rad, math.sin(a) * rad, 0))
        inward = -Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.04, 0.12)
        side = Vector((-math.sin(a), math.cos(a), 0)) * rng.uniform(-0.08, 0.08)
        L = rng.uniform(3.2, 4.9)
        crystal(b, base, Vector((0, 0, 1)) + inward + side, L, rng.uniform(0.28, 0.4), rng.uniform(0.2, 0.28),
                sides=6, tip=0.26, seed=60 + i, roll=a)
    # shorter crystals filling the gaps, leaning out a little
    for i in range(n):
        a = (i + 0.5) / n * TAU
        base = Vector((math.cos(a) * 1.08, math.sin(a) * 1.08, 0))
        out = Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.1, 0.3)
        crystal(b, base, Vector((0, 0, 1)) + out, rng.uniform(1.5, 2.6), 0.22, 0.17, sides=5, tip=0.3, seed=80 + i)
    # splayed shards at the foot
    for i in range(8):
        a = rng.uniform(0, TAU)
        base = Vector((math.cos(a) * 1.15, math.sin(a) * 1.15, 0))
        d = Vector((math.cos(a), math.sin(a), rng.uniform(0.4, 0.8)))
        crystal(b, base, d, rng.uniform(0.5, 0.9), 0.12, 0.09, sides=5, tip=0.38, seed=100 + i)
    return b.build(name, smooth=False)


# ---------------------------------------------------------------------------------------------- main

def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "IceLance": ice_lance("IceLance"),
        "IceChainLink": ice_chain_link("IceChainLink"),
        "IceChunk": ice_chunk("IceChunk"),
        "IceShell": ice_shell("IceShell"),
    }
    # base pivots: the lowest point on the Z axis (the crystal's foot); the chain link keeps its centre
    based = ("IceLance", "IceChunk", "IceShell")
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
        print("[frostC] %-13s tris %5d  size %.2f x %.2f x %.2f  pivot %s" % (
            name, tris, size[0], size[2], size[1], entry.get("pivot")))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitFrostC.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitFrostC.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitFrostC.blend"))


if __name__ == "__main__":
    main()
