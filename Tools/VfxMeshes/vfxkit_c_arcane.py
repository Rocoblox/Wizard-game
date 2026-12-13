"""Phase C arcane meshes (Docs/VfxReference/PHASE_C_BRIEF.md), built with the helpers in vfxkit.py.

Arcane reads as crisp geometry: thin rune lines, crystal facets, clean breaks.
Exported alone as Assets/Export/VfxMeshes/VfxKitArcaneC.fbx (+ VfxKitArcaneC.json with the Roblox sizes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_c_arcane.py

Axes: Blender +Z = Roblox up, Blender -Y = Roblox forward (-Z). The importer turns meshes 180 degrees about Y
(Roblox X = -Blender x, Roblox Z = +Blender y).

Meshes:
  RuneSigil     a flat magic circle (lies in Roblox XZ, thin along Y), radius 1: a double outer ring, 24 tick marks
                and 8 simple glyphs (chevrons, bars, hooks, diamonds) between the rings, an inner ring, a ring of 12
                small diamonds, a middle ring, 6 spokes with small ticks to a tiny centre ring. Crisp thin lines,
                so it reads drawn in Neon. Kids' game (2026-12-10): NO stars, pentagrams, hexagrams or crosses.
  CrystalPanel  a thin crystalline wall panel, 2 wide (X) x 2 tall (Y), ~0.2 thick (Z): a slab with faceted
                (flat-shaded) faces on both sides, a jagged crystal top edge and a few crystals growing out of its
                foot. Stretch X/Y to the wall size.
  LanceShardA/B/C  broken pieces of the ArcaneLance crystal: hexagonal prism pieces with slanted, chipped break
                faces; A keeps the point, B is a middle piece with a splinter, C a short chunk. Long along Y.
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
PI = math.pi


# ===== RuneSigil =====

def bar(b, p0, p1, w, h, col=1.0):
    """A thin flat box from p0 to p1 in the Blender XY plane: width w, height h (along Z)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0)
    d.z = 0
    if d.length < 1e-6:
        return
    s = Vector((-d.y, d.x, 0)).normalized() * (w / 2)
    z = Vector((0, 0, h / 2))
    c = [p0 - s - z, p1 - s - z, p1 + s - z, p0 + s - z, p0 - s + z, p1 - s + z, p1 + s + z, p0 + s + z]
    i = [b.v(p) for p in c]
    for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
        b.f([i[k] for k in f], cols=[col] * 4)


def ring(b, r, w, h, n=96, col=1.0):
    """A flat ring (annulus box) of radius r, width w, height h."""
    o, inn = [], []
    for k in range(n):
        a = k / n * TAU
        dx, dy = math.cos(a), math.sin(a)
        o.append((b.v((dx * (r + w / 2), dy * (r + w / 2), -h / 2)), b.v((dx * (r + w / 2), dy * (r + w / 2), h / 2))))
        inn.append((b.v((dx * (r - w / 2), dy * (r - w / 2), -h / 2)), b.v((dx * (r - w / 2), dy * (r - w / 2), h / 2))))
    for k in range(n):
        k2 = (k + 1) % n
        b.f([o[k][1], o[k2][1], inn[k2][1], inn[k][1]], cols=[col] * 4)  # top
        b.f([inn[k][0], inn[k2][0], o[k2][0], o[k][0]], cols=[col] * 4)  # bottom
        b.f([o[k][0], o[k2][0], o[k2][1], o[k][1]], cols=[col] * 4)  # outer wall
        b.f([inn[k][1], inn[k2][1], inn[k2][0], inn[k][0]], cols=[col] * 4)  # inner wall


def diamond(b, c, r, h, col=1.0):
    c = Vector(c)
    pts = [c + Vector((r, 0, 0)), c + Vector((0, r, 0)), c + Vector((-r, 0, 0)), c + Vector((0, -r, 0))]
    lo = [b.v(p - Vector((0, 0, h / 2))) for p in pts]
    hi = [b.v(p + Vector((0, 0, h / 2))) for p in pts]
    b.f(hi, cols=[col] * 4)
    b.f(lo[::-1], cols=[col] * 4)
    for k in range(4):
        k2 = (k + 1) % 4
        b.f([lo[k], lo[k2], hi[k2], hi[k]], cols=[col] * 4)


def polar(r, a):
    return Vector((r * math.cos(a), r * math.sin(a), 0))


def rune_sigil(name, seed=71):
    rng = random.Random(seed)
    b = K.Builder()
    H = 0.03  # line height (Roblox Y thickness)
    W = 0.028  # line width
    ring(b, 0.985, 0.03, H)  # double outer ring
    ring(b, 0.90, 0.018, H, col=0.9)
    ring(b, 0.62, 0.022, H)  # inner ring
    ring(b, 0.09, 0.016, H, n=32)  # centre ring
    # 24 tick marks between the outer rings
    for k in range(24):
        a = k / 24 * TAU
        long = k % 3 == 0
        bar(b, polar(0.91, a), polar(0.975 if long else 0.95, a), W * 0.6, H, col=0.85)
    # 8 angular glyphs in the band between the rings (each a little different)
    for k in range(8):
        a = (k + 0.5) / 8 * TAU
        r0, r1 = 0.67, 0.85
        t = Vector((-math.sin(a), math.cos(a), 0)) * 0.06  # along the ring
        base = polar(r0 + 0.02, a)
        top = polar(r1 - 0.02, a)
        bar(b, base, top, W * 0.7, H)  # the stem
        kind = k % 4
        mid = (base + top) / 2
        if kind == 0:  # an arrow head
            bar(b, top, mid + t, W * 0.6, H)
            bar(b, top, mid - t, W * 0.6, H)
        elif kind == 1:  # a second, shorter stem beside it (two bars)
            bar(b, base + t * 0.7 + (top - base) * 0.2, top + t * 0.7 - (top - base) * 0.2, W * 0.6, H)
        elif kind == 2:  # a hooked stroke
            bar(b, top, top + t, W * 0.6, H)
            bar(b, top + t, top + t - (top - base) * 0.35, W * 0.6, H)
            bar(b, base, base - t, W * 0.6, H)
        else:  # a small diamond on the stem
            diamond(b, mid, 0.035 + rng.uniform(0, 0.01), H * 1.2)
    # a ring of 12 small diamonds, a middle ring, and 6 spokes (each with a small tick) to the centre ring
    for k in range(12):
        diamond(b, polar(0.52, k / 12 * TAU), 0.03 if k % 2 else 0.042, H * 1.3)
    ring(b, 0.42, 0.016, H, n=72, col=0.9)
    for k in range(6):
        a = k / 6 * TAU + PI / 6
        bar(b, polar(0.1, a), polar(0.42, a), W * 0.55, H, col=0.8)
        tk = Vector((-math.sin(a), math.cos(a), 0)) * 0.035
        bar(b, polar(0.27, a) - tk, polar(0.27, a) + tk, W * 0.5, H, col=0.8)
    return b.build(name, smooth=False)


# ===== CrystalPanel =====

def crystal_panel(name, seed=73):
    rng = random.Random(seed)
    W, Hh, T = 2.0, 2.0, 0.12
    nu, nv = 14, 14
    # jagged top: a few crystal points
    tops = [0.0] * (nu + 1)
    for i in range(nu + 1):
        tops[i] = 0.08 * K.n1(i * 1.3, seed) + (0.16 if i % 3 == 1 else 0.0) * rng.uniform(0.4, 1.0)

    def facet(u, v, side):
        # piecewise facet depth: quantised noise makes flat crystal planes on each face
        q = K.n1(math.floor(u * 6) * 3.1 + math.floor(v * 6) * 7.3, seed + side)
        return 0.035 * q + 0.02 * K.n1(u * 9 + v * 4, seed + 5 + side)

    b = K.Builder()
    front, back = [], []
    for i in range(nu + 1):
        u = i / nu
        rf, rb = [], []
        for j in range(nv + 1):
            v = j / nv
            x = (u - 0.5) * W
            z = v * (Hh + (tops[i] if j == nv else 0.0) * (1 if j == nv else 0))
            if j == nv:
                z = Hh + tops[i]
            thin = 1.0 - 0.55 * K.smoothstep(0.7, 1.0, v)  # thinner toward the top edge
            yf = -(T / 2 + facet(u, v, 0)) * thin
            yb = (T / 2 + facet(u, v, 1)) * thin
            c = 0.75 + 0.25 * v
            rf.append((b.v((x, yf, z)), c))
            rb.append((b.v((x, yb, z)), c))
        front.append(rf)
        back.append(rb)
    for i in range(nu):
        for j in range(nv):
            a, bb, c, d = front[i][j], front[i + 1][j], front[i + 1][j + 1], front[i][j + 1]
            # split each quad in two triangles so the facets read as crystal planes
            b.f([a[0], bb[0], c[0]], cols=[a[1], bb[1], c[1]])
            b.f([a[0], c[0], d[0]], cols=[a[1], c[1], d[1]])
            a, bb, c, d = back[i][j], back[i + 1][j], back[i + 1][j + 1], back[i][j + 1]
            b.f([c[0], bb[0], a[0]], cols=[c[1], bb[1], a[1]])
            b.f([d[0], c[0], a[0]], cols=[d[1], c[1], a[1]])
    # walls round the edge
    for i in range(nu):
        for j in (0, nv):
            b.f([front[i][j][0], back[i][j][0], back[i + 1][j][0], front[i + 1][j][0]], cols=[0.7] * 4)
    for j in range(nv):
        for i in (0, nu):
            b.f([front[i][j][0], front[i][j + 1][0], back[i][j + 1][0], back[i][j][0]], cols=[0.7] * 4)
    parts = [b.build(name + "_slab", smooth=False)]
    # crystals growing out of its foot, both faces
    for k in range(7):
        x = (k / 6 - 0.5) * W * 0.9 + rng.uniform(-0.08, 0.08)
        side = -1 if k % 2 == 0 else 1
        base = Vector((x, side * T * 0.4, 0.02))
        d = Vector((rng.uniform(-0.25, 0.25), side * rng.uniform(0.35, 0.6), 1.0)).normalized()
        parts.append(K.prism_crystal(name + "_c%d" % k, base, d, rng.uniform(0.35, 0.7), rng.uniform(0.06, 0.1),
                                     sides=5, tip=0.32, jitter=0.12, seed=k * 2.3))
    ob = K.join(name, parts)
    for poly in ob.data.polygons:
        poly.use_smooth = False
    return ob


# ===== LanceShards =====

def shard(name, length, radius, cut0, cut1, point=False, seed=0.0, chip=0.08):
    """A piece of a hexagonal crystal along Blender Z: slanted break faces at both ends (cut = (tilt, dir)),
    or a point at the top end."""
    b = K.Builder()
    sides = 6
    rings = []
    for end, (tilt, ang) in ((0, cut0), (1, cut1)):
        ring_ = []
        n = Vector((math.cos(ang), math.sin(ang), 0))
        for k in range(sides):
            a = k / sides * TAU + 0.3
            off = Vector((math.cos(a), math.sin(a), 0)) * radius * (1 + 0.05 * K.n1(k * 2.1 + end, seed))
            z = end * length + math.tan(tilt) * off.dot(n) + chip * radius * K.n1(k * 3.7 + end * 5, seed + 1)
            ring_.append(b.v(off + Vector((0, 0, z))))
        rings.append(ring_)
    for k in range(sides):
        k2 = (k + 1) % sides
        b.f([rings[0][k], rings[0][k2], rings[1][k2], rings[1][k]], cols=[0.8, 0.8, 0.95, 0.95])
    # bottom break face (a fan to a slightly sunk centre: a chipped, not glassy-flat, break)
    c0 = b.v(Vector((0, 0, -0.04 * radius)))
    for k in range(sides):
        b.f([rings[0][(k + 1) % sides], rings[0][k], c0], cols=[1.0] * 3)
    if point:
        apex = b.v(Vector((0.04 * radius, 0, length + radius * 2.2)))
        for k in range(sides):
            b.f([rings[1][k], rings[1][(k + 1) % sides], apex], cols=[0.95, 0.95, 1.0])
    else:
        c1 = b.v(Vector((0, 0, length + 0.04 * radius)))
        for k in range(sides):
            b.f([rings[1][k], rings[1][(k + 1) % sides], c1], cols=[1.0] * 3)
    return b.build(name, smooth=False)


def lance_shards():
    out = {}
    r = 0.25  # the ArcaneLance core radius
    out["LanceShardA"] = shard("LanceShardA", 0.9, r, (0.5, 0.4), (0.0, 0.0), point=True, seed=1)
    mid = shard("LanceShardB_main", 1.2, r, (0.45, 2.0), (0.55, 4.6), seed=2)
    spl = K.prism_crystal("LanceShardB_s", Vector((0.15, 0.05, 0.5)), (0.6, 0.15, 1.0), 0.5, 0.06, sides=5,
                          tip=0.4, jitter=0.1, seed=3.3)
    out["LanceShardB"] = K.join("LanceShardB", [mid, spl])
    out["LanceShardC"] = shard("LanceShardC", 0.45, r * 0.9, (0.6, 1.1), (0.4, 3.9), seed=3, chip=0.15)
    for ob in out.values():
        for poly in ob.data.polygons:
            poly.use_smooth = False
    return out


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "RuneSigil": rune_sigil("RuneSigil"),
        "CrystalPanel": crystal_panel("CrystalPanel"),
    }
    objs.update(lance_shards())
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[arcaneC] %-13s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitArcaneC.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitArcaneC.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.55, 0.75, 1.0, 1)
    for i, (name, ob) in enumerate(sorted(objs.items())):
        ob.data.materials.append(mat)
        ob.location = (i * 3.0, 0, 0)
        ob.rotation_euler = (math.radians(55 if name == "RuneSigil" else -20), 0, math.radians(-20))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 17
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
    scene.render.resolution_y = 500
    scene.render.filepath = os.path.join(K.RENDER_DIR, "arcaneC_meshes.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitArcaneC.blend"))


if __name__ == "__main__":
    main()
