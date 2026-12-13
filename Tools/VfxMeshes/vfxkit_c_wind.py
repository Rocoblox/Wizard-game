"""Phase C wind meshes (Docs/VfxReference/PHASE_C_BRIEF.md), built with the helpers in vfxkit.py.

Wind is invisible: it reads through thin pale crescents and rings, compressed-air fronts and what it carries.
Exported alone as Assets/Export/VfxMeshes/VfxKitWindC.fbx (+ VfxKitWindC.json with the Roblox sizes and pivots).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_c_wind.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z). The importer turns meshes 180 degrees about Y
(Roblox X = -Blender x, Roblox Z = +Blender y).

Meshes:
  WindWisp      a grey "wind crescent" (the reels' smoky wind swooshes): a ribbon arc of 180 degrees lying flat,
                needle tips, widest in the middle, a smooth outer edge and a frayed, torn inner edge, two thin
                wisps peeling off inside it. Bulges forward (-Z). Pivot = the arc centre.
  WindBlades    three nested razor crescents (layered blades of compressed air), each a little behind and shorter
                than the one in front; lying flat, bulging forward. Pivot = the arc centre.
  TwisterFunnel three ribbons spiralling up a widening cone (2.5 turns), narrow at -Y, wide at +Y, plus two thin
                loose wisps round the top. A small tornado.
  AirRope       three thin strands twisted round each other along Y (4 turns), for a lasso of twisted air; stretch
                Y to lay pieces end to end.
  PressureCone  a thin open cone shell of compressed air (a shock cone) with flutes along it and a ragged rim,
                tip at +Y. Point its Y along the flight.
  Leaf          a small leaf with a folded midrib, a curl and a serrated edge, long along Z.
"""
import json
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau
PI = math.pi


def crescent_sheet(name, R, width, span, back=0.0, lift=0.0, fray=0.0, seed=0.0, nu=72, thick=0.018):
    """A flat crescent ribbon: centre line radius R round the Blender origin, bulging toward -Y.
    span = radians of arc, width = max band width (inward from the outer edge)."""

    def fn(u, v):
        a = (u - 0.5) * span
        w = width * K.sinpi(u) ** 0.75
        if fray > 0 and v > 0.55:  # the inner edge is torn into wisps
            w *= 1 + fray * (0.55 * K.n1(u * 27, seed) + 0.35 * K.n1(u * 61, seed + 3)) * (v - 0.55) / 0.45
        r = R - v * w
        z = lift + 0.04 * math.sin(u * TAU) * v  # a slight twist
        return (r * math.sin(a), -r * math.cos(a) + back, z)

    return K.sheet(name, fn, nu, 4, lambda u, v: thick * (0.4 + 0.6 * K.sinpi(u)),
                   col=lambda u, v: 1.0 - 0.45 * v)


def wind_wisp(name):
    parts = [
        crescent_sheet(name + "_main", 1.0, 0.3, PI, fray=1.1, seed=2, nu=90),
        crescent_sheet(name + "_w1", 0.74, 0.05, PI * 0.45, lift=0.02, nu=30, thick=0.012),
        crescent_sheet(name + "_w2", 0.66, 0.035, PI * 0.3, lift=-0.02, nu=24, thick=0.01),
    ]
    # rotate the inner wisps a little off centre so the shape is not symmetric
    for ob, rot in ((parts[1], 0.35), (parts[2], -0.5)):
        ob.rotation_euler = (0, 0, rot)
        bpy.context.view_layer.update()
        for o in bpy.context.selected_objects:
            o.select_set(False)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return K.join(name, parts)


def wind_blades(name):
    parts = []
    for i, (R, span, w) in enumerate(((1.0, PI * 0.85, 0.11), (0.86, PI * 0.72, 0.085), (0.72, PI * 0.6, 0.065))):
        parts.append(crescent_sheet(name + "_%d" % i, R, w, span, back=0.0, lift=-0.05 * i, nu=60, thick=0.02))
    return K.join(name, parts)


def twister_funnel(name, strands=3, turns=2.5, H=3.6):
    parts = []
    for s in range(strands):
        off = s / strands * TAU

        def fn(u, v, off=off):
            r = 0.16 + 0.9 * u ** 1.35
            ang = u * turns * TAU + off
            wid = 0.1 + 0.26 * u
            z = (u - 0.5) * H + (v - 0.5) * wid
            rr = r * (1 + 0.06 * K.n1(u * 9, off))
            return (math.cos(ang) * rr, math.sin(ang) * rr, z)

        parts.append(K.sheet(name + "_%d" % s, fn, 110, 2, lambda u, v: 0.016, smooth=True,
                             col=lambda u, v: 0.55 + 0.45 * K.sinpi(v)))
    for s in range(2):  # loose wisps round the top
        off = s * PI + 0.6

        def fw(u, v, off=off):
            r = 1.05 + 0.12 * u
            ang = off + u * PI * 0.9
            z = H * 0.28 + u * H * 0.18 + (v - 0.5) * 0.12 * K.sinpi(u)
            return (math.cos(ang) * r, math.sin(ang) * r, z)

        parts.append(K.sheet(name + "_w%d" % s, fw, 30, 1, lambda u, v: 0.012, smooth=True,
                             col=lambda u, v: 0.8))
    return K.join(name, parts)


def air_rope(name, strands=3, turns=4.0, L=4.0, R=0.16):
    parts = []
    for s in range(strands):
        off = s / strands * TAU

        def center(u, off=off):
            a = u * turns * TAU + off
            return (math.cos(a) * R, math.sin(a) * R, (u - 0.5) * L)

        parts.append(K.tube(name + "_%d" % s, center, lambda u, a: 0.04 * (0.8 + 0.2 * math.sin(u * TAU * 6)),
                            96, 6, smooth=True, col=lambda u, a: 0.85))
    return K.join(name, parts)


def pressure_cone(name, L=1.6, R=1.0):
    def fn(u, v):
        a = u * TAU
        r = R * (1 - v) ** 0.85 + 0.02
        r *= 1 + 0.035 * math.cos(a * 14) * (1 - v)
        z = (v - 0.5) * L
        if v < 0.05:
            z += 0.07 * K.n1(a * 3, 5)  # a ragged rim
        return (math.cos(a) * r, math.sin(a) * r, z)

    return K.sheet(name, fn, 56, 8, lambda u, v: 0.02, closed_u=True, smooth=True,
                   col=lambda u, v: 0.5 + 0.5 * v)


def leaf(name):
    def fn(u, v):
        x = (v - 0.5) * 2
        hw = 0.17 * K.sinpi(u) ** 0.8 * (1 - 0.25 * u)
        hw *= 1 + 0.08 * math.sin(u * TAU * 7)  # serrated edge
        y = (u - 0.5) * 0.7
        z = 0.06 * abs(x) + 0.1 * u * u  # folded midrib and a curl at the tip
        return (x * hw, y, z)

    return K.sheet(name, fn, 16, 6, lambda u, v: 0.012, col=lambda u, v: 0.7 + 0.3 * (1 - abs(v - 0.5) * 2))


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "WindWisp": wind_wisp("WindWisp"),
        "WindBlades": wind_blades("WindBlades"),
        "TwisterFunnel": twister_funnel("TwisterFunnel"),
        "AirRope": air_rope("AirRope"),
        "PressureCone": pressure_cone("PressureCone"),
        "Leaf": leaf("Leaf"),
    }
    pivots = {"WindWisp", "WindBlades"}  # arc centre (the Blender origin before centring)
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        entry = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        if name in pivots:
            # the old origin relative to the new centre, in Roblox axes (X = -x, Y = z, Z = y)
            entry["pivot"] = [round(c.x, 4), round(-c.z, 4), round(-c.y, 4)]
        report["meshes"][name] = entry
        print("[windC] %-13s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitWindC.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitWindC.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.75, 0.82, 0.85, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 3.2, 0, 0)
        ob.rotation_euler = (math.radians(-35), 0, math.radians(-20))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 20
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (8.0, -20, 0.6)
    cam.rotation_euler = (math.radians(88), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 500
    scene.render.filepath = os.path.join(K.RENDER_DIR, "windC_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitWindC.blend"))


if __name__ == "__main__":
    main()
