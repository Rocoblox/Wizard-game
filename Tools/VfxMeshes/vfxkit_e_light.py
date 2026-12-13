"""Phase E light meshes (Docs/VfxReference/PHASE_E_BRIEF.md): the Light row (Light Arrow, Radiant Slam, Sunray,
Star Orb, Light Barrier, Starfall, Light Tether, Blink) and the Heal look. Built with the helpers in vfxkit.py.

Light reads as thin, sharp, radiant shapes: needle rays, slim arcs, fans of god-ray blades. All drawn Neon
(a white core copy inside a gold rim copy) by the game.
Exported alone as Assets/Export/VfxMeshes/VfxKitLightE.fbx (+ VfxKitLightE.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_e_light.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z). The importer turns meshes 180 degrees about Y
(Roblox X = -Blender x, Roblox Z = +Blender y).

Meshes (Roblox axes):
  LightBow      a slim recurve bow of light standing upright (height along Y, 2 tall), the belly bulging
                toward -Z (forward), the tips curling back toward +Z, thick at the grip and needle-thin at the tips.
                Light Arrow's conjured bow.
  SunSigil      a flat radiant sun etching for the ground (lies in XZ, thin along Y), radius 1: a thin inner ring,
                a thin outer ring, 32 tapered rays of three lengths between and past them, small dots between the
                long rays. No stars, crosses or pentagrams (kids' game). Radiant Slam's burnt-in mark, Starfall's
                telegraph.
  StarCorona    a 3D corona of 46 needle rays of mixed lengths (0.35-1) out of a small faceted core in every
                direction, radius 1. Star Orb's star, Starfall's falling stars.
  LightCurtain  a row of 13 vertical tapered god-ray blades of mixed width and height across X (2 wide, up to 2
                tall, thin along Z), wide at the bottom and needle-thin at the top, base at -Y/2. Light Barrier's
                body, the Sunray's shafts.
  HaloRing      a thin flat ring (radius 1, band 0.05) with 24 short tapered spokes pointing outward, lying in XZ.
                Light Tether's loop, the Heal halo, Blink's arrival ripple.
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


def blade(b, p0, d, s, length, width, h, col0=1.0, col1=0.4):
    """One flat tapered blade from p0 along d (unit), widest near its root, sideways s (unit), half thickness h
    along d x s. A closed solid (top, bottom, walls)."""
    n = d.cross(s).normalized()
    prof = [(p0, 0.0, col0), (p0 + d * length * 0.15 + s * width, 0.15, col0 * 0.95), (p0 + d * length, 1.0, col1),
            (p0 + d * length * 0.15 - s * width, 0.15, col0 * 0.95)]
    top = [b.v(q + n * h * (1 - t * 0.9)) for q, t, _ in prof]
    bot = [b.v(q - n * h * (1 - t * 0.9)) for q, t, _ in prof]
    uvs = [(t, 0.5) for _, t, _ in prof]
    cols = [c for _, _, c in prof]
    b.f(top, uvs, cols)
    b.f(bot[::-1], uvs[::-1], cols[::-1])
    for i in range(4):
        i2 = (i + 1) % 4
        b.f([top[i], bot[i], bot[i2], top[i2]], [uvs[i], uvs[i], uvs[i2], uvs[i2]],
            [cols[i], cols[i], cols[i2], cols[i2]])


def flat_ring(b, r, w, h, n=96, col=1.0):
    """A flat annulus box in the Blender XY plane: radius r, width w, half height h."""
    o, inn = [], []
    for k in range(n):
        a = k / n * TAU
        dx, dy = math.cos(a), math.sin(a)
        for rad, lst in ((r + w / 2, o), (r - w / 2, inn)):
            lst.append((b.v((dx * rad, dy * rad, h)), b.v((dx * rad, dy * rad, -h))))
    for k in range(n):
        k2 = (k + 1) % n
        u0, u1 = k / n, (k + 1) / n
        b.f([inn[k][0], o[k][0], o[k2][0], inn[k2][0]], [(u0, 0), (u0, 1), (u1, 1), (u1, 0)], [col] * 4)
        b.f([inn[k2][1], o[k2][1], o[k][1], inn[k][1]], [(u1, 0), (u1, 1), (u0, 1), (u0, 0)], [col] * 4)
        b.f([o[k][0], o[k][1], o[k2][1], o[k2][0]], [(u0, 1)] * 4, [col] * 4)
        b.f([inn[k2][0], inn[k2][1], inn[k][1], inn[k][0]], [(u0, 0)] * 4, [col] * 4)


# ===== LightBow =====

def light_bow(name):
    def center(u):
        s = 2 * u - 1  # -1 bottom tip .. 1 top tip
        z = s * 1.0
        belly = -0.32 * (1 - s * s)  # bulges toward Blender -y = Roblox forward
        recurve = 0.16 * K.smoothstep(0.72, 1.0, abs(s)) ** 1.5  # the tips curl back
        return (0.0, belly + recurve, z)

    def radius(u, _a):
        s = abs(2 * u - 1)
        grip = 1.0 - K.smoothstep(0.0, 0.18, s) * 0.35
        return max(0.008, 0.055 * grip * (1 - s ** 2.2) + 0.006)

    bow = K.tube(name, center, radius, 80, 8, smooth=True)
    # a small leaf-shaped arrow rest at the grip
    b = K.Builder()
    blade(b, Vector((0, -0.31, 0.02)), Vector((0, -1, 0)), Vector((0, 0, 1)), 0.18, 0.05, 0.02)
    rest = b.build(name + "_rest", smooth=False)
    return K.join(name, [bow, rest])


# ===== SunSigil =====

def sun_sigil(name, seed=81):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.012
    flat_ring(b, 0.22, 0.03, h, 64)
    flat_ring(b, 0.62, 0.022, h, 96)
    count = 32
    for k in range(count):
        ang = k / count * TAU + rng.uniform(-0.015, 0.015)
        d = Vector((math.cos(ang), math.sin(ang), 0))
        s = Vector((-d.y, d.x, 0))
        if k % 4 == 0:
            r0, length, width = 0.26, 0.74, 0.035
        elif k % 2 == 0:
            r0, length, width = 0.27, 0.5, 0.026
        else:
            r0, length, width = 0.3, 0.3 + rng.uniform(0, 0.06), 0.018
        blade(b, d * r0, d, s, length, width, h, 1.0, 0.45)
        if k % 4 == 2:  # small dots on the outer ring between the long rays
            c = d * 0.72
            dots = [b.v(c + Vector((math.cos(a) * 0.02, math.sin(a) * 0.02, z))) for z in (h, -h)
                    for a in (0, TAU / 3, 2 * TAU / 3)]
            b.f(dots[0:3])
            b.f(dots[3:6][::-1])
            for i in range(3):
                i2 = (i + 1) % 3
                b.f([dots[i], dots[i + 3], dots[i2 + 3], dots[i2]])
    return b.build(name, smooth=False)


# ===== StarCorona =====

def star_corona(name, seed=83, count=46):
    rng = random.Random(seed)
    core = K.ico(name + "_core", 1, lambda d: 0.16 * (1 + 0.15 * K.n1(d.x * 3 + d.y * 5, 3)), smooth=False)
    b = K.Builder()
    golden = math.pi * (3 - math.sqrt(5))
    for k in range(count):
        y = 1 - (k + 0.5) / count * 2
        rr = math.sqrt(max(0.0, 1 - y * y))
        th = golden * k
        d = Vector((math.cos(th) * rr, math.sin(th) * rr, y))
        d = (d + Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12)))).normalized()
        length = 1.0 if k % 5 == 0 else rng.uniform(0.35, 0.75)
        s = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
        width = 0.045 if k % 5 == 0 else rng.uniform(0.02, 0.035)
        # a needle: two crossed blades so it reads from every side
        blade(b, d * 0.08, d, s, length - 0.08, width, 0.01, 1.0, 0.3)
        blade(b, d * 0.08, d, d.cross(s).normalized(), (length - 0.08) * 0.9, width * 0.7, 0.01, 1.0, 0.3)
    rays = b.build(name + "_rays", smooth=False)
    return K.join(name, [rays, core])


# ===== LightCurtain =====

def light_curtain(name, seed=85, count=13):
    rng = random.Random(seed)
    b = K.Builder()
    for k in range(count):
        x = -1.0 + (k + 0.5) / count * 2 + rng.uniform(-0.04, 0.04)
        height = rng.uniform(1.2, 2.0) if k % 3 else 2.0
        width = rng.uniform(0.04, 0.09)
        y = rng.uniform(-0.03, 0.03)
        blade(b, Vector((x, y, -1.0)), Vector((0, 0, 1)), Vector((1, 0, 0)), height, width, 0.008, 1.0, 0.25)
    # the bright foot line they stand on
    pts = [b.v((sx * 1.02, sy * 0.025, -1.0 + sz * 0.02)) for sz in (0, 1) for sy in (-1, 1) for sx in (-1, 1)]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        b.f([pts[i] for i in f])
    return b.build(name, smooth=False)


# ===== HaloRing =====

def halo_ring(name, seed=87, spokes=24):
    rng = random.Random(seed)
    b = K.Builder()
    h = 0.012
    flat_ring(b, 1.0, 0.05, h, 128)
    for k in range(spokes):
        ang = k / spokes * TAU + rng.uniform(-0.03, 0.03)
        d = Vector((math.cos(ang), math.sin(ang), 0))
        s = Vector((-d.y, d.x, 0))
        length = 0.22 if k % 2 == 0 else rng.uniform(0.08, 0.14)
        blade(b, d * 1.0, d, s, length, 0.025, h, 1.0, 0.4)
    return b.build(name, smooth=False)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "LightBow": light_bow("LightBow"),
        "SunSigil": sun_sigil("SunSigil"),
        "StarCorona": star_corona("StarCorona"),
        "LightCurtain": light_curtain("LightCurtain"),
        "HaloRing": halo_ring("HaloRing"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[lightE] %-13s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitLightE.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitLightE.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (1.0, 0.86, 0.5, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 3.0, 0, 0)
        flat = name in ("SunSigil", "HaloRing")
        ob.rotation_euler = (math.radians(60 if flat else 0), 0, math.radians(-25 if not flat else 0))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 15
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (6.0, -20, 0.0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 520
    scene.render.filepath = os.path.join(K.RENDER_DIR, "lightE_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitLightE.blend"))


if __name__ == "__main__":
    main()
