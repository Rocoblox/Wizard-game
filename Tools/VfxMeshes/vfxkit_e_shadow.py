"""Shadow meshes for Phase E (Docs/VfxReference/PHASE_E_BRIEF.md, 2026-12-10): the Shadow row of Element + Form spells
(Shadow Bolt, Shadow Burst, Void Beam, Dark Orb, Shadow Veil, Nightfall, Shadow Grab, Shadow Step).

Shadow's look: deep navy/violet smoke and void with a thin cold rim. Never an opaque black blob, never occult
symbols. These are the few real objects the spells need; smoke and glow stay particles.

Built from vfxkit.py helpers (Builder, sheet, tube, prism_crystal, join, centre). Exported alone so the upload
doesn't touch the rest of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_e_shadow.py
Output: Assets/Export/VfxMeshes/VfxKitShadowE.fbx + VfxKitShadowE.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitShadowE.blend, Assets/Blender/VfxMeshes/Renders/shadowE_meshes.png.

Axes: Roblox X = -Blender x, Roblox Y = Blender z, Roblox Z = +Blender y (FBX importer, README "Axes").
Meshes (centred on the bounding box):
  VoidShard   a crooked, faceted sliver of solidified void (like split obsidian), point at Roblox +Y, broken base,
              two small splinters at its foot (Nightfall's falling shards, Shadow Bolt / Dark Orb debris)
  ShadowHand  a wisp-made clawed hand reaching toward Roblox -Z (the LookVector): a palm, four long jointed
              fingers curling in at the tips, a thumb, and a wrist that frays into three smoke wisps at +Z
              (Shadow Grab's head)
  VeilDrape   a hanging curtain of shadow cloth in Roblox XY (thin along Z): soft vertical folds, a wavy top, a
              tattered bottom of long ragged strips (Shadow Veil's body, drawn see-through in layers)
  VoidRift    a flat torn hole outline lying in Roblox XZ: a jagged ring with sharp splinters pointing inward,
              like the edge of a tear in the ground (Shadow Step's entry / exit, Shadow Burst's centre)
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
rng = random.Random(7301)


def rr(a, b):
    return a + (b - a) * rng.random()


# ------------------------------------------------------------------------------------------------ VoidShard

def void_shard(name):
    """Crooked faceted sliver along Blender +z (= Roblox +Y), tip up."""
    b = K.Builder()
    sides = 5
    # spine: a slight bend so it isn't a perfect prism
    levels = [(-1.5, 0.22), (-1.15, 0.26), (-0.2, 0.2), (0.7, 0.13), (1.2, 0.06)]
    rings = []
    for li, (z, r) in enumerate(levels):
        bend = Vector((0.08 * math.sin(li * 0.9), 0.05 * math.cos(li * 1.3), 0))
        ring = []
        for k in range(sides):
            a = k / sides * TAU + li * 0.35
            rad = r * (1 + rr(-0.18, 0.18))
            ring.append(b.v(Vector((math.cos(a) * rad * 1.25, math.sin(a) * rad * 0.8, z + rr(-0.06, 0.06))) + bend))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(sides):
            k2 = (k + 1) % sides
            c = 0.6 + 0.4 * i / (len(rings) - 1)
            b.f([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]],
                [(i / 4, k / sides), (i / 4, (k + 1) / sides), ((i + 1) / 4, (k + 1) / sides), ((i + 1) / 4, k / sides)],
                [c] * 4)
    apex = b.v((0.05, 0.02, 1.55))
    bottom = b.v((rr(-0.05, 0.05), rr(-0.05, 0.05), -1.62))
    for k in range(sides):
        k2 = (k + 1) % sides
        b.f([rings[-1][k], rings[-1][k2], apex], [(1, 0), (1, 1), (1, 0.5)], [1, 1, 1])
        b.f([rings[0][k2], rings[0][k], bottom], [(0, 1), (0, 0), (0, 0.5)], [0.5, 0.5, 0.5])
    main = b.build(name + "_main", smooth=False)
    s1 = K.prism_crystal(name + "_s1", (0.18, 0.05, -1.35), (0.6, 0.15, 1.0), 0.75, 0.07, sides=4, tip=0.4, seed=1.3)
    s2 = K.prism_crystal(name + "_s2", (-0.15, -0.06, -1.3), (-0.5, -0.2, 1.0), 0.55, 0.06, sides=4, tip=0.45, seed=2.1)
    return K.join(name, [main, s1, s2])


# ------------------------------------------------------------------------------------------------ ShadowHand

def shadow_hand(name):
    """Clawed wisp hand reaching toward Blender -y (= Roblox -Z)."""
    parts = []
    # palm: a flattened lump
    palm = K.ico(name + "_palm", 2, lambda d: 1 + 0.08 * K.n1(d.x * 3 + d.z * 2, 4.0), smooth=True,
                 scale=(0.42, 0.36, 0.14))
    parts.append(palm)
    # four fingers from the front edge of the palm, reaching forward, two joints, curling down/in at the tips
    for f in range(4):
        x0 = -0.3 + f * 0.2
        length = (0.95, 1.15, 1.1, 0.85)[f]
        spread = (x0 * 0.35)

        def center(u, x0=x0, length=length, spread=spread):
            curl = u ** 2.2
            y = -0.3 - length * u * (1 - 0.35 * curl)
            z = -0.55 * curl * length + 0.06 * math.sin(u * math.pi)
            return (x0 + spread * u, y, z)

        def radius(u, _a):
            return 0.07 * (1 - u) ** 0.8 + 0.006 + 0.012 * math.exp(-((u - 0.45) ** 2) / 0.004)  # knuckle bump

        parts.append(K.tube("%s_f%d" % (name, f), center, radius, 18, 6, smooth=True,
                            col=lambda u, a: 0.7 + 0.3 * u))
    # thumb from the side, angled in
    def thumb_c(u):
        curl = u ** 2
        return (-0.4 - 0.3 * u + 0.25 * curl, -0.05 - 0.6 * u, -0.25 * curl)

    parts.append(K.tube(name + "_thumb", thumb_c, lambda u, a: 0.075 * (1 - u) ** 0.8 + 0.006, 12, 6, smooth=True))
    # wrist fraying into three smoke wisps trailing back (+y)
    for w in range(3):
        side = (w - 1) * 0.16
        ph = w * 2.1

        def wc(u, side=side, ph=ph):
            return (side * (1 + u * 1.8) + 0.12 * math.sin(u * 5 + ph), 0.2 + 1.5 * u, 0.12 * math.sin(u * 4 + ph * 0.7))

        parts.append(K.tube("%s_w%d" % (name, w), wc, lambda u, a: 0.13 * (1 - u) ** 1.3 + 0.004, 16, 6,
                            smooth=True, col=lambda u, a: 1 - 0.6 * u))
    return K.join(name, parts)


# ------------------------------------------------------------------------------------------------ VeilDrape

def veil_drape(name):
    """Curtain in Blender xz (thin along y): folds, wavy top, tattered strips at the bottom."""
    strips = 13
    teeth = [rr(0.0, 0.45) for _ in range(strips + 1)]

    def tooth(u):
        x = u * strips
        i = min(int(x), strips - 1)
        k = x - i
        # each strip hangs down to its own length, with a sharp notch cut up between neighbouring strips
        return teeth[i] * (1 - k) + teeth[i + 1] * k + 0.3 * (1 - math.sin(k * math.pi)) ** 4

    def fn(u, v):
        x = (u - 0.5) * 2.0
        bottom = -1.0 + tooth(u) * 0.9
        top = 1.0 - 0.06 * math.sin(u * TAU * 1.5 + 0.4) - 0.04 * math.sin(u * TAU * 4.1)
        z = bottom + (top - bottom) * v
        fold = 0.09 * math.sin(u * TAU * 3.2 + v * 0.8) + 0.04 * math.sin(u * TAU * 7.3 + 1.1)
        fold *= 0.6 + 0.6 * (1 - v)  # the folds open up toward the hem
        return (x, fold, z)

    return K.sheet(name, fn, 90, 14, lambda u, v: 0.025, smooth=True, col=lambda u, v: 0.55 + 0.45 * v)


# ------------------------------------------------------------------------------------------------ VoidRift

def void_rift(name):
    """Flat torn ring in Blender xy (Roblox XZ), splinters pointing inward."""
    b = K.Builder()
    n = 72
    outer, inner, outer_b, inner_b = [], [], [], []
    spikes = {}
    for i in range(n):
        a = i / n * TAU
        r_out = 1.0 + 0.05 * K.n1(i * 0.37, 3.0)
        # inner edge: mostly a band of 0.12, with sharp splinters reaching inward every few steps
        r_in = r_out - 0.1 - abs(0.04 * K.n1(i * 0.9, 5.0))
        if i % 6 == 0 or (i % 6 == 3 and rng.random() < 0.5):
            r_in = r_out - rr(0.35, 0.6)
            spikes[i] = True
        h = 0.02
        c, s = math.cos(a), math.sin(a)
        outer.append(b.v((c * r_out, s * r_out, h)))
        inner.append(b.v((c * r_in, s * r_in, h)))
        outer_b.append(b.v((c * r_out, s * r_out, -h)))
        inner_b.append(b.v((c * r_in, s * r_in, -h)))
    for i in range(n):
        j = (i + 1) % n
        u0, u1 = i / n, (i + 1) / n
        ci = 1.0 if i in spikes else 0.75
        b.f([outer[i], outer[j], inner[j], inner[i]], [(u0, 1), (u1, 1), (u1, 0), (u0, 0)], [0.6, 0.6, ci, ci])
        b.f([inner_b[i], inner_b[j], outer_b[j], outer_b[i]], [(u0, 0), (u1, 0), (u1, 1), (u0, 1)], [ci, ci, 0.6, 0.6])
        b.f([outer[j], outer[i], outer_b[i], outer_b[j]], [(u1, 1), (u0, 1), (u0, 1), (u1, 1)], [0.6] * 4)
        b.f([inner[i], inner[j], inner_b[j], inner_b[i]], [(u0, 0), (u1, 0), (u1, 0), (u0, 0)], [ci] * 4)
    return b.build(name, smooth=False)


# ------------------------------------------------------------------------------------------------ output

def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 4.0, 0, 0)
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.5, 0.85, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 4.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 2.0, -30, 10)
    cam.rotation_euler = (math.radians(72), 0, 0)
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
        "VoidShard": void_shard("VoidShard"),
        "ShadowHand": shadow_hand("ShadowHand"),
        "VeilDrape": veil_drape("VeilDrape"),
        "VoidRift": void_rift("VoidRift"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {
            "size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)],
            "tris": tris,
        }
        print("[e_shadow] %-11s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitShadowE.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitShadowE.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitShadowE.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "shadowE_meshes.png"))


if __name__ == "__main__":
    main()
