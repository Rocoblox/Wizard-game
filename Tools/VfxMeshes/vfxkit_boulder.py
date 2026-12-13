"""Boulder Roll meshes (W-038 own look, 2026-12-09): a big rough granite boulder and the chunks it breaks into.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_boulder.py
-> Assets/Export/VfxMeshes/VfxKitBoulder.fbx (+ VfxKitBoulder.json sizes), Renders/boulder.png.
Reuses the building blocks of vfxkit.py (not edited: other kits are built in parallel).

- Boulder: a lumpy granite boulder ~2 studs across (the game scales it). Big flat chipped facets cut into it,
  a few deep cracks running over it (grooves, darker in the vertex colour), and three smaller stones half sunk
  into its surface.
- BoulderChunk1-3: broken pieces of it: each has one or two flat fresh break faces and a rough outer side.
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


def rock_mesh(name, subdiv, radius_fn, cuts, crack_fn=None, scale=(1, 1, 1), smooth=False):
    """Icosphere displaced by radius_fn(dir); cuts = [(normal, distance)] planes that chop flat facets
    (no vertex may stick out past a plane); crack_fn(dir) -> 0..1 how deep a crack is there (darkens too)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    shade = {}
    for vert in bm.verts:
        d = vert.co.normalized()
        r = radius_fn(d)
        c = crack_fn(d) if crack_fn else 0.0
        r *= 1.0 - 0.09 * c
        p = Vector((d.x * scale[0], d.y * scale[1], d.z * scale[2])) * r
        dark = 0.0
        for n, dist in cuts:
            h = p.dot(n)
            if h > dist:
                p -= n * (h - dist)
                dark = max(dark, 0.0)  # fresh faces stay light
        vert.co = p
        shade[vert.index] = 1.0 - 0.55 * c
    bm.verts.ensure_lookup_table()
    uv = bm.loops.layers.uv.new("UVMap")
    col = bm.loops.layers.float_color.new("Col")
    for face in bm.faces:
        face.smooth = smooth
        for loop in face.loops:
            d = loop.vert.co.normalized()
            loop[uv].uv = (0.5 + math.atan2(d.y, d.x) / math.tau, 0.5 + d.z / 2)
            s = shade[loop.vert.index] * (0.85 + 0.15 * noise.noise(loop.vert.co * 3.0))
            loop[col] = (s, s, s, 1.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def random_unit(rng):
    while True:
        v = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        if 0.2 < v.length <= 1:
            return v.normalized()


def boulder(name="Boulder", seed=71):
    rng = random.Random(seed)
    # cracks: great-circle-ish grooves (points close to a plane through the centre), wobbling
    crack_planes = [random_unit(rng) for _ in range(3)]

    def crack(d):
        c = 0.0
        for i, n in enumerate(crack_planes):
            wob = 0.05 * noise.noise(d * 4.0 + Vector((i * 7.1, 0, 0)))
            dist = abs(d.dot(n) + wob)
            # each crack only runs over part of the boulder
            reach = noise.noise(d * 1.3 + Vector((0, i * 3.3, 0)))
            if reach > -0.1:
                c = max(c, 1.0 - K.smoothstep(0.0, 0.06, dist))
        return c

    def radius(d):
        r = 1.0 + 0.16 * noise.noise(d * 1.4 + Vector((seed, 0, 0)))
        r += 0.06 * noise.noise(d * 3.5 + Vector((0, seed, 0)))
        r += 0.025 * noise.noise(d * 9.0)  # granite grain
        return r

    cuts = []
    for _ in range(9):  # chipped flat facets
        n = random_unit(rng)
        cuts.append((n, rng.uniform(0.8, 0.93)))
    body = rock_mesh(name, 4, radius, cuts, crack, scale=(1.0, 0.94, 0.9))
    # three smaller stones half sunk into it (darker, rounder)
    extras = []
    for i in range(3):
        d = random_unit(rng)
        s = rng.uniform(0.16, 0.24)
        st = K.ico(name + "_s%d" % i, 2, lambda v, i=i: 1 + 0.18 * noise.noise(v * 2.0 + Vector((i * 5.0, 0, 0))),
                   scale=(s, s * 0.85, s * 0.8))
        st.location = d * 0.86
        bpy.context.view_layer.update()
        me = st.data
        for v in me.vertices:
            v.co = v.co + d * 0.86
        st.location = (0, 0, 0)
        cl = me.color_attributes.get("Col")
        if cl:
            for c in cl.data:
                c.color = (0.62, 0.62, 0.62, 1)
        for p in me.polygons:
            p.use_smooth = False
        extras.append(st)
    return K.join(name, [body] + extras)


def chunk(name, seed):
    rng = random.Random(seed)

    def radius(d):
        return 1.0 + 0.2 * noise.noise(d * 1.8 + Vector((seed, 0, 0))) + 0.05 * noise.noise(d * 6.0)

    # one big break face and one smaller, plus a couple of chips
    n0 = random_unit(rng)
    cuts = [(n0, rng.uniform(0.05, 0.25)), (random_unit(rng), rng.uniform(0.45, 0.6))]
    for _ in range(2):
        cuts.append((random_unit(rng), rng.uniform(0.7, 0.85)))
    sc = (rng.uniform(0.9, 1.2), rng.uniform(0.7, 1.0), rng.uniform(0.6, 0.85))
    return rock_mesh(name, 3, radius, cuts, None, scale=sc)


def render(objs):
    scene = bpy.context.scene
    for i, ob in enumerate(objs):
        ob.location = (i * 3.0, 0, 0)
        ob.rotation_euler = (math.radians(-20), 0, math.radians(25))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.62, 0.6, 0.57, 1)
    for ob in objs:
        ob.data.materials.append(mat)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = len(objs) * 3.0 + 0.5
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = ((len(objs) - 1) * 1.5, -20, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 420
    scene.render.filepath = os.path.join(K.RENDER_DIR, "boulder.png")
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = [boulder()] + [chunk("BoulderChunk%d" % i, 90 + i * 13) for i in (1, 2, 3)]
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y)", "meshes": {}}
    for ob in objs:
        size, _ = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][ob.name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
                                     "tris": tris}
        print("[boulder] %-13s tris %5d  size %.2f x %.2f x %.2f" % (ob.name, tris, size[0], size[1], size[2]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitBoulder.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitBoulder.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    render(objs)


if __name__ == "__main__":
    main()
