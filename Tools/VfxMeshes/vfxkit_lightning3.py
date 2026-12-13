"""Lightning meshes, part 3 (owner 2026-12-09, "Looks good, do Lightning"): Ball Lightning's plasma shell,
branching arc tendrils (Ball Lightning, Lightning Beam) and Shock Whip's lash crack.

Built from vfxkit.py's helpers (Builder, tube, join, centre). Exported alone so the upload doesn't touch the rest
of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_lightning3.py
Output: Assets/Export/VfxMeshes/VfxKitLightning3.fbx + VfxKitLightning3.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitLightning3.blend, Assets/Blender/VfxMeshes/Renders/lightning3_meshes.png.

Meshes (Blender Z up = Roblox Y up; centred on the bounding box):
  PlasmaShell  a web of forking, jagged filaments of current wrapped round a sphere of radius ~1 (no surface:
               drawn glowing round Ball Lightning's core, spun so the veins crawl)
  ArcTendril   a forking jagged lightning channel ~4 long along +Y (Roblox Y): a main channel that zig-zags and
               thins toward its end, with 4 side forks (ground strikes off the beam, tendrils off the orb,
               the orb's zap)
  WhipLash     a jagged lightning lash curling round on itself in a hook ~3 across (the crack of Shock Whip
               when it latches on), lying in the XY plane, thin enough to read as one strike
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
rng = random.Random(3303)


def rr(a, b):
    return a + (b - a) * rng.random()


def polyline_tube(name, pts, r0, r1, nr=5):
    """A thin tube through the corner points pts (sharp corners: one ring per corner), radius r0 -> r1."""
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
    """Corner points of a jagged channel from p0 to p1."""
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


def arc_tendril(name, length=4.0):
    parts = []
    main = jagged((0, 0, -length / 2), (rr(-0.3, 0.3), rr(-0.3, 0.3), length / 2), 11, 0.42)
    parts.append(polyline_tube(name + "_main", main, 0.075, 0.025))
    # side forks leaving the main channel and wandering off, thinning to nothing
    for k, at in enumerate((3, 5, 7, 9)):
        base = main[at]
        heading = (main[at + 1] - main[at]).normalized()
        out = Vector((rr(-1, 1), rr(-1, 1), 0)).normalized()
        end = base + (heading * rr(0.4, 0.9) + out * rr(0.6, 1.1)) * rr(0.9, 1.4)
        fork = jagged(base, end, 5, 0.22)
        parts.append(polyline_tube("%s_f%d" % (name, k), fork, 0.045 * (1 - k * 0.12), 0.012))
        if k % 2 == 0:  # a twig off the fork
            tb = fork[2]
            te = tb + (out * 0.5 + Vector((rr(-0.4, 0.4), rr(-0.4, 0.4), 0.3))).normalized() * rr(0.4, 0.7)
            parts.append(polyline_tube("%s_t%d" % (name, k), jagged(tb, te, 3, 0.12), 0.025, 0.008))
    return K.join(name, parts)


def plasma_shell(name, veins=16, radius=1.0):
    """Filaments crawling over a sphere: random walks on the surface that fork, each a thin tube."""
    parts = []

    def walk(start, heading, steps, step, r0, depth, tag):
        p = Vector(start).normalized()
        h = Vector(heading)
        pts = [p * radius]
        for _ in range(steps):
            h = (h - p * h.dot(p)).normalized()  # keep it tangent to the sphere
            side = p.cross(h).normalized()
            h = (h + side * rr(-0.9, 0.9)).normalized()
            p = (p + h * step).normalized()
            pts.append(p * radius * rr(0.97, 1.05))
            if depth > 0 and rng.random() < 0.3:
                walk(p, (h + side * rng.choice((-1, 1)) * 1.2).normalized(), max(2, steps // 2), step * 0.8,
                     r0 * 0.6, depth - 1, tag + "b%d" % len(parts))
        parts.append(polyline_tube("%s_%s" % (name, tag), pts, r0, r0 * 0.35, nr=4))

    golden = math.pi * (3 - math.sqrt(5))
    for i in range(veins):
        y = 1 - 2 * (i + 0.5) / veins
        r = math.sqrt(1 - y * y)
        a = i * golden
        d = Vector((math.cos(a) * r, math.sin(a) * r, y))
        h = d.cross(Vector((rr(-1, 1), rr(-1, 1), rr(-1, 1)))).normalized()
        walk(d, h, 7, 0.22, 0.03, 1, "v%d" % i)
    return K.join(name, parts)


def whip_lash(name):
    """A jagged strike that curls round into a hook: an inward spiral, jittered, thick to thin."""
    pts = []
    n = 26
    for i in range(n + 1):
        k = i / n
        ang = k * TAU * 0.85
        r = 1.5 * (1 - 0.62 * k)
        jit = 0.12 * math.sin(k * math.pi) + 0.03
        pts.append(Vector((math.cos(ang) * r + rr(-jit, jit), math.sin(ang) * r + rr(-jit, jit), rr(-0.08, 0.08))))
    parts = [polyline_tube(name + "_main", pts, 0.09, 0.02)]
    for k, at in enumerate((6, 12, 18)):  # sparks of current spitting outward off the curl
        base = pts[at]
        out = Vector((base.x, base.y, 0)).normalized()
        end = base + out * rr(0.4, 0.7) + Vector((0, 0, rr(-0.2, 0.2)))
        parts.append(polyline_tube("%s_s%d" % (name, k), jagged(base, end, 3, 0.1), 0.035, 0.008))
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
    cam.location = ((len(names) - 1) * 2.5, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 500
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "PlasmaShell": plasma_shell("PlasmaShell"),
        "ArcTendril": arc_tendril("ArcTendril"),
        "WhipLash": whip_lash("WhipLash"),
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
        print("[lightning3] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitLightning3.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitLightning3.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitLightning3.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "lightning3_meshes.png"))


if __name__ == "__main__":
    main()
