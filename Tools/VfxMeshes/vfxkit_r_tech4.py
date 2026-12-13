"""Rare Techniques, group 4 (Docs/VfxReference/PHASE_E_BRIEF.md "Wave 2", 2026-12-10): the Arcane meshes for
Rolling Orb, Cage, Pin, Bulldozer, Sky Lift, Bomber Run and Grapple (Wizard Combo Spells section 5, rows 22-28).

Built from vfxkit.py's helpers (Builder, tube, join, centre). Exported alone so the upload doesn't touch the rest.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_tech4.py
Output: Assets/Export/VfxMeshes/VfxKitRTech4.fbx + VfxKitRTech4.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitRTech4.blend, Assets/Blender/VfxMeshes/Renders/r_tech4_meshes.png.

Axes: Blender +Z = Roblox +Y (up); Roblox X = -Blender x, Roblox Z = +Blender y. Every mesh is centred on its
bounding box. Arcane reads as crisp geometry: thin rods, rings and facets, drawn Neon in the game (a white copy
inside a cyan one).

Meshes:
  RollerShell  Rolling Orb: a lattice globe (radius 1) of thin rods: 5 rings round the roll axis (Roblox X), 4 great
               circles through it, and a thicker equator band with 16 small studs, so it reads as ROLLING.
  CageBars     Cage: one side of the cage, 2 wide x 2 tall: 7 hexagonal bars with pointed feet (they stab into the
               ground when the cage lands), a top and a bottom cross bar, small diamonds on the top bar.
               Base (the bar points) at -Y.
  PlowBlade    Bulldozer: a curved plough blade 2 wide x ~1.2 tall, concave toward Roblox -Z (forward), 5 ribs on
               its back, a toothed cutting edge at the bottom. Faceted (flat shaded).
  GrappleClaw  Grapple: a grappling hook: a short hex shaft with a ring eye at +Y and four barbed prongs that curl
               back up from the -Y end (the end that bites in), like HookHead's convention.
  LiftTalon    Sky Lift: a big three-talon crane claw hanging from a knuckle ring at +Y; the talons bow out and
               curl inward under it (-Y), each with a thorn.
  Bomblet      Bomber Run: a stubby faceted crystal bomb, nose at -Y, four thin fins round its tail (+Y).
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
rng = random.Random(4428)


def const(r):
    return lambda u, a: r


def circle(c, axis_a, axis_b, r):
    """A circle centre c in the plane of the two unit vectors axis_a, axis_b."""
    c, axis_a, axis_b = Vector(c), Vector(axis_a), Vector(axis_b)
    return lambda u: c + (axis_a * math.cos(u * TAU) + axis_b * math.sin(u * TAU)) * r


def ring(name, c, a, b, r, rod, nu=48, nr=5):
    return K.tube(name, circle(c, a, b, r), const(rod), nu, nr, smooth=False, cap0=False, cap1=False)


def rod(name, p0, p1, r, nr=6, taper1=1.0):
    p0, p1 = Vector(p0), Vector(p1)
    return K.tube(name, lambda u: p0.lerp(p1, u), lambda u, a: r * (1 + (taper1 - 1) * u), 1, nr, smooth=False)


# ---------------------------------------------------------------------------------------------- RollerShell

def roller_shell():
    parts = []
    X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
    for x in (-0.78, -0.42, 0.42, 0.78):  # latitude rings round the roll axis
        r = math.sqrt(1 - x * x)
        parts.append(ring("rs_lat", (x, 0, 0), Y, Z, r, 0.03, nu=40, nr=4))
    parts.append(ring("rs_eq", (0, 0, 0), Y, Z, 1.0, 0.07, nu=64, nr=6))  # the equator band
    for k in range(4):  # great circles through the roll axis
        ang = k / 4 * math.pi + 0.2
        d = Y * math.cos(ang) + Z * math.sin(ang)
        parts.append(ring("rs_lon", (0, 0, 0), X, d, 0.985, 0.028, nu=48, nr=4))
    for k in range(16):  # studs on the equator
        ang = k / 16 * TAU
        d = Y * math.cos(ang) + Z * math.sin(ang)
        parts.append(rod("rs_stud", d * 1.0, d * 1.12, 0.06, nr=4, taper1=0.3))
    return K.join("RollerShell", parts)


# ---------------------------------------------------------------------------------------------- CageBars

def cage_bars():
    parts = []
    n = 7
    for i in range(n):
        x = -0.9 + 1.8 * i / (n - 1)
        top = 1.0 + 0.04 * rng.uniform(-1, 1)
        parts.append(rod("cb_bar", (x, 0, -0.78), (x, 0, top), 0.055, nr=6))
        # the pointed foot that stabs into the ground
        parts.append(rod("cb_foot", (x, 0, -0.78), (x, 0, -1.0), 0.055, nr=6, taper1=0.05))
    for z, r in ((0.92, 0.06), (-0.62, 0.045)):  # cross bars
        parts.append(rod("cb_cross", (-1.0, 0, z), (1.0, 0, z), r, nr=6))
    for i in range(n - 1):  # small diamonds between the bars on the top bar
        x = -0.75 + 1.5 * i / (n - 2)
        b = K.Builder()
        c = Vector((x, 0, 0.92))
        pts = [c + Vector((0.09, 0, 0)), c + Vector((0, 0, 0.13)), c + Vector((-0.09, 0, 0)), c + Vector((0, 0, -0.13))]
        f = [b.v(p + Vector((0, 0.05, 0))) for p in pts]
        k = [b.v(p - Vector((0, 0.05, 0))) for p in pts]
        b.f(f)
        b.f(k[::-1])
        for j in range(4):
            j2 = (j + 1) % 4
            b.f([k[j], k[j2], f[j2], f[j]])
        parts.append(b.build("cb_dia"))
    return K.join("CageBars", parts)


# ---------------------------------------------------------------------------------------------- PlowBlade

def plow_blade():
    # concave toward Blender -y (= Roblox forward -Z after the importer turn: Roblox Z = +Blender y)
    b = K.Builder()
    nu, nv = 20, 8
    thick = 0.07
    front, back = [], []
    for i in range(nu + 1):
        u = i / nu
        x = -1 + 2 * u
        rowf, rowb = [], []
        for j in range(nv + 1):
            v = j / nv
            z = -0.6 + 1.2 * v
            # curved like a plough: the bottom pushes forward, the top curls forward again
            y = 0.35 * (v - 0.45) ** 2 * 2.2 - 0.1 * x * x
            jag = 0.0
            if j == 0:  # the toothed cutting edge
                jag = -0.08 if i % 2 == 0 else 0.03
            p = Vector((x, y, z + jag))
            rowf.append(b.v(p - Vector((0, thick, 0))))
            rowb.append(b.v(p + Vector((0, thick, 0))))
        front.append(rowf)
        back.append(rowb)
    for i in range(nu):
        for j in range(nv):
            b.f([front[i][j], front[i + 1][j], front[i + 1][j + 1], front[i][j + 1]],
                cols=[1.0, 1.0, 0.9, 0.9])
            b.f([back[i][j + 1], back[i + 1][j + 1], back[i + 1][j], back[i][j]], cols=[0.6] * 4)
    for i in range(nu):  # top and bottom rims
        b.f([front[i][nv], front[i + 1][nv], back[i + 1][nv], back[i][nv]])
        b.f([back[i][0], back[i + 1][0], front[i + 1][0], front[i][0]])
    for j in range(nv):  # side rims
        b.f([front[0][j + 1], back[0][j + 1], back[0][j], front[0][j]])
        b.f([front[nu][j], back[nu][j], back[nu][j + 1], front[nu][j + 1]])
    blade = b.build("pb_blade", smooth=False)
    parts = [blade]
    for x in (-0.8, -0.4, 0.0, 0.4, 0.8):  # ribs on the back
        y0 = 0.35 * (0.0 - 0.45) ** 2 * 2.2 - 0.1 * x * x
        parts.append(rod("pb_rib", (x, y0 + 0.08, -0.55), (x, 0.18 - 0.1 * x * x, 0.45), 0.05, nr=4))
    return K.join("PlowBlade", parts)


# ---------------------------------------------------------------------------------------------- GrappleClaw

def grapple_claw():
    parts = [rod("gc_shaft", (0, 0, -0.55), (0, 0, 0.6), 0.09, nr=6)]
    parts.append(ring("gc_eye", (0, 0, 0.82), Vector((1, 0, 0)), Vector((0, 0, 1)), 0.2, 0.045, nu=24, nr=5))
    parts.append(ring("gc_collar", (0, 0, -0.45), Vector((1, 0, 0)), Vector((0, 1, 0)), 0.13, 0.04, nu=16, nr=4))
    for k in range(4):
        ang = k / 4 * TAU + math.pi / 4
        out = Vector((math.cos(ang), math.sin(ang), 0))

        def center(u, out=out):
            # out from the base, curling back up to a point
            a = u * math.pi * 0.85
            return Vector((0, 0, -0.55)) + out * (0.55 * math.sin(a)) + Vector((0, 0, -0.35 * math.sin(a * 0.9) + 0.6 * (1 - math.cos(a)) * 0.5))

        parts.append(K.tube("gc_prong", center, lambda u, a: 0.075 * (1 - u) + 0.008, 14, 5, smooth=False))
        tip = center(1.0)
        parts.append(rod("gc_barb", tip - out * 0.02, tip - out * 0.2 - Vector((0, 0, 0.12)), 0.035, nr=4, taper1=0.1))
    return K.join("GrappleClaw", parts)


# ---------------------------------------------------------------------------------------------- LiftTalon

def lift_talon():
    parts = [ring("lt_knuckle", (0, 0, 0.9), Vector((1, 0, 0)), Vector((0, 1, 0)), 0.32, 0.08, nu=32, nr=6)]
    parts.append(ring("lt_eye", (0, 0, 1.25), Vector((1, 0, 0)), Vector((0, 0, 1)), 0.18, 0.05, nu=24, nr=5))
    for k in range(3):
        ang = k / 3 * TAU
        out = Vector((math.cos(ang), math.sin(ang), 0))

        def center(u, out=out):
            # down and out, then curling in under the knuckle
            a = u * math.pi * 1.05
            return Vector((0, 0, 0.9)) + out * (0.32 + 0.75 * math.sin(a)) + Vector((0, 0, -1.9 * u + 0.35 * u * u))

        parts.append(K.tube("lt_talon", center, lambda u, a: 0.13 * (1 - u) ** 0.8 + 0.01, 20, 6, smooth=False))
        mid = center(0.45)
        parts.append(rod("lt_thorn", mid, mid + out * 0.3 + Vector((0, 0, 0.18)), 0.05, nr=4, taper1=0.05))
    return K.join("LiftTalon", parts)


# ---------------------------------------------------------------------------------------------- Bomblet

def bomblet():
    def radius(u, a):
        # nose at u=0 (-Z), widest at 0.45, tapering to the tail
        prof = math.sin(min(1.0, u * 1.6) * math.pi * 0.5) * (1 - 0.45 * max(0.0, u - 0.6) / 0.4)
        return 0.45 * max(prof, 0.02)

    body = K.tube("bm_body", lambda u: Vector((0, 0, -1 + 1.6 * u)), radius, 10, 6, smooth=False)
    parts = [body]
    for k in range(4):
        ang = k / 4 * TAU
        out = Vector((math.cos(ang), math.sin(ang), 0))
        b = K.Builder()
        side = Vector((-out.y, out.x, 0)) * 0.02
        pts = [out * 0.2 + Vector((0, 0, 0.2)), out * 0.55 + Vector((0, 0, 0.55)), out * 0.5 + Vector((0, 0, 0.95)),
               out * 0.15 + Vector((0, 0, 0.75))]
        f = [b.v(p + side) for p in pts]
        k2 = [b.v(p - side) for p in pts]
        b.f(f)
        b.f(k2[::-1])
        for j in range(4):
            j2 = (j + 1) % 4
            b.f([k2[j], k2[j2], f[j2], f[j]])
        parts.append(b.build("bm_fin"))
    return K.join("Bomblet", parts)


def render(objs, path):
    scene = bpy.context.scene
    mat = bpy.data.materials.new("sheet")
    x = 0.0
    for ob in objs.values():
        ob.location = (x, 0, 0)
        ob.rotation_euler = (math.radians(15), 0, math.radians(25))
        ob.data.materials.append(mat)
        x += 3.5
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = x + 0.5
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = ((x - 3.5) / 2, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 2100
    scene.render.resolution_y = 450
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "RollerShell": roller_shell(),
        "CageBars": cage_bars(),
        "PlowBlade": plow_blade(),
        "GrappleClaw": grapple_claw(),
        "LiftTalon": lift_talon(),
        "Bomblet": bomblet(),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _ = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[r_tech4] %-12s tris %5d  roblox size %.3f x %.3f x %.3f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitRTech4.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitRTech4.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitRTech4.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "r_tech4_meshes.png"))


if __name__ == "__main__":
    main()
