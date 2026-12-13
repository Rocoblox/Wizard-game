"""Epic pilot meshes, group 1 (2026-12-10, Docs/VfxReference/EPIC_PILOT_BRIEF.md): the real objects of Mud Hook
(Earth + Hook + Water). Built with the helpers in vfxkit.py and vfxkit_r_inkmud.py (same mud language as the Rare Mud:
thick, round, heavy wet earth with stones stuck in it, nothing thin or glossy).

Exported alone as Assets/Export/VfxMeshes/VfxKitEPilot1.fbx (+ VfxKitEPilot1.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_e_pilot1.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z). Every mesh is centred on its bounding box.

Meshes (Roblox axes):
  MudClaw   a grasping hand of mud: a lumpy palm with four thick fingers and a thumb reaching FORWARD (-Z) and
            curling down at the tips (a claw closing), stones stuck in the palm, three fat drips hanging under it; the
            wrist (where the rope joins) is at the back (+Z). ~2.2 x 1.5 x 2.6.
  MudRope   a heavy rope of mud along Y: a lumpy twisted cord with fat clods stuck on it every so often, so it reads
            as a slapped-together rope of wet earth when stretched between the hand and the claw. ~0.7 x 4 x 0.7.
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
import vfxkit_r_inkmud as M  # noqa: E402

TAU = math.tau


def finger(name, base, reach, curl, r0, seed):
    """A thick mud finger from base, reaching along -Y and curling down by `curl` at the tip."""
    pts = []
    for k in range(7):
        t = k / 6
        ang = t * curl
        y = -math.sin(ang) * reach / max(curl, 1e-3)
        z = -(1 - math.cos(ang)) * reach / max(curl, 1e-3)
        pts.append(Vector(base) + Vector((0.04 * math.sin(t * 5 + seed), y, z)))
    return M.strand(name, pts, r0, r0 * 0.7, nr=10, bead=r0 * 0.72, seed=seed)


def mud_claw(name, seed=401):
    rng = random.Random(seed)
    palm = K.ico(name + "_palm", 4, lambda d: 1.0 + 0.16 * K.n1(d.x * 2.4 + d.y * 1.7 + d.z * 2.9, seed)
                 + 0.06 * K.n1(d.x * 7 + d.z * 6 + d.y * 5, seed + 1), smooth=True, scale=(0.85, 0.75, 0.45))
    parts = [palm]
    # the wrist: a thick lumpy neck back toward +Y where the rope joins
    parts += M.strand(name + "_wrist", [Vector((0, 0.4, 0.05)), Vector((0, 1.0, 0.12)), Vector((0, 1.35, 0.15))],
                      0.42, 0.3, nr=12, seed=seed + 2)
    # four fingers across the front, a thumb on the side
    for i, x in enumerate((-0.6, -0.2, 0.2, 0.6)):
        parts += finger("%s_f%d" % (name, i), (x, -0.45, 0.05 - abs(x) * 0.1), rng.uniform(0.95, 1.2),
                        rng.uniform(1.6, 2.0), rng.uniform(0.26, 0.31), seed + 10 + i)
    parts += finger(name + "_thumb", (-0.8, 0.05, -0.05), 0.8, 1.4, 0.27, seed + 20)
    # folds of mud slumped over the knuckles
    for i in range(3):
        parts.append(M.blob("%s_k%d" % (name, i), 0.32, (-0.5 + i * 0.5, -0.4, 0.28), (1.4, 0.8, 0.5),
                            seed=seed + 30 + i, amt=0.18))
    # stones half sunk into the back of the hand
    for i in range(3):
        a = rng.uniform(0, TAU)
        parts.append(M.stone("%s_s%d" % (name, i), rng.uniform(0.13, 0.2),
                             (math.cos(a) * 0.55, math.sin(a) * 0.35 + 0.1, 0.3), seed + 40 + i))
    # fat drips hanging under the palm
    for i in range(3):
        x = rng.uniform(-0.5, 0.5)
        y = rng.uniform(-0.3, 0.4)
        ln = rng.uniform(0.3, 0.6)
        pts = [Vector((x, y, -0.3)), Vector((x, y + 0.03, -0.3 - ln * 0.5)), Vector((x, y + 0.05, -0.3 - ln))]
        parts += M.strand("%s_d%d" % (name, i), pts, 0.13, 0.08, nr=8, bead=rng.uniform(0.12, 0.16), seed=seed + 50 + i)
    return K.join(name, parts)


def mud_rope(name, seed=421, length=4.0):
    rng = random.Random(seed)

    def center(u):
        return (0.05 * K.n1(u * 4, seed), 0.05 * K.n1(u * 4, seed + 1), -length / 2 + u * length)

    def radius(u, a):
        twist = 0.18 * math.sin(a * TAU * 3 + u * 22)  # three strands twisted round each other
        lump = 0.2 * K.n1(u * 9 + a * 2, seed + 2) + 0.08 * K.n1(u * 23 + a * 7, seed + 3)
        return 0.26 * (1 + twist + lump)

    parts = [K.tube(name + "_cord", center, radius, 80, 14, smooth=True)]
    for i in range(6):  # clods stuck on it
        z = -length / 2 + (i + 0.5) / 6 * length + rng.uniform(-0.2, 0.2)
        a = rng.uniform(0, TAU)
        parts.append(M.blob("%s_c%d" % (name, i), rng.uniform(0.22, 0.32), (math.cos(a) * 0.16, math.sin(a) * 0.16, z),
                            (1.1, 1.1, 1.5), seed=seed + 10 + i, amt=0.2))
    return K.join(name, parts)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {"MudClaw": mud_claw("MudClaw"), "MudRope": mud_rope("MudRope")}
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[ePilot1] %-8s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitEPilot1.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitEPilot1.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mud = bpy.data.materials.new("Mud")
    mud.diffuse_color = (0.45, 0.3, 0.16, 1)
    for i, ob in enumerate(objs.values()):
        ob.data.materials.append(mud)
        ob.location = (i * 3.4, 0, 0)
        ob.rotation_euler = (math.radians(20), 0, math.radians(-35))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 7.5
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (1.7, -20, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 700
    scene.render.filepath = os.path.join(K.RENDER_DIR, "e_pilot1_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitEPilot1.blend"))


if __name__ == "__main__":
    main()
