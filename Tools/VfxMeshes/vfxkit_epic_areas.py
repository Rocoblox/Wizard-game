"""Epic pilot meshes, group "Reaction areas/moves" (Docs/VfxReference/EPIC_PILOT_BRIEF.md, 2026-12-10): the real
shapes under the particles of Lava Wall (Earth + Fire + Wall). Storm Rain, Sandstorm Dash, Eclipse Bolt and Crystal
Slam reuse the Rare meshes already in the kit (ThunderChannel, LightningFork*, WindArc, EclipseCorona,
QuartzCluster, QuartzSpire, CrystalSpireB...).

Built from vfxkit.py's helpers (Builder, tube, join, centre). Exported alone so the upload doesn't touch the rest.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_epic_areas.py
Output: Assets/Export/VfxMeshes/VfxKitEpicAreas.fbx + VfxKitEpicAreas.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitEpicAreas.blend, Assets/Blender/VfxMeshes/Renders/epic_areas_meshes.png.

Axes: Blender +Z = Roblox +Y (up); Roblox Z = +Blender y, so the wall's FRONT (Roblox -Z, its LookVector) is
Blender -y. Every mesh is centred on its bounding box.

Meshes:
  LavaWallCrust  a standing wall of cooling basalt crust: ~40 plates (a Voronoi crack pattern in the wall's plane),
                 each a thin slab bulging a little out of the front and back, with open seams between them so a
                 Neon core slab inside glows through; the top edge ragged. ~2.0 x 1.4 x 0.26 (X x Y x Z).
  LavaWallLip    the molten lip of the wall: a rolling, lumpy tube along the top edge, leaning over the front, with
                 8 thick drips running down the front face and tapering to drops. ~2.1 x 0.75 x 0.4, top at +Y/2.
                 Drawn Neon (molten) over the crust.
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
rng = random.Random(4417)

W, H = 1.0, 1.4  # half width, full height (Blender x, z)


def rr(a, b):
    return a + (b - a) * rng.random()


def top_edge(x):
    """The ragged top of the wall (Blender z) at x."""
    return H + 0.06 * K.n1(x * 4.0, 3.0) + 0.03 * math.sin(x * 11.0)


def lava_wall_crust(name, cells=40, gap=0.018, half=0.1):
    seeds = []
    tries = 0
    while len(seeds) < cells and tries < 20000:
        tries += 1
        p = Vector((rr(-W, W), 0, rr(0, H)))
        if p.z < top_edge(p.x) - 0.05 and all((p - q).length > 0.19 for q in seeds):
            seeds.append(p)
    parts = []
    steps = 18
    for ci, s in enumerate(seeds):
        outline = []
        for k in range(steps):
            ang = k / steps * TAU
            d = Vector((math.cos(ang), 0, math.sin(ang)))
            t = 0.0
            while t < 2.0:
                q = s + d * t
                if abs(q.x) > W or q.z < 0 or q.z > top_edge(q.x):
                    break
                if any((q - o).length < (q - s).length for o in seeds if o is not s):
                    break
                t += 0.01
            t = max(t - gap, 0.03)
            outline.append(s + d * t)
        bulge = half + rr(0.0, 0.035)
        b = K.Builder()
        cf = b.v(Vector((s.x, -bulge - 0.03, s.z)))  # front centre (Blender -y)
        cb = b.v(Vector((s.x, bulge + 0.02, s.z)))
        ring_f = [b.v(Vector((p.x, -bulge + rr(-0.01, 0.01), p.z))) for p in outline]
        ring_b = [b.v(Vector((p.x, bulge, p.z))) for p in outline]
        for k in range(steps):
            k2 = (k + 1) % steps
            uv = [(0.5, 0.5)] * 3
            b.f([cf, ring_f[k2], ring_f[k]], uv, [1.0, 0.8, 0.8])
            b.f([cb, ring_b[k], ring_b[k2]], uv, [0.6, 0.5, 0.5])
            b.f([ring_f[k], ring_f[k2], ring_b[k2], ring_b[k]], [(0, 0), (1, 0), (1, 1), (0, 1)], [0.5] * 4)
        parts.append(b.build("%s_c%d" % (name, ci), False))
    return K.join(name, parts)


def lava_wall_lip(name, drips=8):
    seed = rr(0, 40)
    parts = []

    def center(u):
        x = -W * 1.04 + 2.08 * W * u
        return (x, -0.06 - 0.05 * K.n1(u * 6, seed), top_edge(x) - 0.02)

    def rad(u, a):
        return 0.075 + 0.035 * K.n1(u * 18 + a * 3, seed + 2) + 0.02 * math.sin(u * 37) ** 2

    parts.append(K.tube(name + "_roll", center, rad, 64, 8, smooth=True))
    for i in range(drips):
        x0 = -W * 0.9 + 1.8 * W * (i + rr(0.2, 0.8)) / drips
        length = rr(0.28, 0.62)
        r0 = rr(0.04, 0.06)
        s2 = rr(0, 50)

        def dc(u, x0=x0, length=length, s2=s2):
            z = top_edge(x0) - 0.05 - u * length
            return (x0 + 0.02 * K.n1(u * 3, s2), -0.13 - 0.02 * u, z)

        def dr(u, _a, r0=r0, length=length):
            neck = 1.0 - 0.55 * u
            drop = math.exp(-((u - 0.9) ** 2) / 0.006) * 0.5  # a drop swelling at the end
            return max(r0 * (neck + drop), 0.008)

        parts.append(K.tube("%s_d%d" % (name, i), dc, dr, 18, 7, smooth=True))
    return K.join(name, parts)


def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 3.0, 0, 0)
        objs[nm].rotation_euler = (0, 0, math.radians(20))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (1.0, 0.45, 0.2, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 3.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 1.5, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 600
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "LavaWallCrust": lava_wall_crust("LavaWallCrust"),
        "LavaWallLip": lava_wall_lip("LavaWallLip"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[epic_areas] %-14s tris %5d  roblox size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitEpicAreas.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitEpicAreas.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitEpicAreas.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "epic_areas_meshes.png"))


if __name__ == "__main__":
    main()
