"""Lightning meshes, part 2 (2026-12-09, owner: "Looks good, do Lightning"): Thunder Slam and Electric Fence.

Built from vfxkit.py's helpers (Builder, tube, join, centre, n1). Exported alone so the upload doesn't touch the
rest of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_lightning2.py
Output: Assets/Export/VfxMeshes/VfxKitLightning2.fbx + VfxKitLightning2.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitLightning2.blend, Assets/Blender/VfxMeshes/Renders/lightning2_meshes.png.

Meshes (Blender Z up = Roblox Y up; centred on the bounding box):
  FencePost       an iron fence rod standing up: bolted foot flange, a slightly bent shaft, a stack of three ribbed
                  ceramic insulator bells near the top and a spiked cap (Electric Fence)
  FulguriteCrack  a flat branching fissure, a lightning tree burnt into the ground from the centre outwards,
                  with glassy beads of fused sand along it (Thunder Slam, Electric Fence crash)
  ThunderChannel  a tall jagged lightning channel along Y with forks branching off down its length, thick at the
                  top, thinner toward the strike point at -Y (Thunder Slam)
  ArcWebA/B       a flat web of jagged lightning strands spanning X -1..1, Y -1..1 (3-4 main strands with forks),
                  stretched between two fence posts and swapped/flipped every frame so the arcs look alive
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


def rr(a, b):
    return a + (b - a) * rng.random()


def polyline_tube(name, pts, r0, r1, nr=6):
    """A thin closed tube through a list of points, radius r0 at the start to r1 at the end."""
    pts = [Vector(p) for p in pts]
    n = len(pts) - 1
    lengths = [0.0]
    for i in range(n):
        lengths.append(lengths[-1] + (pts[i + 1] - pts[i]).length)
    total = lengths[-1] or 1.0

    def center(u):
        d = u * total
        for i in range(n):
            if d <= lengths[i + 1] or i == n - 1:
                seg = lengths[i + 1] - lengths[i] or 1.0
                k = max(0.0, min(1.0, (d - lengths[i]) / seg))
                return pts[i].lerp(pts[i + 1], k)
        return pts[-1]

    # sample at the corners so the bends stay sharp (lightning is jagged, not smooth)
    nu = n * 2
    return K.tube(name, center, lambda u, a: r0 + (r1 - r0) * u, nu, nr, smooth=False,
                  col=lambda u, a: 1.0)


def jagged(p0, p1, steps, amp):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    side = d.cross(Vector((0, 0, 1)) if abs(d.normalized().z) < 0.9 else Vector((1, 0, 0))).normalized()
    up = d.cross(side).normalized()
    pts = [p0]
    for i in range(1, steps):
        k = i / steps
        pts.append(p0 + d * k + side * rr(-amp, amp) + up * rr(-amp, amp) * 0.6)
    pts.append(p1)
    return pts


# ---------- FencePost ----------
def fence_post(name):
    parts = []
    h = 4.2
    # the shaft: an iron rod, a touch bent, octagonal
    parts.append(K.tube(name + "_rod", lambda u: (0.03 * math.sin(u * 3.1), 0.02 * math.sin(u * 5), u * h - h / 2),
                        lambda u, a: 0.075 * (1 - 0.15 * u), 10, 8, smooth=False,
                        col=lambda u, a: 0.55 + 0.25 * u))
    # foot flange: a thick disc with four bolts
    parts.append(K.tube(name + "_foot", lambda u: (0, 0, -h / 2 + u * 0.12), lambda u, a: 0.3, 1, 10,
                        smooth=False, col=lambda u, a: 0.5))
    parts.append(K.tube(name + "_collar", lambda u: (0, 0, -h / 2 + 0.12 + u * 0.3),
                        lambda u, a: 0.13 - 0.04 * u, 2, 8, smooth=False, col=lambda u, a: 0.55))
    for k in range(4):
        a = k / 4 * TAU + 0.4
        x, y = math.cos(a) * 0.22, math.sin(a) * 0.22
        parts.append(K.tube(name + "_bolt%d" % k, lambda u, x=x, y=y: (x, y, -h / 2 + 0.12 + u * 0.06),
                            lambda u, a: 0.04, 1, 6, smooth=False, col=lambda u, a: 0.7))
    # a stack of three ribbed insulator bells near the top (glazed ceramic)
    for i in range(3):
        z0 = h / 2 - 1.15 + i * 0.3

        def bell_r(u, a, i=i):
            rim = 0.24 - 0.02 * i
            # flares out to a rim at the bottom, with two ribs
            return 0.09 + (rim - 0.09) * (1 - u) ** 1.6 + 0.012 * math.sin(u * TAU * 2)

        parts.append(K.tube(name + "_bell%d" % i, lambda u, z0=z0: (0, 0, z0 + u * 0.26), bell_r, 8, 14,
                            smooth=True, col=lambda u, a: 0.9 + 0.1 * u))
    # the cap: a short cone with a spike, and a ring for the wires
    parts.append(K.tube(name + "_cap", lambda u: (0, 0, h / 2 - 0.25 + u * 0.25), lambda u, a: 0.1 * (1 - u) + 0.01,
                        3, 8, smooth=False, col=lambda u, a: 0.8))
    parts.append(K.tube(name + "_ring", lambda u: (math.cos(u * TAU) * 0.16, math.sin(u * TAU) * 0.16, h / 2 - 0.42),
                        lambda u, a: 0.025, 16, 5, smooth=True, cap0=False, cap1=False,
                        col=lambda u, a: 0.75))
    return K.join(name, parts)


# ---------- FulguriteCrack ----------
def crack_ridge(b, p0, p1, w, h):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    if d.length < 1e-4:
        return
    side = Vector((-d.y, d.x, 0)).normalized()
    w1 = w * 0.75
    pts = [p0 - side * w, p0 + side * w, p1 + side * w1, p1 - side * w1]
    lo = [b.v((p.x, p.y, 0.0)) for p in pts]
    hi = [b.v((p.x, p.y, h)) for p in pts]
    b.f([hi[0], hi[1], hi[2], hi[3]], None, [1] * 4)
    b.f([lo[3], lo[2], lo[1], lo[0]], None, [0.5] * 4)
    for k in range(4):
        k2 = (k + 1) % 4
        b.f([lo[k], lo[k2], hi[k2], hi[k]], None, [0.6, 0.6, 1, 1])


def fulgurite_crack(name, radius=2.0):
    b = K.Builder()
    beads = []

    def branch(p, ang, length, w, depth):
        steps = max(3, int(length / 0.22))
        for s in range(steps):
            ang += rr(-0.6, 0.6)
            q = p + Vector((math.cos(ang), math.sin(ang), 0)) * (length / steps) * rr(0.7, 1.25)
            if q.length > radius:
                q = q.normalized() * radius
            crack_ridge(b, p, q, w, 0.05 + 0.04 * (w / 0.12))
            if rng.random() < 0.22:
                beads.append((q.copy(), w * rr(1.3, 2.0)))
            if depth > 0 and rng.random() < 0.3:
                branch(q, ang + rng.choice((-1, 1)) * rr(0.5, 1.1), length * 0.45, w * 0.6, depth - 1)
            p = q
            w *= 0.9
            if p.length >= radius * 0.98:
                break

    arms = 7
    for k in range(arms):
        a = k / arms * TAU + rr(-0.3, 0.3)
        branch(Vector((0, 0, 0)), a, radius * rr(0.75, 1.0), 0.13, 2)
    parts = [b.build(name + "_cracks", smooth=False)]
    # a fused, glassy blister at the centre, and glass beads along the cracks
    parts.append(K.ico(name + "_core", 2, lambda d: 1 + 0.15 * K.n1(d.x * 3 + d.y * 5, 3), scale=(0.32, 0.32, 0.1)))
    for i, (p, r) in enumerate(beads[:40]):
        ob = K.ico(name + "_b%d" % i, 1, lambda d: 1 + 0.2 * rng.random(), scale=(r, r, r * 0.7))
        ob.location = (p.x, p.y, r * 0.3)
        bpy.context.view_layer.update()
        ob.data.transform(ob.matrix_world)
        ob.location = (0, 0, 0)
        parts.append(ob)
    return K.join(name, parts)


# ---------- ThunderChannel ----------
def thunder_channel(name, height=8.0):
    parts = []
    steps = 16
    main = jagged((0, 0, height / 2), (0, 0, -height / 2), steps, 0.5)
    parts.append(polyline_tube(name + "_main", main, 0.16, 0.08, nr=6))
    # forks: off the main channel, angled down and out, each with its own small twigs
    for k in range(10):
        i = rng.randint(2, steps - 3)
        start = main[i]
        ang = rr(0, TAU)
        out = Vector((math.cos(ang), math.sin(ang), -rr(0.6, 1.4))).normalized()
        length = rr(1.0, 2.4) * (1.2 - i / steps)
        end = start + out * length
        f = jagged(start, end, rng.randint(4, 6), 0.18)
        parts.append(polyline_tube(name + "_f%d" % k, f, 0.065, 0.015, nr=5))
        if rng.random() < 0.6:
            j = rng.randint(1, len(f) - 2)
            out2 = (out + Vector((rr(-1, 1), rr(-1, 1), -0.3))).normalized()
            t = jagged(f[j], f[j] + out2 * length * 0.45, 3, 0.1)
            parts.append(polyline_tube(name + "_t%d" % k, t, 0.035, 0.01, nr=4))
    return K.join(name, parts)


# ---------- ArcWeb ----------
def arc_web(name, seed):
    global rng
    rng = random.Random(seed)
    parts = []
    strands = rng.randint(3, 4)
    for s in range(strands):
        y0, y1 = rr(-0.9, 0.9), rr(-0.9, 0.9)
        pts = jagged((-1, 0, y0), (1, 0, y1), rng.randint(9, 12), 0.16)
        pts = [Vector((p.x, p.y * 0.3, p.z)) for p in pts]  # stays nearly flat (Y is the thin axis)
        parts.append(polyline_tube(name + "_s%d" % s, pts, 0.03, 0.03, nr=5))
        for k in range(rng.randint(2, 3)):
            i = rng.randint(2, len(pts) - 3)
            d = Vector((rr(-0.4, 0.4), 0, rng.choice((-1, 1)) * rr(0.3, 0.6)))
            f = jagged(pts[i], pts[i] + d, 3, 0.07)
            f = [Vector((p.x, p.y * 0.3, max(-1, min(1, p.z)))) for p in f]
            parts.append(polyline_tube(name + "_f%d_%d" % (s, k), f, 0.02, 0.006, nr=4))
    return K.join(name, parts)


def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 9.0, 0, 0)
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.95, 0.85, 0.4, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 9.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 4.5, -40, 1.5)
    cam.rotation_euler = (math.radians(80), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1500
    scene.render.resolution_y = 600
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "FencePost": fence_post("FencePost"),
        "FulguriteCrack": fulgurite_crack("FulguriteCrack"),
        "ThunderChannel": thunder_channel("ThunderChannel"),
        "ArcWebA": arc_web("ArcWebA", 71),
        "ArcWebB": arc_web("ArcWebB", 93),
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
        print("[lightning2] %-15s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitLightning2.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitLightning2.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitLightning2.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "lightning2_meshes.png"))


if __name__ == "__main__":
    main()
