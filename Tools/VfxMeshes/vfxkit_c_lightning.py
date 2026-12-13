"""Lightning meshes for the Phase C look pass (Docs/VfxReference/PHASE_C_BRIEF.md, 2026-12-10): the reel's thin,
sharp electric shapes the Lightning spells were missing.

Built from vfxkit.py / vfxkit_lightning3.py helpers (tube, join, centre). Exported alone so the upload doesn't
touch the rest of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_c_lightning.py
Output: Assets/Export/VfxMeshes/VfxKitCLightning.fbx + VfxKitCLightning.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitCLightning.blend, Assets/Blender/VfxMeshes/Renders/c_lightning_meshes.png.

Meshes (Blender Z up = Roblox Y up; centred on the bounding box; ~2 studs across):
  ArcBurst     a 3D starburst of 10 forked, jagged lightning arms out of one point (radius ~1): the electric
               spark of a strike, shown for 2-3 frames and swapped/turned each frame
  JaggedRing   a flat electric shock ring (lying in the ground plane, radius ~1): a zig-zag channel running round
               the circle with short twigs spitting outward (the fighter reel's "ring with a jagged electric rim")
  CoilTunnel   a jittered helix of current, 6 loops, radius ~1, ~6 long along Roblox Z (the fighter reel's
               "coil tunnel" behind a rush): stretched along a dash path
  ArcCage      three jagged rings of current crossed like a gyroscope (radius ~1): the cage round a ball of
               lightning, spun on its own axes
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
rng = random.Random(5101)


def rr(a, b):
    return a + (b - a) * rng.random()


def polyline_tube(name, pts, r0, r1, nr=4):
    """A thin tube through corner points (one ring per corner: sharp kinks), radius r0 -> r1."""
    pts = [Vector(p) for p in pts]
    n = len(pts) - 1

    def center(u):
        x = max(0.0, min(1.0, u)) * n
        i = min(int(x), n - 1)
        return pts[i].lerp(pts[i + 1], x - i)

    def radius(u, _a):
        return r0 + (r1 - r0) * u

    def col(u, _a):
        return 1.0 - 0.3 * u

    return K.tube(name, center, radius, n, nr, smooth=False, col=col)


def jagged(p0, p1, steps, jit):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 1e-4:
        side = d.cross(Vector((1, 0, 0)))
    side.normalize()
    up = side.cross(d).normalized()
    out = [p0]
    for i in range(1, steps):
        k = i / steps
        env = math.sin(k * math.pi) ** 0.5
        out.append(p0 + d * k + (side * rr(-1, 1) + up * rr(-1, 1)) * jit * env)
    out.append(p1)
    return out


def arc_burst(name, arms=10, radius=1.0):
    """Forked jagged arms radiating from the centre in all directions (Fibonacci spread + jitter)."""
    parts = []
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(arms):
        y = 1 - 2 * (i + 0.5) / arms
        r = math.sqrt(1 - y * y)
        a = i * golden + rr(-0.3, 0.3)
        d = Vector((math.cos(a) * r, math.sin(a) * r, y)).normalized()
        L = radius * rr(0.7, 1.0)
        main = jagged(d * 0.06, d * L, 6, 0.13 * L)
        parts.append(polyline_tube("%s_a%d" % (name, i), main, 0.05, 0.008))
        # one or two forks off each arm
        for f in range(rng.choice((1, 1, 2))):
            at = rng.choice((2, 3, 4))
            base = main[at]
            side = d.cross(Vector((rr(-1, 1), rr(-1, 1), rr(-1, 1)))).normalized()
            end = base + (d * 0.6 + side * 0.8).normalized() * L * rr(0.25, 0.45)
            parts.append(polyline_tube("%s_a%d_f%d" % (name, i, f), jagged(base, end, 3, 0.05), 0.028, 0.006))
    return K.join(name, parts)


def jagged_ring(name, radius=1.0, corners=64):
    """A zig-zag channel round a circle in the XY plane (Roblox ground plane), with outward twigs."""
    pts = []
    for i in range(corners + 1):
        k = (i % corners) / corners
        a = k * TAU
        rad = radius * (1 + (rr(-0.05, 0.05) if i % corners else 0))
        z = rr(-0.015, 0.015) if i % corners else 0
        pts.append(Vector((math.cos(a) * rad, math.sin(a) * rad, z)))
    pts[-1] = pts[0].copy()
    parts = [polyline_tube(name + "_rim", pts, 0.03, 0.03, nr=4)]
    for t in range(14):
        a = (t / 14 + rr(-0.02, 0.02)) * TAU
        base = Vector((math.cos(a), math.sin(a), 0)) * radius
        out = Vector((math.cos(a + rr(-0.5, 0.5)), math.sin(a + rr(-0.5, 0.5)), 0))
        end = base + out * rr(0.12, 0.28)
        parts.append(polyline_tube("%s_t%d" % (name, t), jagged(base, end, 3, 0.04), 0.022, 0.005))
    return K.join(name, parts)


def coil_tunnel(name, loops=6, length=6.0, radius=1.0, per_loop=14):
    """A jittered helix along Blender +y (= Roblox +Z), thin, slightly thicker in the middle of the run."""
    n = loops * per_loop
    pts = []
    for i in range(n + 1):
        k = i / n
        a = k * loops * TAU
        jit = 0.08 if 0 < i < n else 0
        rad = radius * (1 + rr(-jit, jit))
        pts.append(Vector((math.cos(a) * rad, (k - 0.5) * length + rr(-jit, jit), math.sin(a) * rad)))
    # split into a few strands so the thickness can swell and pinch along it
    parts = []
    seg = per_loop * 2
    for s in range(0, n, seg):
        chunk = pts[s:min(s + seg, n) + 1]
        if len(chunk) >= 2:
            r0 = 0.03 + 0.015 * math.sin(s / n * math.pi)
            parts.append(polyline_tube("%s_s%d" % (name, s), chunk, r0, r0 * 0.9, nr=4))
    return K.join(name, parts)


def arc_cage(name, radius=1.0):
    """Three jagged rings crossed like a gyroscope (one in each axis plane, tilted a little)."""
    parts = []
    tilts = ((0.0, 0.0), (math.pi / 2, 0.35), (math.pi / 2, math.pi / 2 + 0.35))
    for r_i, (tx, tz) in enumerate(tilts):
        pts = []
        corners = 40
        for i in range(corners + 1):
            a = (i % corners) / corners * TAU
            rad = radius * (1 + (rr(-0.06, 0.06) if i % corners else 0))
            p = Vector((math.cos(a) * rad, math.sin(a) * rad, rr(-0.04, 0.04) if i % corners else 0))
            # rotate about X by tx, then about Z by tz
            p = Vector((p.x, p.y * math.cos(tx) - p.z * math.sin(tx), p.y * math.sin(tx) + p.z * math.cos(tx)))
            p = Vector((p.x * math.cos(tz) - p.y * math.sin(tz), p.x * math.sin(tz) + p.y * math.cos(tz), p.z))
            pts.append(p)
        pts[-1] = pts[0].copy()
        parts.append(polyline_tube("%s_r%d" % (name, r_i), pts, 0.028, 0.028, nr=4))
    return K.join(name, parts)


def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 5.0, 0, 0)
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (1.0, 0.85, 0.3, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 5.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 2.5, -30, 12)
    cam.rotation_euler = (math.radians(68), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.resolution_x = 1400
    scene.render.resolution_y = 500
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "ArcBurst": arc_burst("ArcBurst"),
        "JaggedRing": jagged_ring("JaggedRing"),
        "CoilTunnel": coil_tunnel("CoilTunnel"),
        "ArcCage": arc_cage("ArcCage"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
        }
        print("[c_lightning] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitCLightning.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitCLightning.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitCLightning.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "c_lightning_meshes.png"))


if __name__ == "__main__":
    main()
