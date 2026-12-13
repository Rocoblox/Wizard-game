"""Fire meshes for the Phase C roll-out (Docs/VfxReference/PHASE_C_BRIEF.md, 2026-12-10): the thin, sharp fire
shapes the portfolio reels use under their particles, plus the Blaze Orb's crust fragments.

Built from vfxkit.py's helpers (Builder, sheet, tube, join, centre). Exported alone so the upload doesn't touch the
rest of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_c_fire.py
Output: Assets/Export/VfxMeshes/VfxKitFireC.fbx + VfxKitFireC.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitFireC.blend, Assets/Blender/VfxMeshes/Renders/fire_c_meshes.png.

Axes: Blender +Z = Roblox +Y (up); the importer turns the mesh 180 degrees about Y (Roblox X = -Blender x,
Roblox Z = +Blender y). Every mesh is centred on its bounding box.

Meshes:
  FlameBlade   one thin, sharp flame tongue standing up (+Y): a wide root, an S-bend, a needle tip, two small
               licks splitting off its sides; flat in the Roblox XY plane (thin along Z), lens cross-section.
               ~1.1 x 2.0 x 0.05. Base = -Y/2. Drawn Neon, see-through, many at once (crowns, curtains, cones).
  FlameCrown   a ring of 14 blades round a circle of radius 1 (hole along Y), leaning outward, uneven heights,
               on a thin base band. ~2.9 x 1.7 x 2.9. Base = -Y/2. The Flame Ring / Blaze Orb burst crown.
  FireLash     the crack of a fire whip: a smooth cord curling round into a hook, thick at the root and thin at
               the tip, with flame licks streaming off the outside of the curl; lying flat (thin along Roblox Y).
               ~3.3 x 0.25 x 3.1.
  CrustPlate   a curved fragment of a lava crust (a patch of a sphere of radius 1) with a broken jagged outline
               and a thick edge; ~1.2 x 0.4 x 1.1. The Blaze Orb's crust breaking off on impact.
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
rng = random.Random(5150)


def rr(a, b):
    return a + (b - a) * rng.random()


def sinpi(u):
    return max(0.0, math.sin(math.pi * u))


# ---------------------------------------------------------------------------------------------- flame shapes

def blade_sheet(name, height, width, bend, lean=(0.0, 0.0), base=(0.0, 0.0, 0.0), phase=0.0, nu=22, nv=5,
                thick=0.05, turn=0.0):
    """One flame tongue as a thin sheet: u from root (0) to needle tip (1), v across.
    bend: sideways S-bend amplitude; lean: (x, y) offset of the tip; turn: rotation about Z (radians)."""
    bx, by, bz = base
    ct, st = math.cos(turn), math.sin(turn)

    def width_at(u):
        # wide root that pinches a little, widest at ~0.2, then a long taper to a needle
        return width * (0.75 + 0.25 * math.sin(min(u / 0.2, 1) * math.pi / 2)) * (1 - u) ** 1.15

    def fn(u, v):
        xc = bend * math.sin(u * math.pi * 1.3 + phase) * u + lean[0] * u * u
        yc = lean[1] * u * u
        w = width_at(u)
        lx = xc + (v - 0.5) * w
        ly = yc
        # rotate about Z, then place
        x = lx * ct - ly * st
        y = lx * st + ly * ct
        return (bx + x, by + y, bz + u * height)

    def th(u, v):
        return thick * (0.35 + 0.65 * sinpi(v)) * (1 - 0.85 * u)

    def col(u, v):
        return 1.0 - 0.35 * abs(v - 0.5) * 2

    return K.sheet(name, fn, nu, nv, th, smooth=True, col=col)


def flame_blade(name):
    parts = [blade_sheet(name + "_main", 2.0, 0.55, 0.16, lean=(0.05, 0))]
    # two small licks splitting off the sides, curling up
    parts.append(blade_sheet(name + "_l1", 0.9, 0.22, 0.08, lean=(-0.35, 0), base=(-0.1, 0, 0.35), phase=1.1))
    parts.append(blade_sheet(name + "_l2", 0.7, 0.18, 0.06, lean=(0.32, 0), base=(0.12, 0, 0.6), phase=2.3))
    return K.join(name, parts)


def flame_crown(name, count=14, radius=1.0):
    parts = []
    for i in range(count):
        a = i / count * TAU + rr(-0.08, 0.08)
        h = rr(0.8, 1.6) * (1.0 if i % 2 == 0 else 0.7)
        out = Vector((math.cos(a), math.sin(a), 0))
        # the blade's flat face points outward: turn so its width runs along the ring tangent
        turn = a + math.pi / 2
        lean = 0.35 * h  # leans outward as it rises
        bx, by = out.x * radius, out.y * radius
        b = blade_sheet("%s_b%d" % (name, i), h, rr(0.32, 0.45), rr(0.05, 0.1), lean=(0, -lean),
                        base=(bx, by, 0), phase=rr(0, 3), turn=turn, nu=12, nv=4, thick=0.05)
        parts.append(b)
    # a thin base band holding the ring together
    def center(u):
        return (math.cos(u * TAU) * radius, math.sin(u * TAU) * radius, 0.02)

    def rad(u, _a):
        return 0.035

    parts.append(K.tube(name + "_band", center, rad, 48, 5, smooth=True, cap0=False, cap1=False))
    return K.join(name, parts)


def fire_lash(name):
    """A smooth whip cord curling into a hook (Blender XY plane = Roblox XZ), flame licks off the outside."""
    n = 60

    def center(u):
        ang = u * TAU * 0.82
        r = 1.6 * (1 - 0.6 * u)
        wob = 0.05 * math.sin(u * 19)
        return (math.cos(ang) * (r + wob), math.sin(ang) * (r + wob), 0.03 * math.sin(u * 7))

    def rad(u, _a):
        return 0.1 * (1 - u) ** 0.8 + 0.012

    def col(u, _a):
        return 1.0 - 0.3 * u

    parts = [K.tube(name + "_cord", center, rad, n, 8, smooth=True, col=col)]
    # flame licks streaming outward/backward off the outside of the curl, lying in the plane
    for k in range(9):
        u = 0.06 + k * 0.1
        c = Vector(center(u))
        c2 = Vector(center(min(1, u + 0.01)))
        tang = (c2 - c).normalized()
        out = Vector((c.x, c.y, 0)).normalized()
        dirv = (out * 0.75 - tang * 0.65).normalized()  # swept back along the curl
        h = 1.05 * (1 - u * 0.55) * rr(0.8, 1.2)
        # a blade along dirv lying in the XY plane: build it standing (Z) then map Z -> dirv, X -> tangent
        b = blade_sheet("%s_lick%d" % (name, k), h, 0.26 * (1 - u * 0.5), 0.07, phase=rr(0, 3), nu=12, nv=3,
                        thick=0.04)
        me = b.data
        side = Vector((0, 0, 1)).cross(dirv).normalized()
        for v in me.vertices:
            p = v.co.copy()
            v.co = c + side * p.x + Vector((0, 0, 1)) * p.y + dirv * p.z
        parts.append(b)
    return K.join(name, parts)


def crust_plate(name, nu=10, nv=10):
    """A curved crust fragment: a patch of a sphere (radius 1), broken outline, thick edge."""
    du, dv = 0.62, 0.55  # angular half-extents (radians)
    seeds = [rr(0, 10) for _ in range(4)]

    def jag(x, s):
        return 1 + 0.18 * K.n1(x * 3.1, s) + 0.08 * K.n1(x * 9.3, s + 2)

    def fn(u, v):
        # squash the square patch's edges with noise so the outline is broken, not straight
        uu = (u - 0.5) * 2
        vv = (v - 0.5) * 2
        eu = jag(v, seeds[0] if uu > 0 else seeds[1])
        ev = jag(u, seeds[2] if vv > 0 else seeds[3])
        a = uu * du * eu
        b = vv * dv * ev
        d = Vector((math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)))
        bump = 1 + 0.03 * K.n1(u * 6 + v * 4, 7)
        return tuple(d * bump)

    def th(u, v):
        edge = min(u, 1 - u, v, 1 - v)
        return 0.16 + 0.05 * (1 - min(edge * 6, 1))

    def col(u, v):
        edge = min(u, 1 - u, v, 1 - v)
        return 0.55 + 0.45 * min(edge * 5, 1)

    return K.sheet(name, fn, nu, nv, th, smooth=False, col=col)


# ---------------------------------------------------------------------------------------------- output

def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 4.0, 0, 0)
        objs[nm].rotation_euler = (math.radians(-60 if nm in ('FireLash', 'CrustPlate') else -20), 0, math.radians(15))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (1.0, 0.6, 0.25, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 4.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 2.0, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.resolution_x = 1400
    scene.render.resolution_y = 450
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "FlameBlade": flame_blade("FlameBlade"),
        "FlameCrown": flame_crown("FlameCrown"),
        "FireLash": fire_lash("FireLash"),
        "CrustPlate": crust_plate("CrustPlate"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[fire_c] %-11s tris %5d  roblox size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitFireC.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitFireC.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitFireC.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "fire_c_meshes.png"))


if __name__ == "__main__":
    main()
