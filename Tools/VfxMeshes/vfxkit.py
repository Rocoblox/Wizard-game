"""VFX mesh kit: the 3D shapes our spell effects are built from (Blender -> Roblox).

Why meshes: sprites (particles) only give flat glow, dust and sparks. Pro Roblox battleground effects get their
*shape* from low-poly meshes made in Blender (crescent slashes, shockwave rings, swirls, spikes, craters, rocks,
crystals), which the game tints, scales, spins and fades; particles add detail on top (KB "Spell VFX and Hit
Reactions": "real objects are real meshes").

Rules for every mesh here (researched 2026-12-09, see Tools/VfxMeshes/README.md):
  * closed and with some thickness: Roblox MeshParts are one-sided, a bare sheet vanishes from behind
  * UVs laid along the shape: U = along the sweep (0 at the start, 1 at the tip), V = across it, so a gradient
    texture can fade a slash from tip to tail or a ring from inner to outer edge
  * vertex colour (attribute "Col") = how bright that point is (white core -> grey edge); kept for the shading
  * low-poly (a few hundred to ~2k triangles), centred on its own bounding box, about 2 studs across
    (the game sets the real size)
  * nothing perfectly symmetric (noise on edges), flat shading on rock/ice, smooth on energy/water/fire

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit.py
Output: Assets/Blender/VfxMeshes/VfxKit.blend, Assets/Export/VfxMeshes/VfxKit.fbx + VfxKit.json (Roblox size of
each mesh), Assets/Blender/VfxMeshes/Renders/kit_sheet.png (all meshes side by side, for checking).
"""
import json
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
BLEND_DIR = os.path.join(ROOT, "Assets", "Blender", "VfxMeshes")
EXPORT_DIR = os.path.join(ROOT, "Assets", "Export", "VfxMeshes")
RENDER_DIR = os.path.join(BLEND_DIR, "Renders")

TAU = math.tau
random.seed(7)


def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def sinpi(u):
    """sin(pi * u), never below 0 (safe to raise to a fractional power)."""
    return max(0.0, math.sin(math.pi * u))


def n1(x, seed=0.0):
    """1D noise in about -1..1."""
    return noise.noise(Vector((x, seed * 3.17, seed * 1.31))) * 1.6


# ---------------------------------------------------------------------------------------------- building blocks

class Builder:
    """Collects vertices / faces / uvs / colours, then makes one Blender object."""

    def __init__(self):
        self.verts = []
        self.faces = []  # list of (indices, uvs, cols)

    def v(self, p):
        self.verts.append(Vector(p))
        return len(self.verts) - 1

    def f(self, idx, uvs=None, cols=None):
        self.faces.append((idx, uvs or [(0, 0)] * len(idx), cols or [1.0] * len(idx)))

    def build(self, name, smooth=False):
        bm = bmesh.new()
        bv = [bm.verts.new(p) for p in self.verts]
        bm.verts.ensure_lookup_table()
        uv = bm.loops.layers.uv.new("UVMap")
        col = bm.loops.layers.float_color.new("Col")
        for idx, uvs, cols in self.faces:
            if len(set(idx)) < 3:
                continue
            try:
                face = bm.faces.new([bv[i] for i in idx])
            except ValueError:
                continue  # duplicate face
            for loop, t, c in zip(face.loops, uvs, cols):
                loop[uv].uv = t
                loop[col] = (c, c, c, 1.0)
            face.smooth = smooth
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def sheet(name, fn, nu, nv, thick, closed_u=False, smooth=True, col=None):
    """A thick surface: fn(u, v) -> point, thickness thick(u, v) along the surface normal.
    Top and bottom faces plus side walls on the open edges, so it is a closed solid."""
    b = Builder()
    cols = col or (lambda u, v: 1.0)
    us = [i / nu for i in range(nu + (0 if closed_u else 1))]
    vs = [j / nv for j in range(nv + 1)]
    pts = [[Vector(fn(u, v)) for v in vs] for u in us]
    eps = 1e-3

    def normal(u, v):
        ua, ub = (u - eps, u + eps) if closed_u else (max(0, u - eps), min(1, u + eps))
        du = (Vector(fn(ub, v)) - Vector(fn(ua, v)))
        dv = (Vector(fn(u, min(1, v + eps))) - Vector(fn(u, max(0, v - eps))))
        nrm = du.cross(dv)
        return nrm.normalized() if nrm.length > 1e-9 else Vector((0, 0, 1))

    top, bot = [], []
    for i, u in enumerate(us):
        rt, rb = [], []
        for j, v in enumerate(vs):
            nrm = normal(u, v)
            h = max(thick(u, v), 0.002) / 2
            rt.append(b.v(pts[i][j] + nrm * h))
            rb.append(b.v(pts[i][j] - nrm * h))
        top.append(rt)
        bot.append(rb)
    count_u = len(us)
    last = count_u if closed_u else count_u - 1
    for i in range(last):
        i2 = (i + 1) % count_u
        u0, u1 = us[i], (us[i2] if i2 else 1.0) if closed_u else us[i2]
        for j in range(nv):
            v0, v1 = vs[j], vs[j + 1]
            uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
            c = [cols(u0, v0), cols(u1, v0), cols(u1, v1), cols(u0, v1)]
            b.f([top[i][j], top[i2][j], top[i2][j + 1], top[i][j + 1]], uvs, c)
            b.f([bot[i][j + 1], bot[i2][j + 1], bot[i2][j], bot[i][j]], uvs[::-1], c[::-1])
        # side walls along v = 0 and v = 1
        for j, vv in ((0, 0.0), (nv, 1.0)):
            b.f([top[i][j], bot[i][j], bot[i2][j], top[i2][j]],
                [(u0, vv), (u0, vv), (u1, vv), (u1, vv)], [cols(u0, vv)] * 4)
    if not closed_u:  # caps at u = 0 and u = 1
        for i, uu in ((0, 0.0), (count_u - 1, 1.0)):
            for j in range(nv):
                b.f([top[i][j + 1], bot[i][j + 1], bot[i][j], top[i][j]],
                    [(uu, vs[j + 1])] * 2 + [(uu, vs[j])] * 2, [cols(uu, 0.5)] * 4)
    return b.build(name, smooth)


def tube(name, center, radius, nu, nr, smooth=True, cap0=True, cap1=True, col=None, twist=0.0):
    """A tube along center(u) with radius(u, a) (a = 0..1 around). Tip/end caps close it."""
    b = Builder()
    cols = col or (lambda u, a: 1.0)
    us = [i / nu for i in range(nu + 1)]
    eps = 1e-3
    rings = []
    prev_side = None
    for u in us:
        c = Vector(center(u))
        t = (Vector(center(min(1, u + eps))) - Vector(center(max(0, u - eps)))).normalized()
        ref = prev_side if prev_side is not None else (Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0)))
        side = (ref - t * ref.dot(t)).normalized()
        prev_side = side
        up = t.cross(side)
        ring = []
        for k in range(nr):
            a = k / nr
            ang = a * TAU + twist * u
            r = radius(u, a)
            ring.append(b.v(c + (side * math.cos(ang) + up * math.sin(ang)) * r))
        rings.append(ring)
    for i in range(nu):
        for k in range(nr):
            k2 = (k + 1) % nr
            a0, a1 = k / nr, (k + 1) / nr
            b.f([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]],
                [(us[i], a0), (us[i], a1), (us[i + 1], a1), (us[i + 1], a0)],
                [cols(us[i], a0), cols(us[i], a1), cols(us[i + 1], a1), cols(us[i + 1], a0)])
    if cap0:
        c0 = b.v(center(0))
        for k in range(nr):
            b.f([c0, rings[0][(k + 1) % nr], rings[0][k]], [(0, 0.5)] * 3, [cols(0, 0.5)] * 3)
    if cap1:
        c1 = b.v(center(1))
        for k in range(nr):
            b.f([c1, rings[-1][k], rings[-1][(k + 1) % nr]], [(1, 0.5)] * 3, [cols(1, 0.5)] * 3)
    return b.build(name, smooth)


def ico(name, subdiv, displace, smooth=False, scale=(1, 1, 1)):
    """Icosphere with each vertex moved by displace(direction) (a radius multiplier)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    for vert in bm.verts:
        d = vert.co.normalized()
        vert.co = Vector((d.x * scale[0], d.y * scale[1], d.z * scale[2])) * displace(d)
    uv = bm.loops.layers.uv.new("UVMap")
    col = bm.loops.layers.float_color.new("Col")
    for face in bm.faces:
        face.smooth = smooth
        for loop in face.loops:
            d = loop.vert.co.normalized()
            loop[uv].uv = (0.5 + math.atan2(d.y, d.x) / TAU, 0.5 + d.z / 2)
            loop[col] = (1, 1, 1, 1)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def join(name, objs):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob


def prism_crystal(name, base, direction, length, radius, sides=6, tip=0.28, jitter=0.08, seed=0.0):
    """One faceted crystal: a prism with a pointed tip (ice, gems)."""
    d = Vector(direction).normalized()
    side = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
    up = d.cross(side)
    b = Builder()
    base = Vector(base)
    rings = []
    for t, rs in ((0.0, 0.85), (1.0 - tip, 1.0)):
        ring = []
        for k in range(sides):
            ang = k / sides * TAU + seed
            r = radius * rs * (1 + jitter * n1(k * 1.7 + t, seed))
            ring.append(b.v(base + d * length * t + (side * math.cos(ang) + up * math.sin(ang)) * r))
        rings.append(ring)
    apex = b.v(base + d * length + side * radius * 0.15 * n1(seed, 2))
    bottom = b.v(base - d * radius * 0.2)
    for k in range(sides):
        k2 = (k + 1) % sides
        u0, u1 = k / sides, (k + 1) / sides
        b.f([rings[0][k], rings[0][k2], rings[1][k2], rings[1][k]], [(0, u0), (0, u1), (0.8, u1), (0.8, u0)],
            [0.7, 0.7, 0.95, 0.95])
        b.f([rings[1][k], rings[1][k2], apex], [(0.8, u0), (0.8, u1), (1, 0.5)], [0.95, 0.95, 1.0])
        b.f([rings[0][k2], rings[0][k], bottom], [(0, u1), (0, u0), (0, 0.5)], [0.6, 0.6, 0.6])
    return b.build(name, smooth=False)


def magma_shell(name, cells=26, gap=0.05, thick=0.1, seed=11, shrink=0.9):
    """A cracked crust of cooled lava round a sphere (Blaze Orb): ~26 faceted plates with open cracks between
    them, so a glowing core inside shows through. Outer radius about 1."""
    rng = random.Random(seed)  # own generator: the rest of the kit stays the same
    golden = math.pi * (3 - math.sqrt(5))
    seeds = []
    for i in range(cells):  # spread evenly (Fibonacci sphere), then jittered so no two plates match
        y = 1 - 2 * (i + 0.5) / cells
        r = math.sqrt(1 - y * y)
        a = i * golden
        d = Vector((math.cos(a) * r, y, math.sin(a) * r)) + Vector((rng.uniform(-1, 1) for _ in range(3))) * 0.18
        seeds.append(d.normalized())
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    for vert in bm.verts:  # lumpy surface
        d = vert.co.normalized()
        vert.co = d * (0.97 + 0.035 * noise.noise(d * 3.1 + Vector((seed, 0, 0))))
    bm.faces.ensure_lookup_table()
    cell_of = {}
    for face in bm.faces:
        c = face.calc_center_median().normalized()
        cell_of[face] = max(range(cells), key=lambda k: c.dot(seeds[k]))
    split = [e for e in bm.edges if len(e.link_faces) == 2 and cell_of[e.link_faces[0]] != cell_of[e.link_faces[1]]]
    bmesh.ops.split_edges(bm, edges=split)
    groups = {}
    for face in bm.faces:
        groups.setdefault(cell_of[face], []).append(face)
    for k, faces in groups.items():
        res = bmesh.ops.inset_region(bm, faces=faces, thickness=gap, depth=0, use_even_offset=True)
        bmesh.ops.delete(bm, geom=res["faces"], context="FACES")  # the ring becomes the crack
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    # every plate sits a little differently: pushed out or in, tipped slightly
    plates = {}
    for face in bm.faces:
        c = face.calc_center_median().normalized()
        k = max(range(cells), key=lambda j: c.dot(seeds[j]))
        plates.setdefault(k, set()).update(face.verts)
    for k, verts in plates.items():
        push = rng.uniform(-0.012, 0.02)
        axis = seeds[k].cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
        rot = Matrix.Rotation(rng.uniform(-0.025, 0.025), 3, axis)
        ctr = sum((v.co.normalized() for v in verts), Vector()).normalized()
        for v in verts:  # shrink the plate toward its own middle: opens the cracks evenly
            d = v.co.normalized()
            v.co = (ctr + (d - ctr) * shrink).normalized() * v.co.length
            v.co = rot @ v.co + seeds[k] * push
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # thickness inward (closed plates: MeshParts are one-sided)
    outer = list(bm.faces)
    bmesh.ops.solidify(bm, geom=outer, thickness=-thick)
    # tidy flat parts of each plate so it stays low-poly, then triangulate
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(4), verts=bm.verts, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    uv = bm.loops.layers.uv.new("UVMap")
    col = bm.loops.layers.float_color.new("Col")
    for face in bm.faces:
        face.smooth = False
        for loop in face.loops:
            d = loop.vert.co.normalized()
            loop[uv].uv = (0.5 + math.atan2(d.y, d.x) / TAU, 0.5 + d.z / 2)
            b = 1.0 if loop.vert.co.length > 0.93 else 0.55  # outer crust lighter, inner face darker
            loop[col] = (b, b, b, 1)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ---------------------------------------------------------------------------------------------- the kit

def shadow_tendril(name, seed=23, length=6.3, base_r=0.25, nu=60, nr=12):
    """A curling, tapering tentacle of smoke (Shadow spells): it rises from its base, bends over and curls into a
    tight hook at the tip, with a slow sideways drift so it is not flat. Billowy along its length (noise on the
    radius). Built along Blender +Z (= Roblox up); the base is the bottom of the bounding box."""
    rng = random.Random(seed)
    off = rng.uniform(0, 50)
    pts = [Vector((0, 0, 0))]
    step = length / nu
    p = Vector((0, 0, 0))
    for i in range(1, nu + 1):
        u = i / nu
        phi = (u ** 3.2) * 1.25 * math.pi  # angle away from straight up: grows fast near the tip -> the curl
        psi = 0.7 * u + 0.25 * n1(u * 2, off)  # slow turn round the vertical: 3D, not a flat hook
        d = Vector((math.sin(phi) * math.cos(psi), math.sin(phi) * math.sin(psi), math.cos(phi)))
        p = p + d * step
        pts.append(p.copy())

    def center(u):
        x = u * nu
        i = min(int(x), nu - 1)
        return pts[i].lerp(pts[i + 1], x - i)

    def radius(u, a):
        taper = base_r * (1 - u) ** 0.85 + 0.012
        billow = 1 + 0.2 * n1(u * 9, off + 1) + 0.12 * n1(a * 4 + u * 7, off + 2)
        return taper * billow
    return tube(name, center, radius, nu, nr, smooth=True, col=lambda u, a: 1.0 - 0.45 * u)


def arcane_lance(name, seed=31):
    """A long faceted crystal lance of energy: a hexagonal crystal ~4 long, ~0.5 wide, sharp point at Blender -Z
    (= Roblox -Y), with a few small crystal shards round its back half and three flared fins at the back."""
    rng = random.Random(seed)
    parts = [prism_crystal(name + "_core", (0, 0, 1.95), (0, 0, -1), 3.95, 0.25, sides=6, tip=0.2, jitter=0.05,
                           seed=0.4)]
    # small shards round the back half, angled outward and back like a crown of splinters
    for i in range(6):
        ang = i / 6 * TAU + rng.uniform(-0.25, 0.25)
        out = Vector((math.cos(ang), math.sin(ang), 0))
        z = rng.uniform(0.35, 1.45)
        base = out * 0.17 + Vector((0, 0, z))
        direction = (out * rng.uniform(0.35, 0.6) + Vector((0, 0, 1))).normalized()
        parts.append(prism_crystal(name + "_s%d" % i, base, direction, rng.uniform(0.45, 0.8),
                                   rng.uniform(0.05, 0.08), sides=5, tip=0.35, jitter=0.1, seed=i * 1.9))
    # three thin flared fins at the back
    for i in range(3):
        ang = i / 3 * TAU + 0.5
        out = Vector((math.cos(ang), math.sin(ang), 0))
        side = Vector((-out.y, out.x, 0)) * 0.018  # half thickness
        b = Builder()
        prof = [out * 0.18 + Vector((0, 0, 0.75)), out * 0.44 + Vector((0, 0, 1.75)),
                out * 0.36 + Vector((0, 0, 1.98)), out * 0.16 + Vector((0, 0, 1.85))]
        a = [b.v(q + side) for q in prof]
        c = [b.v(q - side) for q in prof]
        b.f(a, cols=[0.9] * 4)
        b.f(c[::-1], cols=[0.9] * 4)
        for k in range(4):
            k2 = (k + 1) % 4
            b.f([a[k], c[k], c[k2], a[k2]], cols=[0.8] * 4)
        parts.append(b.build(name + "_f%d" % i))
    ob = join(name, parts)
    for poly in ob.data.polygons:
        poly.use_smooth = False
    return ob


def light_rays(name, seed=41, count=24):
    """A flat starburst of thin tapered blades (god rays made 3D) radiating from the centre in the Blender XY
    plane (= Roblox XZ, so Y is up and the disc lies flat). Radius 1, blade lengths 0.6-1, widths vary."""
    rng = random.Random(seed)
    b = Builder()
    for k in range(count):
        ang = k / count * TAU + rng.uniform(-0.08, 0.08)
        length = rng.uniform(0.6, 1.0) if k % 3 else 1.0
        width = rng.uniform(0.025, 0.075)
        h = rng.uniform(0.008, 0.014)  # half thickness
        d = Vector((math.cos(ang), math.sin(ang), 0))
        s = Vector((-d.y, d.x, 0))
        prof = [(d * 0.005, 0.0, 1.0), (d * length * 0.18 + s * width, 0.18, 0.95), (d * length, 1.0, 0.35),
                (d * length * 0.18 - s * width, 0.18, 0.95)]
        top = [b.v(q + Vector((0, 0, h * (1 - t)))) for q, t, _ in prof]
        bot = [b.v(q - Vector((0, 0, h * (1 - t)))) for q, t, _ in prof]
        uvs = [(t, 0.5) for _, t, _ in prof]
        cols = [c for _, _, c in prof]
        b.f(top, uvs, cols)
        b.f(bot[::-1], uvs[::-1], cols[::-1])
        for i in range(4):
            i2 = (i + 1) % 4
            b.f([top[i], bot[i], bot[i2], top[i2]], [uvs[i], uvs[i], uvs[i2], uvs[i2]],
                [cols[i], cols[i], cols[i2], cols[i2]])
    return b.build(name, smooth=False)


def _curve_pts(fn, nu):
    """Sample a centre line fn(u) at nu+1 points and return a smooth lookup u -> point."""
    pts = [Vector(fn(i / nu)) for i in range(nu + 1)]

    def center(u):
        x = max(0.0, min(1.0, u)) * nu
        i = min(int(x), nu - 1)
        return pts[i].lerp(pts[i + 1], x - i)
    return center


def shadow_tentacle(name, seed=57, length=6.0, base_r=0.34, nu=72, nr=10):
    """A menacing shadow tentacle (Shadow Cloud, owner 2026-12-09 "more detailed, more evil"): rises along
    Blender +Z (= Roblox up) in a slight S-curve, ridged / segmented skin, tapering to a sharp hook that curls
    over at the tip, with rows of thorny barbs along its outer curve that point back toward the base.
    Evil but not gory: thorns and hooks only. The base is the bottom of the bounding box."""
    rng = random.Random(seed)
    off = rng.uniform(0, 50)

    def line(u):
        z = u * length
        x = 0.55 * math.sin(u * math.pi * 1.15) - 0.35 * u  # the S: out one way, back the other
        y = 0.18 * math.sin(u * math.pi * 2.2 + 0.6)
        hook = smoothstep(0.78, 1.0, u)  # the tip bends hard over and down: a hook
        x += 1.05 * hook ** 1.6
        z -= 0.9 * hook ** 2.4
        return (x + 0.06 * n1(u * 3, off), y, z)
    center = _curve_pts(line, nu)

    def radius(u, a):
        taper = base_r * (1 - u) ** 0.9 + 0.01
        ridge = 1 + 0.16 * max(0.0, math.sin(u * math.pi * 26)) ** 3  # raised segment rings
        lump = 1 + 0.07 * n1(u * 11, off + 1) + 0.05 * n1(a * 5 + u * 6, off + 2)
        flat = 1 - 0.12 * math.cos(a * TAU) ** 2  # slightly flattened, like a real tentacle
        return taper * ridge * lump * flat
    body = tube(name + "_body", center, radius, nu, nr, smooth=True,
                col=lambda u, a: 0.55 + 0.45 * max(0.0, math.sin(u * math.pi * 26)) ** 3)
    parts = [body]
    eps = 1e-3
    # barbs: two staggered rows of hooked thorns along the outer curve (+X side), pointing back to the base
    for row, side_ang in ((0, -0.55), (1, 0.55)):
        for i in range(8):
            u = 0.14 + i * 0.085 + row * 0.04
            if u > 0.82:
                continue
            c = center(u)
            t = (center(u + eps) - center(u - eps)).normalized()
            out = Vector((1, 0, 0))
            out = (out - t * out.dot(t)).normalized()
            sidev = t.cross(out)
            n = (out * math.cos(side_ang) + sidev * math.sin(side_ang)).normalized()
            r = radius(u, 0.0) * 0.92
            size = (1 - u) * 0.55 + 0.12
            direction = (n * 1.0 - t * 0.75).normalized()  # swept back toward the base, like a rose thorn
            parts.append(prism_crystal(name + "_b%d_%d" % (row, i), c + n * r * 0.8, direction, size,
                                       size * 0.22, sides=4, tip=0.7, jitter=0.12, seed=i * 1.3 + row))
    ob = join(name, parts)
    return ob


def shadow_claw(name, seed=61, nu=24, nr=8):
    """The strike tip of a shadow tentacle: three hooked talons growing out of a knotted base and curling
    inward toward each other (they close on a target). Along Blender +Z, about 2.5 long."""
    rng = random.Random(seed)
    parts = []
    knot = ico(name + "_knot", 2, lambda d: 1.0 + 0.12 * noise.noise(d * 3.1 + Vector((seed, 0, 0))),
               scale=(0.42, 0.42, 0.5))
    parts.append(knot)
    for k in range(3):
        ang = k / 3 * TAU + rng.uniform(-0.15, 0.15)
        out = Vector((math.cos(ang), math.sin(ang), 0))
        L = rng.uniform(2.0, 2.3)

        def line(u, out=out, L=L, k=k):
            spread = 0.55 * math.sin(u * math.pi * 0.85)  # bows out, then curls back in at the tip
            curl = smoothstep(0.6, 1.0, u)
            p = out * (0.25 + spread - 0.75 * curl ** 1.5) + Vector((0, 0, 0.2 + u * L - 0.35 * curl ** 2))
            return (p.x, p.y, p.z + 0.04 * n1(u * 4, k))
        center = _curve_pts(line, nu)

        def radius(u, a, k=k):
            taper = 0.2 * (1 - u) ** 1.1 + 0.008
            ridge = 1 + 0.14 * max(0.0, math.sin(u * math.pi * 9)) ** 3
            return taper * ridge * (1 + 0.06 * n1(a * 5 + u * 5, k + 3))
        parts.append(tube(name + "_t%d" % k, center, radius, nu, nr, smooth=True,
                          col=lambda u, a: 0.6 + 0.4 * u))
        # one thorn on the outside of each talon
        u = 0.45
        c = center(u)
        tdir = (center(u + 1e-3) - center(u - 1e-3)).normalized()
        n = (out - tdir * out.dot(tdir)).normalized()
        parts.append(prism_crystal(name + "_th%d" % k, c + n * 0.12, (n - tdir * 0.6).normalized(), 0.38, 0.07,
                                   sides=4, tip=0.7, seed=k * 2.1))
    return join(name, parts)


def make_kit():
    made = {}

    # --- Slash: a sharp crescent blade, thick in the middle, razor tips, slightly cupped (wind/arcane slashes)
    def crescent(u, v):
        a = math.radians(-80 + 160 * u)
        w = 0.42 * sinpi(u) ** 0.75
        r = 1.0 - w * v + 0.03 * n1(u * 9, 1)
        return (r * math.sin(a), r * math.cos(a), 0.18 * (v - 0.3) ** 2 * math.sin(math.pi * u))
    made["Slash"] = sheet("Slash", crescent, 64, 6,
                          lambda u, v: 0.07 * sinpi(u) ** 0.6 * (v ** 0.4) * (1.05 - v),
                          col=lambda u, v: 1.0 - 0.6 * v)

    # --- WindArc: a wider, flatter air crescent with a ragged trailing edge (Wind Gust)
    def windarc(u, v):
        a = math.radians(-65 + 130 * u)
        w = 0.55 * sinpi(u) ** 0.5 * (1 + 0.25 * n1(u * 6, 2) * v)
        r = 1.0 - w * v
        return (r * math.sin(a), r * math.cos(a), 0.25 * v * v * math.sin(math.pi * u))
    made["WindArc"] = sheet("WindArc", windarc, 64, 5, lambda u, v: 0.04 * sinpi(u) ** 0.5 + 0.01,
                            col=lambda u, v: 1.0 - 0.7 * v)

    # --- ShockRing: flat ground shockwave ring, thin inner edge rising to a ragged outer lip
    def shockring(u, v):
        a = u * TAU
        r = 0.62 + 0.38 * v + 0.035 * n1(u * 22, 3) * v
        z = 0.16 * v ** 2.2 + 0.03 * n1(u * 30, 4) * v
        return (r * math.cos(a), r * math.sin(a), z)
    made["ShockRing"] = sheet("ShockRing", shockring, 96, 5, lambda u, v: 0.025 + 0.03 * v, closed_u=True,
                              col=lambda u, v: 0.4 + 0.6 * v)

    # --- ThinRing: a thin shockwave front lying flat (band = outer 10% of the radius), so it stays a crisp line
    #     however big it grows (ShockRing's wide band fills the circle when scaled up)
    def thinring(u, v):
        a = u * TAU
        r = 0.9 + 0.1 * v + 0.012 * n1(u * 26, 7)
        z = 0.05 * math.sin(math.pi * v) + 0.01 * n1(u * 40, 8)
        return (r * math.cos(a), r * math.sin(a), z)
    made["ThinRing"] = sheet("ThinRing", thinring, 128, 4, lambda u, v: 0.012, closed_u=True,
                             col=lambda u, v: 0.5 + 0.5 * math.sin(math.pi * v))

    # --- ShockFront: a short upright band (the air front of a blast seen from the side), ragged top edge
    def shockfront(u, v):
        a = u * TAU
        r = 1.0 + 0.04 * v
        z = v * (0.22 + 0.06 * n1(u * 18, 9))
        return (r * math.cos(a), r * math.sin(a), z)
    made["ShockFront"] = sheet("ShockFront", shockfront, 128, 3, lambda u, v: 0.01, closed_u=True,
                               col=lambda u, v: 1.0 - 0.7 * v)

    # --- ShockWall: a flared open cylinder (the wall of air/energy pushed up by a slam), ragged top
    def shockwall(u, v):
        a = u * TAU
        r = 1.0 + 0.35 * v ** 2
        z = v * (0.75 + 0.18 * n1(u * 14, 5))
        return (r * math.cos(a), r * math.sin(a), z)
    made["ShockWall"] = sheet("ShockWall", shockwall, 96, 6, lambda u, v: 0.03 * (1 - v) + 0.008, closed_u=True,
                              col=lambda u, v: 1.0 - 0.8 * v)

    # --- Swirl: a tapered ribbon spiralling up and out (wind vortex, charge-up spiral)
    def swirl(u, v):
        turns = 2.2
        a = u * TAU * turns
        r = 0.25 + 0.75 * u
        z = u * 2.0 + (v - 0.5) * 0.4 * sinpi(u) ** 0.6
        return (r * math.cos(a), r * math.sin(a), z)
    made["Swirl"] = sheet("Swirl", swirl, 120, 3, lambda u, v: 0.03 * sinpi(u) ** 0.5 + 0.006,
                          col=lambda u, v: 0.5 + 0.5 * math.sin(math.pi * u))

    # --- Funnel: twisted cone with ribs (tornado body, cyclone)
    def funnel(u, v):
        a = u * TAU + 2.2 * v
        r = (0.18 + 0.62 * v ** 1.6) * (1 + 0.07 * math.sin(5 * u * TAU + 9 * v))
        return (r * math.cos(a), r * math.sin(a), v * 2.4)
    made["Funnel"] = sheet("Funnel", funnel, 48, 12, lambda u, v: 0.02, closed_u=True,
                           col=lambda u, v: 0.45 + 0.55 * v)

    # --- SpikeBurst: sharp spikes in every direction (impact star in 3D)
    parts = []
    dirs = []
    golden = math.pi * (3 - math.sqrt(5))
    count = 18
    for i in range(count):
        y = 1 - (i + 0.5) / count * 2
        rr = math.sqrt(1 - y * y)
        th = golden * i
        dirs.append(Vector((math.cos(th) * rr, y, math.sin(th) * rr)))
    for i, d in enumerate(dirs):
        d = (d + Vector((random.uniform(-.2, .2), random.uniform(-.2, .2), random.uniform(-.2, .2)))).normalized()
        L = random.uniform(0.55, 1.0)
        parts.append(prism_crystal("sb%d" % i, d * 0.05, d, L, 0.07 * (0.7 + L * 0.5), sides=4, tip=0.75,
                                   jitter=0.1, seed=i * 0.7))
    made["SpikeBurst"] = join("SpikeBurst", parts)

    # --- Crater: ground bowl with a broken, raised lip that slopes back into the ground (Slam, Orb, Pillar)
    def crater(u, v):
        a = u * TAU
        r = v * 1.0
        rn = r + 0.05 * n1(u * 12, 6) * v
        bowl = -0.22 * (1 - (r / 0.62) ** 2) if r < 0.62 else 0.0
        lip = 0.16 * math.exp(-((r - 0.68) / 0.11) ** 2) * (1 + 0.6 * n1(u * 9, 7))
        tail = 0.0 if r < 0.68 else -0.02 * (r - 0.68)
        crack = -0.05 * max(0.0, math.cos(u * TAU * 7 + 2 * n1(u * 4, 8))) ** 30 * smoothstep(0.2, 0.9, r)
        return (rn * math.cos(a), rn * math.sin(a), bowl + lip + tail + crack + 0.02 * n1(u * 25 + v * 7, 9))
    made["Crater"] = sheet("Crater", crater, 72, 10, lambda u, v: 0.06, closed_u=True, smooth=False,
                           col=lambda u, v: 0.6 + 0.4 * v)

    # --- Rocks: faceted boulders (debris, thrown rocks), four different ones
    for i in range(4):
        sc = [(1, 0.85, 0.7), (1, 0.7, 0.55), (0.9, 0.9, 0.8), (1.1, 0.6, 0.5)][i]
        made["Rock%d" % (i + 1)] = ico(
            "Rock%d" % (i + 1), 2,
            lambda d, s=i: 0.8 + 0.32 * noise.noise(d * 1.6 + Vector((s * 5, 0, 0)))
            + 0.1 * noise.noise(d * 4.5 + Vector((0, s * 3, 0)))
            - 0.12 * max(0.0, d.dot(Vector((0.3, -0.5, 0.8)).normalized()) - 0.55) * 4,  # a chipped flat face
            smooth=False, scale=sc)

    # --- Slab: a broken flat paving chunk thrown up by a slam (ground debris)
    made["Slab"] = ico("Slab", 2, lambda d: 0.85 + 0.25 * noise.noise(d * 2.3 + Vector((9, 1, 0))),
                       smooth=False, scale=(1.0, 0.8, 0.28))

    # --- RockPillar: jagged rock column with layered ledges and a broken pointed top (Rock Pillar)
    def pillar_r(u, a):
        ledge = 0.1 * (((u * 6 + 0.4 * n1(a * 3, 10)) % 1.0) ** 3)  # stacked, overhanging layers
        r = 0.5 * (1 - 0.3 * u) * (1 + 0.22 * n1(a * 5 + u * 3, 11) + 0.08 * n1(a * 13, 18)) * (1 + ledge)
        top = 0.78 + 0.12 * n1(a * 4, 19)  # the top breaks off at an uneven height
        if u > top:
            r *= max(0.0, 1 - (u - top) / (1 - top)) ** 0.7
        return r

    made["RockPillar"] = tube("RockPillar", lambda u: (0.06 * n1(u * 2, 12), 0.05 * n1(u * 2, 13), u * 3.0),
                              pillar_r, 22, 10, smooth=False)

    # --- RockSpike: a sharp leaning rock spike (the spikes around the pillar, earth eruptions)
    made["RockSpike"] = tube("RockSpike", lambda u: (0.1 * u * u, 0.0, u * 2.0),
                             lambda u, a: 0.32 * (1 - u) ** 1.1 * (1 + 0.2 * n1(a * 5 + u * 3, 14)), 8, 6,
                             smooth=False)

    # --- IceShard: one long faceted crystal (Ice Shards projectile)
    made["IceShard"] = prism_crystal("IceShard", (0, 0, 0), (0, 0, 1), 2.0, 0.16, sides=6, tip=0.35, jitter=0.12,
                                     seed=1.3)

    # --- IceCluster: crystals growing out of one spot at different angles (ice impact, frost ground)
    parts = []
    for i in range(9):
        ang = i / 9 * TAU + random.uniform(-0.3, 0.3)
        tilt = 0.15 if i == 0 else random.uniform(0.35, 0.95)
        d = Vector((math.cos(ang) * math.sin(tilt), math.sin(ang) * math.sin(tilt), math.cos(tilt)))
        L = 1.4 if i == 0 else random.uniform(0.55, 1.05)
        parts.append(prism_crystal("ic%d" % i, (math.cos(ang) * 0.08, math.sin(ang) * 0.08, 0), d, L,
                                   0.1 + 0.07 * L, sides=6, tip=0.3, seed=i * 1.1))
    made["IceCluster"] = join("IceCluster", parts)

    # --- FlameTongue: a curved, twisting, tapering lick of fire (Flame Burst, fire layers)
    made["FlameTongue"] = tube(
        "FlameTongue",
        lambda u: (0.25 * math.sin(u * 2.6) * u, 0.12 * math.sin(u * 5.0) * u, u * 2.0),
        lambda u, a: 0.42 * (1 - u) ** 0.85 * (0.75 + 0.25 * math.sin(u * math.pi * 0.9 + 0.4))
        * (1 + 0.28 * math.sin(a * TAU * 3 + u * 9)),
        24, 10, twist=4.0, col=lambda u, a: 1.0 - 0.5 * u)

    # --- Blob: lumpy sphere (fireball core, explosion cloud, water blob)
    made["Blob"] = ico("Blob", 3, lambda d: 0.86 + 0.22 * noise.noise(d * 2.2) + 0.06 * noise.noise(d * 6.0),
                       smooth=True)

    # --- WaveCrest: a breaking wave, curling forward over its length (Splash)
    def wave_profile(v):
        # cross-section (forward, up) from the base, up the face, curling over the top
        pts = [(0.0, 0.0), (0.12, 0.55), (0.35, 0.95), (0.62, 0.92), (0.72, 0.68)]
        t = v * (len(pts) - 1)
        i = min(int(t), len(pts) - 2)
        f = t - i
        p0, p1 = pts[i], pts[i + 1]
        return (p0[0] + (p1[0] - p0[0]) * f, p0[1] + (p1[1] - p0[1]) * f)

    def wave(u, v):
        x = -1.0 + 2.0 * u
        h = sinpi(u) ** 0.6 * (1 + 0.15 * n1(u * 7, 15))
        fwd, up = wave_profile(v)
        bend = -0.35 * (2 * u - 1) ** 2  # the ends trail behind (crescent seen from above)
        return (x, bend + fwd * h * 0.9, up * h)
    made["WaveCrest"] = sheet("WaveCrest", wave, 56, 16, lambda u, v: 0.05 * sinpi(u) ** 0.5 + 0.01,
                              col=lambda u, v: 0.55 + 0.45 * v)

    # --- SplashCrown: a crown of water thrown up around an impact, with spikes
    def crown(u, v):
        a = u * TAU
        spikes = max(0.0, math.cos(u * TAU * 11 + 1.5 * n1(u * 5, 16))) ** 5
        r = 0.55 + 0.45 * v ** 0.8
        z = v * (0.35 + 0.75 * spikes) * (1 + 0.2 * n1(u * 8, 17))
        return (r * math.cos(a), r * math.sin(a), z)
    made["SplashCrown"] = sheet("SplashCrown", crown, 132, 6, lambda u, v: 0.03 * (1 - v) + 0.008, closed_u=True,
                                col=lambda u, v: 1.0 - 0.5 * v)

    # --- OrbShell: an open lattice around an energy ball (Arcane Orb, charge-ups)
    sh = ico("OrbShell", 2, lambda d: 1.0, smooth=False)
    mod = sh.modifiers.new("wire", "WIREFRAME")
    mod.thickness = 0.06
    mod.use_even_offset = True
    made["OrbShell"] = sh

    # --- HexDome: half dome of hexagon-ish cells (Block shield)
    dome = ico("HexDome", 3, lambda d: 1.0, smooth=True)
    bm = bmesh.new()
    bm.from_mesh(dome.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.05], context="VERTS")
    res = bmesh.ops.inset_individual(bm, faces=bm.faces[:], thickness=0.012, depth=0.0)
    bm.to_mesh(dome.data)
    bm.free()
    mod = dome.modifiers.new("solid", "SOLIDIFY")
    mod.thickness = 0.025
    made["HexDome"] = dome

    # --- HexPanel: a flat wall of hexagon cells in a frame (Arcane Wall)
    b = Builder()
    rad = 0.13
    w3 = math.sqrt(3) * rad
    for row in range(-6, 7):
        for colm in range(-9, 10):
            cx = colm * w3 + (w3 / 2 if row % 2 else 0)
            cz = row * rad * 1.5
            if abs(cx) > 1.0 or abs(cz) > 0.62:
                continue
            ring_t, ring_b = [], []
            inner = rad * 0.86
            for k in range(6):
                a = k / 6 * TAU + math.pi / 6
                p = (cx + inner * math.cos(a), 0, cz + inner * math.sin(a))
                ring_t.append(b.v((p[0], 0.02, p[2])))
                ring_b.append(b.v((p[0], -0.02, p[2])))
            uvs = [((cx + 1) / 2, (cz + 0.65) / 1.3)] * 6
            b.f(ring_t[::-1], uvs, [0.8] * 6)
            b.f(ring_b, uvs, [0.8] * 6)
            for k in range(6):
                k2 = (k + 1) % 6
                b.f([ring_t[k], ring_t[k2], ring_b[k2], ring_b[k]], uvs[:4], [1.0] * 4)
    made["HexPanel"] = b.build("HexPanel", smooth=False)

    # --- HelixStrands: three thin strands twisting around an axis (wraps a beam, a dash trail, a hook chain)
    parts = []
    for s in range(3):
        off = s / 3 * TAU
        parts.append(tube("hx%d" % s, lambda u, o=off: (0.5 * math.cos(u * TAU * 2 + o), 0.5 * math.sin(u * TAU * 2 + o),
                                                         u * 2.0),
                          lambda u, a: 0.045 * (0.4 + 0.6 * math.sin(math.pi * u)), 64, 5))
    made["HelixStrands"] = join("HelixStrands", parts)

    # --- HookHead: a three-pronged barbed hook (Arcane Hook head)
    parts = []
    for s in range(3):
        rot = s / 3 * TAU

        def prong(u, rot=rot):
            # from the shaft's tip out and down along a circle, curling back up toward the chain (a claw)
            phi = u * math.radians(215)
            x = 0.42 - 0.42 * math.cos(phi)
            z = -0.42 * math.sin(phi)
            return (x * math.cos(rot), x * math.sin(rot), z)
        parts.append(tube("hp%d" % s, prong, lambda u, a: 0.1 * (1 - u) ** 0.7 + 0.008, 20, 6, smooth=False))
    # the shaft runs up (+Z) toward the chain, with a ring at the top to hang the chain on
    parts.append(tube("hshaft", lambda u: (0, 0, -0.05 + u * 0.75), lambda u, a: 0.12 - 0.03 * u, 3, 8,
                      smooth=False))
    parts.append(tube("hring", lambda u: (0.17 * math.cos(u * TAU), 0, 0.88 + 0.17 * math.sin(u * TAU)),
                      lambda u, a: 0.045, 16, 6, cap0=False, cap1=False))
    made["HookHead"] = join("HookHead", parts)

    # --- Needle: a thin four-sided streak (sparks, shrapnel, speed lines)
    made["Needle"] = prism_crystal("Needle", (0, 0, 0), (0, 0, 1), 2.0, 0.05, sides=4, tip=0.5, jitter=0.0)

    # --- BeamCore: a long tapered tube with a bulb at the source (beams; stretched along its length)
    made["BeamCore"] = tube("BeamCore", lambda u: (0, 0, u * 2.0),
                            lambda u, a: 0.2 * (1 + 0.6 * math.exp(-(u / 0.06) ** 2)), 16, 12)

    # ===== added 2026-12-09 for the combo hooks (Ice Chain, Stone Fist, Gale Lasso). Exported again on their own
    # to Assets/Export/VfxMeshes/VfxKitHooks.fbx so they can be uploaded without replacing the rest of the kit.

    # --- ChainLink: one chain link, a rounded stadium loop lying flat (Blender XY = Roblox XZ), long along y
    #     (= Roblox Z). Outer about 1.0 x 0.6, bar 0.13 thick. (Ice Chain)
    def stadium(u, r=0.235, half=0.2):
        straight = 2 * half
        arc = math.pi * r
        total = 2 * straight + 2 * arc
        d = (u % 1.0) * total
        if d < straight:  # right side, going +y
            return (r, -half + d, 0)
        d -= straight
        if d < arc:  # far end
            a = d / r
            return (r * math.cos(a), half + r * math.sin(a), 0)
        d -= arc
        if d < straight:  # left side, going -y
            return (-r, half - d, 0)
        d -= straight
        a = math.pi + d / r
        return (r * math.cos(a), -half + r * math.sin(a), 0)
    made["ChainLink"] = tube("ChainLink", stadium, lambda u, a: 0.065, 28, 8, smooth=True, cap0=False, cap1=False)

    # --- LassoLoop: a loop of two-strand twisted rope, radius 1, lying flat (Y = loop axis in Roblox) (Gale Lasso)
    parts = []
    for strand in range(2):
        def lasso(u, strand=strand):
            ang = u * TAU
            radial = Vector((math.cos(ang), math.sin(ang), 0))
            w = u * TAU * 9 + strand * math.pi
            return Vector((0, 0, 0)) + radial * (1.0 + 0.06 * math.cos(w)) + Vector((0, 0, 0.06 * math.sin(w)))
        parts.append(tube("ll%d" % strand, lasso, lambda u, a: 0.055, 144, 5, smooth=True, cap0=False,
                          cap1=False))
    made["LassoLoop"] = join("LassoLoop", parts)

    # --- StoneFist: a clenched fist of rough stone, knuckles forward (+y = Roblox -Z, the LookVector), a broken
    #     wrist stump behind. About 2.5 long. Flat shaded, faceted, nothing symmetric. (Stone Fist hook)
    def rough(seed, amt=0.09):
        return lambda d: 1.0 + amt * noise.noise(d * 2.7 + Vector((seed, seed * 0.7, 0)))             + amt * 0.5 * noise.noise(d * 6.1 + Vector((0, seed, seed)))

    def moved(ob, offset):
        ob.data.transform(Matrix.Translation(Vector(offset)))
        return ob
    parts = []
    # back of the hand / palm block
    parts.append(moved(ico("sf_palm", 2, rough(1.3), scale=(0.74, 0.62, 0.5)), (0, 0.05, 0.02)))
    # four curled fingers: each rolls forward from its knuckle and tucks under the palm
    for i, x in enumerate((-0.5, -0.17, 0.17, 0.5)):
        length = (0.95, 1.05, 1.0, 0.85)[i]

        def finger(u, x=x, length=length, i=i):
            phi = u * math.radians(205)
            rr = 0.3 * length
            return (x + 0.03 * n1(u * 3, i), 0.5 + rr * math.sin(phi), 0.22 - rr + rr * math.cos(phi))
        parts.append(tube("sf_f%d" % i, finger,
                          lambda u, a, i=i: (0.19 - 0.03 * u) * (1 + 0.12 * n1(a * 5 + u * 3, i + 7)),
                          8, 6, smooth=False))
    # the thumb, wrapped across the front of the curled fingers
    parts.append(tube("sf_thumb", lambda u: (-0.74 + 0.62 * u, 0.12 + 0.55 * math.sin(u * 1.4), -0.18 - 0.08 * u),
                      lambda u, a: (0.18 - 0.03 * u) * (1 + 0.12 * n1(a * 5 + u * 4, 3)), 8, 6, smooth=False))

    # the wrist: a thick stump broken off at the back (jagged end)
    def wrist(d):
        r = rough(4.1, 0.08)(d)
        if d.y < -0.55:  # the break: chunks missing
            r *= 0.82 + 0.28 * noise.noise(d * 5.3 + Vector((2, 7, 1)))
        return r
    parts.append(moved(ico("sf_wrist", 2, wrist, scale=(0.46, 0.72, 0.42)), (0, -0.75, -0.02)))
    fist = join("StoneFist", parts)
    for poly in fist.data.polygons:
        poly.use_smooth = False
    made["StoneFist"] = fist

    # --- MagmaShell: a cracked crust of cooled lava, plates with open cracks for a glowing core (Blaze Orb)
    made["MagmaShell"] = magma_shell("MagmaShell")

    # ===== added 2026-12-09 for the Late-stage spells (Shadow Cloud, Arcane Rain, Flash). Exported again on their
    # own to Assets/Export/VfxMeshes/VfxKitLate.fbx.
    made["ShadowTendril"] = shadow_tendril("ShadowTendril")
    made["ArcaneLance"] = arcane_lance("ArcaneLance")
    made["LightRays"] = light_rays("LightRays")

    # ===== added 2026-12-09: Shadow Cloud's evil tentacles (owner: "more detailed, more evil", and they attack).
    # Exported again on their own to Assets/Export/VfxMeshes/VfxKitShadow2.fbx.
    made["ShadowTentacle"] = shadow_tentacle("ShadowTentacle")
    made["ShadowClaw"] = shadow_claw("ShadowClaw")

    # apply modifiers so the export and the size report see the final shape
    for ob in made.values():
        if ob.modifiers:
            bpy.context.view_layer.objects.active = ob
            for o in bpy.context.selected_objects:
                o.select_set(False)
            ob.select_set(True)
            for m in list(ob.modifiers):
                bpy.ops.object.modifier_apply(modifier=m.name)
    return made


def centre(ob):
    """Move the mesh so its bounding box centre is the origin; returns the size in Blender axes."""
    me = ob.data
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    c = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2))
    for v in me.vertices:
        v.co -= c
    ob.location = (0, 0, 0)
    return (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)), c


def render_sheet(objs):
    scene = bpy.context.scene
    names = sorted(objs)
    cols = 6
    spacing = 3.2
    for i, name in enumerate(names):
        ob = objs[name]
        ob.location = ((i % cols) * spacing, 0, -(i // cols) * spacing)
        ob.rotation_euler = (math.radians(-55), 0, math.radians(25))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (0.75, 0.82, 0.95, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    rows = (len(names) + cols - 1) // cols
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = cols * spacing + 1
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = ((cols - 1) * spacing / 2, -20, -(rows - 1) * spacing / 2)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1800
    scene.render.resolution_y = int(1800 * rows / cols) + 40
    scene.render.filepath = os.path.join(RENDER_DIR, "kit_sheet.png")
    # labels
    for i, name in enumerate(names):
        cu = bpy.data.curves.new("t_" + name, "FONT")
        cu.body = name
        cu.size = 0.32
        cu.align_x = "CENTER"
        t = bpy.data.objects.new("t_" + name, cu)
        scene.collection.objects.link(t)
        t.location = ((i % cols) * spacing, -2, -(i // cols) * spacing - 1.45)
        t.rotation_euler = (math.radians(90), 0, 0)
    bpy.ops.render.render(write_still=True)


def main():
    for d in (BLEND_DIR, EXPORT_DIR, RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = make_kit()
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, _ = centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[vfxkit] %-13s tris %5d  size %.2f x %.2f x %.2f" % (name, tris, size[0], size[1], size[2]))
    # export (each mesh at the origin, Blender Z up -> Roblox Y up)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    fbx = os.path.join(EXPORT_DIR, "VfxKit.fbx")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                             global_scale=1.0, mesh_smooth_type="FACE", use_mesh_modifiers=True,
                             add_leaf_bones=False, bake_anim=False, path_mode="AUTO",
                             colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    # the hook meshes again on their own, for an upload that doesn't replace the rest of the kit
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for name in ("ChainLink", "StoneFist", "LassoLoop"):
        objs[name].select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(EXPORT_DIR, "VfxKitHooks.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    # the orb meshes on their own as well (added after the hooks)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for name in ("MagmaShell",):
        objs[name].select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(EXPORT_DIR, "VfxKitOrbs.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    # the Late-stage meshes on their own (added after the orbs)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for name in ("ShadowTendril", "ArcaneLance", "LightRays"):
        objs[name].select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(EXPORT_DIR, "VfxKitLate.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    # the Shadow Cloud tentacle meshes on their own (added after the Late-stage meshes)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for name in ("ShadowTentacle", "ShadowClaw"):
        objs[name].select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(EXPORT_DIR, "VfxKitShadow2.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(EXPORT_DIR, "VfxKit.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    total = sum(m["tris"] for m in report["meshes"].values())
    print("[vfxkit] %d meshes, %d tris -> %s" % (len(objs), total, fbx))
    render_sheet(objs)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "VfxKit.blend"))


if __name__ == "__main__":
    main()
