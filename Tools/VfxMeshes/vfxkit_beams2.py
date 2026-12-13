"""Extra kit meshes for the Mid-stage beams (Jet Stream, Spike Line), built with the helpers in vfxkit.py.

Exported alone as Assets/Export/VfxMeshes/VfxKitBeams2.fbx (+ VfxKitBeams2.json with the Roblox sizes) so the
upload doesn't replace the rest of the kit. Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_beams2.py

Meshes (Blender +Z = Roblox up; each centred on its bounding box like the rest of the kit):
  StoneSpikeA  a tall jagged rock spike: 7-sided, chipped facets, strata bands, a sharp slightly bent tip
  StoneSpikeB  a thicker, leaning spike with a broken-off notch and a chipped shoulder
  StoneSpikeC  a twin spike: a main point with a shorter spur growing out of its side
  WindCoil     a double spiral ribbon of compressed air wound round the Y axis (Jet Stream), thin, open ends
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

TAU = math.tau


def stone_spike(name, seed, height=2.6, base_r=0.55, sides=7, bend=0.12, notch=None, lean=0.0):
    """A rock spike along +Z: per-vertex jitter for chipped facets, step bands for strata, a sharp tip."""
    rnd = random.Random(seed)
    phase = [rnd.random() * TAU for _ in range(sides)]

    def center(u):
        z = u * height
        return (lean * u * u * height + bend * math.sin(u * math.pi) * 0.6, 0.0, z)

    def radius(u, a):
        k = int(round(a * sides)) % sides
        taper = (1 - u) ** 1.15
        # strata: the profile steps in and out every few bands
        band = 0.07 * math.copysign(1, math.sin(u * 15 + seed))
        chip = 0.26 * K.n1(k * 2.3 + u * 6, seed) + 0.1 * math.sin(phase[k] + u * 9)
        r = base_r * taper * (1 + band + chip)
        if notch and notch[0] < u < notch[1] and notch[2] - 0.08 < a < notch[2] + 0.08:
            r *= 0.55  # a broken-off bite out of one side
        return max(r, 0.012)

    return K.tube(name, center, radius, nu=14, nr=sides, smooth=False, cap0=True, cap1=True,
                  col=lambda u, a: 0.55 + 0.45 * u)


def stone_spike_twin(name, seed):
    main = stone_spike(name + "_main", seed, height=2.5, base_r=0.55, bend=0.08)
    spur = stone_spike(name + "_spur", seed + 5, height=1.35, base_r=0.3, bend=0.0)
    # the spur grows out of the main spike's side, leaning outward
    spur.rotation_euler = (0, math.radians(34), math.radians(20))
    spur.location = (0.18, 0.05, 0.35)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    spur.select_set(True)
    bpy.context.view_layer.objects.active = spur
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return K.join(name, [main, spur])


def wind_coil(name, turns=1.6, radius=1.0, length=2.0, width=0.16, strands=3):
    parts = []
    for s in range(strands):
        off = s / strands * TAU

        def fn(u, v, off=off):
            a = u * turns * TAU + off
            r = radius * (0.92 + 0.08 * math.sin(u * 7 + off))
            z = (u - 0.5) * length + (v - 0.5) * width
            return (math.cos(a) * r, math.sin(a) * r, z)

        def thick(u, v):
            return 0.035 * K.sinpi(v) ** 0.5 * (0.35 + 0.65 * K.sinpi(u) ** 0.6)

        parts.append(K.sheet(name + "_%d" % s, fn, nu=60, nv=2, thick=thick, smooth=True,
                             col=lambda u, v: 0.6 + 0.4 * K.sinpi(v)))
    return K.join(name, parts) if len(parts) > 1 else parts[0]


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "StoneSpikeA": stone_spike("StoneSpikeA", 3, height=2.8, base_r=0.55, bend=0.15),
        "StoneSpikeB": stone_spike("StoneSpikeB", 8, height=2.2, base_r=0.7, bend=0.05, lean=0.18,
                                   notch=(0.45, 0.7, 0.3)),
        "StoneSpikeC": stone_spike_twin("StoneSpikeC", 13),
        "WindCoil": wind_coil("WindCoil"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
            "base_below_centre": round(size[2] / 2, 4),
        }
        print("[beams2] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[1], size[2]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitBeams2.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitBeams2.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    # preview render
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.7, 0.68, 0.64, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 3.0, 0, 0)
        ob.rotation_euler = (math.radians(-12), 0, math.radians(25))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 13
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (4.5, -20, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1400
    scene.render.resolution_y = 500
    scene.render.filepath = os.path.join(K.RENDER_DIR, "beams2_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitBeams2.blend"))


if __name__ == "__main__":
    main()
