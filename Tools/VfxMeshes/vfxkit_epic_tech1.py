"""Epic pilot (2026-12-10), Element techniques 1 (Fire Mortar, Frost Harpoon, Lightning Cluster Bomb, Water Turret,
Shadow Rapid Fire): the real objects the Epic looks need, built with the helpers in vfxkit.py.

Exported alone as Assets/Export/VfxMeshes/VfxKitEpicTech1.fbx (+ VfxKitEpicTech1.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_epic_tech1.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z, the LookVector).

Meshes:
  WaterSpire    Water Turret's tower, standing UP (Roblox +Y): a fluted column of water twisting as it rises, a
                flared splash skirt round its foot (a ring of curling crests), three water ribbons spiralling up it
                and a crown of eight curling water horns on top that cradle the eye. ~3.8 x 7.6 x 3.8. Base = -Y/2.
  IceHarpoon    Frost Harpoon's head, pointing FORWARD (Roblox -Z): a long jagged icicle blade, a cluster of crystal
                barbs swept back at uneven lengths, a frosted crystal collar and a short ice socket. ~1.5 x 1.3 x 3.6.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau


# ===== WaterSpire (stands along Blender +Z, base at z = 0) =====

def water_spire(name):
    parts = []
    H = 6.4  # the column's height (the horns rise above it)

    # the column: five flutes twisting up, thick at the foot, waisted, a little bulge under the crown
    def centre(u):
        return (0.06 * math.sin(u * 5.0), 0.06 * math.cos(u * 4.0), u * H)

    def radius(u, a):
        base = 0.5 + 0.42 * (1 - u) ** 2.2 + 0.1 * math.exp(-((u - 0.9) / 0.07) ** 2)
        flute = 1 + 0.13 * math.cos(5 * a * TAU - u * 11.0)
        return base * flute * (1 + 0.03 * K.n1(u * 23 + a * 7, 3))

    def colc(u, a):
        return 0.75 + 0.25 * (0.5 + 0.5 * math.cos(5 * a * TAU - u * 11.0))

    parts.append(K.tube(name + "_col", centre, radius, 36, 20, smooth=True, cap0=True, cap1=True, col=colc))

    # the splash skirt round the foot: a ring of water thrown out and curling up into crests
    def skirt(u, v):
        a = u * TAU
        lobes = 0.5 + 0.5 * math.cos(a * 9 + 0.6 * math.sin(a * 4))
        r = 0.75 + v * (0.95 + 0.25 * lobes)
        z = 0.05 + 0.9 * v ** 2.4 * (0.55 + 0.45 * lobes)
        curl = 0.22 * v ** 3 * lobes  # crests curl back in
        return (math.cos(a) * (r - curl), math.sin(a) * (r - curl), z)

    parts.append(K.sheet(name + "_skirt", skirt, 48, 6, lambda u, v: 0.07 * (1 - 0.6 * v), closed_u=True,
                         smooth=True, col=lambda u, v: 0.7 + 0.3 * v))

    # three ribbons of water spiralling up round the column
    for k in range(3):
        ph = k / 3 * TAU

        def rib(u, v, ph=ph):
            a = ph + u * TAU * 1.4
            z = 0.5 + u * (H - 1.2)
            r = 0.95 - 0.38 * u + 0.08 * math.sin(u * 9 + ph)
            w = (v - 0.5) * 0.36 * (1 - 0.5 * u)
            return (math.cos(a) * r, math.sin(a) * r, z + w)

        parts.append(K.sheet("%s_rib%d" % (name, k), rib, 40, 2, lambda u, v: 0.06 * (1 - 0.5 * u), smooth=True,
                             col=lambda u, v: 0.85 + 0.15 * (1 - abs(v - 0.5) * 2)))

    # the crown: eight horns curling out and back in over the eye
    for k in range(8):
        a = k / 8 * TAU + 0.2
        s = Vector((math.cos(a), math.sin(a), 0))
        tall = 1.0 + 0.18 * math.sin(k * 2.3)

        def line(u, s=s, tall=tall):
            out = 0.45 + 0.55 * math.sin(math.pi * min(u * 1.15, 1.0)) - 0.15 * u
            return s * out + Vector((0, 0, H - 0.25 + 1.15 * tall * u))

        def rad(u, _a):
            return 0.13 * (1 - u) ** 1.2 + 0.015

        parts.append(K.tube("%s_h%d" % (name, k), line, rad, 12, 6, smooth=True))

    return K.join(name, parts)


# ===== IceHarpoon (points along Blender -Y) =====

def ice_harpoon(name):
    parts = []
    fwd = Vector((0, -1, 0))
    tip = Vector((0, -1.9, 0))
    # the blade: a long jagged icicle (seven-sided, uneven facets), and two thinner icicles fused along it
    parts.append(K.prism_crystal(name + "_blade", tip - fwd * 2.3, fwd, 2.3, 0.22, sides=7, tip=0.42, jitter=0.18,
                                 seed=1.3))
    for i, (off, ln, r) in enumerate(((Vector((0.13, 0, 0.05)), 1.5, 0.11), (Vector((-0.1, 0, -0.09)), 1.2, 0.1))):
        parts.append(K.prism_crystal("%s_side%d" % (name, i), tip - fwd * 2.2 + off, (fwd + off * 0.25), ln, r,
                                     sides=5, tip=0.4, jitter=0.2, seed=2.1 + i))
    # barbs: crystals swept back from round the blade at uneven lengths (two rings)
    barbs = ((0.7, 0.0, 0.62), (0.75, 1.9, 0.5), (0.68, 3.6, 0.58), (0.72, 5.0, 0.46),
             (1.15, 0.9, 0.42), (1.2, 2.8, 0.5), (1.1, 4.4, 0.38))
    for i, (at, ang, reach) in enumerate(barbs):
        side = Vector((math.cos(ang), 0, math.sin(ang)))
        base = tip - fwd * at + side * 0.1
        d = (side * 1.1 - fwd * 1.0).normalized()
        parts.append(K.prism_crystal("%s_b%d" % (name, i), base, d, reach * 1.6, 0.11, sides=4, tip=0.55, jitter=0.15,
                                     seed=i * 1.7))
    # the frosted collar: a jagged ice knot, and a short socket of ice behind it
    collar = K.ico(name + "_collar", 2, lambda d: 0.3 * (1 + 0.28 * K.n1(d.x * 4 + d.z * 3, 7)), smooth=False,
                   scale=(1.0, 0.55, 1.0))
    collar.location = tip - fwd * 2.35
    bpy.context.view_layer.update()
    collar.data.transform(collar.matrix_world)
    collar.matrix_world.identity()
    parts.append(collar)
    parts.append(K.prism_crystal(name + "_socket", tip - fwd * 3.5, fwd, 1.1, 0.1, sides=6, tip=0.15, jitter=0.1,
                                 seed=4.2))
    ob = K.join(name, parts)
    for p in ob.data.polygons:
        p.use_smooth = False
    return ob


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "WaterSpire": water_spire("WaterSpire"),
        "IceHarpoon": ice_harpoon("IceHarpoon"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[epictech1] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitEpicTech1.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitEpicTech1.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.75, 1.0, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 6.0, 0, 0)
        ob.rotation_euler = (math.radians(-15), 0, math.radians(-60))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 14
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (3.0, -20, 0.3)
    cam.rotation_euler = (math.radians(88), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 900
    scene.render.filepath = os.path.join(K.RENDER_DIR, "epic_tech1_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitEpicTech1.blend"))


if __name__ == "__main__":
    main()
