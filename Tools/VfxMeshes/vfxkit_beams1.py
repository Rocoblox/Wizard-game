"""Beam meshes, batch 1 (Flame Beam, Freeze Ray), added 2026-12-09. Uses the helpers of vfxkit.py (same rules:
closed, UVs along the shape, vertex colour "Col", centred on the bounding box, Blender +Z = Roblox up).

  FrostSpiral  a helix of small faceted frost crystals round a thin twisting ribbon, along +Z (Roblox +Y): it is
               stretched along the Freeze Ray and spun, so crystals seem to travel round the ray.
  FrostImpact  a jagged cluster of ice crystals bursting out of a base, mostly upward (+Z), for where the ray
               hits; stand it on the surface with Mesh.up(point, normal).
  FlameJet     a tattered, twisting cone of flame tongues along +Z, narrow at the start and flaring out: the
               turbulent body of the Flame Beam (see-through, particles carry the rest).

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_beams1.py
Output: Assets/Export/VfxMeshes/VfxKitBeams1.fbx + VfxKitBeams1.json, Assets/Blender/VfxMeshes/VfxKitBeams1.blend,
Assets/Blender/VfxMeshes/Renders/beams1_meshes.png.
"""
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import vfxkit as K  # noqa: E402

TAU = math.tau


def frost_spiral(name, seed=71, length=6.0, radius=0.75, turns=2.0, count=48):
    rng = random.Random(seed)
    objs = []

    # a thin twisting ribbon the crystals sit on (flat band, so it reads as a frost trail when spun)
    def band(u, v):
        a = u * turns * TAU
        r = radius * (0.92 + 0.08 * math.sin(u * 9))
        w = (v - 0.5) * 0.22
        return (math.cos(a) * (r + w), math.sin(a) * (r + w), u * length)

    objs.append(K.sheet(name + "_band", band, 90, 2, lambda u, v: 0.05 * (1 - 0.6 * abs(v - 0.5) * 2),
                        col=lambda u, v: 0.85))
    for i in range(count):
        u = (i + rng.random() * 0.6) / count
        a = u * turns * TAU
        c = Vector((math.cos(a) * radius, math.sin(a) * radius, u * length))
        out = Vector((math.cos(a), math.sin(a), 0))
        tangent = Vector((-math.sin(a), math.cos(a), length / (turns * TAU * radius))).normalized()
        # crystals lean outward and back along the travel, like frost feathers
        d = (out * (0.8 + rng.random() * 0.5) + tangent * (rng.random() - 0.3) * 0.7
             + Vector((0, 0, -0.35))).normalized()
        size = 0.55 + rng.random() * 0.45
        objs.append(K.prism_crystal(name + "_c%d" % i, c, d, 0.7 * size, 0.085 * size,
                                    sides=5, tip=0.4, jitter=0.15, seed=rng.random() * 10))
        if rng.random() < 0.55:  # a smaller side branch
            d2 = (d + Vector((rng.random() - 0.5, rng.random() - 0.5, rng.random() - 0.5)) * 0.9).normalized()
            objs.append(K.prism_crystal(name + "_b%d" % i, c + d * 0.2 * size, d2, 0.3 * size, 0.045 * size,
                                        sides=4, tip=0.45, jitter=0.2, seed=rng.random() * 10))
    return K.join(name, objs)


def frost_impact(name, seed=83, count=17):
    rng = random.Random(seed)
    objs = []
    # a low jagged ice mound for the crystals to come out of
    objs.append(K.ico(name + "_mound", 2,
                      lambda d: 0.55 + 0.12 * K.n1(d.x * 3 + d.y * 5, seed), scale=(1.1, 1.0, 0.35)))
    for i in range(count):
        big = i < 5
        ang = rng.random() * TAU
        tilt = (rng.random() * 0.55 + 0.1) if big else (rng.random() * 0.9 + 0.35)  # radians from up
        d = Vector((math.sin(tilt) * math.cos(ang), math.sin(tilt) * math.sin(ang), math.cos(tilt)))
        base = Vector((math.cos(ang), math.sin(ang), 0)) * rng.random() * (0.35 if big else 0.8)
        length = (1.4 + rng.random() * 0.9) if big else (0.5 + rng.random() * 0.6)
        radius = (0.16 + rng.random() * 0.06) if big else (0.07 + rng.random() * 0.05)
        objs.append(K.prism_crystal(name + "_c%d" % i, base, d, length, radius, sides=6 if big else 5,
                                    tip=0.3, jitter=0.12, seed=rng.random() * 10))
    return K.join(name, objs)


def flame_jet(name, seed=97, length=6.0, nu=64, nr=14):
    """A flaring cone whose surface is torn into twisting tongues: radius depends on the angle (tongues), the
    tongues spiral along the length and get ragged toward the end."""

    def center(u):
        wob = 0.12 * u
        return (math.sin(u * 7.0) * wob, math.cos(u * 5.3) * wob, u * length)

    def radius(u, a):
        flare = 0.12 + 1.05 * (u ** 0.8)
        tongues = 0.5 + 0.5 * math.cos((a * 5 + u * 2.2) * TAU)  # 5 tongues spiralling
        rag = K.n1(a * 13 + u * 21, seed) * 0.25 * u
        tip = 1 - K.smoothstep(0.88, 1.0, u) * 0.85
        return max(0.03, flare * (0.55 + 0.45 * tongues + rag) * tip)

    return K.tube(name, center, radius, nu, nr, smooth=True,
                  col=lambda u, a: 1.0 - 0.5 * u)


def main():
    out_blend = K.BLEND_DIR
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "FrostSpiral": frost_spiral("FrostSpiral"),
        "FrostImpact": frost_impact("FrostImpact"),
        "FlameJet": flame_jet("FlameJet"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris,
                                  "centre_offset_z": round(c.z, 4)}
        print("[beams1] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[1], size[2]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    fbx = os.path.join(K.EXPORT_DIR, "VfxKitBeams1.fbx")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                             global_scale=1.0, mesh_smooth_type="FACE", use_mesh_modifiers=True,
                             add_leaf_bones=False, bake_anim=False, path_mode="AUTO",
                             colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitBeams1.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    # preview render
    scene = bpy.context.scene
    for i, (name, ob) in enumerate(objs.items()):
        ob.location = (i * 4.0, 0, 0)
        ob.rotation_euler = (math.radians(-20), 0, math.radians(25))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.75, 0.82, 0.95, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 13
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (4.0, -20, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1500
    scene.render.resolution_y = 900
    scene.render.filepath = os.path.join(K.RENDER_DIR, "beams1_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_blend, "VfxKitBeams1.blend"))


if __name__ == "__main__":
    main()
