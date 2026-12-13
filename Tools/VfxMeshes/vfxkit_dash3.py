"""Burrow mesh (W-038 own look, 2026-12-09): the mound of earth a burrowing wizard pushes up as they race
underground.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_dash3.py
-> Assets/Export/VfxMeshes/VfxKitDash3.fbx (+ VfxKitDash3.json sizes), Renders/dash3_meshes.png.
Reuses the building blocks of vfxkit.py and vfxkit_boulder.py (not edited: other kits are built in parallel).

- DirtMound: a lumpy, elongated mound of churned soil (long along Roblox Z, the way it travels), flat at the
  bottom (it sits in the ground), torn by a few deep cracks (grooves, darker in the vertex colour) with clods
  and stones half sunk into its surface.
"""

import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402
import vfxkit_boulder as B  # noqa: E402


def dirt_mound(name="DirtMound", seed=133):
    rng = random.Random(seed)
    crack_planes = [B.random_unit(rng) for _ in range(4)]

    def crack(d):
        c = 0.0
        for i, n in enumerate(crack_planes):
            wob = 0.06 * noise.noise(d * 5.0 + Vector((i * 3.7, 0, 0)))
            dist = abs(d.dot(n) + wob)
            if d.z > 0.15 and noise.noise(d * 1.6 + Vector((0, i * 2.9, 0))) > -0.2:
                c = max(c, 1.0 - K.smoothstep(0.0, 0.07, dist))
        return c

    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1.0)
    shade = {}
    for vert in bm.verts:
        d = vert.co.normalized()
        r = 1.0 + 0.18 * noise.noise(d * 2.2 + Vector((seed, 0, 0)))
        r += 0.08 * noise.noise(d * 5.5 + Vector((0, seed, 0)))  # clumps
        r += 0.03 * noise.noise(d * 13.0)  # grain
        c = crack(d)
        r *= 1.0 - 0.12 * c
        p = Vector((d.x * 1.0, d.y * 1.45, d.z * 0.62)) * r
        # the front and back taper off into the ground (it's a ridge, not a dome)
        p.z *= 1.0 - 0.35 * min(1.0, abs(d.y)) ** 2
        if p.z < 0.0:
            p.z = 0.0  # flat bottom: it sits in the ground
        vert.co = p
        shade[vert.index] = (1.0 - 0.6 * c) * (0.55 if p.z < 0.05 else 1.0)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004)
    bm.verts.ensure_lookup_table()
    uv = bm.loops.layers.uv.new("UVMap")
    col = bm.loops.layers.float_color.new("Col")
    for face in bm.faces:
        face.smooth = False
        for loop in face.loops:
            v = loop.vert
            d = v.co.normalized()
            loop[uv].uv = (0.5 + math.atan2(d.y, d.x) / math.tau, 0.5 + d.z / 2)
            s = shade.get(v.index, 1.0) * (0.8 + 0.2 * noise.noise(v.co * 4.0))
            loop[col] = (s, s, s, 1.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    body = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(body)

    # clods and stones half sunk into the top (lighter stones, darker clods)
    extras = []
    for i in range(7):
        a = rng.uniform(0, math.tau)
        u = rng.uniform(0.15, 0.8)
        local = Vector((math.cos(a) * u * 0.9, math.sin(a) * u * 1.3, 0))
        # height of the mound there (roughly)
        h = 0.62 * math.sqrt(max(0.0, 1 - (local.x / 1.0) ** 2 - (local.y / 1.45) ** 2)) * 0.9
        local.z = h
        s = rng.uniform(0.1, 0.2)
        stone = rng.random() < 0.5
        st = K.ico(name + "_c%d" % i, 2,
                   lambda v, i=i: 1 + 0.25 * noise.noise(v * 2.3 + Vector((i * 4.0, 0, 0))),
                   scale=(s, s * rng.uniform(0.8, 1.1), s * rng.uniform(0.6, 0.85)))
        sm = st.data
        for v in sm.vertices:
            v.co = v.co + local
        cl = sm.color_attributes.get("Col")
        if cl:
            g = 0.85 if stone else 0.45
            for c in cl.data:
                c.color = (g, g, g, 1)
        for p in sm.polygons:
            p.use_smooth = False
        extras.append(st)
    return K.join(name, [body] + extras)


def render(objs):
    scene = bpy.context.scene
    for i, ob in enumerate(objs):
        ob.location = (i * 3.5, 0, 0)
        ob.rotation_euler = (math.radians(-25), 0, math.radians(30))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.45, 0.36, 0.27, 1)
    for ob in objs:
        ob.data.materials.append(mat)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 4.0
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (0, -20, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 900
    scene.render.resolution_y = 500
    scene.render.filepath = os.path.join(K.RENDER_DIR, "dash3_meshes.png")
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = [dirt_mound()]
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y)", "meshes": {}}
    for ob in objs:
        size, _ = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][ob.name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
                                     "tris": tris}
        print("[dash3] %-10s tris %5d  size %.2f x %.2f x %.2f" % (ob.name, tris, size[0], size[1], size[2]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitDash3.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitDash3.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    render(objs)


if __name__ == "__main__":
    main()
