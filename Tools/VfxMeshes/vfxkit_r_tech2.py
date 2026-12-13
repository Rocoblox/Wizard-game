"""Phase E, Rare tier: meshes for the Techniques Fissure, Fortress and Laser Orb (Techniques 8-14, cast in Arcane;
Docs/VfxReference/PHASE_E_BRIEF.md "Wave 2"). Built with the helpers in vfxkit.py.

Exported alone as Assets/Export/VfxMeshes/VfxKitRTech2.fbx (+ VfxKitRTech2.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_tech2.py

Axes: Blender +Z = Roblox up (Y). Every mesh is centred on its bounding box. Flat shaded.

Meshes:
  RampartPanel  one Fortress wall segment: ashlar blocks in a running bond (4 rows, chamfered faces, small random
                depth and tilt, real gaps between them) topped by three merlons (battlements). The gaps show the
                Neon core part the game puts inside the panel (the glowing mortar). About 2 wide (X) x 2.2 tall (Y)
                x 0.36 thick (Z).
  FissureLip    one stretch of split ground: two rows of broken, flat slabs tilted up and away from a central
                gap, like a road heaved apart; the gap is open (the game puts a Neon crack line in it). Long along
                Roblox Z (4 studs), about 2.2 wide, 0.7 tall. Base at -Y/2. Tiles end to end.
  PrismCore     Laser Orb's emitter: a faceted crystal heart (a twisted eight-sided bipyramid) wrapped by an
                equatorial ring of eight small crystal emitter prongs pointing outward, and two thin collar rings
                just above and below the equator. About 2 across.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau
rng = random.Random(812)


def box(b, center, size, rot=None, bevel=0.0, col=1.0, front_col=None):
    """A box at center with size (sx, sy, sz); bevel > 0 insets the +Y and -Y faces (a chamfered block face)."""
    c = Vector(center)
    sx, sy, sz = size
    m = rot or Matrix.Identity(3)
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    pts = []
    for y in (-hy, hy):
        inset = bevel
        # the face ring (inset) and the back ring of each side
        pts.append([Vector((-hx + inset, y, -hz + inset)), Vector((hx - inset, y, -hz + inset)),
                    Vector((hx - inset, y, hz - inset)), Vector((-hx + inset, y, hz - inset))])
    yb = hy - bevel * 0.8
    mid = []
    for y in (-yb, yb):
        mid.append([Vector((-hx, y, -hz)), Vector((hx, y, -hz)), Vector((hx, y, hz)), Vector((-hx, y, hz))])
    fc = front_col if front_col is not None else col
    iF = [[b.v(c + m @ p) for p in ring] for ring in pts]  # 0 = -Y face, 1 = +Y face
    iM = [[b.v(c + m @ p) for p in ring] for ring in mid]
    b.f(iF[1][::-1], cols=[fc] * 4)
    b.f(iF[0], cols=[fc] * 4)
    for k in range(4):
        k2 = (k + 1) % 4
        b.f([iM[0][k], iM[0][k2], iM[1][k2], iM[1][k]], cols=[col * 0.85] * 4)  # the sides
        b.f([iM[1][k], iM[1][k2], iF[1][k2], iF[1][k]], cols=[col * 0.95] * 4)  # +Y chamfer
        b.f([iF[0][k], iF[0][k2], iM[0][k2], iM[0][k]], cols=[col * 0.95] * 4)  # -Y chamfer


def small_rot(amount):
    return (Matrix.Rotation((rng.random() - 0.5) * amount, 3, "X")
            @ Matrix.Rotation((rng.random() - 0.5) * amount, 3, "Y")
            @ Matrix.Rotation((rng.random() - 0.5) * amount, 3, "Z"))


# ===== RampartPanel =====

def rampart_panel(name):
    b = K.Builder()
    W, T = 2.0, 0.36
    rows = 4
    body_h = 1.7
    gap = 0.045
    rh = body_h / rows
    for r in range(rows):
        cols = 4 if r % 2 == 0 else 5
        # running bond: odd rows start and end with half blocks
        edges = []
        if r % 2 == 0:
            edges = [-1 + k * (W / 4) for k in range(5)]
        else:
            edges = [-1.0] + [-1 + W / 8 + k * (W / 4) for k in range(4)] + [1.0]
        for k in range(1, len(edges) - 1):
            edges[k] += (rng.random() - 0.5) * 0.12  # hand-cut stones: no two the same width
        for k in range(len(edges) - 1):
            x0, x1 = edges[k] + gap / 2, edges[k + 1] - gap / 2
            jitter = 0.02 * (rng.random() - 0.5)
            cx = (x0 + x1) / 2
            cz = r * rh + rh / 2
            depth = T * (0.85 + 0.25 * rng.random())
            box(b, (cx, jitter, cz), (x1 - x0, depth, rh - gap), rot=small_rot(0.06), bevel=0.03 + 0.025 * rng.random(),
                col=0.75 + 0.2 * rng.random(), front_col=0.85 + 0.15 * rng.random())
        _ = cols
    # a coping course and three merlons
    box(b, (0, 0, body_h + 0.07), (W - gap, T * 1.12, 0.14 - gap), bevel=0.02, col=0.9)
    mw = W / 5
    for k in (-2, 0, 2):
        cx = k * mw
        box(b, (cx, 0, body_h + 0.14 + 0.18), (mw - gap, T * 1.04, 0.36 - gap), rot=small_rot(0.03),
            bevel=0.03, col=0.95)
    return b.build(name, smooth=False)


# ===== FissureLip =====

def slab(b, base, length, width, thick, tilt_axis, tilt, yaw, col):
    """A flat irregular slab lying on the ground at base, tilted `tilt` radians round tilt_axis."""
    n = 6
    ring_lo, ring_hi = [], []
    m = Matrix.Rotation(tilt, 3, tilt_axis) @ Matrix.Rotation(yaw, 3, "Z")
    for k in range(n):
        a = k / n * TAU + 0.3
        rx = (length / 2) * (0.8 + 0.35 * rng.random())
        ry = (width / 2) * (0.75 + 0.4 * rng.random())
        p = Vector((math.cos(a) * ry, math.sin(a) * rx, 0))
        ring_lo.append(b.v(Vector(base) + m @ p))
        ring_hi.append(b.v(Vector(base) + m @ (p + Vector((0, 0, thick * (0.8 + 0.4 * rng.random()))))))
    b.f(ring_hi, cols=[col] * n)
    b.f(ring_lo[::-1], cols=[col * 0.6] * n)
    for k in range(n):
        k2 = (k + 1) % n
        b.f([ring_lo[k], ring_lo[k2], ring_hi[k2], ring_hi[k]], cols=[col * 0.7, col * 0.7, col, col])


def fissure_lip(name):
    b = K.Builder()
    L = 4.0
    gap = 0.18
    per_side = 6
    for side in (-1, 1):
        for i in range(per_side):
            y = -L / 2 + (i + 0.5) * (L / per_side) + (rng.random() - 0.5) * 0.15
            w = 0.6 + 0.35 * rng.random()
            x = side * (gap + w * 0.5 + 0.05 * rng.random())
            tilt = side * -(0.35 + 0.35 * rng.random())  # the edge by the crack lifts up
            slab(b, (x, y, 0.05 + 0.1 * rng.random()), L / per_side * 1.05, w, 0.12 + 0.06 * rng.random(), "Y",
                 tilt, (rng.random() - 0.5) * 0.3, 0.7 + 0.25 * rng.random())
            # a smaller broken piece further out, flatter
            if rng.random() < 0.7:
                w2 = 0.35 + 0.2 * rng.random()
                slab(b, (side * (gap + w + w2 * 0.6), y + (rng.random() - 0.5) * 0.3, 0.02), L / per_side * 0.7,
                     w2, 0.08, "Y", side * -(0.12 + 0.15 * rng.random()), rng.random(), 0.6 + 0.2 * rng.random())
    return b.build(name, smooth=False)


# ===== PrismCore =====

def prism_core(name):
    b = K.Builder()
    sides = 8
    # the heart: a twisted bipyramid with a short waist band
    rings = []
    for z, r, tw in ((-0.12, 0.42, 0.0), (0.12, 0.42, TAU / sides / 2)):
        ring = []
        for k in range(sides):
            a = k / sides * TAU + tw
            ring.append(b.v((math.cos(a) * r, math.sin(a) * r, z)))
        rings.append(ring)
    top, bot = b.v((0, 0, 0.78)), b.v((0, 0, -0.78))
    for k in range(sides):
        k2 = (k + 1) % sides
        b.f([rings[0][k], rings[0][k2], rings[1][k]], cols=[0.85] * 3)
        b.f([rings[0][k2], rings[1][k2], rings[1][k]], cols=[0.85] * 3)
        b.f([rings[1][k], rings[1][k2], top], cols=[1.0, 1.0, 1.0])
        b.f([rings[0][k2], rings[0][k], bot], cols=[0.9, 0.9, 0.9])
    # eight emitter prongs round the equator
    for k in range(8):
        a = k / 8 * TAU + 0.2
        d = Vector((math.cos(a), math.sin(a), 0))
        ob_base = d * 0.5
        sub = K.Builder()
        _ = sub
        # inline prism (K.prism_crystal makes its own object; build the same shape here)
        side = d.cross(Vector((0, 0, 1))).normalized()
        up = Vector((0, 0, 1))
        n = 4
        r0, length = 0.09, 0.5
        ra, rb = [], []
        for j in range(n):
            ang = j / n * TAU + math.pi / 4
            off = side * math.cos(ang) + up * math.sin(ang)
            ra.append(b.v(ob_base + off * r0))
            rb.append(b.v(ob_base + d * length * 0.7 + off * r0 * 0.8))
        apex = b.v(ob_base + d * length)
        back = b.v(ob_base - d * 0.06)
        for j in range(n):
            j2 = (j + 1) % n
            b.f([ra[j], ra[j2], rb[j2], rb[j]], cols=[0.8, 0.8, 0.95, 0.95])
            b.f([rb[j], rb[j2], apex], cols=[1.0] * 3)
            b.f([ra[j2], ra[j], back], cols=[0.7] * 3)
    # two thin collar rings
    for z in (-0.2, 0.2):
        n = 40
        o, inn = [], []
        r, w, h = 0.66, 0.04, 0.035
        for k in range(n):
            a = k / n * TAU
            dx, dy = math.cos(a), math.sin(a)
            o.append((b.v((dx * (r + w), dy * (r + w), z - h)), b.v((dx * (r + w), dy * (r + w), z + h))))
            inn.append((b.v((dx * (r - w), dy * (r - w), z - h)), b.v((dx * (r - w), dy * (r - w), z + h))))
        for k in range(n):
            k2 = (k + 1) % n
            b.f([o[k][1], o[k2][1], inn[k2][1], inn[k][1]], cols=[0.95] * 4)
            b.f([inn[k][0], inn[k2][0], o[k2][0], o[k][0]], cols=[0.95] * 4)
            b.f([o[k][0], o[k2][0], o[k2][1], o[k][1]], cols=[1.0] * 4)
            b.f([inn[k][1], inn[k2][1], inn[k2][0], inn[k][0]], cols=[0.8] * 4)
    return b.build(name, smooth=False)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "RampartPanel": rampart_panel("RampartPanel"),
        "FissureLip": fissure_lip("FissureLip"),
        "PrismCore": prism_core("PrismCore"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[rtech2] %-13s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitRTech2.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitRTech2.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.75, 1.0, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 3.6, 0, 0)
        ob.rotation_euler = (math.radians(-25), 0, math.radians(-30))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 11
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (3.6, -20, 0.3)
    cam.rotation_euler = (math.radians(88), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1500
    scene.render.resolution_y = 600
    scene.render.filepath = os.path.join(K.RENDER_DIR, "rtech2_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitRTech2.blend"))


if __name__ == "__main__":
    main()
