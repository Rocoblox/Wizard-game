"""VFX overhaul, look kit part 1 (Docs/VfxReference/VFX_OVERHAUL_PLAN.md, phase A, 2026-12-09).

The "portfolio reel" shapes: thin and sharp crescents, razor rings, lances, star flashes, a ground gouge with a
glowing crack lattice, solid ice crystals with baked bright edges (the frost reel's look) and ember debris.
Built from vfxkit.py's helpers (Builder, sheet, tube, join, centre, n1). Exported alone, so the upload doesn't
touch the rest of the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_overhaul1.py
Output: Assets/Export/VfxMeshes/VfxKitOverhaul1.fbx + VfxKitOverhaul1.json (Roblox sizes, tris, pivots),
Assets/Blender/VfxMeshes/VfxKitOverhaul1.blend, Assets/Blender/VfxMeshes/Textures/CrystalLook.png (1024 colour
texture for the crystals), Assets/Blender/VfxMeshes/Renders/overhaul1_meshes.png (preview).

Axes: Blender +Z = Roblox +Y (up); the importer turns the mesh 180 degrees about Y, so Roblox X = -Blender x and
Roblox Z = +Blender y (checked in Studio with an EditableMesh read of SlashThinA, Gouge and the crystals). Every mesh is centred on its
bounding box (Roblox does that anyway); where a different pivot is handier (arc centre, base, ground level) the
JSON gives it as "pivot" (Roblox studs from the box centre) and the Studio script sets PivotOffset + attribute
PivotFrac (= pivot / Size, so it still works after a resize).

Meshes:
  SlashThinA/B/C  thin sickle crescents lying flat (Roblox XZ plane), arc 90 / 160 / 270 degrees, outer radius 1,
                  lens cross-section with razor edges, needle tips, a slight twist. Arc centre = pivot (spin there);
                  the arc bulges toward Roblox -X (pivot on the +X side). U along the sweep, V inner -> outer.
  RingThin        a razor-thin flat ring, radius 1, band 0.07, jagged outer edge, clean inner edge.
  RingBand        an upright thin band ring (vortex / cage rings): radius 1, height 0.3, wall 0.02, razor rims.
  Lance           a spear of light along +Y (tip at +Y): needle tail, ridged shaft, a flat leaf-shaped faceted head.
  LanceShaft      a plain 6-sided rod along Y, flat ends, for stretching.
  StarSpike       a 4-point glint: long concave spikes in the Roblox XY plane, short diagonals and depth spikes.
  SpikeCone       12 thin cone spikes bursting out of a small core in all directions.
  Gouge           a ground trench along Roblox Z: torn raised lips, tilted broken ground plates, rock chunks, a
                  heap at the +Z end (where the gouge stops; deepest/widest toward +Z). Ground level (y = 0) is the flat outer border; pivot = ground centre.
  GougeCracks     a crack lattice draped on the Gouge's surface (same pivot): spine + branches + cross links.
  CrystalArm      a long crystal blade cluster (feather-like fan), ~4x longer than wide, base at -Y (pivot).
  CrystalSpireB   a tall faceted spire with side shards, base at -Y (pivot).
  CrystalShardC   a single sharp shard, base at -Y (pivot).
  EmberChunk      a small irregular faceted debris chunk (gold / molten leftovers).
Crystals carry UVs for CrystalLook.png: every side facet maps across the full U (bright white edges at U = 0 / 1),
V = base (frost white) -> shoulder (light cyan), the tip facets map to a triangle tile with white edges.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau
TEX_DIR = os.path.join(K.BLEND_DIR, "Textures")
TEX_PATH = os.path.join(TEX_DIR, "CrystalLook.png")
TEX_SIZE = 1024
BODY_V = 0.75  # body facets use V 0..0.75 of the texture, tip facets the triangle above


def sinpi(u):
    return max(0.0, math.sin(math.pi * u))


def to_roblox(v):
    return [round(-v[0], 4), round(v[2], 4), round(v[1], 4)]


# ---------------------------------------------------------------------------------------------- energy shapes

def slash_thin(name, arc_deg, wmax, tmax, nu, twist=0.55, radius=1.0):
    arc = math.radians(arc_deg)

    def prof(u):  # sickle: a needle head, widest at about a third, then a long thin tail
        return sinpi(u ** 0.62) ** 1.6

    def fn(u, v):
        a = (u - 0.5) * arc
        w = wmax * prof(u)
        rc = radius - w * 0.5
        x = (v - 0.5) * w
        phi = twist * (u - 0.5)
        r = rc + x * math.cos(phi)
        return (r * math.cos(a), r * math.sin(a), x * math.sin(phi))

    def thick(u, v):
        return tmax * prof(u) ** 0.5 * sinpi(v) ** 0.7

    return K.sheet(name, fn, nu, 4, thick, smooth=True, col=lambda u, v: 0.55 + 0.45 * v)


def ring_thin(name, nu=128, r_in=0.93, seed=5):
    rng = random.Random(seed)
    jag = []
    for i in range(nu):
        if i % 2 == 0:
            jag.append(0.0)
        else:
            jag.append(rng.choice((0.0, 0.006, 0.012, 0.018, 0.018, 0.028, 0.045)))

    def fn(u, v):
        i = int(round(u * nu)) % nu
        r_out = 1.0 + jag[i] - 0.03
        r = r_in + (r_out - r_in) * v
        a = u * TAU
        return (r * math.cos(a), r * math.sin(a), 0.0)

    def thick(u, v):
        return 0.014 * sinpi(v) ** 0.6

    return K.sheet(name, fn, nu, 2, thick, closed_u=True, smooth=False, col=lambda u, v: 0.6 + 0.4 * v)


def ring_band(name, nu=72, h=0.3, wall=0.02):
    def fn(u, v):
        a = u * TAU
        return (math.cos(a), math.sin(a), (v - 0.5) * h)

    def thick(u, v):
        return wall * sinpi(v) ** 0.5

    return K.sheet(name, fn, nu, 4, thick, closed_u=True, smooth=True,
                   col=lambda u, v: 0.6 + 0.4 * (1 - abs(v - 0.5) * 2))


def lance(name, length=4.0):
    half = length / 2

    def center(u):
        return (0, 0, -half + length * u)

    def env(u):
        if u < 0.16:  # needle tail
            return 0.004 + 0.066 * (u / 0.16) ** 0.8
        if u < 0.6:  # ridged shaft, slowly thickening
            return 0.07 + 0.02 * (u - 0.16) / 0.44
        if u < 0.7:  # the head swells out
            t = (u - 0.6) / 0.1
            return 0.09 + 0.13 * K.smoothstep(0, 1, t)
        t = min(1.0, (u - 0.7) / 0.3)  # long straight taper to the point
        return max(0.003, 0.22 * (1 - t) ** 1.08)

    def radius(u, a):
        k = int(round(a * 8)) % 8
        head = K.smoothstep(0.58, 0.66, u)
        shaft_f = 1.0 if k % 2 == 0 else 0.72
        if k in (0, 4):
            head_f = 1.0  # blade wings (X)
        elif k in (2, 6):
            head_f = 0.42  # the centre ridge
        else:
            head_f = 0.3
        return env(u) * (shaft_f + (head_f - shaft_f) * head)

    us = [0, 0.04, 0.08, 0.12, 0.16, 0.3, 0.45, 0.58, 0.6, 0.62, 0.65, 0.68, 0.7, 0.8, 0.9, 0.96, 1.0]
    # tube() samples u evenly, so feed it a remapped centre/radius over these breakpoints
    n = len(us) - 1

    def remap(x):
        i = min(n - 1, int(x * n))
        f = x * n - i
        return us[i] + (us[i + 1] - us[i]) * f

    return K.tube(name, lambda x: center(remap(x)), lambda x, a: radius(remap(x), a), n, 8, smooth=False,
                  col=lambda x, a: 0.7 + 0.3 * remap(x))


def lance_shaft(name, length=4.0, r=0.05):
    half = length / 2
    return K.tube(name, lambda u: (0, 0, -half + length * u), lambda u, a: r, 1, 6, smooth=True)


def spike(name, d, length, w_in, w_depth, nu=6, power=2.2):
    """A concave 4-sided spike from the origin along d (glint ray)."""
    d = Vector(d).normalized()

    def center(u):
        return d * (length * u)

    def radius(u, a):
        k = int(round(a * 4)) % 4
        w = w_in if k % 2 == 0 else w_depth
        return max(0.002, w * (1 - u) ** power)

    return K.tube(name, center, radius, nu, 4, smooth=False, cap0=True, cap1=False,
                  col=lambda u, a: 1.0 - 0.3 * u)


def star_spike(name):
    parts = []
    for i, (d, L, w) in enumerate((((0, 0, 1), 1.0, 0.085), ((0, 0, -1), 1.0, 0.085),
                                   ((1, 0, 0), 0.82, 0.075), ((-1, 0, 0), 0.82, 0.075))):
        parts.append(spike("%s_m%d" % (name, i), d, L, w, w * 0.45))
    for i in range(4):  # short diagonal sparkle rays
        a = math.radians(45 + 90 * i)
        parts.append(spike("%s_d%d" % (name, i), (math.cos(a), 0, math.sin(a)), 0.32, 0.04, 0.02, nu=4))
    for i, s in enumerate((1, -1)):  # depth rays, so it isn't flat from the side
        parts.append(spike("%s_z%d" % (name, i), (0, s, 0), 0.34, 0.05, 0.05, nu=4))
    core = K.ico(name + "_core", 1, lambda dd: 1.0, scale=(0.11, 0.07, 0.11))
    parts.append(core)
    return K.join(name, parts)


def spike_cone(name, count=12, seed=12):
    rng = random.Random(seed)
    parts = []
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(count):
        y = 1 - 2 * (i + 0.5) / count
        r = math.sqrt(1 - y * y)
        a = golden * i + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * r, math.sin(a) * r, y))
        d = (d + Vector((rng.uniform(-0.15, 0.15) for _ in range(3)))).normalized()
        L = rng.uniform(0.62, 1.0)
        w = rng.uniform(0.045, 0.06)

        def radius(u, a2, w=w):
            return max(0.002, w * (1 - u) ** 1.25)

        parts.append(K.tube("%s_%d" % (name, i), lambda u, d=d, L=L: d * (0.05 + L * u), radius, 4, 5,
                            smooth=False, cap0=True, cap1=False, col=lambda u, a2: 1.0 - 0.35 * u))
    parts.append(K.ico(name + "_core", 1, lambda dd: 1.0, scale=(0.11, 0.11, 0.11)))
    return K.join(name, parts)


# ---------------------------------------------------------------------------------------------- ground gouge

GOUGE_L = 6.0  # along Blender y (Roblox Z)
GOUGE_W = 1.45  # outer half width
GOUGE_FLOOR = -0.55  # the closed bottom (under the ground)


def _gouge_s(y):
    return (y + GOUGE_L / 2) / GOUGE_L


def gouge_tw(y):
    s = _gouge_s(y)
    return max(0.03, 0.72 * sinpi(min(1.0, s ** 0.75)) ** 0.55 * (0.8 + 0.3 * s))


def gouge_depth(y):
    s = _gouge_s(y)
    return 0.42 * sinpi(min(1.0, s ** 0.8)) ** 0.7


def gouge_lip(y):
    s = _gouge_s(y)
    return 0.16 * sinpi(min(1.0, s ** 0.85)) ** 0.6


def gouge_torn(y, side):
    """How far the torn trench edge wanders in or out on one side (a factor on the trench half width)."""
    return 1 + 0.16 * K.n1(y * 2.7, 3 + side) + 0.08 * K.n1(y * 9.0, 7 + side)


def gouge_surface(x, y):
    """(height, vertex colour) of the gouge's top surface. The Gouge mesh and the draped GougeCracks both use it."""
    tw = gouge_tw(y) * gouge_torn(y, -1 if x < 0 else 1)
    dep, lip = gouge_depth(y), gouge_lip(y)
    endfade = 1 - K.smoothstep(0.75, 1.0, abs(y) / (GOUGE_L / 2))
    ax = abs(x)
    if ax <= tw + 1e-6:
        q = min(1.0, ax / tw)
        if q > 0.97:  # the torn rim: a hard break at the lip
            return lip * 0.55 * endfade, 0.5
        return -dep * (1 - q * q) ** 0.7 + 0.03 * K.n1(x * 5 + y * 3, 11) * dep, 0.32 + 0.2 * q
    e = (ax - tw) / max(0.05, GOUGE_W - tw)
    bump = math.sin(math.pi * min(1.0, e / 0.8) ** 0.55) if e < 0.8 else 0.0
    z = max(0.0, lip * bump * endfade * (0.75 + 0.35 * K.n1(y * 4 + x * 2, 13)))
    return z, 0.78 + 0.15 * bump


def gouge_h(x, y):
    return gouge_surface(x, y)[0]


def convex_chunk(b, center, size, rng, squash=(1, 1, 1), col=0.7, n=11):
    pts = []
    for _ in range(n):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        d *= rng.uniform(0.7, 1.0)
        pts.append(Vector((d.x * size * squash[0], d.y * size * squash[1], d.z * size * squash[2])))
    bm = bmesh.new()
    for p in pts:
        bm.verts.new(p)
    res = bmesh.ops.convex_hull(bm, input=bm.verts)
    for g in res.get("geom_interior", []) + res.get("geom_unused", []):
        if isinstance(g, bmesh.types.BMVert) and g.is_valid:
            bm.verts.remove(g)
    rot = Matrix.Rotation(rng.uniform(0, TAU), 3, "Z") @ Matrix.Rotation(rng.uniform(-0.5, 0.5), 3, "X")
    vidx = {}
    for v in bm.verts:
        vidx[v] = b.v(Vector(center) + rot @ v.co)
    for f in bm.faces:
        idx = [vidx[v] for v in f.verts]
        uvs = [((b.verts[i].x / 3) % 1, (b.verts[i].y / 3) % 1) for i in idx]
        b.f(idx, uvs, [col * (0.85 + 0.15 * (b.verts[i].z - center[2] > 0)) for i in idx])
    bm.free()


def box_plate(b, center, sx, sy, sz, rot, col):
    c = Vector(center)
    corners = []
    for dx in (-1, 1):
        for dy in (-1, 1):
            for dz in (-1, 1):
                corners.append(b.v(c + rot @ Vector((dx * sx, dy * sy, dz * sz))))
    # index = (dx>0)*4 + (dy>0)*2 + (dz>0)
    faces = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    for fc in faces:
        idx = [corners[i] for i in fc]
        top = fc == (1, 3, 7, 5)
        b.f(idx, [(0, 0), (1, 0), (1, 1), (0, 1)], [col if top else col * 0.6] * 4)


def gouge(name, seed=8):
    rng = random.Random(seed)
    b = K.Builder()
    ny = 38
    # column layout per row: fractions of the trench half width inside, fixed steps outside
    inner = [-1.0, -0.84, -0.62, -0.34, 0.0, 0.34, 0.62, 0.84, 1.0]
    rows = []
    for j in range(ny + 1):
        y = -GOUGE_L / 2 + GOUGE_L * j / ny
        tw = gouge_tw(y)
        tl, tr = gouge_torn(y, -1), gouge_torn(y, 1)
        xs = [-GOUGE_W]
        for e in (0.62, 0.4, 0.22, 0.09):
            xs.append(-(tw * tl + e * (GOUGE_W - tw * tl)))
        for f in inner:
            xs.append(f * tw * (tl if f < 0 else tr))
        for e in (0.09, 0.22, 0.4, 0.62):
            xs.append(tw * tr + e * (GOUGE_W - tw * tr))
        xs.append(GOUGE_W)
        row = []
        for x in xs:
            if abs(x) >= GOUGE_W - 1e-6:
                z, c = 0.0, 0.7
            else:
                z, c = gouge_surface(x, y)
            row.append((b.v((x, y, z)), ((x / GOUGE_W + 1) / 2, j / ny), c))
        rows.append(row)
    nc = len(rows[0])
    for j in range(ny):
        for i in range(nc - 1):
            a, b2, c2, d = rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]
            b.f([a[0], b2[0], c2[0], d[0]], [a[1], b2[1], c2[1], d[1]], [a[2], b2[2], c2[2], d[2]])
    # skirt + bottom: closes the solid under the ground
    ring = list(rows[0]) + [rows[j][-1] for j in range(1, ny + 1)] + \
        list(reversed(rows[-1][:-1])) + [rows[j][0] for j in range(ny - 1, 0, -1)]
    ring = [r[0] for r in ring]
    low = [b.v((b.verts[i].x, b.verts[i].y, GOUGE_FLOOR)) for i in ring]
    m = len(ring)
    for k in range(m):
        k2 = (k + 1) % m
        b.f([ring[k], low[k], low[k2], ring[k2]], None, [0.4] * 4)
    b.f(list(reversed(low)), None, [0.3] * m)
    # torn ground plates tilted up along the lips (leaning outward)
    for k in range(9):
        y = rng.uniform(-2.0, 2.4)
        side = rng.choice((-1, 1))
        tw = gouge_tw(y)
        x = side * (tw + rng.uniform(0.04, 0.18))
        z = gouge_h(x, y) + 0.02
        rot = (Matrix.Rotation(rng.uniform(-0.4, 0.4), 3, "Z") @
               Matrix.Rotation(side * rng.uniform(0.5, 0.95), 3, "Y"))
        box_plate(b, (x, y, z), rng.uniform(0.1, 0.17), rng.uniform(0.13, 0.24), rng.uniform(0.025, 0.04), rot,
                  rng.uniform(0.75, 0.9))
    # broken chunks: on the lips, a few in the trench, a heap at the far end (where the gouge stops)
    spots = []
    for _ in range(8):
        y = rng.uniform(-2.2, 2.4)
        side = rng.choice((-1, 1))
        spots.append((side * (gouge_tw(y) + rng.uniform(0.1, 0.45)), y, rng.uniform(0.06, 0.12)))
    for _ in range(4):
        y = rng.uniform(-1.5, 2.0)
        spots.append((rng.uniform(-0.3, 0.3) * gouge_tw(y), y, rng.uniform(0.05, 0.09)))
    for _ in range(6):
        y = rng.uniform(2.35, 2.85)
        spots.append((rng.uniform(-0.5, 0.5), y, rng.uniform(0.07, 0.15)))
    for x, y, s in spots:
        z = gouge_h(x, y) + s * 0.35
        convex_chunk(b, (x, y, z), s, rng, squash=(1.2, 1.0, 0.7), col=rng.uniform(0.55, 0.85))
    return b.build(name, smooth=False)


def gouge_cracks(name, seed=21):
    rng = random.Random(seed)
    b = K.Builder()

    def drape(p0, p1, w0, w1):
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        if d.length < 1e-4:
            return
        steps = max(1, int(d.length / 0.09))
        side = Vector((-d.y, d.x, 0)).normalized()
        prev = None
        for s in range(steps + 1):
            t = s / steps
            p = p0 + d * t
            w = w0 + (w1 - w0) * t
            pts = [p - side * w, p + side * w]
            hi = [b.v((q.x, q.y, gouge_h(q.x, q.y) + 0.018)) for q in pts]
            lo = [b.v((q.x, q.y, gouge_h(q.x, q.y) - 0.01)) for q in pts]
            if prev is not None:
                ph, pl = prev
                b.f([ph[0], ph[1], hi[1], hi[0]], [(t, 0), (t, 1), (t, 1), (t, 0)], [1] * 4)
                b.f([pl[1], pl[0], lo[0], lo[1]], None, [0.5] * 4)
                b.f([pl[0], ph[0], hi[0], lo[0]], None, [0.7] * 4)
                b.f([ph[1], pl[1], lo[1], hi[1]], None, [0.7] * 4)
            else:
                b.f([lo[0], lo[1], hi[1], hi[0]], None, [0.7] * 4)
            prev = (hi, lo)
        hi, lo = prev
        b.f([hi[0], hi[1], lo[1], lo[0]], None, [0.7] * 4)

    def polyline(pts, w0, w1):
        n = len(pts) - 1
        for i in range(n):
            drape(pts[i], pts[i + 1], w0 + (w1 - w0) * i / n, w0 + (w1 - w0) * (i + 1) / n)

    def jag(p0, p1, kinks, amp):
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        side = Vector((-d.y, d.x, 0)).normalized()
        pts = [p0]
        for k in range(1, kinks):
            f = k / kinks
            pts.append(p0 + d * f + side * rng.uniform(-amp, amp))
        pts.append(p1)
        return pts

    # spine along the trench floor
    ys = [-2.6 + 5.2 * k / 14 for k in range(15)]
    spine = [Vector((0.25 * gouge_tw(y) * rng.uniform(-1, 1), y, 0)) for y in ys]
    polyline(spine, 0.022, 0.04)
    tips = {-1: [], 1: []}
    for k in range(1, len(spine) - 1):
        if rng.random() < 0.18:
            continue
        side = 1 if (k + rng.randint(0, 1)) % 2 else -1
        p = spine[k]
        tw = gouge_tw(p.y)
        reach = tw + rng.uniform(0.2, 0.55)
        end = Vector((side * reach, p.y + rng.uniform(-0.35, 0.35), 0))
        pts = jag(p, end, 4, 0.06)
        polyline(pts, 0.03, 0.008)
        tips[side].append(pts[2])
        if rng.random() < 0.55:  # a fork off the branch
            q = pts[2]
            e2 = Vector((side * (tw + rng.uniform(0.25, 0.6)), q.y + rng.choice((-1, 1)) * rng.uniform(0.25, 0.5), 0))
            polyline(jag(q, e2, 3, 0.05), 0.018, 0.005)
    # cross links between neighbouring branches: closes the lattice cells
    for side in (-1, 1):
        ts = sorted(tips[side], key=lambda v: v.y)
        for i in range(len(ts) - 1):
            if rng.random() < 0.6 and (ts[i + 1] - ts[i]).length < 1.1:
                polyline(jag(ts[i], ts[i + 1], 3, 0.06), 0.014, 0.014)
    return b.build(name, smooth=False)


# ---------------------------------------------------------------------------------------------- crystals

def crystal(b, base, direction, length, width, depth, sides=6, tip=0.3, seed=0.0, bend=(0.0, 0.0), roll=0.0):
    """One solid faceted crystal with CrystalLook UVs (each side facet spans U 0..1, tips in the triangle tile)."""
    rng = random.Random(int(seed * 1000) + 3)
    d = Vector(direction).normalized()
    ref = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    side = d.cross(ref).normalized()
    up = d.cross(side)
    if roll:
        rm = Matrix.Rotation(roll, 3, d)
        side, up = rm @ side, rm @ up
    base = Vector(base)
    body = 1.0 - tip
    stations = ((0.0, 0.72), (body * 0.5, 1.0), (body, 0.9))
    angs = [k / sides * TAU + rng.uniform(-0.25, 0.25) * TAU / sides for k in range(sides)]
    rings = []
    for t, rs in stations:
        bendv = (side * bend[0] + up * bend[1]) * math.sin(math.pi * t / body * 0.5) * length
        ring = []
        for k in range(sides):
            r = rs * (1 + 0.1 * rng.uniform(-1, 1))
            ring.append(b.v(base + d * length * t + bendv +
                            side * math.cos(angs[k]) * width * r + up * math.sin(angs[k]) * depth * r))
        rings.append(ring)
    tipbend = (side * bend[0] + up * bend[1]) * length
    apex = b.v(base + d * length + tipbend + side * width * rng.uniform(-0.2, 0.2))
    bottom = b.v(base - d * width * 0.25)
    vs = [BODY_V * t / body for t, _ in stations]
    for k in range(sides):
        k2 = (k + 1) % sides
        for s in range(2):
            b.f([rings[s][k], rings[s][k2], rings[s + 1][k2], rings[s + 1][k]],
                [(0, vs[s]), (1, vs[s]), (1, vs[s + 1]), (0, vs[s + 1])], [0.7, 0.7, 0.95, 0.95])
        b.f([rings[2][k], rings[2][k2], apex], [(0, BODY_V), (1, BODY_V), (0.5, 1.0)], [0.95, 0.95, 1.0])
        b.f([rings[0][k2], rings[0][k], bottom], [(0.5, 0.02)] * 3, [0.6] * 3)


def crystal_arm(name):
    b = K.Builder()
    # main spine blade + two base fan blades (all from the base point)
    crystal(b, (0, 0, 0), (0, 0, 1), 4.0, 0.2, 0.11, sides=6, tip=0.28, seed=1.1, bend=(0.02, 0.0))
    crystal(b, (0.05, 0.02, 0.0), (math.sin(0.15), 0.04, 1), 3.0, 0.15, 0.09, sides=6, tip=0.3, seed=2.2)
    crystal(b, (-0.05, -0.02, 0.0), (-math.sin(0.13), -0.05, 1), 2.6, 0.15, 0.08, sides=6, tip=0.3, seed=3.3)
    # feather blades up the spine, alternating sides, shorter toward the tip
    feathers = ((0.3, 1, 2.1, 0.3, 0.14), (0.6, -1, 2.0, 0.32, 0.14), (1.1, 1, 1.7, 0.28, 0.13),
                (1.55, -1, 1.5, 0.3, 0.12), (2.1, 1, 1.15, 0.26, 0.1), (2.55, -1, 0.95, 0.27, 0.09),
                (2.95, 1, 0.7, 0.24, 0.08))
    for i, (h, s, L, ang, w) in enumerate(feathers):
        d = Vector((s * math.sin(ang), (0.12 if i % 2 else -0.12), math.cos(ang)))
        crystal(b, (s * 0.03, 0, h), d, L, w, w * 0.55, sides=5, tip=0.34, seed=4.4 + i, roll=0.3 * s)
    # frosty chips at the base
    for i, (x, y, a) in enumerate(((0.18, 0.08, 0.9), (-0.2, -0.05, -1.0), (0.05, -0.18, 0.4))):
        crystal(b, (x, y, -0.02), (math.sin(a), 0.3 * y, 0.8), 0.32, 0.07, 0.05, sides=5, tip=0.4, seed=9 + i)
    return b.build(name, smooth=False)


def crystal_spire(name):
    b = K.Builder()
    crystal(b, (0, 0, 0), (0.04, 0.02, 1), 4.0, 0.36, 0.3, sides=7, tip=0.26, seed=5.5, bend=(0.06, -0.02))
    rng = random.Random(77)
    for i in range(6):
        az = i / 6 * TAU + rng.uniform(-0.3, 0.3)
        h = rng.uniform(0.0, 1.0)
        tilt = rng.uniform(0.4, 0.85)
        d = Vector((math.cos(az) * math.sin(tilt), math.sin(az) * math.sin(tilt), math.cos(tilt)))
        L = max(0.8, rng.uniform(1.0, 1.9) * (1 - h / 3))
        base = Vector((math.cos(az) * 0.15, math.sin(az) * 0.15, h))
        crystal(b, base, d, L, rng.uniform(0.11, 0.17), rng.uniform(0.08, 0.12), sides=5, tip=0.32, seed=20 + i)
    for i in range(4):
        az = rng.uniform(0, TAU)
        d = Vector((math.cos(az), math.sin(az), rng.uniform(0.3, 0.7)))
        crystal(b, (math.cos(az) * 0.35, math.sin(az) * 0.35, -0.02), d, rng.uniform(0.3, 0.5), 0.07, 0.05,
                sides=5, tip=0.4, seed=40 + i)
    return b.build(name, smooth=False)


def crystal_shard(name):
    b = K.Builder()
    crystal(b, (0, 0, 0), (0.06, 0.0, 1), 2.2, 0.19, 0.13, sides=5, tip=0.38, seed=7.7, bend=(0.04, 0.02))
    return b.build(name, smooth=False)


def ember_chunk(name, seed=31):
    rng = random.Random(seed)
    b = K.Builder()
    convex_chunk(b, (0, 0, 0), 0.32, rng, squash=(1.5, 0.95, 0.7), col=1.0, n=18)
    return b.build(name, smooth=False)


# ---------------------------------------------------------------------------------------------- crystal texture

def make_crystal_texture():
    import numpy as np

    n = TEX_SIZE
    u = (np.arange(n) + 0.5) / n
    U, V = np.meshgrid(u, u)  # V = row / n, row 0 = bottom (Blender image layout)

    def c(hexs):
        return np.array([int(hexs[i:i + 2], 16) / 255 for i in (0, 2, 4)])

    deep, mid, light, frost, tipc = c("1f78b0"), c("3fa9d6"), c("8fd8ef"), c("e2f6fc"), c("eefbff")
    img = np.zeros((n, n, 3))

    # body (V 0 .. BODY_V): deep -> mid -> light up the crystal, frost white at the base
    t = np.clip(V / BODY_V, 0, 1)
    sm = lambda a, b_, x: np.clip((x - a) / (b_ - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b_ - a), 0, 1))
    body = deep + (mid - deep) * sm(0.05, 0.5, t)[..., None]
    body = body + (light - body) * (sm(0.5, 1.0, t) * 0.85)[..., None]
    # inner streaks (cleavage planes): faint lighter lines running up the facet, slightly slanted
    rng = np.random.default_rng(4)
    streak = np.zeros_like(U)
    for _ in range(7):
        u0, slope, w, amp = rng.uniform(0.25, 0.75), rng.uniform(-0.12, 0.12), rng.uniform(0.006, 0.016), \
            rng.uniform(0.2, 0.4)
        streak += amp * np.exp(-((U - (u0 + slope * t)) / w) ** 2) * sm(0.05, 0.4, t) * (1 - sm(0.85, 1.0, t))
    body = body + (1 - body) * np.clip(streak, 0, 1)[..., None]
    # a slightly darker band just inside each edge (depth), then the white edge line + glow
    de = np.minimum(U, 1 - U)
    dark = 0.22 * np.exp(-((de - 0.17) / 0.05) ** 2)
    body = body * (1 - dark)[..., None]
    edge = np.clip(np.where(de < 0.045, 1.0, np.exp(-(de - 0.045) / 0.025)) + 0.3 * np.exp(-de / 0.11), 0, 1)
    body = body + (1 - body) * edge[..., None]
    # the ring between body and tip is a facet edge too
    top = np.exp(-np.abs(V - BODY_V) / 0.02) * 0.85
    body = body + (1 - body) * top[..., None]
    fr = (1 - sm(0.0, 0.16, t)) * 0.9
    body = body + (frost - body) * fr[..., None]

    # tip triangle (V BODY_V .. 1): apex (0.5, 1), base corners (0, BODY_V), (1, BODY_V)
    s = np.clip((V - BODY_V) / (1 - BODY_V), 0, 1)
    hw = 0.5 * (1 - s)
    dt = np.clip(hw - np.abs(U - 0.5), 0, None)  # distance to the slanted edges, in facet-width units
    tipcol = light + (tipc - light) * (s ** 0.7)[..., None]
    tedge = np.clip(np.where(dt < 0.035, 1.0, np.exp(-(dt - 0.035) / 0.025)) + 0.3 * np.exp(-dt / 0.1), 0, 1)
    tipcol = tipcol + (1 - tipcol) * tedge[..., None]
    tb = np.exp(-(V - BODY_V) / 0.02) * 0.85
    tipcol = tipcol + (1 - tipcol) * np.clip(tb, 0, 1)[..., None]

    img = np.where((V < BODY_V)[..., None], body, tipcol)
    img = np.clip(img, 0, 1)
    rgba = np.concatenate([img, np.ones((n, n, 1))], axis=2).astype(np.float32)
    im = bpy.data.images.new("CrystalLook", n, n, alpha=False)
    im.pixels.foreach_set(rgba.ravel())
    os.makedirs(TEX_DIR, exist_ok=True)
    im.filepath_raw = TEX_PATH
    im.file_format = "PNG"
    im.save()
    return im


# ---------------------------------------------------------------------------------------------- preview

def _mat_emit(name, rgb, strength, base_mix=0.25, use_vcol=True):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = 0.35
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*rgb, 1)
    em.inputs["Strength"].default_value = strength
    if use_vcol:
        attr = nt.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = "Col"
        mul = nt.nodes.new("ShaderNodeMix")
        mul.data_type = "RGBA"
        mul.blend_type = "MULTIPLY"
        mul.inputs["Factor"].default_value = 1.0
        mul.inputs[6].default_value = (*rgb, 1)
        nt.links.new(attr.outputs["Color"], mul.inputs[7])
        nt.links.new(mul.outputs[2], em.inputs["Color"])
        nt.links.new(mul.outputs[2], bsdf.inputs["Base Color"])
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.inputs[0].default_value = 1 - base_mix
    nt.links.new(bsdf.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    return m


def _mat_crystal(im):
    m = bpy.data.materials.new("PreviewCrystal")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = im
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.25
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 0.9
    nt.links.new(tex.outputs["Color"], em.inputs["Color"])
    add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(bsdf.outputs[0], add.inputs[0])
    nt.links.new(em.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], out.inputs["Surface"])
    return m


def render(objs, im, path):
    scene = bpy.context.scene
    gold = (1.0, 0.72, 0.25)
    white = (0.9, 0.95, 1.0)
    mats = {
        "energy": _mat_emit("PreviewEnergy", gold, 2.2),
        "white": _mat_emit("PreviewWhite", white, 2.4),
        "rock": _mat_emit("PreviewRock", (0.32, 0.27, 0.23), 0.0, base_mix=1.0),
        "crack": _mat_emit("PreviewCrack", (1.0, 0.55, 0.12), 4.0, base_mix=0.0),
        "ember": _mat_emit("PreviewEmber", (1.0, 0.5, 0.1), 2.5, base_mix=0.35),
        "crystal": _mat_crystal(im),
    }
    # (name, material, cell, rotation (deg), display scale)
    layout = [
        ("SlashThinA", "energy", (0, 0), (62, 0, 0), 1.6), ("SlashThinB", "energy", (1, 0), (62, 0, 0), 1.6),
        ("SlashThinC", "energy", (2, 0), (62, 0, 0), 1.6), ("RingThin", "white", (3, 0), (62, 0, 0), 1.6),
        ("RingBand", "white", (4, 0), (18, 0, 0), 1.6),
        ("Lance", "white", (0, 1), (0, -60, 0), 1.0), ("LanceShaft", "white", (1, 1), (0, -60, 0), 1.0),
        ("StarSpike", "white", (2, 1), (0, 0, 20), 1.7), ("SpikeCone", "energy", (3, 1), (20, 0, 30), 1.7),
        ("EmberChunk", "ember", (4, 1), (20, 0, 30), 3.5),
        ("Gouge", "rock", (0, 2), (55, 0, 25), 0.75), ("GougeCracks", "crack", (1, 2), (55, 0, 25), 0.75),
        ("CrystalArm", "crystal", (2, 2), (0, 0, 15), 0.95), ("CrystalSpireB", "crystal", (3, 2), (0, 0, 15), 0.95),
        ("CrystalShardC", "crystal", (4, 2), (0, 0, 15), 1.5),
    ]
    cell = 4.6
    for nm, mk, (cx, cy), rot, sc in layout:
        ob = objs[nm]
        ob.location = (cx * cell, 0, -cy * cell)
        ob.rotation_euler = tuple(math.radians(a) for a in rot)
        ob.scale = (sc, sc, sc)
        ob.data.materials.clear()
        ob.data.materials.append(mats[mk])
        cu = bpy.data.curves.new("t_" + nm, "FONT")
        cu.body = nm
        cu.size = 0.3
        cu.align_x = "CENTER"
        t = bpy.data.objects.new("t_" + nm, cu)
        scene.collection.objects.link(t)
        t.location = (cx * cell, -3, -cy * cell - 2.05)
        t.rotation_euler = (math.radians(90), 0, 0)
        t.data.materials.append(mats["white"])
    bpy.context.view_layer.update()
    label = _mat_emit("PreviewLabel", (0.8, 0.85, 0.95), 1.5, base_mix=0.0, use_vcol=False)
    for ob in scene.objects:
        if ob.name.startswith("t_"):
            ob.data.materials.clear()
            ob.data.materials.append(label)
    # the cracks drawn on the gouge too, so the pair reads together
    combo = objs["GougeCracks"].copy()
    combo.data = objs["GougeCracks"].data
    scene.collection.objects.link(combo)
    combo.location = objs["Gouge"].location.copy()
    combo.rotation_euler = objs["Gouge"].rotation_euler.copy()
    combo.scale = objs["Gouge"].scale.copy()
    # gouge / cracks share one pivot: both were centred on different boxes, so shift by their centre offsets
    combo.location += objs["Gouge"].matrix_world.to_3x3() @ (objs["_c_GougeCracks"] - objs["_c_Gouge"])
    combo["preview_only"] = True

    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = 5 * cell + 0.6
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = (2 * cell, -30, -cell)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(50), math.radians(-25), math.radians(-30))
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.006, 0.012, 0.03, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    scene.world = world
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            continue
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = 1800
    scene.render.resolution_y = int(1800 * (3 * cell + 0.6) / (5 * cell + 0.6))
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------------------------------------- main

def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR, TEX_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    im = make_crystal_texture()
    objs = {
        "SlashThinA": slash_thin("SlashThinA", 90, 0.14, 0.03, 28),
        "SlashThinB": slash_thin("SlashThinB", 160, 0.13, 0.03, 44),
        "SlashThinC": slash_thin("SlashThinC", 270, 0.12, 0.028, 68),
        "RingThin": ring_thin("RingThin"),
        "RingBand": ring_band("RingBand"),
        "Lance": lance("Lance"),
        "LanceShaft": lance_shaft("LanceShaft"),
        "StarSpike": star_spike("StarSpike"),
        "SpikeCone": spike_cone("SpikeCone"),
        "Gouge": gouge("Gouge"),
        "GougeCracks": gouge_cracks("GougeCracks"),
        "CrystalArm": crystal_arm("CrystalArm"),
        "CrystalSpireB": crystal_spire("CrystalSpireB"),
        "CrystalShardC": crystal_shard("CrystalShardC"),
        "EmberChunk": ember_chunk("EmberChunk"),
    }
    # the pivot we want, in Blender coordinates before centring (None = the box centre)
    pivots = {
        "SlashThinA": (0, 0, 0), "SlashThinB": (0, 0, 0), "SlashThinC": (0, 0, 0),
        "Gouge": (0, 0, 0), "GougeCracks": (0, 0, 0),
        "CrystalArm": (0, 0, 0), "CrystalSpireB": (0, 0, 0), "CrystalShardC": (0, 0, 0),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up; Roblox X = -Blender x, Z = +Blender y",
              "pivot": "Roblox studs from the bounding-box centre (set as PivotOffset; PivotFrac = pivot / Size)",
              "texture": "Assets/Blender/VfxMeshes/Textures/CrystalLook.png (CrystalArm, CrystalSpireB, CrystalShardC)",
              "meshes": {}}
    centres = {}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        centres[name] = c.copy()
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        entry = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        if name in pivots:
            entry["pivot"] = to_roblox(Vector(pivots[name]) - c)
        report["meshes"][name] = entry
        print("[overhaul1] %-14s tris %5d  size %.2f x %.2f x %.2f  pivot %s" % (
            name, tris, size[0], size[2], size[1], entry.get("pivot")))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitOverhaul1.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitOverhaul1.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitOverhaul1.blend"))
    objs["_c_Gouge"] = centres["Gouge"]
    objs["_c_GougeCracks"] = centres["GougeCracks"]
    render(objs, im, os.path.join(K.RENDER_DIR, "overhaul1_meshes.png"))


if __name__ == "__main__":
    main()
