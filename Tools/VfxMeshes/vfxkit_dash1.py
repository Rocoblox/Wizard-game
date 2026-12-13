"""Dash meshes, part 1 (owner 2026-12-09, "Yes, do Dashes"): Ice Slide's ice sheet and Blaze Dash's ember cracks.

Built from vfxkit.py's helpers (Builder, prism_crystal, join, centre, n1). Exported alone so the upload doesn't
touch the rest of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_dash1.py
Output: Assets/Export/VfxMeshes/VfxKitDash1.fbx + VfxKitDash1.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitDash1.blend, Assets/Blender/VfxMeshes/Renders/dash1_meshes.png.

Meshes (Blender Z up = Roblox Y up, Blender Y = Roblox Z = the length; centred on the bounding box):
  IceSheet     an irregular, gently bumpy slab of clear ice ~4 wide x 6 long x 0.3 thick, jagged cracked side
               edges with small crystals along both rims; its ends are straight-ish so segments can be laid end
               to end along a trail (Ice Slide)
  EmberCrack   a strip of branching raised fissure lines ~3.5 wide x 6 long (drawn glowing over scorched ground
               along Blaze Dash's fire line)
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
rng = random.Random(1210)


def rr(a, b):
    return a + (b - a) * rng.random()


def ice_sheet(name, width=4.0, length=6.0, nu=14, nv=7):
    """Top surface grid (u along the length, v across), flat bottom, jagged sides, crystals on the rims."""
    b = K.Builder()
    half = []
    for i in range(nu + 1):
        u = i / nu
        # the side edges wander and chip; the ends stay near the full width so segments meet
        wob = 0.12 * K.n1(i * 1.3, 4) + (-0.22 if (i % 3 == 1 and 0 < i < nu) else 0)
        half.append((width / 2 * (1 + wob), width / 2 * (1 + 0.12 * K.n1(i * 1.1, 9)
                                                         + (-0.2 if (i % 4 == 2 and 0 < i < nu) else 0))))
    top, bot = [], []
    for i in range(nu + 1):
        u = i / nu
        y = (u - 0.5) * length
        left, right = half[i]
        rt, rb = [], []
        for j in range(nv + 1):
            v = j / nv
            x = -left + (left + right) * v
            edge = min(v, 1 - v)
            z = 0.22 + 0.06 * K.n1(i * 0.8 + j * 1.9, 2) - (0.1 if edge < 0.01 else 0)
            rt.append(b.v((x, y, z)))
            rb.append(b.v((x, y, -0.06)))
        top.append(rt)
        bot.append(rb)
    for i in range(nu):
        for j in range(nv):
            u0, u1, v0, v1 = i / nu, (i + 1) / nu, j / nv, (j + 1) / nv
            b.f([top[i][j], top[i][j + 1], top[i + 1][j + 1], top[i + 1][j]],
                [(u0, v0), (u0, v1), (u1, v1), (u1, v0)], [1, 1, 1, 1])
            b.f([bot[i][j], bot[i + 1][j], bot[i + 1][j + 1], bot[i][j + 1]], None, [0.6] * 4)
    for i in range(nu):  # the two long sides
        b.f([top[i][0], top[i + 1][0], bot[i + 1][0], bot[i][0]], None, [0.85, 0.85, 0.7, 0.7])
        b.f([top[i][nv], bot[i][nv], bot[i + 1][nv], top[i + 1][nv]], None, [0.85, 0.7, 0.7, 0.85])
    for j in range(nv):  # the two ends
        b.f([top[0][j], bot[0][j], bot[0][j + 1], top[0][j + 1]], None, [0.85, 0.7, 0.7, 0.85])
        b.f([top[nu][j], top[nu][j + 1], bot[nu][j + 1], bot[nu][j]], None, [0.85, 0.85, 0.7, 0.7])
    parts = [b.build(name + "_slab", smooth=False)]
    # small crystals pushed up along both rims, a few lying flat inward (frost growing off the edges)
    for side in (-1, 1):
        for k in range(9):
            u = rr(0.04, 0.96)
            i = min(int(u * nu), nu)
            edge = half[i][0] if side < 0 else half[i][1]
            x = side * edge * rr(0.82, 0.98)
            y = (u - 0.5) * length
            d = Vector((side * rr(0.2, 0.9), rr(-0.4, 0.4), rr(0.5, 1.2))).normalized()
            parts.append(K.prism_crystal("%s_c%d_%d" % (name, side, k), (x, y, 0.15), d, rr(0.25, 0.6),
                                         rr(0.05, 0.11), sides=5, tip=0.32, jitter=0.15, seed=rr(0, 10)))
    for k in range(4):  # a few lumps of rime on the surface
        d = Vector((rr(-0.4, 0.4), rr(-0.4, 0.4), 1)).normalized()
        parts.append(K.prism_crystal("%s_m%d" % (name, k), (rr(-1.2, 1.2), rr(-2.5, 2.5), 0.2), d,
                                     rr(0.12, 0.25), rr(0.06, 0.12), sides=5, tip=0.4, jitter=0.2, seed=rr(0, 10)))
    return K.join(name, parts)


def crack_segment(b, p0, p1, w, h):
    """A thin raised ridge from p0 to p1 (a closed box, slightly tapered)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0)
    if d.length < 1e-4:
        return
    side = Vector((-d.y, d.x, 0)).normalized()
    w0, w1 = w, w * 0.8
    pts = [p0 - side * w0, p0 + side * w0, p1 + side * w1, p1 - side * w1]
    lo = [b.v((p.x, p.y, 0.0)) for p in pts]
    hi = [b.v((p.x, p.y, h)) for p in pts]
    b.f([hi[0], hi[1], hi[2], hi[3]], None, [1] * 4)
    b.f([lo[3], lo[2], lo[1], lo[0]], None, [0.5] * 4)
    for k in range(4):
        k2 = (k + 1) % 4
        b.f([lo[k], lo[k2], hi[k2], hi[k]], None, [0.6, 0.6, 1, 1])


def ember_crack(name, width=3.5, length=6.0):
    b = K.Builder()

    def wander(start, heading, steps, step_len, w, depth):
        p = Vector(start)
        ang = heading
        for s in range(steps):
            ang += rr(-0.55, 0.55)
            q = p + Vector((math.cos(ang), math.sin(ang), 0)) * step_len * rr(0.7, 1.2)
            q.x = max(-width / 2, min(width / 2, q.x))
            q.y = max(-length / 2, min(length / 2, q.y))
            crack_segment(b, p, q, w, 0.05 + 0.03 * rng.random())
            if depth > 0 and rng.random() < 0.35:
                wander(q, ang + rng.choice((-1, 1)) * rr(0.7, 1.3), int(steps * 0.5) + 1, step_len * 0.7,
                       w * 0.6, depth - 1)
            p = q
            w *= 0.95

    # one main fissure running the length, wandering side to side, plus branches
    p = Vector((rr(-0.3, 0.3), -length / 2, 0))
    n = 14
    for s in range(n):
        q = Vector((max(-width / 2 + 0.3, min(width / 2 - 0.3, p.x + rr(-0.45, 0.45))), p.y + length / n, 0))
        crack_segment(b, p, q, 0.11, 0.08)
        if rng.random() < 0.5:
            wander(q, (0 if rng.random() < 0.5 else math.pi) + rr(-0.6, 0.6), 4, 0.42, 0.07, 1)
        p = q
    # a second, thinner fissure beside it
    p = Vector((rr(0.7, 1.2) * rng.choice((-1, 1)), -length / 2 + 0.5, 0))
    for s in range(8):
        q = Vector((max(-width / 2, min(width / 2, p.x + rr(-0.35, 0.35))), p.y + 0.6, 0))
        crack_segment(b, p, q, 0.06, 0.06)
        p = q
    return b.build(name, smooth=False)


def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 7.0, 0, 0)
        objs[nm].rotation_euler = (math.radians(-55), 0, math.radians(20))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.75, 0.85, 0.95, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 7.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 3.5, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 600
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "IceSheet": ice_sheet("IceSheet"),
        "EmberCrack": ember_crack("EmberCrack"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
            "origin_from_centre": [round(-c.x, 4), round(-c.z, 4), round(c.y, 4)],
        }
        print("[dash1] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitDash1.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitDash1.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitDash1.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "dash1_meshes.png"))


if __name__ == "__main__":
    main()
