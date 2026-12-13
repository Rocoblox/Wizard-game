"""Earth meshes for the Phase C roll-out (Docs/VfxReference/PHASE_C_BRIEF.md, 2026-12-10): heavy carved rock with
gaps between its pieces, so a glowing molten "core" mesh inside it shows through the seams (earth's bright core,
cooling gold -> amber -> dark in the game).

Built from vfxkit.py's helpers (Builder, ico, join, centre). Exported alone so the upload doesn't touch the rest.

Run:  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_c_earth.py
Output: Assets/Export/VfxMeshes/VfxKitEarthC.fbx + VfxKitEarthC.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitEarthC.blend, Assets/Blender/VfxMeshes/Renders/earth_c_meshes.png.

Axes: Blender +Z = Roblox +Y (up); the importer turns the mesh 180 degrees about Y (Roblox X = -Blender x,
Roblox Z = +Blender y), so Blender -y = Roblox -Z = the LookVector. Every mesh is centred on its bounding box.

Pairs: each "<Name>Core" has EXACTLY the same bounding box as "<Name>" (four tiny specks sit inside the rock at the
box corners), so in the game the core gets the same CFrame and the same Size as the rock and lines up with it.

Meshes:
  StrataPillar  a column of 7 stacked strata (sediment layers), each its own chipped slab, shifted and turned a
                little, with open seams between them; a flared foot and a broken, jagged top. ~2.0 x 6.0 x 2.0.
                Base = -Y/2. Rock Pillar.
  StrataCore    the molten core inside it: a rough column filling the seams. Drawn Neon.
  SpikeCluster  a broken rock mound with 7 jagged faceted spikes bursting out of it, the main one tall and the
                rest leaning out. ~2.4 x 2.8 x 2.3. Base = -Y/2. Spike Line's end, Rock Pillar's foot, Burrow.
  FracturedSlab a wall slab cracked into ~16 irregular blocks with open seams, a broken jagged top edge, chipped
                faces. Proportions of the Stone Wall (14 x 9 x 2): ~2.0 x 1.4 x 0.32. Stone Wall.
  SlabCore      the molten sheet inside it, filling the seams. Drawn Neon.
  CarvedFist    a clenched fist carved from separate stone blocks (palm, 4 x 3 finger segments, thumb, a wrist
                stump with a broken end), knuckles toward Roblox -Z (the LookVector); seams between the blocks.
                ~1.4 x 1.2 x 2.4. Stone Fist.
  FistCore      the molten core inside it. Drawn Neon.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau
rng = random.Random(4242)


# ---------------------------------------------------------------------------------------------- helpers

def shade_all(ob, fn):
    """Vertex colour from fn(position) (0..1 grey)."""
    cl = ob.data.color_attributes.get("Col")
    if not cl:
        return
    me = ob.data
    if cl.domain == "CORNER":
        for poly in me.polygons:
            for li in poly.loop_indices:
                p = me.vertices[me.loops[li].vertex_index].co
                s = max(0.0, min(1.0, fn(p)))
                cl.data[li].color = (s, s, s, 1)
    else:
        for i, v in enumerate(me.vertices):
            s = max(0.0, min(1.0, fn(v.co)))
            cl.data[i].color = (s, s, s, 1)


def flat(ob):
    for poly in ob.data.polygons:
        poly.use_smooth = False
    return ob


def moved(ob, m):
    ob.data.transform(m)
    return ob


def rock_box(name, size, seed, cube=0.72, rough=0.07, cuts=3):
    """A carved, chipped block: an icosphere pushed toward a cube (flat faces, soft broken corners), noise on top,
    and a few flat chips cut off its corners."""
    r = random.Random(seed)
    chips = []
    for _ in range(cuts):
        n = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
        chips.append((n, r.uniform(0.78, 0.92)))

    def disp(d):
        m = max(abs(d.x), abs(d.y), abs(d.z))
        k = (1 - cube) + cube / max(m, 1e-3)
        k *= 1 + rough * noise.noise(d * 2.4 + Vector((seed, seed * 0.3, 1))) + rough * 0.5 * noise.noise(d * 6.0)
        p = d * k
        for n, dist in chips:
            h = p.dot(n)
            if h > dist:
                p = p - n * (h - dist)
        return p.length / max(d.length, 1e-6)

    ob = K.ico(name, 2, disp, smooth=False, scale=(size[0] / 2, size[1] / 2, size[2] / 2))
    return ob


def specks(name, lo, hi):
    """Four tiny tetrahedra whose outer points sit exactly on the box corners lo / hi (so the mesh gets this exact
    bounding box). They are microscopic and inside the rock."""
    b = K.Builder()
    corners = [Vector((lo.x, lo.y, lo.z)), Vector((hi.x, hi.y, hi.z)), Vector((lo.x, hi.y, hi.z)),
               Vector((hi.x, lo.y, lo.z))]
    c = (lo + hi) / 2
    for p in corners:
        inward = (c - p).normalized() * 0.004
        a = b.v(p)
        q1 = b.v(p + inward + Vector((0.002, 0, 0)))
        q2 = b.v(p + inward + Vector((0, 0.002, 0)))
        q3 = b.v(p + inward + Vector((0, 0, 0.002)))
        b.f([a, q1, q2])
        b.f([a, q2, q3])
        b.f([a, q3, q1])
        b.f([q1, q3, q2])
    return b.build(name)


def box(name, lo, hi):
    b = K.Builder()
    v = [b.v((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        b.f([v[i] for i in f])
    return b.build(name)


def bounds(ob):
    vs = [v.co for v in ob.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return lo, hi


def pair(rock, core, core_name):
    """Give the core the rock's exact bounding box (specks at the corners) and join them."""
    lo, hi = bounds(rock)
    sp = specks(core_name + "_sp", lo, hi)
    out = K.join(core_name, [core, sp])
    return out


# ---------------------------------------------------------------------------------------------- StrataPillar

def strata_pillar():
    layers = []
    z = 0.0
    thick = [0.95, 0.75, 1.0, 0.7, 0.9, 0.8, 0.9]
    gap = 0.07
    for i, t in enumerate(thick):
        base_r = 0.92 - 0.06 * i + (0.12 if i == 0 else 0.0)
        top_r = base_r * (0.96 if i < len(thick) - 1 else 0.55)
        sides = rng.randint(10, 13)
        b = K.Builder()
        ox, oy = rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12)
        tilt = Vector((rng.uniform(-0.09, 0.09), rng.uniform(-0.09, 0.09)))  # wedge: the layer is thicker on one side
        turn = rng.uniform(0, TAU)
        last = i == len(thick) - 1
        rings = []
        heights = (0.0, 0.1, t * 0.5, t - 0.1, t)
        insets = (0.86, 1.0, 0.97, 1.0, 0.84)
        for hi_, h in enumerate(heights):
            ring = []
            for k in range(sides):
                a = turn + k / sides * TAU + 0.18 * K.n1(k * 1.3, i)
                chip = 1 - 0.14 * max(0.0, K.n1(k * 3.7 + hi_ * 1.3, i + 20))
                rr = (base_r + (top_r - base_r) * (h / t)) * (1 + 0.16 * K.n1(k * 1.1 + i * 2.3, 3)) * insets[hi_] * chip
                zz = z + h + (tilt.x * math.cos(a) + tilt.y * math.sin(a)) * (h / t)
                if last and hi_ >= 3:  # the broken top: jagged teeth at uneven heights
                    zz = z + h * (0.55 + 0.45 * abs(K.n1(k * 1.9, 77))) + (0.35 if k % 3 == 0 else 0.0)
                    rr *= 0.8 if hi_ == 4 else 1.0
                ring.append(b.v((ox + math.cos(a) * rr, oy + math.sin(a) * rr, zz)))
            rings.append(ring)
        cols = (0.5, 0.85, 0.72, 0.8, 0.58) if i % 2 == 0 else (0.45, 0.68, 0.58, 0.64, 0.5)
        for r_ in range(len(rings) - 1):
            for k in range(sides):
                k2 = (k + 1) % sides
                b.f([rings[r_][k], rings[r_][k2], rings[r_ + 1][k2], rings[r_ + 1][k]],
                    [(k / sides, r_ / 4), ((k + 1) / sides, r_ / 4), ((k + 1) / sides, (r_ + 1) / 4),
                     (k / sides, (r_ + 1) / 4)], [cols[r_], cols[r_], cols[r_ + 1], cols[r_ + 1]])
        cb = b.v((ox, oy, z))
        ct = b.v((ox, oy, z + t + (0.5 if last else 0)))
        for k in range(sides):
            k2 = (k + 1) % sides
            b.f([cb, rings[0][k2], rings[0][k]], None, [0.4] * 3)
            b.f([ct, rings[-1][k], rings[-1][k2]], None, [0.7] * 3)
        layers.append(flat(b.build("sp_layer%d" % i)))
        z += t + gap
    rock = flat(K.join("StrataPillar", layers))
    # the core: a rough column a little thinner than the layers, filling the seams
    h_top = z - gap - 0.6

    def core_r(u, a):
        return (0.74 - 0.3 * u) * (1 + 0.08 * K.n1(a * 5 + u * 4, 9))
    core = flat(K.tube("sp_core", lambda u: (0.0, 0.0, 0.05 + u * h_top), core_r, 14, 8, smooth=False))
    core = pair(rock, core, "StrataCore")
    return rock, core


# ---------------------------------------------------------------------------------------------- SpikeCluster

def rock_spike(name, base, direction, length, radius, sides, seed):
    d = Vector(direction).normalized()
    side = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
    up = d.cross(side)
    b = K.Builder()
    base = Vector(base)
    rings = []
    steps = ((0.0, 1.0), (0.35, 0.78), (0.7, 0.45))
    for si, (t, rs) in enumerate(steps):
        ring = []
        bend = side * 0.06 * length * t * t * K.n1(seed, 4)
        for k in range(sides):
            ang = k / sides * TAU + seed
            r = radius * rs * (1 + 0.22 * K.n1(k * 1.7 + t * 3, seed))
            ring.append(b.v(base + d * length * t + bend + (side * math.cos(ang) + up * math.sin(ang)) * r))
        rings.append(ring)
    apex = b.v(base + d * length + side * radius * 0.2 * K.n1(seed, 2))
    bottom = b.v(base - d * radius * 0.4)
    for r_ in range(len(rings) - 1):
        for k in range(sides):
            k2 = (k + 1) % sides
            c0, c1 = 0.55 + 0.15 * r_, 0.7 + 0.15 * r_
            b.f([rings[r_][k], rings[r_][k2], rings[r_ + 1][k2], rings[r_ + 1][k]], None, [c0, c0, c1, c1])
    for k in range(sides):
        k2 = (k + 1) % sides
        b.f([rings[-1][k], rings[-1][k2], apex], None, [0.85, 0.85, 1.0])
        b.f([rings[0][k2], rings[0][k], bottom], None, [0.4] * 3)
    return flat(b.build(name))


def spike_cluster():
    parts = []
    # the broken mound at the foot
    mound = K.ico("sc_mound", 2, lambda d: 1 + 0.2 * noise.noise(d * 2.2 + Vector((3, 1, 0))), smooth=False,
                  scale=(1.05, 0.95, 0.38))
    for v in mound.data.vertices:
        if v.co.z < 0:
            v.co.z *= 0.2
    parts.append(mound)
    parts.append(rock_spike("sc_main", (0.05, 0.0, 0.0), (0.08, 0.05, 1.0), 2.55, 0.42, 7, 1.7))
    for i in range(6):
        a = i / 6 * TAU + rng.uniform(-0.3, 0.3)
        out = Vector((math.cos(a), math.sin(a), 0))
        lean = rng.uniform(0.45, 1.0)
        dirn = (Vector((0, 0, 1)) + out * lean).normalized()
        L = rng.uniform(0.9, 1.7)
        parts.append(rock_spike("sc_s%d" % i, out * rng.uniform(0.35, 0.6), dirn, L, rng.uniform(0.18, 0.28),
                                rng.randint(5, 7), 3.1 + i))
    ob = flat(K.join("SpikeCluster", parts))
    return ob


# ---------------------------------------------------------------------------------------------- FracturedSlab

def fractured_slab():
    W, H, T = 2.0, 1.36, 0.3
    cols, rows = 5, 3
    gap = 0.022
    # jittered grid corners (x along the width, z up)
    grid = {}
    for i in range(cols + 1):
        for j in range(rows + 1):
            x = -W / 2 + W * i / cols
            zz = H * j / rows
            if 0 < i < cols:
                x += rng.uniform(-0.09, 0.09)
            if 0 < j < rows:
                zz += rng.uniform(-0.08, 0.08)
            if j == rows:  # the broken top edge
                zz += rng.uniform(-0.12, 0.06)
            grid[(i, j)] = Vector((x, 0, zz))
    blocks = []
    n = 0
    for i in range(cols):
        for j in range(rows):
            quad = [grid[(i, j)], grid[(i + 1, j)], grid[(i + 1, j + 1)], grid[(i, j + 1)]]
            # split some cells diagonally into two blocks (irregular pieces)
            polys = [quad]
            if rng.random() < 0.45:
                polys = [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]
            for poly in polys:
                c = sum(poly, Vector()) / len(poly)
                pts = [c + (p - c) * 1.0 for p in poly]
                # shrink toward the centre by the seam gap
                pts = [p + (c - p).normalized() * gap for p in pts]
                t = T * rng.uniform(0.85, 1.1)
                front = rng.uniform(0.82, 0.9)  # chamfer: the faces are a little smaller than the middle
                b = K.Builder()
                ring_mid_f, ring_mid_b, ring_f, ring_b = [], [], [], []
                for p in pts:
                    ring_mid_f.append(b.v((p.x, -t * 0.32, p.z)))
                    ring_mid_b.append(b.v((p.x, t * 0.32, p.z)))
                    q = c + (p - c) * front
                    nz = 0.03 * K.n1(p.x * 5 + p.z * 3, n)
                    ring_f.append(b.v((q.x, -t / 2 + nz, q.z)))
                    ring_b.append(b.v((q.x, t / 2 - nz, q.z)))
                m = len(pts)
                shade = rng.uniform(0.62, 0.95)
                for k in range(m):
                    k2 = (k + 1) % m
                    b.f([ring_mid_f[k], ring_mid_f[k2], ring_mid_b[k2], ring_mid_b[k]], None, [shade * 0.7] * 4)
                    b.f([ring_f[k], ring_f[k2], ring_mid_f[k2], ring_mid_f[k]], None, [shade] * 2 + [shade * 0.8] * 2)
                    b.f([ring_mid_b[k], ring_mid_b[k2], ring_b[k2], ring_b[k]], None, [shade * 0.8] * 2 + [shade] * 2)
                b.f(list(reversed(ring_f)), None, [shade] * m)
                b.f(ring_b, None, [shade] * m)
                blocks.append(flat(b.build("fs_b%d" % n)))
                n += 1
    rock = flat(K.join("FracturedSlab", blocks))
    lo, hi = bounds(rock)
    # a flat sheet inside, filling the seams (a little inside the outline, below the jagged top)
    core = box("fs_core", Vector((lo.x + 0.05, -T * 0.26, lo.z + 0.05)), Vector((hi.x - 0.05, T * 0.26, hi.z - 0.2)))
    core = pair(rock, core, "SlabCore")
    return rock, core


# ---------------------------------------------------------------------------------------------- CarvedFist

def carved_fist():
    """Knuckles toward Blender -y (= Roblox -Z, the LookVector)."""
    parts = []
    s = 0

    def block(size, at, rot=(0, 0, 0), cube=0.72):
        nonlocal s
        s += 1
        ob = rock_box("cf_%d" % s, size, 30 + s * 7, cube=cube)
        m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") \
            @ Matrix.Rotation(rot[0], 4, "X")
        return moved(ob, m)

    # palm / back of the hand
    parts.append(block((1.12, 0.9, 1.0), (0, 0.05, 0.0), (0.05, 0, 0.03), cube=0.85))
    # four fingers, each three carved segments curling forward and tucking under
    xs = (-0.42, -0.14, 0.14, 0.42)
    for i, x in enumerate(xs):
        ln = (0.92, 1.0, 0.97, 0.85)[i]
        w = 0.25
        parts.append(block((w, 0.4 * ln, 0.4), (x, -0.56, 0.3), (0.15, 0, 0), cube=0.85))  # knuckle segment
        parts.append(block((w * 0.96, 0.28, 0.48 * ln), (x, -0.82, -0.06), (-0.2, 0, 0), cube=0.85))  # front of the fist
        parts.append(block((w * 0.92, 0.34 * ln, 0.26), (x, -0.56, -0.42), (0.25, 0, 0), cube=0.85))  # fingertips under
    # the thumb, wrapped across the front below the knuckles
    parts.append(block((0.36, 0.3, 0.28), (0.62, -0.32, -0.12), (0, 0.3, 0.5)))
    parts.append(block((0.42, 0.26, 0.24), (0.3, -0.72, -0.34), (0, 0.1, -0.35)))
    # the wrist: a stump going back (+y) with a broken end
    wr = rock_box("cf_wrist", (0.78, 1.0, 0.7), 91, cube=0.45, rough=0.1, cuts=4)
    for v in wr.data.vertices:
        if v.co.y > 0.3:
            v.co.y += 0.12 * noise.noise(v.co * 6.0 + Vector((4, 1, 2)))
    parts.append(moved(wr, Matrix.Translation(Vector((0, 0.95, -0.02)))))
    rock = flat(K.join("CarvedFist", parts))

    shade_all(rock, lambda p: 0.62 + 0.3 * (0.5 + 0.5 * noise.noise(p * 3.0)) + 0.08 * p.z)
    # the core: a rough blob inside the hand and fingers, and a rod through the wrist
    core = K.ico("cf_core", 2, lambda d: 1 + 0.08 * noise.noise(d * 3.0), smooth=False, scale=(0.5, 0.66, 0.46))
    moved(core, Matrix.Translation(Vector((0, -0.25, -0.03))))
    rod = K.ico("cf_rod", 1, lambda d: 1.0, smooth=False, scale=(0.3, 0.55, 0.28))
    moved(rod, Matrix.Translation(Vector((0, 0.65, -0.02))))
    core = pair(rock, flat(K.join("cf_corej", [core, rod])), "FistCore")
    return rock, core


# ---------------------------------------------------------------------------------------------- preview / main

def render(objs, path):
    scene = bpy.context.scene
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.62, 0.58, 0.52, 1)
    glow = bpy.data.materials.new("Glow")
    glow.diffuse_color = (1.0, 0.7, 0.3, 1)
    x = 0.0
    for name, ob in objs.items():
        if name.endswith("Core"):
            continue
        ob.location = (x, 0, 0)
        ob.rotation_euler = (0, 0, math.radians(25))
        ob.data.materials.append(mat)
        x += 3.0
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = x + 0.5
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = ((x - 3.0) / 2, -20, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    for name, ob in objs.items():
        if name.endswith("Core"):
            ob.hide_render = True
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 960
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sp, spc = strata_pillar()
    cl = spike_cluster()
    sl, slc = fractured_slab()
    cf, cfc = carved_fist()
    objs = {"StrataPillar": sp, "StrataCore": spc, "SpikeCluster": cl, "FracturedSlab": sl, "SlabCore": slc,
            "CarvedFist": cf, "FistCore": cfc}
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    # centre each rock and its core by the ROCK's box centre (same box, so the same shift)
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[earth_c] %-13s tris %5d  roblox size %.3f x %.3f x %.3f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitEarthC.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitEarthC.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitEarthC.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "earth_c_meshes.png"))


if __name__ == "__main__":
    main()
