"""Phase E wave 2 (Rare) meshes for the Earth / Water / Shadow / Light Reactions (Docs/VfxReference/PHASE_E_BRIEF.md,
"Wave 2: the Rare tier"): Mud, Sinkhole, Crystal, Ink, Healing Spring, Eclipse. Built with the helpers in vfxkit.py.

Exported alone as Assets/Export/VfxMeshes/VfxKitREarthWater.fbx (+ VfxKitREarthWater.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_earthwater.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z). The importer turns meshes 180 degrees about Y
(Roblox X = -Blender x, Roblox Z = +Blender y). Every mesh is centred on its bounding box by the export.

Meshes (Roblox axes):
  QuartzCluster  12 faceted hexagonal quartz crystals out of one foot: a tall one in the middle, the rest leaning
                 out at 15-50 degrees, mixed lengths, flat shaded; base at -Y/2. Crystal's burst (drawn Neon / glassy
                 gold), Crystal's charge.
  QuartzSpire    one tall slender hexagonal crystal with a pointed tip and three small crystals at its foot; base at
                 -Y/2. Crystal's spikes round the cluster and its flying shards.
  SinkRim        a ring of 18 broken ground plates (radius ~1) tilted down into the middle like a collapsed crater
                 edge, uneven heights; lies in XZ. Sinkhole's caved-in edge (drawn in the ground's rock colour).
  SinkFunnel     a deep funnel (a cone opening up, radius 0.8 at the top, pointed 0.9 below) with lumpy walls; top at
                 +Y/2. Sinkhole's hole (drawn near-black, its rim violet).
  MudSplat       a flat splat on the ground: a lumpy middle, 13 radial fingers ending in blobs, and 7 loose drops
                 round it; radius ~1, lies in XZ, a low dome. Mud's and Ink's splats.
  MudBlob        a lumpy wobbling glob (noisy sphere) with three smaller lumps stuck to it; ~2 across. Mud's thrown
                 clods, Ink's glob.
  EclipseCorona  a thin flat ring (radius 1) with 44 wavy, tapering streamers flaring out of it (lengths 0.15-0.8),
                 lies in XZ. Eclipse's corona round the dark disc (drawn Neon, white copy inside gold).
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


def box(b, c, ax, ay, az, col=1.0):
    """A closed box centred at c with half-axes ax, ay, az (Vectors)."""
    pts = []
    for sz in (-1, 1):
        for sy in (-1, 1):
            for sx in (-1, 1):
                pts.append(b.v(c + ax * sx + ay * sy + az * sz))
    for f in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
        b.f([pts[i] for i in f], None, [col] * 4)


# ===== QuartzCluster / QuartzSpire =====

def quartz_cluster(name, seed=101):
    rng = random.Random(seed)
    parts = [K.prism_crystal(name + "_0", (0, 0, -0.1), (0.04, -0.03, 1), 2.1, 0.24, tip=0.24, seed=0.3)]
    count = 11
    for k in range(count):
        a = k / count * TAU + rng.uniform(-0.25, 0.25)
        lean = math.radians(rng.uniform(16, 50))
        d = (math.cos(a) * math.sin(lean), math.sin(a) * math.sin(lean), math.cos(lean))
        foot = (math.cos(a) * 0.16, math.sin(a) * 0.16, -0.12)
        length = rng.uniform(0.75, 1.55) * (1.0 - (lean - 0.28) * 0.35)
        radius = rng.uniform(0.1, 0.17)
        parts.append(K.prism_crystal("%s_%d" % (name, k + 1), foot, d, length, radius, tip=0.3, seed=k * 1.9))
    return K.join(name, parts)


def quartz_spire(name, seed=103):
    rng = random.Random(seed)
    parts = [K.prism_crystal(name + "_0", (0, 0, 0), (0, 0, 1), 3.0, 0.28, tip=0.2, seed=0.7)]
    for k in range(3):
        a = k / 3 * TAU + rng.uniform(-0.3, 0.3)
        lean = math.radians(rng.uniform(28, 45))
        d = (math.cos(a) * math.sin(lean), math.sin(a) * math.sin(lean), math.cos(lean))
        foot = (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.02)
        parts.append(K.prism_crystal("%s_%d" % (name, k + 1), foot, d, rng.uniform(0.45, 0.7), 0.08, tip=0.35,
                                     seed=k * 2.3))
    return K.join(name, parts)


# ===== SinkRim / SinkFunnel =====

def sink_rim(name, seed=107, count=18):
    rng = random.Random(seed)
    b = K.Builder()
    for k in range(count):
        a = k / count * TAU + rng.uniform(-0.06, 0.06)
        out = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-out.y, out.x, 0))
        r = rng.uniform(0.82, 0.96)
        tilt = math.radians(rng.uniform(18, 42))  # tipped down into the hole
        roll = math.radians(rng.uniform(-8, 8))
        # the plate's frame: radial axis tipped down toward the middle, thickness axis normal to it
        radial = (out * math.cos(tilt) + Vector((0, 0, -1)) * math.sin(tilt)).normalized()
        normal = radial.cross(side).normalized() * -1
        side2 = (side * math.cos(roll) + normal * math.sin(roll)).normalized()
        normal2 = radial.cross(side2).normalized() * -1
        width = TAU * r / count * rng.uniform(0.66, 0.8)
        depth = rng.uniform(0.16, 0.26)
        thick = rng.uniform(0.04, 0.07)
        c = out * r + Vector((0, 0, rng.uniform(-0.05, 0.04))) - radial * depth * 0.4
        box(b, c, side2 * width, radial * depth, normal2 * thick, 0.85 - 0.25 * math.sin(tilt))
        if k % 3 == 0:  # a loose chunk sliding in
            cc = out * (r - 0.3) + Vector((0, 0, -0.22))
            s = rng.uniform(0.05, 0.09)
            box(b, cc, side * s, out * s * 0.8, Vector((0, 0, s * 0.7)), 0.6)
    return b.build(name, smooth=False)


def sink_funnel(name, seed=109):
    def fn(u, v):
        a = u * TAU
        rr = 0.82 * (1 - v) ** 1.35 + 0.03
        wob = 1 + 0.1 * K.n1(a * 2.3 + v * 3.1, 4) * (1 - v)
        z = -0.92 * v ** 0.85
        return (math.cos(a) * rr * wob, math.sin(a) * rr * wob, z)

    return K.sheet(name, fn, 48, 12, lambda u, v: 0.04, closed_u=True, smooth=True,
                   col=lambda u, v: 1.0 - 0.7 * v)


# ===== MudSplat / MudBlob =====

def mud_splat(name, seed=113, fingers=13):
    rng = random.Random(seed)
    b = K.Builder()
    # outline radius by angle: a lumpy middle with finger lobes
    centres = sorted(rng.uniform(0, TAU) for _ in range(fingers))
    lens = [rng.uniform(0.18, 0.4) for _ in range(fingers)]

    def outline(a):
        r = 0.5 * (1 + 0.12 * K.n1(a * 2.1, 2))
        for c0, ln in zip(centres, lens):
            d = math.atan2(math.sin(a - c0), math.cos(a - c0))
            r += ln * (math.exp(-(d / 0.13) ** 2) * 0.75 + math.exp(-((d - 0.02) / 0.06) ** 2) * 0.35)
        return r

    n = 160
    h = 0.05
    top_c = b.v((0, 0, h * 1.6))
    bot_c = b.v((0, 0, -h))
    rim_t, rim_b = [], []
    for k in range(n):
        a = k / n * TAU
        r = outline(a)
        x, y = math.cos(a) * r, math.sin(a) * r
        rim_t.append(b.v((x, y, h * 0.5)))
        rim_b.append(b.v((x, y, -h)))
    mid_t = []
    for k in range(n):  # a lumpy dome ring halfway in
        a = k / n * TAU
        r = outline(a) * 0.55
        mid_t.append(b.v((math.cos(a) * r, math.sin(a) * r, h * (1.3 + 0.3 * K.n1(a * 3, 5)))))
    for k in range(n):
        k2 = (k + 1) % n
        b.f([top_c, mid_t[k], mid_t[k2]], None, [1.0, 0.9, 0.9])
        b.f([mid_t[k], rim_t[k], rim_t[k2], mid_t[k2]], None, [0.9, 0.7, 0.7, 0.9])
        b.f([bot_c, rim_b[k2], rim_b[k]], None, [0.5] * 3)
        b.f([rim_t[k], rim_b[k], rim_b[k2], rim_t[k2]], None, [0.6] * 4)
    parts = [b.build(name + "_body", smooth=True)]
    for i in range(7):  # loose drops flung past the fingers
        a = rng.uniform(0, TAU)
        r = rng.uniform(0.95, 1.2)
        s = rng.uniform(0.035, 0.07)
        drop = K.ico("%s_drop%d" % (name, i), 2, lambda d: 1.0, smooth=True, scale=(s * 1.4, s, s * 0.6))
        drop.location = (math.cos(a) * r, math.sin(a) * r, 0)
        bpy.context.view_layer.update()
        drop.data.transform(drop.matrix_world)
        drop.matrix_world.identity()
        parts.append(drop)
    return K.join(name, parts)


def mud_blob(name, seed=117):
    rng = random.Random(seed)
    body = K.ico(name + "_body", 3, lambda d: 1.0 + 0.16 * K.n1(d.x * 2.6 + d.y * 1.7 + d.z * 3.1, 7)
                 + 0.06 * K.n1(d.x * 7 + d.z * 5, 9), smooth=True, scale=(1.0, 0.92, 0.88))
    parts = [body]
    for i in range(3):
        a = rng.uniform(0, TAU)
        z = rng.uniform(-0.5, 0.6)
        r = 0.85
        lump = K.ico("%s_lump%d" % (name, i), 2, lambda d: 1.0 + 0.12 * K.n1(d.x * 4 + d.y * 3, 11 + i),
                     smooth=True, scale=(0.32, 0.3, 0.28))
        lump.location = (math.cos(a) * r, math.sin(a) * r, z)
        bpy.context.view_layer.update()
        lump.data.transform(lump.matrix_world)
        lump.matrix_world.identity()
        parts.append(lump)
    return K.join(name, parts)


# ===== EclipseCorona =====

def ribbon(b, pts, widths, normal_h):
    """A flat tapered ribbon along pts (in the XY plane), widths per point, half thickness normal_h."""
    left_t, right_t, left_b, right_b = [], [], [], []
    for i, p in enumerate(pts):
        if i < len(pts) - 1:
            t = (pts[i + 1] - p).normalized()
        else:
            t = (p - pts[i - 1]).normalized()
        s = Vector((-t.y, t.x, 0))
        w = widths[i]
        left_t.append(b.v(p + s * w + Vector((0, 0, normal_h))))
        right_t.append(b.v(p - s * w + Vector((0, 0, normal_h))))
        left_b.append(b.v(p + s * w - Vector((0, 0, normal_h))))
        right_b.append(b.v(p - s * w - Vector((0, 0, normal_h))))
    n = len(pts)
    for i in range(n - 1):
        c0 = 1.0 - 0.6 * i / (n - 1)
        c1 = 1.0 - 0.6 * (i + 1) / (n - 1)
        u0, u1 = i / (n - 1), (i + 1) / (n - 1)
        b.f([left_t[i], right_t[i], right_t[i + 1], left_t[i + 1]], [(u0, 0), (u0, 1), (u1, 1), (u1, 0)],
            [c0, c0, c1, c1])
        b.f([left_b[i + 1], right_b[i + 1], right_b[i], left_b[i]], [(u1, 0), (u1, 1), (u0, 1), (u0, 0)],
            [c1, c1, c0, c0])
        b.f([left_t[i], left_t[i + 1], left_b[i + 1], left_b[i]], None, [c0, c1, c1, c0])
        b.f([right_t[i + 1], right_t[i], right_b[i], right_b[i + 1]], None, [c1, c0, c0, c1])
    b.f([left_t[0], left_b[0], right_b[0], right_t[0]], None, [1.0] * 4)


def eclipse_corona(name, seed=127, count=44):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.01
    # the bright thin ring (the edge of the dark disc)
    n = 128
    o, inn = [], []
    for k in range(n):
        a = k / n * TAU
        for rad, lst in ((1.025, o), (0.985, inn)):
            lst.append((b.v((math.cos(a) * rad, math.sin(a) * rad, h)), b.v((math.cos(a) * rad, math.sin(a) * rad, -h))))
    for k in range(n):
        k2 = (k + 1) % n
        b.f([inn[k][0], o[k][0], o[k2][0], inn[k2][0]])
        b.f([inn[k2][1], o[k2][1], o[k][1], inn[k][1]])
        b.f([o[k][0], o[k][1], o[k2][1], o[k2][0]])
        b.f([inn[k2][0], inn[k2][1], inn[k][1], inn[k][0]])
    # wavy streamers flaring out of it
    for k in range(count):
        a0 = k / count * TAU + rng.uniform(-0.04, 0.04)
        length = rng.uniform(0.15, 0.4) if k % 3 else rng.uniform(0.5, 0.8)
        curl = rng.uniform(-0.6, 0.6)
        steps = 9
        pts, widths = [], []
        for i in range(steps + 1):
            t = i / steps
            a = a0 + curl * t * length * 0.5 + 0.025 * math.sin(t * 5 + k)
            r = 1.0 + length * t
            pts.append(Vector((math.cos(a) * r, math.sin(a) * r, 0)))
            widths.append(max(0.004, (0.035 if k % 3 == 0 else 0.022) * (1 - t) ** 0.8))
        ribbon(b, pts, widths, h)
    return b.build(name, smooth=False)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "QuartzCluster": quartz_cluster("QuartzCluster"),
        "QuartzSpire": quartz_spire("QuartzSpire"),
        "SinkRim": sink_rim("SinkRim"),
        "SinkFunnel": sink_funnel("SinkFunnel"),
        "MudSplat": mud_splat("MudSplat"),
        "MudBlob": mud_blob("MudBlob"),
        "EclipseCorona": eclipse_corona("EclipseCorona"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
            "centre_z_was": round(c[2], 4),
        }
        print("[rEarthWater] %-14s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitREarthWater.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitREarthWater.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.85, 0.75, 0.6, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 3.0, 0, 0)
        flat = name in ("SinkRim", "MudSplat", "EclipseCorona")
        ob.rotation_euler = (math.radians(55 if flat else 0), 0, math.radians(-25 if not flat else 0))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 21
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (9.0, -20, 0.3)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 520
    scene.render.filepath = os.path.join(K.RENDER_DIR, "rEarthWater_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitREarthWater.blend"))


if __name__ == "__main__":
    main()
