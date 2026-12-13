"""Phase E, Rare tier: meshes for the Techniques Laser Gate, Lance, Dome, Giant Drop and Vortex (cast in Arcane;
Docs/VfxReference/PHASE_E_BRIEF.md "Wave 2"). Built with the helpers in vfxkit.py.

Exported alone as Assets/Export/VfxMeshes/VfxKitRTech3.fbx (+ VfxKitRTech3.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_tech3.py

Axes: Blender +Z = Roblox up. Every mesh is centred on its bounding box.

Meshes:
  TechPylon      a Laser Gate post: a tall six-sided crystal pillar (point at the top, a chipped foot), with three
                 thin collar rings floating round it and three emitter prongs near the top. Long along Roblox Y.
  TechLanceHead  the head of the Lance: a long faceted spear point (point at Roblox +Y) with two swept-back side
                 blades and a collar ring at its base. Flat shaded.
  TechDomeRibs   the Dome's frame: a hemisphere (radius 1, open at the bottom, dome up +Y) of thin ribs: 12
                 meridians and 3 latitude rings, small diamonds where they cross. Crisp thin lines for Neon.
  TechOrbBands   the Giant Drop's cage: three thick bands on great circles round a sphere of radius 1, each with
                 notched rune teeth on its outer face. Spun round the falling orb.
  TechVortexArms the Vortex's swirl: four thin tapering spiral arms in a flat disc (lies in Roblox XZ), radius 1,
                 wound about two thirds of a turn toward the centre.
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


def box_between(b, p0, p1, w, h=None, col=1.0):
    """A thin square bar from p0 to p1 (any direction), w wide and h tall across it."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    if d.length < 1e-6:
        return
    t = d.normalized()
    ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
    s = t.cross(ref).normalized() * (w / 2)
    u = t.cross(s).normalized() * ((h or w) / 2)
    c = [p0 - s - u, p1 - s - u, p1 + s - u, p0 + s - u, p0 - s + u, p1 - s + u, p1 + s + u, p0 + s + u]
    i = [b.v(p) for p in c]
    for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
        b.f([i[k] for k in f], cols=[col] * 4)


def ring_xy(b, center, r, w, h, n=48, col=1.0):
    """A flat ring in the Blender XY plane (lies flat in Roblox XZ) at center."""
    c = Vector(center)
    o, inn = [], []
    for k in range(n):
        a = k / n * TAU
        dx, dy = math.cos(a), math.sin(a)
        o.append((b.v(c + Vector((dx * (r + w / 2), dy * (r + w / 2), -h / 2))),
                  b.v(c + Vector((dx * (r + w / 2), dy * (r + w / 2), h / 2)))))
        inn.append((b.v(c + Vector((dx * (r - w / 2), dy * (r - w / 2), -h / 2))),
                    b.v(c + Vector((dx * (r - w / 2), dy * (r - w / 2), h / 2)))))
    for k in range(n):
        k2 = (k + 1) % n
        b.f([o[k][1], o[k2][1], inn[k2][1], inn[k][1]], cols=[col] * 4)
        b.f([inn[k][0], inn[k2][0], o[k2][0], o[k][0]], cols=[col] * 4)
        b.f([o[k][0], o[k2][0], o[k2][1], o[k][1]], cols=[col] * 4)
        b.f([inn[k][1], inn[k2][1], inn[k2][0], inn[k][0]], cols=[col] * 4)


def octa(b, c, r, col=1.0):
    """A small diamond (octahedron) at c."""
    c = Vector(c)
    px, nx = b.v(c + Vector((r, 0, 0))), b.v(c - Vector((r, 0, 0)))
    py, ny = b.v(c + Vector((0, r, 0))), b.v(c - Vector((0, r, 0)))
    pz, nz = b.v(c + Vector((0, 0, r))), b.v(c - Vector((0, 0, r)))
    for a, bb in ((px, py), (py, nx), (nx, ny), (ny, px)):
        b.f([a, bb, pz], cols=[col] * 3)
        b.f([bb, a, nz], cols=[col] * 3)


# ===== TechPylon =====

def pylon(name):
    b = K.Builder()
    sides, r, h = 6, 0.22, 4.0
    rings = []
    for z, rs in ((0.0, 1.15), (0.25, 1.0), (h - 0.7, 0.9), (h - 0.55, 1.05)):
        ring = []
        for k in range(sides):
            a = k / sides * TAU + 0.26
            rr = r * rs * (1 + 0.05 * K.n1(k * 1.9 + z, 4.2))
            ring.append(b.v((math.cos(a) * rr, math.sin(a) * rr, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(sides):
            k2 = (k + 1) % sides
            c = 0.7 + 0.1 * i
            b.f([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]], cols=[c, c, c + 0.1, c + 0.1])
    apex = b.v((0.02, 0, h))
    for k in range(sides):
        b.f([rings[-1][k], rings[-1][(k + 1) % sides], apex], cols=[1.0] * 3)
    foot = b.v((0, 0, -0.08))
    for k in range(sides):
        b.f([rings[0][(k + 1) % sides], rings[0][k], foot], cols=[0.6] * 3)
    # floating collars
    for z, rr in ((1.0, 0.42), (2.0, 0.38), (3.0, 0.46)):
        ring_xy(b, (0, 0, z), rr, 0.05, 0.06, n=36)
    # three emitter prongs near the top, pointing out and a little up
    for k in range(3):
        a = k / 3 * TAU
        d = Vector((math.cos(a), math.sin(a), 0.35)).normalized()
        base = Vector((math.cos(a) * r * 0.8, math.sin(a) * r * 0.8, h - 1.0))
        box_between(b, base, base + d * 0.45, 0.06, col=0.9)
        octa(b, base + d * 0.5, 0.07)
    return b.build(name, smooth=False)


# ===== TechLanceHead =====

def lance_head(name):
    b = K.Builder()
    sides = 6
    L = 3.0
    prof = ((0.0, 0.16), (0.15, 0.2), (1.1, 0.17), (2.2, 0.09))
    rings = []
    for z, rr in prof:
        ring = []
        for k in range(sides):
            a = k / sides * TAU
            ring.append(b.v((math.cos(a) * rr, math.sin(a) * rr * 0.75, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(sides):
            k2 = (k + 1) % sides
            b.f([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]], cols=[0.75, 0.75, 0.95, 0.95])
    apex = b.v((0, 0, L))
    for k in range(sides):
        b.f([rings[-1][k], rings[-1][(k + 1) % sides], apex], cols=[1.0] * 3)
    back = b.v((0, 0, -0.1))
    for k in range(sides):
        b.f([rings[0][(k + 1) % sides], rings[0][k], back], cols=[0.6] * 3)
    # two swept side blades (thin, in the x-z plane), tips pointing back
    for sgn in (1, -1):
        p = [Vector((sgn * 0.15, 0, 1.6)), Vector((sgn * 0.62, 0, 0.55)), Vector((sgn * 0.5, 0, 0.2)),
             Vector((sgn * 0.17, 0, 0.7))]
        t = 0.035
        lo = [b.v(q - Vector((0, t, 0))) for q in p]
        hi = [b.v(q + Vector((0, t, 0))) for q in p]
        b.f(hi, cols=[0.95] * 4)
        b.f(lo[::-1], cols=[0.95] * 4)
        for k in range(4):
            k2 = (k + 1) % 4
            b.f([lo[k], lo[k2], hi[k2], hi[k]], cols=[1.0] * 4)
    ring_xy(b, (0, 0, 0.12), 0.28, 0.05, 0.08, n=32)
    return b.build(name, smooth=False)


# ===== TechDomeRibs =====

def sph(r, lat, lon):
    return Vector((r * math.cos(lat) * math.cos(lon), r * math.cos(lat) * math.sin(lon), r * math.sin(lat)))


def dome_ribs(name):
    b = K.Builder()
    R, w = 1.0, 0.022
    n_mer, seg = 12, 10
    for m in range(n_mer):
        lon = m / n_mer * TAU
        for s in range(seg):
            a0, a1 = s / seg * (math.pi / 2), (s + 1) / seg * (math.pi / 2)
            if s == seg - 1:
                a1 = math.pi / 2 - 0.02
            box_between(b, sph(R, a0, lon), sph(R, a1, lon), w, col=0.9)
    for lat_k, lat in enumerate((0.02, 0.45, 0.9)):
        n = 48
        for k in range(n):
            box_between(b, sph(R, lat, k / n * TAU), sph(R, lat, (k + 1) / n * TAU), w * (1.3 if lat_k == 0 else 1))
        for m in range(n_mer):
            octa(b, sph(R, lat, m / n_mer * TAU), w * 2.2)
    octa(b, (0, 0, R), w * 3)
    return b.build(name, smooth=False)


# ===== TechOrbBands =====

def orb_bands(name):
    b = K.Builder()
    R, bw, bt = 1.0, 0.16, 0.06
    tilts = ((0, 0), (math.radians(90), 0), (math.radians(90), math.radians(90)))
    n = 72
    for bi, (tx, tz) in enumerate(tilts):
        def tf(p, tx=tx, tz=tz):
            x, y, z = p
            y, z = y * math.cos(tx) - z * math.sin(tx), y * math.sin(tx) + z * math.cos(tx)
            x, y = x * math.cos(tz) - y * math.sin(tz), x * math.sin(tz) + y * math.cos(tz)
            return Vector((x, y, z))
        outs, ins = [], []
        for k in range(n):
            a = k / n * TAU
            d = Vector((math.cos(a), math.sin(a), 0))
            rr = R + (0.035 if (k + bi * 2) % 6 < 2 else 0.0)  # notched rune teeth on the outer face
            outs.append((b.v(tf(d * rr + Vector((0, 0, -bw / 2)))), b.v(tf(d * rr + Vector((0, 0, bw / 2))))))
            ins.append((b.v(tf(d * (R - bt) + Vector((0, 0, -bw / 2)))),
                        b.v(tf(d * (R - bt) + Vector((0, 0, bw / 2))))))
        for k in range(n):
            k2 = (k + 1) % n
            c = 1.0 if (k + bi * 2) % 6 < 2 else 0.8
            b.f([outs[k][0], outs[k2][0], outs[k2][1], outs[k][1]], cols=[c] * 4)
            b.f([ins[k][1], ins[k2][1], ins[k2][0], ins[k][0]], cols=[0.7] * 4)
            b.f([outs[k][1], outs[k2][1], ins[k2][1], ins[k][1]], cols=[0.85] * 4)
            b.f([ins[k][0], ins[k2][0], outs[k2][0], outs[k][0]], cols=[0.85] * 4)
    return b.build(name, smooth=False)


# ===== TechVortexArms =====

def vortex_arms(name):
    b = K.Builder()
    arms, nu = 4, 40
    h = 0.03
    for arm in range(arms):
        a0 = arm / arms * TAU
        left, right = [], []
        for i in range(nu + 1):
            u = i / nu
            r = 1.0 - 0.88 * u
            a = a0 + u * TAU * 0.68
            c = Vector((math.cos(a) * r, math.sin(a) * r, 0))
            tang = Vector((-math.sin(a), math.cos(a), 0))
            w = 0.16 * math.sin(math.pi * min(1.0, u * 1.25 + 0.05)) ** 0.7 + 0.01
            left.append((b.v(c + tang * w / 2 - Vector((0, 0, h))), b.v(c + tang * w / 2 + Vector((0, 0, h)))))
            right.append((b.v(c - tang * w / 2 - Vector((0, 0, h))), b.v(c - tang * w / 2 + Vector((0, 0, h)))))
        for i in range(nu):
            col = 0.7 + 0.3 * (i / nu)
            b.f([left[i][1], left[i + 1][1], right[i + 1][1], right[i][1]], cols=[col] * 4)
            b.f([right[i][0], right[i + 1][0], left[i + 1][0], left[i][0]], cols=[col] * 4)
            b.f([left[i][0], left[i + 1][0], left[i + 1][1], left[i][1]], cols=[col] * 4)
            b.f([right[i][1], right[i + 1][1], right[i + 1][0], right[i][0]], cols=[col] * 4)
        b.f([left[0][0], left[0][1], right[0][1], right[0][0]], cols=[0.7] * 4)
        b.f([right[nu][0], right[nu][1], left[nu][1], left[nu][0]], cols=[1.0] * 4)
    return b.build(name, smooth=False)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "TechPylon": pylon("TechPylon"),
        "TechLanceHead": lance_head("TechLanceHead"),
        "TechDomeRibs": dome_ribs("TechDomeRibs"),
        "TechOrbBands": orb_bands("TechOrbBands"),
        "TechVortexArms": vortex_arms("TechVortexArms"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[rtech3] %-15s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitRTech3.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitRTech3.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.75, 1.0, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 3.2, 0, 0)
        ob.rotation_euler = (math.radians(-25), 0, math.radians(-20))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 17
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (6.4, -20, 0.3)
    cam.rotation_euler = (math.radians(88), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 600
    scene.render.filepath = os.path.join(K.RENDER_DIR, "rtech3_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitRTech3.blend"))


if __name__ == "__main__":
    main()
