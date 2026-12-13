"""Phase E wave 2 (Rare tier), Techniques 1-7 (Mortar, Rapid Fire, Cluster Bomb, Turret, Volley, Harpoon, Comet):
the conjured Arcane objects, built with the helpers in vfxkit.py.

Arcane reads as crisp geometry: faceted crystal, thin rune lines, clean edges (same family as vfxkit_c_arcane.py).
Exported alone as Assets/Export/VfxMeshes/VfxKitRTech1.fbx (+ VfxKitRTech1.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_tech1.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z, the LookVector). The importer turns meshes 180 degrees
about Y (Roblox X = -Blender x, Roblox Z = +Blender y).

Meshes:
  HarpoonHead   Harpoon's conjured spear head, pointing FORWARD (Roblox -Z): a long four-edged crystal blade, two
                pairs of back-swept barbs, a hexagonal collar and a short socket at the back. ~0.8 x 0.4 x 3.
  MortarShell   Mortar's shell, nose FORWARD (Roblox -Z): a heavy 12-sided faceted crystal bomb (bipyramid, blunt
                at the back) with four flat crystal tail fins and a thin raised band round its waist. ~1.3 x 1.3 x 2.6.
  TurretSpire   Turret's tower, standing UP (Roblox +Y): a low stepped hexagonal plinth, a tapering six-sided crystal
                column with three crystal buttresses round its foot, a collar, and four claw prongs on top that
                cradle the eye (the eye itself is a Roblox ball). ~2.4 x 4.4 x 2.4. Base = -Y/2.
  CometNose     Comet's shell round the flying caster, nose FORWARD (Roblox -Z): a thin hollow nose cone that opens
                backward and tears into six long tapering tongues streaming back. ~2 x 2 x 4.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau


def ring_loop(b, centre, axis, radius_fn, n, roll=0.0):
    """n vertices round `axis` through `centre`, radius radius_fn(k)."""
    axis = Vector(axis).normalized()
    side = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))).normalized()
    up = axis.cross(side)
    out = []
    for k in range(n):
        a = k / n * TAU + roll
        out.append(b.v(Vector(centre) + (side * math.cos(a) + up * math.sin(a)) * radius_fn(k)))
    return out


def bridge(b, r0, r1, c0=0.8, c1=0.95):
    n = len(r0)
    for k in range(n):
        k2 = (k + 1) % n
        b.f([r0[k], r0[k2], r1[k2], r1[k]], cols=[c0, c0, c1, c1])


def cap(b, ring, apex, col=1.0, flip=False):
    n = len(ring)
    a = b.v(apex)
    for k in range(n):
        k2 = (k + 1) % n
        if flip:
            b.f([ring[k2], ring[k], a], cols=[col] * 3)
        else:
            b.f([ring[k], ring[k2], a], cols=[col] * 3)


def fin(name, root0, root1, tip, thick):
    """A flat crystal fin: triangle root0-root1-tip, thickness `thick` along its normal (a closed wedge)."""
    root0, root1, tip = Vector(root0), Vector(root1), Vector(tip)
    nrm = (root1 - root0).cross(tip - root0).normalized() * (thick / 2)
    b = K.Builder()
    top = [b.v(root0 + nrm), b.v(root1 + nrm), b.v(tip + nrm * 0.2)]
    bot = [b.v(root0 - nrm), b.v(root1 - nrm), b.v(tip - nrm * 0.2)]
    b.f(top, cols=[0.85, 0.85, 1.0])
    b.f(bot[::-1], cols=[0.85, 0.85, 1.0])
    for k in range(3):
        k2 = (k + 1) % 3
        b.f([top[k], bot[k], bot[k2], top[k2]], cols=[0.7] * 4)
    return b.build(name, smooth=False)


# ===== HarpoonHead (points along Blender -Y) =====

def harpoon_head(name):
    parts = []
    b = K.Builder()
    fwd = Vector((0, -1, 0))
    # the blade: four-edged (diamond section), widest a third of the way back from the point
    sec = [(0.0, 0.0), (0.45, 0.22), (1.25, 0.16), (1.55, 0.1)]  # (distance back from the point, half width)
    tipP = Vector((0, -1.6, 0))
    rings = []
    for back, w in sec[1:]:
        c = tipP - fwd * back
        rings.append(ring_loop(b, c, fwd, lambda k, w=w: w * (1.0 if k % 2 == 0 else 0.42), 4, roll=0.0))
    cap(b, rings[0], tipP, col=1.0, flip=True)
    bridge(b, rings[0], rings[1], 1.0, 0.85)
    bridge(b, rings[1], rings[2], 0.85, 0.8)
    cap(b, rings[2], tipP - fwd * 1.6, col=0.7)
    parts.append(b.build(name + "_blade", smooth=False))
    # the barbs: two pairs, swept back (in the blade's flat plane, X), the second pair turned 90 degrees
    for i, (at, reach, turn) in enumerate(((0.55, 0.55, 0), (0.95, 0.42, 1))):
        for s in (-1, 1):
            base = tipP - fwd * at
            side = Vector((s, 0, 0)) if turn == 0 else Vector((0, 0, s))
            root0 = base + side * 0.12
            root1 = base - fwd * 0.38 + side * 0.08
            tip = base - fwd * 0.7 + side * reach
            parts.append(fin("%s_barb%d%d" % (name, i, s + 1), root0, root1, tip, 0.05))
    # a hexagonal collar and the socket behind it
    b2 = K.Builder()
    c0 = tipP - fwd * 1.55
    r_a = ring_loop(b2, c0, fwd, lambda k: 0.2, 6, roll=0.26)
    r_b = ring_loop(b2, c0 - fwd * 0.12, fwd, lambda k: 0.24, 6, roll=0.26)
    r_c = ring_loop(b2, c0 - fwd * 0.24, fwd, lambda k: 0.2, 6, roll=0.26)
    r_d = ring_loop(b2, c0 - fwd * 0.24, fwd, lambda k: 0.11, 6, roll=0.26)
    r_e = ring_loop(b2, c0 - fwd * 1.3, fwd, lambda k: 0.09, 6, roll=0.26)
    cap(b2, r_a, c0 + fwd * 0.05, col=0.8, flip=True)
    bridge(b2, r_a, r_b, 0.8, 1.0)
    bridge(b2, r_b, r_c, 1.0, 0.8)
    bridge(b2, r_c, r_d, 0.8, 0.7)
    bridge(b2, r_d, r_e, 0.7, 0.6)
    cap(b2, r_e, c0 - fwd * 1.35, col=0.6)
    parts.append(b2.build(name + "_collar", smooth=False))
    ob = K.join(name, parts)
    for p in ob.data.polygons:
        p.use_smooth = False
    return ob


# ===== MortarShell (nose along Blender -Y) =====

def mortar_shell(name):
    parts = []
    b = K.Builder()
    fwd = Vector((0, -1, 0))
    n = 12
    nose = Vector((0, -1.3, 0))
    prof = [(0.35, 0.36), (0.8, 0.55), (1.15, 0.58), (1.7, 0.5), (2.2, 0.3)]  # (back from nose, radius)
    rings = []
    for back, r in prof:
        rings.append(ring_loop(b, nose - fwd * back, fwd, lambda k, r=r: r * (1.0 if k % 2 == 0 else 0.93), n))
    cap(b, rings[0], nose, col=1.0, flip=True)
    for i in range(len(rings) - 1):
        bridge(b, rings[i], rings[i + 1], 1.0 - i * 0.06, 0.94 - i * 0.06)
    cap(b, rings[-1], nose - fwd * 2.3, col=0.6)
    parts.append(b.build(name + "_body", smooth=False))
    # the raised waist band
    b2 = K.Builder()
    w0 = ring_loop(b2, nose - fwd * 1.05, fwd, lambda k: 0.6, 24)
    w1 = ring_loop(b2, nose - fwd * 1.05, fwd, lambda k: 0.64, 24)
    w2 = ring_loop(b2, nose - fwd * 1.2, fwd, lambda k: 0.64, 24)
    w3 = ring_loop(b2, nose - fwd * 1.2, fwd, lambda k: 0.6, 24)
    bridge(b2, w0, w1, 1.0, 1.0)
    bridge(b2, w1, w2, 1.0, 1.0)
    bridge(b2, w2, w3, 1.0, 1.0)
    bridge(b2, w3, w0, 1.0, 1.0)
    parts.append(b2.build(name + "_band", smooth=False))
    # four tail fins
    for k in range(4):
        a = k / 4 * TAU + TAU / 8
        s = Vector((math.cos(a), 0, math.sin(a)))
        root0 = nose - fwd * 1.5 + s * 0.45
        root1 = nose - fwd * 2.2 + s * 0.25
        tip = nose - fwd * 2.55 + s * 0.75
        parts.append(fin("%s_fin%d" % (name, k), root0, root1, tip, 0.06))
    ob = K.join(name, parts)
    for p in ob.data.polygons:
        p.use_smooth = False
    return ob


# ===== TurretSpire (stands along Blender +Z) =====

def turret_spire(name):
    parts = []
    up = Vector((0, 0, 1))
    b = K.Builder()
    # stepped hexagonal plinth
    steps = [(0.0, 1.15), (0.22, 1.15), (0.22, 0.9), (0.42, 0.9), (0.42, 0.62)]
    rings = [ring_loop(b, up * z, up, lambda k, r=r: r, 6, roll=TAU / 12) for z, r in steps]
    cap(b, rings[0], Vector((0, 0, 0)), col=0.55, flip=True)
    for i in range(len(rings) - 1):
        bridge(b, rings[i], rings[i + 1], 0.6 + i * 0.05, 0.65 + i * 0.05)
    # the column: six sides tapering, slightly twisted facets
    col = [(0.42, 0.5), (1.6, 0.42), (2.9, 0.33), (3.15, 0.4), (3.3, 0.4), (3.42, 0.3)]
    crings = [ring_loop(b, up * z, up, lambda k, r=r: r * (1.0 if k % 2 == 0 else 0.9), 6, roll=TAU / 12 + z * 0.08)
              for z, r in col]
    bridge(b, rings[-1], crings[0], 0.8, 0.8)
    for i in range(len(crings) - 1):
        bridge(b, crings[i], crings[i + 1], 0.75 + i * 0.04, 0.8 + i * 0.04)
    cap(b, crings[-1], up * 3.46, col=1.0)
    parts.append(b.build(name + "_body", smooth=False))
    # three crystal buttresses leaning on the column's foot
    for k in range(3):
        a = k / 3 * TAU + 0.3
        s = Vector((math.cos(a), math.sin(a), 0))
        base = s * 0.85 + up * 0.4
        d = (up * 1.0 - s * 0.32).normalized()
        parts.append(K.prism_crystal("%s_b%d" % (name, k), base, d, 1.4, 0.13, sides=5, tip=0.35, jitter=0.1,
                                     seed=k * 1.9))
    # four claw prongs rising out of the collar, bowing out then curling in over the eye
    for k in range(4):
        a = k / 4 * TAU + TAU / 8
        s = Vector((math.cos(a), math.sin(a), 0))

        def line(u, s=s):
            out = 0.38 + 0.38 * math.sin(math.pi * min(u * 1.1, 1.0)) - 0.1 * u
            return s * out + up * (3.3 + 1.05 * u)

        def radius(u, _a):
            return 0.08 * (1 - u) + 0.012

        parts.append(K.tube("%s_p%d" % (name, k), line, radius, 10, 5, smooth=False))
    ob = K.join(name, parts)
    for p in ob.data.polygons:
        p.use_smooth = False
    return ob


# ===== CometNose (nose along Blender -Y, open at the back) =====

def comet_nose(name):
    tongues = 6

    def length(u):
        # how far back the shell reaches at this angle: six long tongues with notches between them
        c = abs(math.cos(u * TAU * tongues / 2))
        return 1.4 + 2.6 * c ** 3 + 0.15 * K.n1(u * 17, 5)

    def fn(u, v):
        a = u * TAU
        L = length(u)
        back = v * L
        # radius: round nose, widest at ~1.1 back, then narrowing a little along the tongues
        r = 1.0 * math.sqrt(min(back / 1.1, 1.0)) * (1.0 - 0.22 * K.smoothstep(1.1, 4.0, back))
        r *= 1.0 - 0.35 * K.smoothstep(0.7, 1.0, v) * (1 - abs(math.cos(u * TAU * tongues / 2)))
        twist = 0.35 * K.smoothstep(0.3, 1.0, v)  # the tongues swirl a little as they stream back
        return (math.cos(a + twist) * r, -2.0 + back, math.sin(a + twist) * r)

    def thick(u, v):
        return 0.05 * (1 - 0.7 * v)

    def colf(u, v):
        return 1.0 - 0.45 * v

    return K.sheet(name, fn, 72, 18, thick, closed_u=True, smooth=True, col=colf)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "HarpoonHead": harpoon_head("HarpoonHead"),
        "MortarShell": mortar_shell("MortarShell"),
        "TurretSpire": turret_spire("TurretSpire"),
        "CometNose": comet_nose("CometNose"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[rtech1] %-12s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitRTech1.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitRTech1.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.75, 1.0, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 4.0, 0, 0)
        ob.rotation_euler = (math.radians(-15), 0, math.radians(-60))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 18
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (6.0, -20, 0.3)
    cam.rotation_euler = (math.radians(88), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 520
    scene.render.filepath = os.path.join(K.RENDER_DIR, "rtech1_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitRTech1.blend"))


if __name__ == "__main__":
    main()
