"""Freeze meshes (owner 2026-12-09, W-041): natural ice that grows over a frozen player instead of a clear block.

Built from vfxkit.py's helpers (prism_crystal, Builder, ico, join, centre). Exported alone so the upload doesn't
touch the rest of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_freeze.py
Output: Assets/Export/VfxMeshes/VfxKitFreeze.fbx + VfxKitFreeze.json (Roblox sizes, tris, where the base sits),
Assets/Blender/VfxMeshes/VfxKitFreeze.blend, Assets/Blender/VfxMeshes/Renders/freeze_meshes.png.

Meshes (Blender Z up = Roblox Y up; each centred on its bounding box like the rest of the kit):
  IceCrust         a jagged cuff of outward-pointing crystals round an open middle (wraps a limb / the torso)
  IceSpikeCluster  5-9 long sharp crystals fanning up and out of one base (shoulders, back, ground)
  IceShardSpire    one tall, slightly bent crystal with small crystals round its foot
  IceFeetPatch     an irregular frozen-ground slab with small crystals poking up round its rim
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
rng = random.Random(1209)


def rr(a, b):
    return a + (b - a) * rng.random()


def crystal(name, base, direction, length, radius, sides=6, tip=0.3, seed=None):
    return K.prism_crystal(name, base, direction, length, radius, sides=sides, tip=tip, jitter=0.14,
                           seed=seed if seed is not None else rr(0, 10))


def jagged_band(name, r_in, r_out, h, segs=14, seed=3.0):
    """A thick faceted ice band round Z (open middle) with a jagged top and bottom edge."""
    b = K.Builder()
    rings = {}
    for k in range(segs):
        a = k / segs * TAU
        top = h / 2 * (1 + 0.45 * K.n1(k * 1.3, seed)) + (0.12 if k % 2 == 0 else -0.05)
        bot = -h / 2 * (1 + 0.45 * K.n1(k * 1.7, seed + 1)) - (0.1 if k % 3 == 0 else 0)
        wob = 1 + 0.08 * K.n1(k * 2.1, seed + 2)
        c, s = math.cos(a), math.sin(a)
        rings[k] = [
            b.v((c * r_in, s * r_in, bot)),
            b.v((c * r_out * wob, s * r_out * wob, bot * 0.85)),
            b.v((c * r_out * wob, s * r_out * wob, top * 0.85)),
            b.v((c * r_in, s * r_in, top)),
        ]
    for k in range(segs):
        k2 = (k + 1) % segs
        p, q = rings[k], rings[k2]
        for i in range(4):
            j = (i + 1) % 4
            b.f([p[i], q[i], q[j], p[j]], None, [0.8, 0.8, 0.9, 0.9])
    return b.build(name, smooth=False)


def ice_crust(name):
    parts = [jagged_band(name + "_band", 0.78, 0.9, 0.7)]
    n = 15
    for i in range(n):
        a = i / n * TAU + rr(-0.15, 0.15)
        out = Vector((math.cos(a), math.sin(a), 0))
        z = rr(-0.35, 0.35)
        tilt = rr(-0.5, 0.9)  # mostly up and out, a few pointing down
        d = (out + Vector((0, 0, tilt))).normalized()
        base = out * 0.8 + Vector((0, 0, z))
        L = rr(0.35, 0.75) if i % 3 else rr(0.7, 0.95)
        parts.append(crystal("%s_c%d" % (name, i), base, d, L, rr(0.08, 0.16)))
    return K.join(name, parts)


def ice_spike_cluster(name):
    parts = [K.ico(name + "_knot", 1, lambda d: 0.32 + 0.08 * K.n1(d.x * 3 + d.y * 2, 5), scale=(1, 1, 0.6))]
    count = 8
    for i in range(count):
        a = i / count * TAU + rr(-0.3, 0.3)
        spread = rr(0.35, 1.15)  # radians from straight up
        d = Vector((math.cos(a) * math.sin(spread), math.sin(a) * math.sin(spread), math.cos(spread)))
        L = rr(1.8, 2.9) if i % 2 == 0 else rr(1.0, 1.7)
        parts.append(crystal("%s_c%d" % (name, i), d * 0.1, d, L, rr(0.13, 0.26)))
    # a few chips round the base
    for i in range(5):
        a = rr(0, TAU)
        d = Vector((math.cos(a), math.sin(a), rr(0.2, 0.8))).normalized()
        parts.append(crystal("%s_s%d" % (name, i), d * 0.2, d, rr(0.35, 0.6), rr(0.06, 0.1)))
    return K.join(name, parts)


def ice_shard_spire(name):
    parts = []
    # the spire bends: a lower trunk and a thinner upper part leaning a little more, overlapping
    lean = Vector((0.12, 0.05, 1)).normalized()
    parts.append(K.prism_crystal(name + "_trunk", (0, 0, -0.1), lean, 2.4, 0.36, sides=6, tip=0.05, jitter=0.1,
                                 seed=1.1))
    top_dir = Vector((0.3, 0.1, 1)).normalized()
    parts.append(K.prism_crystal(name + "_top", lean * 2.1, top_dir, 1.9, 0.3, sides=6, tip=0.45, jitter=0.1,
                                 seed=2.3))
    for i in range(7):
        a = i / 7 * TAU + rr(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), rr(0.9, 2.4))).normalized()
        parts.append(crystal("%s_s%d" % (name, i), Vector((math.cos(a), math.sin(a), 0)) * 0.25, d,
                             rr(0.5, 1.3), rr(0.09, 0.18)))
    return K.join(name, parts)


def ice_feet_patch(name):
    b = K.Builder()
    n = 20
    top_c = b.v((0, 0, 0.16))
    bot_c = b.v((0, 0, -0.06))
    rim_top, rim_bot, rims = [], [], []
    for k in range(n):
        a = k / n * TAU
        r = 2.25 * (1 + 0.16 * K.n1(k * 0.9, 7)) + (0.18 if k % 4 == 0 else 0)
        rims.append((a, r))
        c, s = math.cos(a), math.sin(a)
        rim_top.append(b.v((c * r, s * r, 0.05 + 0.04 * K.n1(k, 8))))
        rim_bot.append(b.v((c * r * 0.97, s * r * 0.97, -0.06)))
    for k in range(n):
        k2 = (k + 1) % n
        b.f([top_c, rim_top[k], rim_top[k2]], None, [1, 0.85, 0.85])
        b.f([bot_c, rim_bot[k2], rim_bot[k]], None, [0.6, 0.6, 0.6])
        b.f([rim_top[k], rim_bot[k], rim_bot[k2], rim_top[k2]], None, [0.85, 0.7, 0.7, 0.85])
    parts = [b.build(name + "_slab", smooth=False)]
    for i in range(14):
        a, r = rims[(i * 3) % n]
        a += rr(-0.1, 0.1)
        rpos = r * rr(0.7, 0.95)
        out = Vector((math.cos(a), math.sin(a), 0))
        d = (out * rr(0.3, 0.9) + Vector((0, 0, 1))).normalized()
        parts.append(crystal("%s_c%d" % (name, i), out * rpos, d, rr(0.25, 0.75), rr(0.06, 0.14)))
    # a couple of bigger crystals off-centre so it isn't a perfect ring
    for i in range(3):
        a = rr(0, TAU)
        out = Vector((math.cos(a), math.sin(a), 0))
        d = (out * 0.5 + Vector((0, 0, 1))).normalized()
        parts.append(crystal("%s_b%d" % (name, i), out * rr(1.2, 1.7), d, rr(0.7, 1.1), rr(0.13, 0.2)))
    return K.join(name, parts)


def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 6.0, 0, 0)
        objs[nm].rotation_euler = (math.radians(-20), 0, math.radians(25))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.7, 0.85, 0.98, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 6.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 3.0, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 460
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "IceCrust": ice_crust("IceCrust"),
        "IceSpikeCluster": ice_spike_cluster("IceSpikeCluster"),
        "IceShardSpire": ice_shard_spire("IceShardSpire"),
        "IceFeetPatch": ice_feet_patch("IceFeetPatch"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        # where the build origin (the base / the middle) ended up, in Roblox axes, relative to the centre
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
            "origin_from_centre": [round(-c.x, 4), round(-c.z, 4), round(c.y, 4)],
        }
        print("[freeze] %-16s tris %5d  size %.2f x %.2f x %.2f  origin %s" % (
            name, tris, size[0], size[2], size[1], report["meshes"][name]["origin_from_centre"]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitFreeze.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitFreeze.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitFreeze.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "freeze_meshes.png"))


if __name__ == "__main__":
    main()
