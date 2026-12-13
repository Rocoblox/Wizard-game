"""Rain-column meshes for Phase E (Docs/VfxReference/PHASE_E_BRIEF.md, 2026-12-10): the Element + Rain spells
Meteor Shower, Hailstorm, Downdraft, Rockfall and Downpour (Lightning Strikes uses the existing lightning meshes).

Built from vfxkit.py's helpers (Builder, ico, sheet, join, centre, magma_shell) and vfxkit_c_earth.py's carved
rock blocks (rock_box, pair). Exported alone so the upload doesn't touch the rest.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_e_rain.py
Output: Assets/Export/VfxMeshes/VfxKitERain.fbx + VfxKitERain.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitERain.blend, Assets/Blender/VfxMeshes/Renders/e_rain_meshes.png.

Axes: Blender +Z = Roblox +Y (up). Every mesh is centred on its bounding box.

Meshes:
  MeteorRock    a lumpy, slightly egg-shaped meteor (long along Y, blunt nose at -Y, narrower tail at +Y) made of
                ~18 crust plates with open cracks between them. Drawn dark Basalt; a molten core shows in the cracks.
  MeteorCore    the molten core inside it, the SAME bounding box as MeteorRock (corner specks). Drawn Neon.
  Hailstone     a lumpy hailstone: a round stone with a few knobs grown on it. ~2 across. Drawn as ice.
  Overhang      a broken shelf of rock (the cracked overhang Rockfall tears out of the sky): 16 flat carved blocks
                tiled into a rough slab with open seams, a ragged rim, and 13 rock teeth hanging under it (+Y up).
  OverhangCore  the molten sheet inside it, the SAME bounding box as Overhang. Drawn Neon.
  AirColumn     a falling column of air: 10 thin ribbons twisting down a narrow tube (top, +Y) that flares wide and
                curls outward at the foot (-Y), where the air hits the ground. Drawn pale and see-through.
  RainCurtain   a cylinder of ~150 thin rain streaks (radius ~1, 4 tall, streaks 0.3-0.9 long). Drawn see-through
                and slid down, stretched to the cloudburst.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402
import vfxkit_c_earth as E  # noqa: E402

TAU = math.tau
rng = random.Random(5150)


# ---------------------------------------------------------------------------------------------- MeteorRock

def meteor():
    rock = K.magma_shell("MeteorRock", cells=18, gap=0.07, thick=0.2, seed=91, shrink=0.86)
    for v in rock.data.vertices:
        p = v.co
        # lumpy: low-frequency bulges and dents (continuous in space, so the cracks stay open)
        k = 1 + 0.16 * noise.noise(p * 1.6 + Vector((3, 1, 7))) + 0.06 * noise.noise(p * 4.2 + Vector((1, 9, 2)))
        p = p * k
        # egg shape along Z: blunt nose at -Z (leads the fall), narrower tail at +Z
        z = p.z
        w = 1.0 - 0.18 * max(0.0, z)
        v.co = Vector((p.x * w * 0.92, p.y * w * 0.88, z * 1.25))
    E.shade_all(rock, lambda p: 0.55 + 0.35 * (0.5 + 0.5 * noise.noise(p * 2.5)))
    core = K.ico("mr_core", 2, lambda d: 1 + 0.08 * noise.noise(d * 3.0), smooth=False, scale=(0.8, 0.76, 1.0))
    core = E.pair(rock, E.flat(core), "MeteorCore")
    return E.flat(rock), core


# ---------------------------------------------------------------------------------------------- Hailstone

def hailstone():
    knobs = []
    for _ in range(9):
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()
        knobs.append((d, rng.uniform(0.14, 0.28), rng.uniform(0.8, 0.9)))

    def disp(d):
        r = 1 + 0.05 * noise.noise(d * 3.3 + Vector((2, 5, 1))) + 0.025 * noise.noise(d * 9.0)
        for kd, h, edge in knobs:
            c = d.dot(kd)
            if c > edge:
                t = (c - edge) / (1 - edge)
                r += h * K.smoothstep(0, 1, t) ** 0.7
        return r

    ob = K.ico("Hailstone", 4, disp, smooth=True, scale=(1.0, 0.96, 0.92))
    E.shade_all(ob, lambda p: 0.75 + 0.25 * (0.5 + 0.5 * noise.noise(p * 3.0)))
    return ob


# ---------------------------------------------------------------------------------------------- Overhang

def overhang():
    parts = []
    # flat carved blocks tiled into a rough slab (a 3 x 3 middle and a ragged rim), open seams between them
    spots = []
    for gx in (-1, 0, 1):
        for gy in (-1, 0, 1):
            spots.append((gx * 1.3 + rng.uniform(-0.12, 0.12), gy * 1.3 + rng.uniform(-0.12, 0.12), 1.0))
    for i in range(7):
        a = i / 7 * TAU + rng.uniform(-0.2, 0.2)
        rr = 2.25 + rng.uniform(-0.15, 0.2)
        spots.append((math.cos(a) * rr, math.sin(a) * rr, rng.uniform(0.55, 0.8)))
    for i, (x, y, s) in enumerate(spots):
        size = (1.3 * s + rng.uniform(0, 0.2), 1.3 * s + rng.uniform(0, 0.2), (0.75 + rng.uniform(0, 0.35)) * s)
        ob = E.rock_box("oh_%d" % i, size, 200 + i * 13, cube=0.88, rough=0.06, cuts=3)
        m = Matrix.Translation(Vector((x, y, rng.uniform(-0.1, 0.1))))             @ Matrix.Rotation(rng.uniform(-0.3, 0.3), 4, "Z")             @ Matrix.Rotation(rng.uniform(-0.1, 0.1), 4, "X") @ Matrix.Rotation(rng.uniform(-0.1, 0.1), 4, "Y")
        parts.append(E.moved(ob, m))
    # rock teeth hanging under the slab (broken from where the rest of the cliff tore away)
    for i in range(13):
        a = rng.uniform(0, TAU)
        rr = math.sqrt(rng.uniform(0.0, 1.0)) * 2.0
        base = Vector((math.cos(a) * rr, math.sin(a) * rr, -0.3))
        length = rng.uniform(0.6, 1.5)
        tooth = K.prism_crystal("oh_t%d" % i, base, (rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), -1), length,
                                rng.uniform(0.22, 0.38), sides=5, tip=0.6, jitter=0.3, seed=i * 1.7)
        parts.append(tooth)
    rock = E.flat(K.join("Overhang", parts))
    E.shade_all(rock, lambda p: 0.55 + 0.3 * (0.5 + 0.5 * noise.noise(p * 2.2)) + 0.1 * max(0.0, p.z))
    # the molten sheet: a flat rough disc through the middle of the slab, filling the seams
    core = K.ico("oh_core", 2, lambda d: 1 + 0.1 * noise.noise(d * 2.5), smooth=False, scale=(2.3, 2.3, 0.3))
    core = E.pair(rock, E.flat(core), "OverhangCore")
    return rock, core


# ---------------------------------------------------------------------------------------------- AirColumn

def air_column():
    ribbons = []
    n = 10
    for i in range(n):
        a0 = i / n * TAU + rng.uniform(-0.2, 0.2)
        start = rng.uniform(0.0, 0.22)  # ribbons begin at different heights
        width = rng.uniform(0.3, 0.45)
        twist = rng.uniform(1.0, 1.4)

        def fn(u, v, a0=a0, start=start, width=width, twist=twist):
            uu = start + (1 - start) * u
            flare = K.smoothstep(0.72, 1.0, uu)
            r = 0.55 + 0.3 * uu + 1.15 * flare * flare
            z = 2.0 - 4.0 * uu + 0.55 * flare ** 3  # the foot curls up and out
            w = width * (0.35 + 0.65 * K.sinpi(0.08 + 0.84 * u))
            ang = a0 + twist * uu + (v - 0.5) * w
            return (math.cos(ang) * r, math.sin(ang) * r, z)

        def thick(u, v):
            return 0.012 + 0.012 * K.sinpi(v)

        ribbons.append(K.sheet("ac_%d" % i, fn, 26, 2, thick, smooth=True,
                               col=lambda u, v: 0.7 + 0.3 * K.sinpi(v)))
    ob = K.join("AirColumn", ribbons)
    return ob


# ---------------------------------------------------------------------------------------------- RainCurtain

def rain_curtain():
    b = K.Builder()
    for i in range(150):
        a = rng.uniform(0, TAU)
        r = 1.0 - rng.uniform(0, 0.35) ** 2
        z0 = rng.uniform(-2.0, 1.4)
        ln = rng.uniform(0.3, 0.9)
        w = rng.uniform(0.018, 0.032)
        c = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        side = Vector((-math.sin(a), math.cos(a), 0))
        out = Vector((math.cos(a), math.sin(a), 0))
        ring0, ring1 = [], []
        for k, (s, o) in enumerate(((1, 0), (0, 1), (-1, 0), (0, -1))):
            off = side * s * w + out * o * w
            ring0.append(b.v(c + off + Vector((0, 0, z0))))
            ring1.append(b.v(c + off * 0.35 + Vector((0, 0, z0 + ln))))
        for k in range(4):
            k2 = (k + 1) % 4
            b.f([ring0[k], ring0[k2], ring1[k2], ring1[k]], [(0, 0), (1, 0), (1, 1), (0, 1)], [1, 1, 0.6, 0.6])
        b.f([ring0[3], ring0[2], ring0[1], ring0[0]])
        b.f([ring1[0], ring1[1], ring1[2], ring1[3]])
    return b.build("RainCurtain")


# ---------------------------------------------------------------------------------------------- preview / main

def render(objs, path):
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.62, 0.62, 0.66, 1)
    x = 0.0
    for name, ob in objs.items():
        if name.endswith("Core"):
            ob.hide_render = True
            continue
        ob.location = (x, 0, 0)
        ob.rotation_euler = (math.radians(15), 0, math.radians(25))
        ob.data.materials.append(mat)
        x += 5.0
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = x + 0.5
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = ((x - 5.0) / 2, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 600
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mr, mrc = meteor()
    hs = hailstone()
    oh, ohc = overhang()
    ac = air_column()
    rc = rain_curtain()
    objs = {"MeteorRock": mr, "MeteorCore": mrc, "Hailstone": hs, "Overhang": oh, "OverhangCore": ohc,
            "AirColumn": ac, "RainCurtain": rc}
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _ = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[e_rain] %-13s tris %5d  roblox size %.3f x %.3f x %.3f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitERain.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitERain.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitERain.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "e_rain_meshes.png"))


if __name__ == "__main__":
    main()
