"""Epic pilot, Element techniques 2 (Docs/VfxReference/EPIC_PILOT_BRIEF.md, 2026-12-10): the meshes for Earth
Bulldozer, Wind Vortex, Light Dome, Fire Lance and Frost Cage.

Built from vfxkit.py's helpers (Builder, sheet, tube, prism_crystal, join, centre). Exported alone so the upload
doesn't touch the rest.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_epic_tech2.py
Output: Assets/Export/VfxMeshes/VfxKitEpicTech2.fbx + VfxKitEpicTech2.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitEpicTech2.blend, Assets/Blender/VfxMeshes/Renders/epic_tech2_meshes.png.

Axes: Blender +Z = Roblox +Y (up); Roblox X = -Blender x, Roblox Z = +Blender y (Roblox forward -Z = Blender -y).
Every mesh is centred on its bounding box.

Meshes:
  EpicRampart      Earth Bulldozer: a heaped rampart of ~30 broken, flat-faced rock blocks in three courses,
                   2 wide x ~1.5 tall x ~1.1 deep, its front (Roblox -Z) raked back like a plough prow with a row
                   of jagged toe stones along the bottom. Real gaps between the blocks for the molten core.
  EpicRampartCore  the same rampart's molten core: the convex hull of all the blocks (same bounding box), drawn
                   Neon at 94 % inside the rock so the glow only shows through the seams (Earth.rockWithCore).
  EpicWindGlobe    Wind Vortex: 7 thin frayed wind ribbons spiralling round a sphere (radius 1) from pole to pole,
                   each 1.3 turns, like a ball of wound-up wind. Drawn pale and see-through, spun.
  EpicSunCrown     Light Dome: 22 thin tapering blades of light rising from a ring (radius 1) and curving in over
                   the top like a cathedral of sun rays, tips not meeting (an open eye at the top), long and short
                   in turn, on a thin foot ring. Base at -Y/2.
  EpicFlameLance   Fire Lance: a needle of fire along +Y (tip at +Y/2) with three flame ribbons twisting back from
                   the tip, flaring out at the back into ragged licks. Drawn Neon see-through over fire particles.
  EpicIceBars      Frost Cage: one side of an ice cage, 2 wide x ~2.2 tall: 7 hexagonal ice crystal bars of
                   uneven height with pointed tops, a jagged crystal ridge along the foot and two thin crossing
                   icicle braces. Base at -Y/2.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau
rng = random.Random(5521)


def const(r):
    return lambda u, a: r


# ---------------------------------------------------------------------------------------------- EpicRampart

def rock_block(b, c, size, jitter, rake=0.0):
    """A faceted rock block (a box with jittered corners) centred at c; rake leans its top back (+y)."""
    sx, sy, sz = size
    corners = []
    for dz in (-1, 1):
        for dy in (-1, 1):
            for dx in (-1, 1):
                p = Vector((dx * sx / 2, dy * sy / 2, dz * sz / 2))
                p += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * jitter
                if dz > 0:
                    p.y += rake
                corners.append(b.v(Vector(c) + p))
    # 0..3 bottom (dz -1), 4..7 top; index = dx + 2 * dy (+4 for top)
    def ix(dx, dy, dz):
        return corners[(1 if dx > 0 else 0) + (2 if dy > 0 else 0) + (4 if dz > 0 else 0)]

    shade_top, shade_side, shade_bot = 1.0, 0.8, 0.55
    b.f([ix(-1, -1, 1), ix(1, -1, 1), ix(1, 1, 1), ix(-1, 1, 1)], cols=[shade_top] * 4)
    b.f([ix(-1, 1, -1), ix(1, 1, -1), ix(1, -1, -1), ix(-1, -1, -1)], cols=[shade_bot] * 4)
    b.f([ix(-1, -1, -1), ix(1, -1, -1), ix(1, -1, 1), ix(-1, -1, 1)], cols=[shade_side] * 4)
    b.f([ix(1, 1, -1), ix(-1, 1, -1), ix(-1, 1, 1), ix(1, 1, 1)], cols=[shade_side * 0.9] * 4)
    b.f([ix(-1, 1, -1), ix(-1, -1, -1), ix(-1, -1, 1), ix(-1, 1, 1)], cols=[shade_side] * 4)
    b.f([ix(1, -1, -1), ix(1, 1, -1), ix(1, 1, 1), ix(1, -1, 1)], cols=[shade_side] * 4)


def rampart():
    b = K.Builder()
    gap = 0.045
    # three courses, each shorter and further back (a raked, heaped prow); front = Blender -y
    courses = [
        # (z centre, height, depth, y centre, count)
        (-0.55, 0.42, 1.05, 0.0, 6),
        (-0.12, 0.40, 0.85, 0.12, 5),
        (0.30, 0.42, 0.62, 0.24, 4),
    ]
    for ci, (zc, hz, dy, yc, n) in enumerate(courses):
        width = 2.0 - ci * 0.12
        x = -width / 2
        widths = [rng.uniform(0.7, 1.3) for _ in range(n)]
        total = sum(widths)
        for wi in widths:
            w = wi / total * width
            cx = x + w / 2
            x += w
            rake = 0.08 + ci * 0.04
            rock_block(b, (cx, yc + rng.uniform(-0.04, 0.04), zc + rng.uniform(-0.03, 0.03)),
                       (w - gap, dy - gap, hz - gap), 0.05, rake=rake)
    # a cap of jagged stones on top
    for k in range(5):
        cx = -0.7 + k * 0.35 + rng.uniform(-0.05, 0.05)
        rock_block(b, (cx, 0.3, 0.6 + rng.uniform(-0.02, 0.04)), (0.28, 0.4, 0.2 + rng.uniform(0, 0.1)), 0.05)
    # the toe: jagged stones along the front foot (the cutting edge)
    for k in range(9):
        cx = -0.92 + k * 0.23
        rock_block(b, (cx, -0.6, -0.7), (0.2, 0.22, 0.16 + rng.uniform(0, 0.08)), 0.04, rake=-0.06)
    return b.build("EpicRampart", smooth=False)


def hull_of(src, name, shrink=1.0):
    """A closed convex hull of an object's vertices (same bounding box when shrink = 1)."""
    bm = bmesh.new()
    for v in src.data.vertices:
        bm.verts.new(v.co * shrink)
    bm.verts.ensure_lookup_table()
    bmesh.ops.convex_hull(bm, input=bm.verts)
    # drop loose bits the hull didn't use
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    uv = bm.loops.layers.uv.new("UVMap")
    col = bm.loops.layers.float_color.new("Col")
    for f in bm.faces:
        f.smooth = False
        for loop in f.loops:
            loop[uv].uv = (0.5, 0.5)
            loop[col] = (1, 1, 1, 1)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ---------------------------------------------------------------------------------------------- EpicWindGlobe

def wind_globe():
    parts = []
    ribbons = 7
    for k in range(ribbons):
        phase = k / ribbons * TAU
        turns = 1.3
        half_w = 0.035 + 0.02 * (k % 3)
        lat0, lat1 = -1.25, 1.25  # radians: stops short of the poles

        def fn(u, v, phase=phase, turns=turns, half_w=half_w):
            lat = lat0 + (lat1 - lat0) * u
            lon = phase + turns * TAU * u
            # the ribbon's width runs along the latitude, frayed: narrower at both ends
            w = half_w * math.sin(math.pi * u) ** 0.6 + 0.01
            lat2 = lat + (v - 0.5) * 2 * w
            r = 1.0 + 0.04 * math.sin(u * 9 + k)
            return (r * math.cos(lat2) * math.cos(lon), r * math.cos(lat2) * math.sin(lon), r * math.sin(lat2))

        parts.append(K.sheet("wg_ribbon", fn, 56, 2, lambda u, v: 0.018, smooth=True,
                             col=lambda u, v: 0.7 + 0.3 * math.sin(math.pi * u)))
    return K.join("EpicWindGlobe", parts)


# ---------------------------------------------------------------------------------------------- EpicSunCrown

def sun_crown():
    parts = []
    blades = 22
    for k in range(blades):
        a = k / blades * TAU
        tall = k % 2 == 0
        phi_max = math.radians(74 if tall else 52)  # how far over the top it curls
        base_w = 0.06 if tall else 0.045

        def fn(u, v, a=a, phi_max=phi_max, base_w=base_w):
            phi = phi_max * u
            r = math.cos(phi)
            z = math.sin(phi)
            w = base_w * (1 - u) ** 0.8 + 0.004  # tapers to a needle
            da = (v - 0.5) * 2 * w / max(r, 0.2)
            aa = a + da + 0.12 * u  # a slight twist as it rises
            return (r * math.cos(aa), r * math.sin(aa), z)

        parts.append(K.sheet("sc_blade", fn, 18, 1, lambda u, v: 0.022 * (1 - 0.7 * u), smooth=True,
                             col=lambda u, v: 1.0 - 0.3 * u))
    # the foot ring
    parts.append(K.tube("sc_foot", lambda u: (math.cos(u * TAU), math.sin(u * TAU), 0.0), const(0.03), 88, 5,
                        smooth=True, cap0=False, cap1=False))
    return K.join("EpicSunCrown", parts)


# ---------------------------------------------------------------------------------------------- EpicFlameLance

def flame_lance():
    parts = []
    length = 3.6
    # the needle: tip at +z
    parts.append(K.tube("fl_core", lambda u: (0, 0, length / 2 - length * u),
                        lambda u, a: 0.02 + 0.13 * min(u * 1.6, 1) * (1 - 0.45 * u), 30, 8, smooth=True))
    for k in range(3):
        phase = k / 3 * TAU

        def fn(u, v, phase=phase, k=k):
            # u = 0 at the tip, 1 at the back; the ribbon's centre winds round the needle, widening
            z = length / 2 - 0.2 - (length - 0.1) * u
            rad = 0.04 + 0.42 * u ** 1.3
            ang = phase + 1.1 * TAU * u
            w = 0.03 + 0.34 * u ** 1.2
            # ragged licks at the back edge
            if u > 0.8:
                w *= 1 + 0.35 * math.sin(v * 17 + k * 3) * (u - 0.8) / 0.2
            ca, sa = math.cos(ang), math.sin(ang)
            off = (v - 0.5) * 2 * w
            # the width runs round the axis (a curling flame sheet), flaring outward at the back
            return ((rad + off * 0.35 * u) * ca - off * sa, (rad + off * 0.35 * u) * sa + off * ca, z + off * 0.2 * u)

        parts.append(K.sheet("fl_rib", fn, 40, 4, lambda u, v: 0.03 * (1 - 0.6 * u), smooth=True,
                             col=lambda u, v: 1.0 - 0.45 * u))
    return K.join("EpicFlameLance", parts)


# ---------------------------------------------------------------------------------------------- EpicIceBars

def ice_bars():
    parts = []
    n = 7
    for i in range(n):
        x = -0.9 + i * (1.8 / (n - 1)) + rng.uniform(-0.03, 0.03)
        length = rng.uniform(1.75, 2.15)
        lean = Vector((rng.uniform(-0.08, 0.08), rng.uniform(-0.05, 0.05), 1)).normalized()
        parts.append(K.prism_crystal("ib_bar", (x, 0, -1.0), lean, length, 0.085 + rng.uniform(0, 0.03),
                                     sides=6, tip=0.16, jitter=0.1, seed=i * 1.3))
    # the jagged foot ridge: short crystals leaning out both ways
    for k in range(16):
        x = -0.95 + k * (1.9 / 15)
        out = Vector((rng.uniform(-0.4, 0.4), rng.choice((-1, 1)) * rng.uniform(0.4, 0.9), 1)).normalized()
        parts.append(K.prism_crystal("ib_foot", (x, 0, -1.02), out, rng.uniform(0.25, 0.55),
                                     rng.uniform(0.05, 0.09), sides=5, tip=0.35, jitter=0.12, seed=k * 0.7))
    # two crossing icicle braces
    for s in (-1, 1):
        p0 = Vector((-0.85 * s, 0.03 * s, -0.55))
        p1 = Vector((0.85 * s, 0.03 * s, 0.55))
        d = p1 - p0
        parts.append(K.prism_crystal("ib_brace", p0, d, d.length, 0.04, sides=5, tip=0.12, jitter=0.08, seed=s))
    return K.join("EpicIceBars", parts)


# ---------------------------------------------------------------------------------------------- export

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
    ramp = rampart()
    core = hull_of(ramp, "EpicRampartCore")
    objs = {
        "EpicRampart": ramp,
        "EpicRampartCore": core,
        "EpicWindGlobe": wind_globe(),
        "EpicSunCrown": sun_crown(),
        "EpicFlameLance": flame_lance(),
        "EpicIceBars": ice_bars(),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    # the rampart and its core share one box: centre both on the rampart's centre
    size, c = K.centre(ramp)
    for v in core.data.vertices:
        v.co -= c
    for name, ob in objs.items():
        if name != "EpicRampart" and name != "EpicRampartCore":
            size, _ = K.centre(ob)
        else:
            xs = [v.co.x for v in ob.data.vertices]
            ys = [v.co.y for v in ob.data.vertices]
            zs = [v.co.z for v in ob.data.vertices]
            size = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[epic_tech2] %-16s tris %5d  roblox size %.3f x %.3f x %.3f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitEpicTech2.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitEpicTech2.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitEpicTech2.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "epic_tech2_meshes.png"))


if __name__ == "__main__":
    main()
