"""Water meshes for Phase C (Docs/VfxReference/PHASE_C_BRIEF.md), built with the helpers in vfxkit.py.

Exported alone as Assets/Export/VfxMeshes/VfxKitWater.fbx (+ VfxKitWater.json with the Roblox sizes), so the upload
doesn't replace the rest of the kit. Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_c_water.py

Real water reads through its shape: thin sheets, crowns, jets, drops. Every mesh is smooth shaded, closed, with
vertex colour Col (1 = thick foam, lower = thin water). Blender +Z = Roblox up, Blender -Y = Roblox forward.

  WaterCrown  a splash crown: a thin flaring wall of water (wide open top) whose rim tears into 13 fingers, each
              with a drop flying off its tip, plus a few loose drops. Base at -Y/2 (Roblox).
  WaterCrest  a breaking wave crest ~3 long (X): steep face, the lip curling forward and down, ragged foam teeth
              tearing off the lip, a row of drops flying ahead of it. Travels toward -Y Blender (see README: check).
  WaveRing    a circular breaking wave: a ring whose crest curls OUTWARD, with foam teeth (Wave Slam).
  WaterRope   a twisted rope of water along Y, 4 long: three spiral ridges and a rippling surface, ends the same
              radius so pieces lie end to end (Water Whip, Water Jet). Stretch Y.
  FoamRing    a flat ring of foam lying on the ground, lumpy with a ragged outer edge (ripples, foam left behind).
  Puddle      a flat irregular puddle with a few satellite splats (the wet leftover).
  Droplet     a falling drop: round bottom (-Y), a tail tapering to a point at +Y. Point +Y against the velocity.
  WaterFan    a splash bursting off a surface: 17 tapering jets fanning out of a low mound along +Y, each ending
              in a drop (impacts on walls, bodies, the ground).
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
random.seed(21)


def drop_blob(name, pos, r, stretch=(1, 1, 1.25)):
    return K.ico(name, 2, lambda d: 1.0 + 0.06 * K.n1(d.x * 3 + d.y * 2, 9), smooth=True,
                 scale=(r * stretch[0], r * stretch[1], r * stretch[2])), Vector(pos)


def place(pairs):
    out = []
    for ob, pos in pairs:
        for v in ob.data.vertices:
            v.co += pos
        out.append(ob)
    return out


# ------------------------------------------------------------------------------------------------ meshes

def water_crown(name):
    fingers = 13
    phase = [random.uniform(-0.25, 0.25) for _ in range(fingers)]
    tall = [random.uniform(0.75, 1.25) for _ in range(fingers)]

    def finger(u):
        best = 0.0
        for i in range(fingers):
            c = (i + 0.5 + phase[i]) / fingers
            d = min(abs(u - c), 1 - abs(u - c)) * fingers
            best = max(best, tall[i] * max(0.0, 1 - (d / 0.42) ** 2) ** 1.5)
        return best

    def fn(u, v):
        a = u * TAU
        fz = finger(u)
        z = v * (0.55 + 0.95 * fz) * (1 + 0.08 * K.n1(u * 9, 3))
        r = 0.42 + 0.5 * v ** 1.25 + 0.12 * fz * v ** 2  # flares out, fingers lean out more
        r *= 1 + 0.04 * K.n1(u * 7 + v * 3, 5)
        return (r * math.cos(a), r * math.sin(a), z)

    wall = K.sheet(name + "_wall", fn, 156, 10, lambda u, v: 0.05 * (1 - 0.65 * v) + 0.012, closed_u=True,
                   col=lambda u, v: 1.0 - 0.45 * v)
    pairs = []
    for i in range(fingers):
        c = (i + 0.5 + phase[i]) / fingers
        a = c * TAU
        top = 0.55 + 0.95 * tall[i]
        r = 0.92 + 0.12 * tall[i]
        for j, (dz, dr, rad) in enumerate(((0.16, 0.06, 0.075), (0.34, 0.12, 0.05))):
            if j == 1 and random.random() < 0.45:
                continue
            pairs.append(drop_blob(name + "_d%d_%d" % (i, j), (math.cos(a) * (r + dr), math.sin(a) * (r + dr),
                                                             top + dz), rad))
    for i in range(6):  # loose drops round the crown
        a = random.uniform(0, TAU)
        rr = random.uniform(1.1, 1.35)
        pairs.append(drop_blob(name + "_l%d" % i, (math.cos(a) * rr, math.sin(a) * rr, random.uniform(0.6, 1.3)),
                               random.uniform(0.035, 0.06)))
    return K.join(name, [wall] + place(pairs))


def water_crest(name):
    # cross-section (back -> forward, up): the face rising steeply, over the crest, the lip curling down in front
    prof = [(-0.55, 0.0), (-0.38, 0.3), (-0.2, 0.66), (0.0, 0.95), (0.25, 1.06), (0.48, 0.98), (0.62, 0.76),
            (0.62, 0.52), (0.54, 0.36)]

    def profile(v):
        t = v * (len(prof) - 1)
        i = min(int(t), len(prof) - 2)
        f = t - i
        p0, p1 = prof[i], prof[i + 1]
        return (p0[0] + (p1[0] - p0[0]) * f, p0[1] + (p1[1] - p0[1]) * f)

    def fn(u, v):
        x = (u - 0.5) * 3.0
        end = K.sinpi(u) ** 0.5
        fwd, up = profile(v)
        lip = K.smoothstep(0.7, 1.0, v)
        teeth = lip * 0.16 * max(0.0, math.sin(u * TAU * 11 + 2.5 * K.n1(u * 6, 4))) ** 2
        lump = 0.035 * K.n1(u * 11 + v * 6, 7)
        trail = -0.5 * (2 * u - 1) ** 2  # the ends trail behind (a crescent seen from above)
        h = 1.2 * end * (1 + 0.12 * K.n1(u * 5, 3))
        return (x, -((fwd + teeth) * h + trail), (up + lump) * h)

    body = K.sheet(name + "_body", fn, 72, 16, lambda u, v: 0.07 * K.sinpi(u) ** 0.4 * (1 - 0.7 * v) + 0.012,
                   col=lambda u, v: 0.45 + 0.55 * K.smoothstep(0.45, 0.9, v))
    pairs = []
    for i in range(16):  # spray drops flying ahead of and above the lip
        u = random.uniform(0.12, 0.88)
        h = 1.2 * K.sinpi(u) ** 0.5
        x = (u - 0.5) * 3.0
        fwd = 0.6 + random.uniform(0.05, 0.4)
        z = random.uniform(0.85, 1.35) * h
        pairs.append(drop_blob(name + "_s%d" % i, (x, -(fwd * h - 0.5 * (2 * u - 1) ** 2), z),
                               random.uniform(0.035, 0.075)))
    return K.join(name, [body] + place(pairs))


def wave_ring(name):
    prof = [(-0.25, 0.0), (-0.12, 0.42), (0.05, 0.85), (0.25, 1.0), (0.42, 0.88), (0.5, 0.62), (0.46, 0.42)]

    def profile(v):
        t = v * (len(prof) - 1)
        i = min(int(t), len(prof) - 2)
        f = t - i
        p0, p1 = prof[i], prof[i + 1]
        return (p0[0] + (p1[0] - p0[0]) * f, p0[1] + (p1[1] - p0[1]) * f)

    def fn(u, v):
        a = u * TAU
        out, up = profile(v)
        lip = K.smoothstep(0.6, 1.0, v)
        teeth = lip * 0.08 * max(0.0, math.sin(u * TAU * 23 + 2 * K.n1(u * 9, 2))) ** 2
        h = 0.5 * (1 + 0.18 * K.n1(u * 8, 6))
        r = 0.82 + (out + teeth) * 0.45
        return (r * math.cos(a), r * math.sin(a), (up + 0.04 * K.n1(u * 17 + v * 4, 8)) * h)

    return K.sheet(name, fn, 160, 10, lambda u, v: 0.035 * (1 - 0.6 * v) + 0.01, closed_u=True,
                   col=lambda u, v: 0.45 + 0.55 * K.smoothstep(0.4, 0.9, v))


def water_rope(name):
    R = 0.24

    def center(u):
        return (0, 0, (u - 0.5) * 4.0)

    def radius(u, a):
        ridge = 0.2 * math.cos(3 * a * TAU - u * TAU * 3)  # three spiral ridges, whole turns over the length
        ripple = 0.08 * math.sin(u * TAU * 5 + a * TAU * 2) + 0.05 * math.sin(u * TAU * 9 - a * TAU)
        return R * (1 + ridge + ripple)

    return K.tube(name, center, radius, 80, 16, smooth=True,
                  col=lambda u, a: 0.6 + 0.4 * max(0.0, math.cos(3 * a * TAU - u * TAU * 3)))


def foam_ring(name):
    def fn(u, v):
        a = u * TAU
        rag = 0.1 * K.n1(u * 23, 11) + 0.05 * K.n1(u * 61, 12)
        r = 0.78 + (0.2 + rag * v) * v
        return (r * math.cos(a), r * math.sin(a), 0.0)

    def thick(u, v):
        bumps = 0.55 + 0.45 * abs(K.n1(u * 37 + v * 3, 13))
        return 0.07 * K.sinpi(v) ** 0.7 * bumps + 0.006

    return K.sheet(name, fn, 180, 5, thick, closed_u=True, col=lambda u, v: 0.7 + 0.3 * K.sinpi(v))


def puddle(name):
    lobes = [random.uniform(0, TAU) for _ in range(3)]

    def edge(u):
        a = u * TAU
        r = 0.78 + 0.1 * K.n1(u * 5, 21) + 0.04 * K.n1(u * 17, 22)
        for l in lobes:
            d = math.atan2(math.sin(a - l), math.cos(a - l))
            r += 0.18 * math.exp(-(d / 0.35) ** 2)
        return r

    def fn(u, v):
        a = u * TAU
        r = edge(u) * v
        return (r * math.cos(a), r * math.sin(a), 0.0)

    main = K.sheet(name + "_main", fn, 96, 6, lambda u, v: 0.04 * (1 - v ** 4) + 0.006, closed_u=True,
                   col=lambda u, v: 0.8)
    parts = [main]
    for i in range(6):
        a = random.uniform(0, TAU)
        rr = random.uniform(1.0, 1.25)
        s = random.uniform(0.05, 0.12)
        ob = K.ico(name + "_s%d" % i, 2, lambda d: 1.0, smooth=True, scale=(s, s * 1.3, 0.012))
        for vv in ob.data.vertices:
            vv.co += Vector((math.cos(a) * rr, math.sin(a) * rr, 0))
        parts.append(ob)
    return K.join(name, parts)


def droplet(name):
    def center(u):
        return (0, 0, -0.5 + 2.0 * u)

    def radius(u, a):
        z = -0.5 + 2.0 * u
        if z <= 0:
            return math.sqrt(max(0.0, 0.25 - z * z))
        return 0.5 * max(0.0, 1 - z / 1.5) ** 1.6

    return K.tube(name, center, radius, 28, 14, smooth=True, cap0=False, cap1=False,
                  col=lambda u, a: 1.0 - 0.3 * u)


def water_fan(name):
    parts = []
    mound = K.ico(name + "_mound", 3, lambda d: 1.0 + 0.1 * K.n1(d.x * 4 + d.y * 3, 31), smooth=True,
                  scale=(0.42, 0.42, 0.22))
    parts.append(mound)
    for i in range(17):
        az = random.uniform(0, TAU) if i >= 5 else i / 5 * TAU + 0.3
        el = math.radians(random.uniform(12, 78) if i >= 5 else random.uniform(8, 20))  # from +Z
        length = random.uniform(0.9, 1.7)
        d = Vector((math.sin(el) * math.cos(az), math.sin(el) * math.sin(az), math.cos(el)))
        sag = random.uniform(0.15, 0.35)

        def center(u, d=d, length=length, sag=sag):
            p = d * (u * length)
            return (p.x, p.y, p.z - sag * (u * length) ** 2 * 0.5)

        r0 = random.uniform(0.07, 0.1)

        def radius(u, a, r0=r0):
            return r0 * (1 - 0.7 * u) * (1 + 0.1 * math.sin(a * TAU * 3 + u * 9))

        parts.append(K.tube(name + "_j%d" % i, center, radius, 14, 8, smooth=True, col=lambda u, a: 1.0 - 0.5 * u))
        tip = Vector(center(1.0)) + d * 0.08
        ob, pos = drop_blob(name + "_t%d" % i, tuple(tip), r0 * 0.8)
        parts += place([(ob, pos)])
    return K.join(name, parts)


# ------------------------------------------------------------------------------------------------ main

def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "WaterCrown": water_crown("WaterCrown"),
        "WaterCrest": water_crest("WaterCrest"),
        "WaveRing": wave_ring("WaveRing"),
        "WaterRope": water_rope("WaterRope"),
        "FoamRing": foam_ring("FoamRing"),
        "Puddle": puddle("Puddle"),
        "Droplet": droplet("Droplet"),
        "WaterFan": water_fan("WaterFan"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
            "base_below_centre": round(size[2] / 2, 4),
        }
        print("[water] %-10s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[1], size[2]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitWater.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitWater.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    # preview sheet
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.75, 0.92, 1)
    names = sorted(objs)
    for i, name in enumerate(names):
        ob = objs[name]
        ob.data.materials.append(mat)
        ob.location = ((i % 4) * 4.0, 0, -(i // 4) * 3.6)
        ob.rotation_euler = (math.radians(-20), 0, math.radians(-30))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 17
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (6.0, -20, -1.8)
    cam.rotation_euler = (math.radians(88), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 860
    for i, name in enumerate(names):
        cu = bpy.data.curves.new("t_" + name, "FONT")
        cu.body = name
        cu.size = 0.35
        cu.align_x = "CENTER"
        t = bpy.data.objects.new("t_" + name, cu)
        scene.collection.objects.link(t)
        t.location = ((i % 4) * 4.0, -3, -(i // 4) * 3.6 - 1.5)
        t.rotation_euler = (math.radians(90), 0, 0)
    scene.render.filepath = os.path.join(K.RENDER_DIR, "water_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitWater.blend"))


if __name__ == "__main__":
    main()
