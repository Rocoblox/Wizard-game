"""Lightning meshes, part 1 (owner 2026-12-09, "do Lightning"): Thunderbolt, Lightning Dash and the Shock status.

Built from vfxkit.py's helpers (Builder, tube, join, centre, n1). Exported alone so the upload doesn't touch the rest
of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_lightning1.py
Output: Assets/Export/VfxMeshes/VfxKitLightning1.fbx + VfxKitLightning1.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitLightning1.blend, Assets/Blender/VfxMeshes/Renders/lightning1_meshes.png.

Meshes (Blender Z up = Roblox Y up; centred on the bounding box):
  LightningForkA/B/C  a real lightning channel: a jagged, kinked main stroke running the length (Roblox Y, end to end
                      exactly 4 studs, so `Mesh.along` + a Y scale stretches it between two points), thick in the
                      middle and thin at the ends, with 2-4 thinner side branches that fork off and split again.
                      Three different seeds, so the game can swap them every few frames and the bolt flickers.
  ScorchStar          a Lichtenberg figure: the fern-like branching burn that lightning leaves on the ground.
                      Flat (Y thin), ~2.6 across, a burnt centre with ~9 branching streaks radiating out.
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


def polyline_fn(pts):
    """center(u) walking a polyline by length (sharp kinks, like a real channel)."""
    pts = [Vector(p) for p in pts]
    lens = [0.0]
    for i in range(1, len(pts)):
        lens.append(lens[-1] + (pts[i] - pts[i - 1]).length)
    total = lens[-1]

    def center(u):
        d = max(0.0, min(1.0, u)) * total
        for i in range(1, len(pts)):
            if d <= lens[i] or i == len(pts) - 1:
                seg = lens[i] - lens[i - 1]
                t = 0 if seg < 1e-6 else (d - lens[i - 1]) / seg
                return pts[i - 1].lerp(pts[i], max(0, min(1, t)))
        return pts[-1]

    return center, total


def jagged(rng, p0, p1, kinks, amp):
    """Points from p0 to p1 with `kinks` sharp random zig-zags sideways (amp = how far they wander)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    t = d.normalized()
    ref = Vector((1, 0, 0)) if abs(t.x) < 0.9 else Vector((0, 1, 0))
    s1 = (ref - t * ref.dot(t)).normalized()
    s2 = t.cross(s1)
    pts = [p0]
    off = Vector((0, 0, 0))
    for k in range(1, kinks):
        f = k / kinks
        # random walk sideways, pulled back toward the line so the stroke arrives at p1
        off = off * 0.35 + (s1 * rng.uniform(-1, 1) + s2 * rng.uniform(-1, 1)) * amp
        pts.append(p0 + d * (f + rng.uniform(-0.25, 0.25) / kinks) + off * math.sin(math.pi * f) ** 0.5)
    pts.append(p1)
    return pts


def stroke(name, pts, r0, r1, nr=5):
    """A thin closed tube along the points, radius r0 at the start to r1 at the end, faceted (sharp)."""
    center, total = polyline_fn(pts)
    nu = max(4, (len(pts) - 1) * 3)

    def radius(u, a):
        return r0 + (r1 - r0) * u

    def col(u, a):
        return 1.0

    return K.tube(name, center, radius, nu, nr, smooth=False, cap0=True, cap1=True, col=col)


def lightning_fork(name, seed, length=4.0):
    rng = random.Random(seed)
    half = length / 2
    # main channel, along Blender Z (= Roblox Y), exactly end to end
    main = jagged(rng, (0, 0, -half), (0, 0, half), 19, 0.2)
    parts = []
    # thick in the middle, thin at the ends: two halves meeting at the middle kink
    mid = len(main) // 2
    parts.append(stroke(name + "_m0", main[: mid + 1], 0.035, 0.085))
    parts.append(stroke(name + "_m1", main[mid:], 0.085, 0.03))
    # side branches: leave the channel at a kink, run off at an angle mostly along the stroke, fork again
    nb = rng.randint(2, 4)
    used = set()
    for b in range(nb):
        k = rng.randint(2, len(main) - 3)
        if k in used:
            continue
        used.add(k)
        start = main[k]
        along = (main[k + 1] - main[k - 1]).normalized() * rng.choice((1, 1, -1))
        side = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0))
        if side.length < 0.2:
            side = Vector((1, 0, 0))
        side.normalize()
        bdir = (along * rng.uniform(0.6, 1.0) + side * rng.uniform(0.6, 1.1)).normalized()
        blen = rng.uniform(0.7, 1.4)
        end = start + bdir * blen
        end.z = max(-half, min(half, end.z))
        bpts = jagged(rng, start, end, 7, 0.11)
        parts.append(stroke("%s_b%d" % (name, b), bpts, 0.035, 0.008, nr=4))
        if rng.random() < 0.7:  # a second, finer split off the branch
            j = rng.randint(1, len(bpts) - 2)
            s2 = bpts[j]
            d2 = (bdir + Vector((rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), rng.uniform(-0.3, 0.3)))).normalized()
            e2 = s2 + d2 * rng.uniform(0.3, 0.6)
            e2.z = max(-half, min(half, e2.z))
            parts.append(stroke("%s_b%dx" % (name, b), jagged(rng, s2, e2, 3, 0.05), 0.02, 0.006, nr=4))
    return K.join(name, parts)


def flat_ridge(b, p0, p1, w0, w1, h):
    """A thin raised flat streak on the ground from p0 to p1 (closed, tapered)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    if d.length < 1e-4:
        return
    side = Vector((-d.y, d.x, 0)).normalized()
    pts = [p0 - side * w0, p0 + side * w0, p1 + side * w1, p1 - side * w1]
    lo = [b.v((p.x, p.y, 0.0)) for p in pts]
    hi = [b.v((p.x, p.y, h)) for p in pts]
    b.f([hi[0], hi[1], hi[2], hi[3]], None, [1] * 4)
    b.f([lo[3], lo[2], lo[1], lo[0]], None, [0.5] * 4)
    for k in range(4):
        k2 = (k + 1) % 4
        b.f([lo[k], lo[k2], hi[k2], hi[k]], None, [0.6, 0.6, 1, 1])


def scorch_star(name, seed=77, radius=1.3, arms=9):
    rng = random.Random(seed)
    b = K.Builder()

    def grow(p, ang, length, w, depth):
        steps = max(2, int(length / 0.14))
        for _ in range(steps):
            ang += rng.uniform(-0.5, 0.5)
            step = length / steps * rng.uniform(0.8, 1.2)
            q = p + Vector((math.cos(ang), math.sin(ang), 0)) * step
            if q.length > radius:
                q = q.normalized() * radius
            flat_ridge(b, p, q, w, w * 0.85, 0.03)
            if depth > 0 and rng.random() < 0.42:  # the fern-like side shoots
                grow(q, ang + rng.choice((-1, 1)) * rng.uniform(0.5, 1.0), length * 0.45, w * 0.6, depth - 1)
            p = q
            w *= 0.88
            if q.length >= radius - 1e-3 or w < 0.008:
                break

    # the burnt centre: a ragged disc
    n = 14
    c = b.v((0, 0, 0.035))
    ring = []
    for k in range(n):
        a = k / n * TAU
        r = 0.22 * (1 + 0.35 * K.n1(k * 1.7, 3))
        ring.append(b.v((math.cos(a) * r, math.sin(a) * r, 0.035)))
    ring_lo = [b.v((math.cos(k / n * TAU) * 0.2, math.sin(k / n * TAU) * 0.2, 0.0)) for k in range(n)]
    for k in range(n):
        k2 = (k + 1) % n
        b.f([c, ring[k], ring[k2]], None, [1, 1, 1])
        b.f([ring[k], ring_lo[k], ring_lo[k2], ring[k2]], None, [1, 0.6, 0.6, 1])
    for i in range(arms):
        a = i / arms * TAU + rng.uniform(-0.25, 0.25)
        start = Vector((math.cos(a), math.sin(a), 0)) * 0.15
        grow(start, a, radius * rng.uniform(0.65, 1.0), 0.075, 2)
    return b.build(name, smooth=False)


def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 5.0, 0, 0)
        objs[nm].rotation_euler = (math.radians(-60), 0, 0) if nm == "ScorchStar" else (0, 0, 0)
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.95, 0.92, 0.6, 1)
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
    scene.render.resolution_y = 600
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "LightningForkA": lightning_fork("LightningForkA", 4101),
        "LightningForkB": lightning_fork("LightningForkB", 4202),
        "LightningForkC": lightning_fork("LightningForkC", 4303),
        "ScorchStar": scorch_star("ScorchStar"),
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
        print("[lightning1] %-15s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitLightning1.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitLightning1.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitLightning1.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "lightning1_meshes.png"))


if __name__ == "__main__":
    main()
