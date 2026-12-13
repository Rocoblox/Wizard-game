"""Extra kit meshes for the Dashes (Wave Ride, Gale Dash), built with the helpers in vfxkit.py.

Exported alone as Assets/Export/VfxMeshes/VfxKitDash2.fbx (+ VfxKitDash2.json with the Roblox sizes) so the upload
doesn't replace the rest of the kit. Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_dash2.py

Meshes (Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z, LookVector); centred on the bounding box):
  SurfWave  a curling breaking wave ~3 wide: low at the back, the face rising and the lip curling forward and
            down over the front (a barrel), ragged foamy teeth along the lip, the ends lower and trailing back.
            Open at the back, so a rider can stand in it.
  GustRing  a vortex ring of air: three thin ribbons wound round a torus (a smoke-ring of wind), lying flat in
            the XY plane of Blender (its hole faces Roblox forward/back once exported).
"""
import json
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau


def surf_wave(name):
    # cross-section (back -> forward, up) from the foot at the back, up the face, over the crest, curling down
    prof = [(-0.9, 0.0), (-0.55, 0.25), (-0.25, 0.62), (0.05, 0.92), (0.38, 1.05), (0.66, 0.92), (0.78, 0.64),
            (0.7, 0.42)]

    def profile(v):
        t = v * (len(prof) - 1)
        i = min(int(t), len(prof) - 2)
        f = t - i
        p0, p1 = prof[i], prof[i + 1]
        return (p0[0] + (p1[0] - p0[0]) * f, p0[1] + (p1[1] - p0[1]) * f)

    def fn(u, v):
        x = (u - 0.5) * 3.0
        end = K.sinpi(u) ** 0.55  # lower at the ends
        fwd, up = profile(v)
        lip = K.smoothstep(0.75, 1.0, v)
        # ragged foam teeth along the lip, and a lumpy face
        teeth = lip * 0.12 * (0.5 + 0.5 * math.sin(u * TAU * 9 + 2.0 * K.n1(u * 6, 4)))
        lump = 0.04 * K.n1(u * 9 + v * 5, 7)
        trail = -0.55 * (2 * u - 1) ** 2  # the ends trail behind (crescent seen from above)
        h = 1.25 * end * (1 + 0.1 * K.n1(u * 5, 3))
        # forward is Blender -Y (Roblox LookVector after the -Z forward export)
        return (x, -((fwd + teeth) * h * 0.95 + trail), (up + lump) * h)

    return K.sheet(name, fn, 44, 12, lambda u, v: 0.06 * K.sinpi(u) ** 0.4 * (1 - 0.6 * v) + 0.012,
                   col=lambda u, v: 0.5 + 0.5 * v)


def gust_ring(name, strands=3, turns=7, R=1.0, r=0.22, width=0.09):
    parts = []
    for s in range(strands):
        off = s / strands * TAU

        def fn(u, v, off=off):
            a = u * TAU
            b = u * turns * TAU + off
            rr = r * (0.85 + 0.15 * math.sin(u * TAU * 3 + off))
            w = (v - 0.5) * width
            # a ribbon wound round a torus of radius R
            cx, cy = math.cos(a), math.sin(a)
            rad = R + (rr + w) * math.cos(b)
            return (cx * rad, cy * rad, (rr + w) * math.sin(b))

        parts.append(K.sheet(name + "_%d" % s, fn, 90, 1, lambda u, v: 0.02, closed_u=True, smooth=True,
                             col=lambda u, v: 0.7 + 0.3 * K.sinpi(v)))
    return K.join(name, parts)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "SurfWave": surf_wave("SurfWave"),
        "GustRing": gust_ring("GustRing"),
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
        print("[dash2] %-10s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[1], size[2]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitDash2.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitDash2.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.7, 0.8, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 4.0, 0, 0)
        ob.rotation_euler = (math.radians(-15), 0, math.radians(-35))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 9
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (2.0, -20, 0.6)
    cam.rotation_euler = (math.radians(88), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 500
    scene.render.filepath = os.path.join(K.RENDER_DIR, "dash2_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitDash2.blend"))


if __name__ == "__main__":
    main()
