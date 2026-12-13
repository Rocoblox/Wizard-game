"""Spawn Alley street props kit (port 9882).

Run:  python Tools/Blender/bl.py 9882 Tools/SpawnAlley/props.py [render] [only=Name,Name] [lineup]
  (no args)      build every prop, merge per material, save Assets/Blender/SpawnAlley/Props.blend
  render         also render each prop at dusk (Renders/props_<Name>.png)
  only=A,B       render only these props
  lineup         render the side-by-side lineup with a 5-stud dummy

Conventions: every prop is a top-level collection PRP_<Name>, modelled at the origin, front facing -Y.
Standing props sit on z = 0. Hanging props (lanterns, kanban) have their hook point at the origin and hang down -z.
After merging, objects are PRP_<Name>_<Material>. Markers (Empties) stay: 'light', 'prop', 'portal', 'collision'.
Collision boxes are Empties named COL_<what> (display CUBE, scale = half size).

lantern_string(name, p0, p1, sag, spacing) builds a rope + PRP_ChochinSmall prop markers; the assembler imports it.
"""
import importlib
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

import kit
importlib.reload(kit)
# lighter bamboo-leaf green (lead will copy this into kit.PALETTE)
kit.PALETTE.setdefault("BambooLeaf", ("#5E7A3A", "Grass", 0.9, 0, 0))

V = Vector
R = math.radians

# ---------------------------------------------------------------------------
# Extra helpers (kit.py stays untouched)
# ---------------------------------------------------------------------------

def _fin(name, bm, material, smooth=None, sharp=None):
    """Finish a bmesh: optional smooth shading with sharp edges above `smooth` degrees (+ forced sharp edges)."""
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    if smooth is not None:
        lim = R(smooth)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            if (not e.is_manifold) or e.calc_face_angle(0.0) > lim:
                e.smooth = False
        if sharp:
            for e in bm.edges:
                if sharp(e):
                    e.smooth = False
    return kit.mesh_obj(name, bm, material)


def _ring_dirs(segs, poly, sub, phase):
    """Unit ring directions + corner weights. poly=None: circle with segs verts. poly=N: N-gon (corners on the
    unit circle) with `sub` verts per side; weight 1 at corners, 0 mid-side (for upturned roof corners)."""
    out = []
    if poly:
        for k in range(poly):
            a0 = phase + 2 * math.pi * k / poly
            a1 = phase + 2 * math.pi * (k + 1) / poly
            c0 = V((math.cos(a0), math.sin(a0), 0))
            c1 = V((math.cos(a1), math.sin(a1), 0))
            for j in range(sub):
                s = j / sub
                out.append((c0.lerp(c1, s), abs(2 * s - 1) ** 2))
    else:
        for i in range(segs):
            a = phase + 2 * math.pi * i / segs
            out.append((V((math.cos(a), math.sin(a), 0)), 0.0))
    return out


def rev(name, prof, material, segs=12, poly=None, sub=1, phase=0.0, loc=(0, 0, 0), cap0=True, cap1=True,
        smooth=40, sharp_rings=(), closed=False, scale=(1, 1, 1)):
    """Revolve profile [(r, z) or (r, z, lift)] bottom->top. poly gives N-gon rings, lift raises corners.
    closed=True joins last ring to first (torus-like). sharp_rings: ring indices forced sharp."""
    bm = bmesh.new()
    dirs = _ring_dirs(segs, poly, sub, phase)
    n = len(dirs)
    rings = []
    for p in prof:
        r, z = p[0], p[1]
        lift = p[2] if len(p) > 2 else 0.0
        if r < 1e-6:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            rings.append([bm.verts.new((d.x * r, d.y * r, z + lift * w)) for d, w in dirs])
    pairs = list(zip(rings, rings[1:]))
    if closed:
        pairs.append((rings[-1], rings[0]))
    ring_edges = set()
    for a, b in pairs:
        for i in range(n):
            j = (i + 1) % n
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                bm.faces.new((a[0], b[i], b[j]) if True else ())
            elif len(b) == 1:
                bm.faces.new((a[i], a[j], b[0]))
            else:
                bm.faces.new((a[i], a[j], b[j], b[i]))
    if not closed:
        if cap0 and len(rings[0]) > 1:
            bm.faces.new(list(reversed(rings[0])))
        if cap1 and len(rings[-1]) > 1:
            bm.faces.new(rings[-1])
    bm.verts.ensure_lookup_table()
    sharp_sets = [set(rings[k]) for k in sharp_rings if len(rings[k]) > 1]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = Matrix.Translation(V(loc)) @ Matrix.Diagonal((*scale, 1))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    corner_of = {}
    if poly:
        for ring in rings:
            if len(ring) > 1:
                for k in range(poly):
                    corner_of[ring[k * sub]] = k

    def forced(e):
        a, b = e.verts
        for s in sharp_sets:
            if a in s and b in s:
                return True
        return a in corner_of and b in corner_of and corner_of[a] == corner_of[b]
    return _fin(name, bm, material, smooth, forced)


def _frames(pts):
    n = len(pts)
    tans = []
    for i in range(n):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        tans.append((b - a).normalized())
    up = V((0, 0, 1)) if abs(tans[0].z) < 0.9 else V((1, 0, 0))
    nrm = tans[0].cross(up).normalized()
    norms = [nrm]
    for i in range(1, n):
        q = tans[i - 1].rotation_difference(tans[i])
        norms.append((q @ norms[-1]).normalized())
    return tans, norms


def tube(name, pts, radius, material, sides=6, cap0=True, cap1=True, smooth=60, twist=0.0):
    """Tube along a polyline. radius: float or list per point."""
    pts = [V(p) for p in pts]
    radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(pts)
    tans, norms = _frames(pts)
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(pts):
        t, nn = tans[i], norms[i]
        bn = t.cross(nn)
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides + twist * i
            ring.append(bm.verts.new(p + radii[i] * (math.cos(a) * nn + math.sin(a) * bn)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if cap0:
        bm.faces.new(list(reversed(rings[0])))
    if cap1:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _fin(name, bm, material, smooth)


def loft(name, sections, material, cap=True, smooth=None):
    """Connect closed loops of equal vertex count (list of lists of points)."""
    bm = bmesh.new()
    rings = [[bm.verts.new(V(p)) for p in s] for s in sections]
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if cap:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _fin(name, bm, material, smooth)


def clump(name, center, radius, material, scale=(1, 1, 0.6), seed=0, jitter=0.16, subdiv=1, rot=0.0, smooth=50,
          tilt=0.0):
    """Foliage volume: jittered icosphere, flattened. 80 tris (subdiv 1) / 20 (subdiv 0)."""
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv + 1, radius=1.0)
    for v in bm.verts:
        v.co *= 1.0 + rnd.uniform(-jitter, jitter)
        if v.co.z < -0.3:  # flatter, tucked underside like a real leaf pad
            v.co.z *= 0.7
    m = (Matrix.Translation(V(center)) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y")
         @ Matrix.Diagonal((radius * scale[0], radius * scale[1], radius * scale[2], 1)))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return _fin(name, bm, material, smooth)


def col(what, center, size):
    """Invisible collision box (Empty) for Roblox."""
    e = kit.marker("COL_" + what, tuple(center), "collision")
    e.empty_display_type = "CUBE"
    e.empty_display_size = 1.0
    e.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    return e


def zbox(name, x0, x1, y0, y1, z0, z1, material, bevel=0.03, rot_z=0.0):
    b = kit.box(name, (x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), material,
                bevel=bevel)
    if rot_z:
        _rot_obj_mesh(b, rot_z)
    return b


def _rot_obj_mesh(o, ang, pivot=(0, 0, 0)):
    pv = V(pivot)
    m = Matrix.Translation(pv) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Translation(-pv)
    o.data.transform(m)


def _xform_obj(o, m):
    o.data.transform(m)


def parabola(p0, p1, sag, n):
    p0, p1 = V(p0), V(p1)
    out = []
    for i in range(n + 1):
        t = i / n
        p = p0.lerp(p1, t)
        # catenary approximation (cosh), normalised so mid sag = sag
        a = 2.2
        c = (math.cosh(a * (2 * t - 1)) - math.cosh(a)) / (math.cosh(a) - 1.0)  # -1 at mid, 0 at ends
        p.z += sag * c
        out.append(p)
    return out


# ---------------------------------------------------------------------------
# Lanterns (hanging: hook at origin)
# ---------------------------------------------------------------------------

def _chochin(P, R_max, r_cap, z_top, z_bot, body_mat, rib_mat, power_exp, bands=6, ribs=True, core=True):
    """Ribbed paper lantern. z_top: top of the top cap (below the hook)."""
    segs = 8
    # hanger wire loop
    # hanger wire loop; top of the wire (incl. its radius) is exactly z = 0
    lp = [V((-0.1, 0, z_top - 0.02)), V((-0.1, 0, -0.13)), V((0.0, 0, -0.03)), V((0.1, 0, -0.13)),
          V((0.1, 0, z_top - 0.02))]
    tube(P + "Hanger", lp, 0.03, "IronBlack", sides=3, cap0=False, cap1=False, smooth=70)
    cap_h = 0.2
    # top cap (black lacquer)
    rev(P + "CapTop", [(r_cap + 0.02, z_top - cap_h - 0.02), (r_cap - 0.06, z_top)],
        "Ink", segs=segs, cap0=False, cap1=True, smooth=50)
    zb_top = z_top - cap_h + 0.04
    z_bot_body = z_bot + cap_h - 0.04
    prof = []
    for i in range(bands + 1):
        t = i / bands
        r = r_cap + (R_max - r_cap) * (math.sin(math.pi * t) ** power_exp)
        prof.append((r, zb_top + (z_bot_body - zb_top) * t))
    prof.reverse()  # bottom -> top
    rev(P + "Body", prof, body_mat, segs=segs, cap0=False, cap1=False, smooth=55,
        sharp_rings=range(1, bands))
    if ribs:
        for i in range(1, bands):
            r, z = prof[i]
            rev(P + "Rib%d" % i, [(r + 0.025, z - 0.022), (r + 0.025, z + 0.022)], rib_mat,
                segs=segs, cap0=False, cap1=False, smooth=60)
    rev(P + "CapBot", [(r_cap - 0.06, z_bot), (r_cap + 0.02, z_bot + cap_h + 0.02)],
        "Ink", segs=segs, cap0=True, cap1=False, smooth=50)
    zc = (zb_top + z_bot_body) / 2
    if core:
        h = (zb_top - z_bot_body) * 0.3
        rev(P + "Core", [(0, zc - h), (R_max * 0.4, zc), (0, zc + h)], "LanternGlow", segs=4, smooth=None)
    return zc


def prop_ChochinRed(P):
    zc = _chochin(P, 0.75, 0.46, -0.3, -2.75, "LanternRed", "WoodBengara", 0.65)
    kit.marker(P + "Light", (0, 0, zc), "light", color="#FFB24A", preview_power=60, range=14, brightness=1.2)


def prop_ChochinWhite(P):
    zc = _chochin(P, 0.6, 0.4, -0.3, -2.95, "LanternWhite", "WoodWarm", 0.35)
    kit.marker(P + "Light", (0, 0, zc), "light", color="#FFB24A", preview_power=50, range=12, brightness=1.0)


def prop_ChochinSmall(P):
    segs = 8
    kit.box(P + "Hook", (0.06, 0.06, 0.16), (0, 0, -0.08), "IronBlack", bevel=0)
    rev(P + "CapTop", [(0.22, -0.3), (0.22, -0.16)], "Ink", segs=segs, cap0=False, cap1=True, smooth=50)
    prof = []
    for i in range(5):
        th = R(28) + (R(152) - R(28)) * i / 4
        prof.append((0.5 * math.sin(th), -0.7 + 0.46 * math.cos(th)))
    prof.reverse()
    rev(P + "Body", prof, "LanternRed", segs=segs, cap0=False, cap1=False, smooth=70)
    rev(P + "CapBot", [(0.22, -1.24), (0.22, -1.1)], "Ink", segs=segs, cap0=True, cap1=False, smooth=50)


def lantern_string(name, p0, p1, sag=1.2, spacing=2.4, rope_r=0.06, drop=0.0):
    """Sagging rope (6-sided tube, Rope) between two wall points + PRP_ChochinSmall 'prop' markers along it.
    Markers sit just under the rope (the small lantern's hook point is its origin). Returns (rope, markers)."""
    p0, p1 = V(p0), V(p1)
    L = (p1 - p0).length
    n = max(8, int(L / 0.8))
    pts = parabola(p0, p1, sag, n)
    rope = tube(name + "_RopeMesh", pts, rope_r, "Rope", sides=6, smooth=70)
    # arc-length table
    acc = [0.0]
    for a, b in zip(pts, pts[1:]):
        acc.append(acc[-1] + (b - a).length)
    total = acc[-1]
    count = max(1, int((total - spacing * 0.5) // spacing))
    start = (total - (count - 1) * spacing) / 2
    markers = []
    for k in range(count):
        s = start + k * spacing
        i = max(i for i in range(len(acc)) if acc[i] <= s) if s > 0 else 0
        i = min(i, len(pts) - 2)
        f = (s - acc[i]) / max(acc[i + 1] - acc[i], 1e-6)
        p = pts[i].lerp(pts[i + 1], f)
        m = kit.marker("%s_L%02d" % (name, k + 1), (p.x, p.y, p.z - rope_r - drop), "prop", prop="PRP_ChochinSmall")
        markers.append(m)
    return rope, markers


def prop_LanternString(P):
    lantern_string(P + "Demo", (-8, 0, 0), (8, 0, 0), sag=1.3, spacing=2.5)


# ---------------------------------------------------------------------------
# Stone lanterns
# ---------------------------------------------------------------------------

def _hex_firebox(P, r, z0, z1, post=0.2, moon=True):
    """Hexagonal fire box: corner posts, solid side panels, open front/back (-Y/+Y), glowing core."""
    ap = r * math.cos(math.pi / 6)
    for k in range(6):
        a = 2 * math.pi * k / 6
        b = kit.box(P + "Post%d" % k, (post, post, z1 - z0), (0, 0, (z0 + z1) / 2), "StoneLantern", bevel=0)
        _xform_obj(b, Matrix.Translation(((r - post * 0.45) * math.cos(a), (r - post * 0.45) * math.sin(a), 0))
                   @ Matrix.Rotation(a, 4, "Z"))
    side_len = r
    for k in range(6):
        phi = math.pi / 6 + 2 * math.pi * k / 6
        deg = round(math.degrees(phi)) % 360
        if deg in (90, 270):
            continue  # open windows front and back
        pn = kit.box(P + "Panel%d" % k, (side_len - post * 0.6, 0.12, z1 - z0 - 0.02), (0, 0, (z0 + z1) / 2),
                     "StoneLantern", bevel=0)
        _xform_obj(pn, Matrix.Translation(((ap - 0.1) * math.cos(phi), (ap - 0.1) * math.sin(phi), 0))
                   @ Matrix.Rotation(phi + math.pi / 2, 4, "Z"))
        if moon and deg in (210, 330):
            # glowing round 'moon' window on the panel's outer face
            mr = min(0.18, (z1 - z0) * 0.22)
            dsk = kit.cyl(P + "Moon%d" % k, mr, 0.03, (0, 0, 0), "LanternGlow", rot=(math.pi / 2, 0, 0), verts=8)
            zc = z0 + (z1 - z0) * 0.62
            _xform_obj(dsk, Matrix.Translation(((ap - 0.1 + 0.07) * math.cos(phi), (ap - 0.1 + 0.07) * math.sin(phi),
                                                zc)) @ Matrix.Rotation(phi + math.pi / 2, 4, "Z"))
    rev(P + "Core", [(r * 0.62, z0 + 0.02), (r * 0.62, z1 - 0.02)], "LanternGlow", poly=6, sub=1, smooth=None)
    return (z0 + z1) / 2


def _hex_roof(P, r_in, r_eave, z0, z_eave, thick, z_top, r_top, lift, material="StoneLantern", bulge=1.0):
    prof = [
        (r_in, z0, 0.0),
        (r_eave * 0.97, z_eave - thick * 0.6, lift * 0.95),
        (r_eave, z_eave, lift),
        (r_eave * 0.98, z_eave + thick * 0.55, lift),
        (r_eave * 0.72, z_eave + thick * 0.55 + (z_top - z_eave) * 0.42 * bulge, lift * 0.35),
        (r_top * 1.25, z_top - 0.05, 0.0),
        (r_top, z_top, 0.0),
    ]
    rev(P + "Roof", prof, material, poly=6, sub=3, smooth=38)


def prop_KasugaToro(P):
    S = "StoneLantern"
    # kiso (base): hexagonal, chamfered
    rev(P + "Base", [(1.5, 0.0), (1.5, 0.34), (1.3, 0.5), (0.8, 0.7), (0.62, 0.86)], "StoneMoss", poly=6, phase=0, smooth=None)
    # lotus collar + round column (sao) with a centre band (fushi)
    rev(P + "Column", [(0.62, 0.84), (0.46, 0.98), (0.42, 2.3), (0.5, 2.36), (0.5, 2.5), (0.42, 2.56),
                       (0.4, 3.9), (0.5, 4.02)], S, segs=12, cap0=False, cap1=False, smooth=40)
    # chudai (platform)
    rev(P + "Platform", [(0.52, 3.98), (1.05, 4.32), (1.2, 4.42), (1.2, 4.66), (1.08, 4.76)], S, poly=6, smooth=None)
    zc = _hex_firebox(P, 0.98, 4.76, 6.06)
    rev(P + "FireBase", [(1.08, 4.70), (1.08, 4.84)], S, poly=6, smooth=None)
    _hex_roof(P, 1.02, 1.95, 6.02, 6.36, 0.16, 7.0, 0.38, 0.3)
    # hoju (jewel finial) on a lotus cup
    rev(P + "Hoju", [(0.38, 6.98), (0.46, 7.14), (0.3, 7.28), (0.44, 7.5), (0.38, 7.76), (0.16, 8.0), (0, 8.18)],
        S, segs=8, cap0=True, smooth=50)
    kit.marker(P + "Light", (0, 0, zc), "light", color="#FFB24A", preview_power=45, range=12, brightness=1.0)
    col("KasugaBase", (0, 0, 0.43), (2.7, 2.6, 0.86))
    col("KasugaBody", (0, 0, 4.0), (1.4, 1.4, 6.4))


def prop_YukimiToro(P):
    S = "StoneLantern"
    # three curved legs: two at the front corners, one at the back
    for k, ang in enumerate((R(90), R(210), R(330))):
        d = V((math.cos(ang), math.sin(ang), 0))
        pts = []
        for i in range(7):
            t = i / 6
            r = 0.55 + 0.8 * math.sin(t * math.pi / 2) ** 1.3
            z = 1.42 * (1 - t) ** 1.15 + 0.12 * t
            pts.append(d * r + V((0, 0, z)))
        radii = [0.2 - 0.05 * math.sin(math.pi * i / 6) for i in range(7)]
        tube(P + "Leg%d" % k, pts, radii, S, sides=6, smooth=50)
        # foot pad
        rev(P + "Foot%d" % k, [(0.26, 0.0), (0.26, 0.1), (0.2, 0.16)], "StoneMoss", segs=6,
            loc=(d.x * 1.35, d.y * 1.35, 0), smooth=None)
    rev(P + "Platform", [(0.62, 1.3), (0.95, 1.42), (0.95, 1.58), (0.82, 1.64)], S, poly=6, smooth=None)
    zc = _hex_firebox(P, 0.66, 1.64, 2.36, post=0.16, moon=False)
    _hex_roof(P, 0.7, 2.0, 2.32, 2.5, 0.24, 3.05, 0.32, 0.16, bulge=1.25)
    rev(P + "Hoju", [(0.32, 3.03), (0.38, 3.14), (0.26, 3.22), (0.36, 3.34), (0.3, 3.46), (0.1, 3.56), (0, 3.6)],
        S, segs=8, cap0=True, smooth=50)
    kit.marker(P + "Light", (0, 0, zc), "light", color="#FFB24A", preview_power=30, range=10, brightness=0.9)
    col("YukimiBody", (0, 0, 1.25), (2.4, 2.4, 2.5))


# ---------------------------------------------------------------------------
# Barrels, crates, bench
# ---------------------------------------------------------------------------

def _oke(P, r0, r1, h, loc=(0, 0, 0), hoops=(0.18, 0.78), lid=True, water=False, segs=16, wood="WoodWarm"):
    x, y, zb = loc
    def rr(z):
        return r0 + (r1 - r0) * z / h
    rim = 0.07
    top = (h - 0.12) if lid else (h - 0.3)
    rev(P + "Staves", [(rr(0) - 0.04, 0.0), (rr(0.04), 0.04), (rr(h), h), (rr(h) - rim, h), (rr(h) - rim, top)],
        wood, segs=segs, loc=(x, y, zb), cap0=True, cap1=True, smooth=None)
    for k, f in enumerate(hoops):
        za, zz = h * f - 0.07, h * f + 0.07
        rev(P + "Hoop%d" % k, [(rr(za) + 0.002, za - 0.002), (rr(za) + 0.035, za + 0.01), (rr(zz) + 0.035, zz - 0.01),
                               (rr(zz) + 0.002, zz + 0.002)],
            "IronBlack", segs=segs, loc=(x, y, zb), cap0=False, cap1=False, smooth=None)
    if lid:
        lr = rr(h) - rim - 0.02
        kit.cyl(P + "Lid", lr, 0.06, (x, y, zb + top + 0.03), "WoodDark", verts=segs)
        kit.box(P + "LidHandle", (lr * 1.3, 0.14, 0.1), (x, y, zb + top + 0.11), "WoodDark", bevel=0.02)
    if water:
        kit.cyl(P + "Water", rr(top) - rim + 0.01, 0.04, (x, y, zb + top + 0.02), "Water", verts=segs)


def prop_Barrel(P):
    _oke(P, 0.72, 0.8, 1.8, hoops=(0.16, 0.8))
    col("Barrel", (0, 0, 0.9), (1.6, 1.6, 1.8))


def prop_KomodaruStack(P):
    segs = 8
    r, h = 1.0, 2.2
    rows = [(-2.0, 0.0, 0.0), (0.0, 0.0, 0.0), (2.0, 0.0, 0.0), (-1.0, 0.0, h), (1.0, 0.0, h), (0.0, 0.0, 2 * h)]
    for i, (x, y, z) in enumerate(rows):
        rot = (i * 0.37) % (math.pi / 4)
        Pi = P + "B%d" % i
        prof = [(r * 0.93, 0.0), (r, 0.18), (r, h - 0.18), (r * 0.93, h)]
        rev(Pi + "Straw", prof, "BambooDry", segs=segs, phase=math.pi / 8, loc=(x, y, z), cap0=False, cap1=True,
            smooth=50)
        # rope bands
        for k, zz in enumerate((0.38, h - 0.38)):
            rev(Pi + "Band%d" % k, [(r + 0.035, zz - 0.07), (r + 0.035, zz + 0.07)], "Rope", segs=segs,
                phase=math.pi / 8, loc=(x, y, z), cap0=False, cap1=False, smooth=50)
        # painted label on the front (-Y): curved panel following the octagon face
        a0, a1 = R(-90 - 22.5 * 0.85), R(-90 + 22.5 * 0.85)
        ap = r * math.cos(math.pi / 8)
        secs = []
        for zz in (0.62, h - 0.62):
            secs.append([V((x + (ap + 0.025) * math.tan(a - R(-90)) , y - (ap + 0.025), z + zz)) for a in (a0, a1)])
        # simple quad with thickness
        p = secs
        loft(Pi + "Label", [[p[0][0], p[0][1], p[0][1] + V((0, 0.02, 0)), p[0][0] + V((0, 0.02, 0))],
                            [p[1][0], p[1][1], p[1][1] + V((0, 0.02, 0)), p[1][0] + V((0, 0.02, 0))]],
             "NorenPrint", cap=True)
    col("Komodaru", (0, 0, 3.3), (6.1, 2.0, 6.6))


def _crate(P, size, loc, rot):
    sx, sy, sz = size
    x, y, z = loc
    objs = [kit.box(P + "Core", (sx - 0.1, sy - 0.1, sz - 0.04), (0, 0, sz / 2), "WoodLight", bevel=0.03)]
    t = 0.14
    for ix in (-1, 1):
        for iy in (-1, 1):
            objs.append(kit.box(P + "Post", (t, t, sz), (ix * (sx / 2 - t / 2), iy * (sy / 2 - t / 2), sz / 2),
                                "WoodWarm", bevel=0))
    for zz in (0.12, sz - 0.12):
        objs.append(kit.box(P + "BandF", (sx - 2 * t, 0.06, 0.2), (0, -sy / 2 + 0.03 - 0.01, zz), "WoodWarm", bevel=0))
        objs.append(kit.box(P + "BandB", (sx - 2 * t, 0.06, 0.2), (0, sy / 2 - 0.03 + 0.01, zz), "WoodWarm", bevel=0))
    for o in objs:
        _xform_obj(o, Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, "Z"))


def prop_CrateStack(P):
    _crate(P + "C1", (2.4, 1.8, 1.6), (-0.6, 0.1, 0.0), R(0))
    _crate(P + "C2", (2.0, 1.6, 1.4), (-0.5, 0.15, 1.6), R(9))
    _crate(P + "C3", (1.7, 1.6, 1.5), (1.65, 0.2, 0.0), R(-6))
    # tawara straw bag leaning at the front right, lying on the ground
    L, rb = 1.7, 0.5
    prof = [(0.2, -L / 2), (0.42, -L / 2 + 0.06), (rb, -L / 2 + 0.25), (rb, L / 2 - 0.25), (0.42, L / 2 - 0.06),
            (0.2, L / 2)]
    bag = rev(P + "Bag", prof, "BambooDry", segs=10, smooth=55)
    bands = []
    for k, zz in enumerate((-L / 2 + 0.3, 0.0, L / 2 - 0.3)):
        bands.append(rev(P + "BagBand%d" % k, [(rb + 0.03, zz - 0.06), (rb + 0.03, zz + 0.06)], "Rope", segs=10,
                         cap0=False, cap1=False, smooth=55))
    m = Matrix.Translation((1.1, -1.45, rb + 0.03)) @ Matrix.Rotation(R(14), 4, "Z") @ Matrix.Rotation(R(90), 4, "Y")
    for o in [bag] + bands:
        _xform_obj(o, m)
    col("CratesLow", (0.4, 0.15, 0.8), (4.4, 1.9, 1.6))
    col("CrateTop", (-0.5, 0.15, 2.3), (2.1, 1.7, 1.4))


def prop_Bench(P):
    W, D, top = 5.0, 1.6, 2.0
    th = 0.16
    pw = (D - 0.08) / 3
    for k in range(3):
        y = -D / 2 + pw / 2 + k * (pw + 0.04)
        kit.box(P + "Plank%d" % k, (W, pw, th), (0, y, top - th / 2), "WoodLight", bevel=0.03)
    for ix in (-1, 1):
        for iy in (-1, 1):
            kit.box(P + "Leg", (0.22, 0.22, top - th), (ix * (W / 2 - 0.4), iy * (D / 2 - 0.2), (top - th) / 2),
                    "WoodWarm", bevel=0.02)
        kit.box(P + "Rail", (0.16, D - 0.4, 0.2), (ix * (W / 2 - 0.4), 0, top - th - 0.14), "WoodWarm", bevel=0.02)
    kit.box(P + "Stretcher", (W - 0.8, 0.14, 0.2), (0, 0, 0.5), "WoodWarm", bevel=0.02)
    # red-brown felt runner (mosen) over the right half, hanging over the front edge
    x0, x1 = 0.3, 2.1
    cz = top + 0.025
    kit.box(P + "Mosen", (x1 - x0, D + 0.04, 0.05), ((x0 + x1) / 2, 0, cz), "NorenRust", bevel=0.01)
    kit.box(P + "MosenDrop", (x1 - x0, 0.05, 0.45), ((x0 + x1) / 2, -D / 2 - 0.045, top - 0.18), "NorenRust",
            bevel=0.01)
    col("Bench", (0, 0, 1.0), (W, D, 2.0))


# ---------------------------------------------------------------------------
# Plants
# ---------------------------------------------------------------------------

def _branch(P, pts, r0, r1, sides=6):
    n = len(pts)
    return tube(P, pts, [r0 + (r1 - r0) * i / (n - 1) for i in range(n)], "BarkDark", sides=sides, cap0=False,
                smooth=55)


def _canopy(P, pads, seed, red_bias=0.5):
    rnd = random.Random(seed)
    for i, (c, r, sz) in enumerate(pads):
        hi = (c[2] - min(p[0][2] for p in pads)) / max(1e-3, max(p[0][2] for p in pads) - min(p[0][2] for p in pads))
        m = "MapleOrange" if rnd.random() < (0.25 + 0.6 * hi) * (1.4 - red_bias) else "MapleRed"
        clump(P + "Leaf%d" % i, c, r, m, scale=(1.0, rnd.uniform(0.8, 1.0), sz), seed=seed * 100 + i,
              rot=rnd.uniform(0, 6.28), smooth=68)


def _layered_canopy(P, origin, layers, seed, sy=1.0):
    """One cohesive crown from overlapping clumps in rings. layers: (z, r_min, r_max, n, size, zscale, droop_count).
    Colour: red underneath / inside, orange on the top and outer edges. Returns [(centre, layer, angle)]."""
    rnd = random.Random(seed)
    ox, oy = origin
    zs_all = [l[0] for l in layers]
    z_lo, z_hi = min(zs_all), max(zs_all)
    r_hi = max(l[2] for l in layers) or 1.0
    out = []
    i = 0
    for li, (z, r0, r1, n, size, zsc, droop) in enumerate(layers):
        off = rnd.uniform(0, 6.28)
        drooping = set(rnd.sample(range(n), droop)) if droop else set()
        for k in range(n):
            a = off + 2 * math.pi * k / n + rnd.uniform(-0.15, 0.15)
            rr = rnd.uniform(r0, r1) if n > 1 else 0.0
            c = V((ox + rr * math.cos(a), oy + rr * math.sin(a) * sy, z + rnd.uniform(-0.25, 0.25)))
            tilt = 0.0
            if k in drooping:
                c.z -= 0.55
                tilt = 0.35
            score = 0.6 * (z - z_lo) / max(z_hi - z_lo, 1e-3) + 0.4 * rr / r_hi + rnd.uniform(-0.18, 0.18)
            if tilt:
                score -= 0.15
            m = "MapleOrange" if score > 0.52 else "MapleRed"
            sz = size * rnd.uniform(0.88, 1.1)
            clump(P + "Leaf%d" % i, tuple(c), sz, m, scale=(1.0, rnd.uniform(0.85, 1.0), zsc * rnd.uniform(0.92, 1.08)),
                  seed=seed * 100 + i, rot=a, tilt=tilt, smooth=78)
            out.append((c, li, a))
            i += 1
    return out


def prop_MapleTree(P):
    """Japanese maple ~14 tall: flared S-curve trunk, two leaders, limbs running into a wide umbrella crown of
    overlapping clumps in three soft tiers (red under/inside, orange on top), a few clumps drooping at the rim."""
    rnd = random.Random(7)
    trunk = [V((0, 0, 0.12)), V((0.12, 0.0, 1.0)), V((0.42, 0.05, 2.2)), V((0.25, 0.05, 3.5)), V((-0.2, 0.1, 4.7)),
             V((-0.3, 0.1, 5.6))]
    _branch(P + "Trunk", trunk, 0.72, 0.48, sides=8)
    rev(P + "Flare", [(1.15, 0.0), (0.92, 0.2), (0.72, 0.85)], "BarkDark", segs=8, cap0=False, cap1=False,
        smooth=None)
    leaders = [[V((-0.3, 0.1, 5.4)), V((-1.6, 0.6, 7.6)), V((-1.9, 0.7, 9.6)), V((-1.0, 0.4, 11.3))],
               [V((-0.3, 0.1, 5.4)), V((1.2, -0.5, 7.8)), V((1.7, -0.6, 9.8)), V((0.9, -0.3, 11.5))]]
    for i, ld in enumerate(leaders):
        _branch(P + "Leader%d" % i, ld, 0.42, 0.16, sides=6)
    layers = [  # z, r_min, r_max, n, size, z-scale, drooping
        (9.3, 5.6, 6.3, 12, 1.95, 0.52, 5),
        (9.8, 2.4, 3.2, 7, 2.1, 0.55, 0),
        (10.8, 3.9, 4.7, 10, 1.95, 0.55, 0),
        (11.8, 1.4, 2.3, 5, 1.95, 0.55, 0),
        (12.6, 0.0, 0.0, 1, 2.1, 0.55, 0),
    ]
    cl = _layered_canopy(P, (0.0, 0.0), layers, 7)
    # limbs from the leaders into every rim clump (tips end inside the clump) + into the inner ring
    for k, (c, li, a) in enumerate(cl):
        if li not in (0, 1):
            continue
        d = V((math.cos(a), math.sin(a), 0))
        ld = leaders[0] if d.x < 0 else leaders[1]
        start = ld[1].lerp(ld[2], rnd.uniform(0.0, 0.5)) if li == 0 else ld[2].lerp(ld[3], rnd.uniform(0.0, 0.5))
        end = c - V((0, 0, 0.35)) - d * 0.4
        mid = start.lerp(end, 0.5) + V((0, 0, 0.6))
        _branch(P + "Limb%d" % k, [start, mid, end], 0.2 if li == 0 else 0.16, 0.07, sides=5)
    col("MapleTrunk", (0, 0.05, 2.8), (1.4, 1.4, 5.6))


def prop_PlanterMaple(P):
    W, D, H = 6.0, 2.0, 1.6
    t = 0.18
    # planks (two courses per side) and dark corner posts
    for zz, hh in ((0.12 + 0.36, 0.7), (0.12 + 0.36 + 0.72, 0.7)):
        kit.box(P + "PF", (W - 0.3, t, hh), (0, -D / 2 + t / 2, zz), "WoodWarm", bevel=0.03 if zz > 0.8 else 0)
        kit.box(P + "PB", (W - 0.3, t, hh), (0, D / 2 - t / 2, zz), "WoodWarm", bevel=0)
        kit.box(P + "PL", (t, D - 0.3, hh), (-W / 2 + t / 2, 0, zz), "WoodWarm", bevel=0)
        kit.box(P + "PR", (t, D - 0.3, hh), (W / 2 - t / 2, 0, zz), "WoodWarm", bevel=0)
    for ix in (-1, 1):
        for iy in (-1, 1):
            kit.box(P + "Corner", (0.3, 0.3, H), (ix * (W / 2 - 0.13), iy * (D / 2 - 0.13), H / 2), "WoodDark",
                    bevel=0.03 if iy < 0 else 0)
    kit.box(P + "Rim", (W - 0.3, 0.1, 0.08), (0, -D / 2 + 0.05 - 0.02, H - 0.08), "WoodDark", bevel=0)
    kit.box(P + "Soil", (W - 0.36, D - 0.36, 0.2), (0, 0, H - 0.22), "Gravel", bevel=0.0)
    for i, (x, y, r) in enumerate(((-2.2, -0.15, 0.66), (-1.2, 0.3, 0.6), (1.3, -0.2, 0.62), (2.25, 0.25, 0.58))):
        clump(P + "Moss%d" % i, (x, y, H - 0.14), r, "Moss", scale=(1.25, 0.85, 0.5), seed=50 + i, subdiv=0,
              smooth=70)
    # twisting trunk (gentle S) splitting into limbs that run into the crown
    tr = [V((0.3, 0.1, H - 0.15)), V((0.55, 0.0, 2.3)), V((0.2, -0.05, 3.0)), V((-0.15, 0.05, 3.7)),
          V((0.0, 0.05, 4.6))]
    _branch(P + "Trunk", tr, 0.22, 0.08, sides=6)
    rev(P + "Flare", [(0.38, H - 0.14), (0.22, H + 0.12)], "BarkDark", segs=6, loc=(0.3, 0.1, 0), cap0=False,
        cap1=False, smooth=None)
    layers = [(4.0, 1.0, 2.3, 7, 1.08, 0.62, 2), (4.95, 0.6, 1.3, 4, 1.05, 0.64, 0), (5.75, 0.0, 0.0, 1, 1.0, 0.62, 0)]
    cl = _layered_canopy(P, (0.1, 0.0), layers, 11, sy=0.42)
    for k, (c, li, a) in enumerate(cl):
        if li != 0 or abs(c.x - 0.1) < 0.8:
            continue
        start = tr[2] if c.x > 0 else tr[3]
        end = c - V((0, 0, 0.25))
        _branch(P + "Limb%d" % k, [start, start.lerp(end, 0.5) + V((0, 0, 0.3)), end], 0.1, 0.045, sides=5)
    col("Planter", (0, 0, H / 2), (W, D, H))


def _leaf(bm, base, d, L, w, droop=0.25):
    """Narrow lance leaf (6 tris): closed, slightly ridged, tip bent down."""
    d = V(d).normalized()
    up = V((0, 0, 1))
    s = d.cross(up)
    if s.length < 1e-4:
        s = V((1, 0, 0))
    s.normalize()
    n = s.cross(d).normalized()
    if n.z < 0:
        n = -n
    base = V(base)
    mid = base + d * L * 0.42 + V((0, 0, -L * droop * 0.2))
    tip = base + d * L + V((0, 0, -L * droop))
    vb = bm.verts.new(base)
    vt = bm.verts.new(tip)
    vl = bm.verts.new(mid + s * w * 0.5)
    vr = bm.verts.new(mid - s * w * 0.5)
    vu = bm.verts.new(mid + n * w * 0.16)
    vd = bm.verts.new(mid - n * w * 0.05)
    bm.verts.remove(vd)
    for f in ((vb, vl, vu), (vl, vt, vu), (vt, vr, vu), (vr, vb, vu), (vb, vr, vl), (vl, vr, vt)):
        bm.faces.new(f)


def prop_BambooClump(P):
    """10 culms (16-24 tall) leaning out of one root mound; node rings; side twigs on the upper 40 % carrying fans
    of narrow drooping lance leaves in two greens (PineGreen + BambooLeaf), plus a crown tuft per culm."""
    rnd = random.Random(23)
    n = 9
    bases = [(0.0, 0.0)]
    for i in range(1, n):
        a = 2 * math.pi * i / (n - 1) + rnd.uniform(-0.25, 0.25)
        rr = rnd.uniform(0.7, 1.5)
        bases.append((rr * math.cos(a), rr * math.sin(a)))
    leaves = {"PineGreen": bmesh.new(), "BambooLeaf": bmesh.new()}
    for i, (x, y) in enumerate(bases):
        h = 24.0 if i == 0 else rnd.uniform(16, 22.5)
        r = rnd.uniform(0.22, 0.3)
        out = V((x, y, 0)).normalized() if i else V((0.3, -0.2, 0)).normalized()
        lean = 1.0 if i == 0 else rnd.uniform(3.0, 5.5)
        def at(t, x=x, y=y, out=out, lean=lean, h=h):
            return V((x, y, 0)) + out * lean * t ** 1.7 + V((0, 0, h * t))
        pts, radii = [at(0)], [r * 1.05]
        for t in (0.25, 0.45, 0.62, 0.78):
            rk = r * (1 - 0.3 * t)
            pts += [at(t), at(t + 0.012)]
            radii += [rk * 1.2, rk]
        pts.append(at(1.0))
        radii.append(r * 0.45)
        tube(P + "Culm%d" % i, pts, radii, "Bamboo", sides=5, cap0=False, smooth=75)
        ang0 = math.atan2(out.y, out.x)
        for k, t in enumerate((0.56, 0.68, 0.79, 0.9)):
            side = (1 if (k + i) % 2 else -1) * rnd.uniform(0.6, 1.4)
            a = ang0 + side
            b = V((math.cos(a), math.sin(a), 0.35)).normalized()
            p0 = at(t + 0.013)
            tl = rnd.uniform(0.9, 1.4)
            p1 = p0 + b * tl
            tube(P + "Twig%d_%d" % (i, k), [p0, p1], 0.05, "Bamboo", sides=3, cap0=False, cap1=False, smooth=None)
            for j, off in enumerate((-62, -30, 0, 30, 62)):
                aa = a + R(off + rnd.uniform(-10, 10))
                pitch = R(rnd.uniform(15, 40))
                d = V((math.cos(aa) * math.cos(pitch), math.sin(aa) * math.cos(pitch), -math.sin(pitch)))
                m = "BambooLeaf" if (j + k + i) % 3 else "PineGreen"
                _leaf(leaves[m], p1, d, rnd.uniform(2.4, 3.1), rnd.uniform(0.38, 0.46), droop=0.24)
        top = at(1.0)
        for j in range(4):
            aa = ang0 + 2 * math.pi * j / 4 + rnd.uniform(-0.3, 0.3)
            pitch = R(rnd.uniform(-25, 20))
            d = V((math.cos(aa) * math.cos(pitch), math.sin(aa) * math.cos(pitch), -math.sin(pitch)))
            _leaf(leaves["BambooLeaf" if j % 2 else "PineGreen"], top - V((0, 0, 0.1)), d, rnd.uniform(2.0, 2.6),
                  0.36, droop=0.3)
    for m, bm in leaves.items():
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        _fin(P + "Leaves" + m, bm, m, smooth=None)
    rev(P + "Mound", [(2.0, 0.0), (1.5, 0.24), (0.7, 0.34), (0.0, 0.36)], "Moss", segs=10, cap0=False, smooth=40)
    col("BambooClump", (0, 0, 4.0), (2.6, 2.6, 8.0))


def prop_PottedBonsai(P):
    # low stand
    kit.box(P + "StandTop", (1.8, 1.2, 0.14), (0, 0, 0.93), "WoodDark", bevel=0.03)
    for ix in (-1, 1):
        for iy in (-1, 1):
            kit.box(P + "StandLeg", (0.14, 0.14, 0.86), (ix * 0.75, iy * 0.45, 0.43), "WoodDark", bevel=0)
        kit.box(P + "StandRail", (0.1, 0.9, 0.1), (ix * 0.75, 0, 0.25), "WoodDark", bevel=0)
    # glazed rectangular pot (tapered), feet
    z0, z1 = 1.04, 1.44
    def rect(hx, hy, z):
        return [V((-hx, -hy, z)), V((hx, -hy, z)), V((hx, hy, z)), V((-hx, hy, z))]
    loft(P + "Pot", [rect(0.55, 0.36, z0), rect(0.68, 0.46, z1), rect(0.68, 0.46, z1 + 0.06),
                     rect(0.6, 0.38, z1 + 0.06), rect(0.6, 0.38, z1 - 0.04)], "RoofTileDark", cap=True)
    kit.box(P + "Soil", (1.18, 0.74, 0.06), (0, 0, z1 - 0.02), "Gravel", bevel=0)
    clump(P + "Moss", (0.25, 0.05, z1 + 0.02), 0.35, "Moss", scale=(1.4, 1.0, 0.3), subdiv=0, seed=5)
    # S-curved trunk and cloud-pruned pine pads
    tr = [V((-0.15, 0.0, z1 - 0.02)), V((0.15, 0.0, 1.85)), V((-0.2, 0.05, 2.25)), V((0.1, 0.0, 2.6)),
          V((0.0, 0.0, 2.9))]
    _branch(P + "Trunk", tr, 0.12, 0.05, sides=6)
    _branch(P + "BrL", [V((0.0, 0.0, 2.05)), V((-0.5, -0.05, 2.15)), V((-0.85, 0.0, 2.1))], 0.05, 0.03, sides=4)
    _branch(P + "BrR", [V((-0.1, 0.0, 2.4)), V((0.4, 0.05, 2.5)), V((0.75, 0.0, 2.55))], 0.05, 0.03, sides=4)
    for i, (c, r) in enumerate((((-0.78, 0.0, 2.22), 0.45), ((0.72, 0.0, 2.62), 0.45), ((0.0, 0.0, 2.98), 0.52),
                                ((-0.42, 0.05, 2.27), 0.34))):
        clump(P + "Pad%d" % i, c, r, "PineGreen", scale=(1.3, 1.0, 0.5), seed=80 + i, smooth=40)
    col("BonsaiStand", (0, 0, 0.72), (1.8, 1.2, 1.44))


# ---------------------------------------------------------------------------
# Banners, signs
# ---------------------------------------------------------------------------

def prop_Nobori(P):
    H = 10.0
    cw, ch = 2.0, 6.0
    # stone weight + bamboo pole + top arm
    rev(P + "Stone", [(0.6, 0.0), (0.6, 0.38), (0.5, 0.5), (0.2, 0.55)], "StoneFound", poly=8, phase=R(22.5),
        smooth=None)
    rev(P + "Pole", [(0.1, 0.45), (0.1, H - 0.05), (0.07, H)], "Bamboo", segs=8, cap0=False, smooth=50,
        sharp_rings=())
    for zz in (2.5, 5.0, 7.5):
        rev(P + "Node", [(0.1, zz - 0.04), (0.12, zz), (0.1, zz + 0.04)], "Bamboo", segs=8, cap0=False, cap1=False,
            smooth=50)
    arm_z = H - 0.25
    kit.cyl(P + "Arm", 0.06, cw + 0.25, (0.1 + (cw + 0.25) / 2, 0, arm_z), "Bamboo", rot=(0, math.pi / 2, 0), verts=6)
    x0 = 0.14
    zt, zbm = arm_z - 0.08, arm_z - 0.08 - ch
    nx, nz = 5, 6
    def wave(x):
        return 0.12 * math.sin(math.pi * (x - x0) / cw)
    # cloth sheet (thickness 0.05)
    bm = bmesh.new()
    th = 0.025
    grid = {}
    for s in (-1, 1):
        for i in range(nx + 1):
            for j in range(nz + 1):
                x = x0 + cw * i / nx
                z = zbm + ch * j / nz
                grid[(s, i, j)] = bm.verts.new((x, wave(x) + s * th, z))
    for s in (-1, 1):
        for i in range(nx):
            for j in range(nz):
                q = [grid[(s, i, j)], grid[(s, i + 1, j)], grid[(s, i + 1, j + 1)], grid[(s, i, j + 1)]]
                bm.faces.new(q if s < 0 else list(reversed(q)))
    border = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(nz)] + [(i, nz) for i in range(nx, 0, -1)] + \
             [(0, j) for j in range(nz, 0, -1)]
    for k in range(len(border)):
        a, b = border[k], border[(k + 1) % len(border)]
        bm.faces.new((grid[(-1, a[0], a[1])], grid[(-1, b[0], b[1])], grid[(1, b[0], b[1])], grid[(1, a[0], a[1])]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _fin(P + "Cloth", bm, "NorenIndigo", smooth=50)
    # print border strips + crest on both faces (0.025 off the cloth)
    def strip(name, xa, xb, za, zb, side, nseg=4):
        off = side * (th + 0.025)
        secs = []
        for i in range(nseg + 1):
            x = xa + (xb - xa) * i / nseg
            y = wave(x) + off
            secs.append([V((x, y, za)), V((x, y + side * 0.012, za)), V((x, y + side * 0.012, zb)), V((x, y, zb))])
        return loft(name, secs, "NorenPrint", cap=True)
    bw = 0.16
    for side in (-1, 1):
        strip(P + "BTop%d" % side, x0, x0 + cw, zt - bw, zt, side)
        strip(P + "BBot%d" % side, x0, x0 + cw, zbm, zbm + bw * 2.2, side)
        strip(P + "BL%d" % side, x0, x0 + bw, zbm, zt, side, nseg=1)
        strip(P + "BR%d" % side, x0 + cw - bw, x0 + cw, zbm, zt, side, nseg=1)
        # crest: ring + centre disc (geometry following the cloth wave)
        cx, cz = x0 + cw / 2, zt - 1.35
        bmc = bmesh.new()
        ro, ri, nseg = 0.62, 0.48, 16
        outer, inner = [], []
        for k in range(nseg):
            a = 2 * math.pi * k / nseg
            for rr, lst in ((ro, outer), (ri, inner)):
                x = cx + rr * math.cos(a)
                lst.append(bmc.verts.new((x, wave(x) + side * (th + 0.03), cz + rr * math.sin(a))))
        for k in range(nseg):
            j = (k + 1) % nseg
            f = bmc.faces.new((outer[k], outer[j], inner[j], inner[k]))
        dsk = []
        for k in range(6):
            a = 2 * math.pi * k / 6 + math.pi / 2
            x = cx + 0.26 * math.cos(a)
            dsk.append(bmc.verts.new((x, wave(x) + side * (th + 0.03), cz + 0.26 * math.sin(a))))
        bmc.faces.new(dsk)
        for f in bmc.faces:
            if (f.normal.y > 0) != (side > 0):
                f.normal_flip()
        bmesh.ops.solidify(bmc, geom=list(bmc.faces), thickness=0.012)
        bmesh.ops.recalc_face_normals(bmc, faces=bmc.faces)
        _fin(P + "Crest%d" % side, bmc, "NorenPrint")
    # ties binding the cloth to the pole
    for zz in (zbm + 0.6, zbm + 2.4, zbm + 4.2, zt - 0.3):
        rev(P + "Tie", [(0.13, zz - 0.06), (0.13, zz + 0.06)], "NorenPrint", segs=6, cap0=False, cap1=False,
            smooth=50)
    col("NoboriPole", (0, 0, H / 2), (0.6, 0.6, H))


def prop_Kanban(P):
    """Projecting shop sign. Origin = wall attachment point of the upper bracket (wall surface at y = 0, wall
    behind at +y). The board hangs in the YZ plane (faces +X / -X, toward people walking the lane)."""
    I = "IronBlack"
    L = 3.4
    kit.box(P + "WallPlate", (0.3, 0.06, 0.5), (0, -0.03, -0.1), I, bevel=0.01)
    kit.box(P + "ArmTop", (0.1, L, 0.1), (0, -L / 2, 0), I, bevel=0.015)
    kit.box(P + "WallPlate2", (0.3, 0.06, 0.4), (0, -0.03, -1.55), I, bevel=0.01)
    tube(P + "Brace", [(0, -0.05, -1.55), (0, -0.9, -0.95), (0, -1.8, -0.35), (0, -2.5, -0.05)], 0.045, I, sides=4,
         smooth=None)
    kit.cyl(P + "Finial", 0.08, 0.12, (0, -L - 0.02, 0), I, rot=(math.pi / 2, 0, 0), verts=6)
    # scroll curl under the arm
    curl = [V((0, -L + 0.1 - 0.25 + 0.25 * math.cos(a), -0.1 - 0.25 * (1 + math.sin(a)) * 0.5))
            for a in [math.pi / 2 + k * math.pi / 4 for k in range(7)]]
    tube(P + "Curl", curl, 0.03, I, sides=4, smooth=None)
    # rings + board
    bw, bh, bt = 2.5, 6.0, 0.22
    y0, y1 = -0.55 - bw, -0.55
    ztop = -0.55
    for yy in (y0 + 0.35, y1 - 0.35):
        tube(P + "Ring", [(0, yy, -0.05), (0, yy, ztop + 0.04)], 0.035, I, sides=4, smooth=None)
        kit.box(P + "Clip", (bt + 0.06, 0.16, 0.14), (0, yy, ztop - 0.05), I, bevel=0.01)
    kit.box(P + "Board", (bt, bw, bh), (0, (y0 + y1) / 2, ztop - bh / 2), "WoodWarm", bevel=0.04)
    fr = 0.16
    for s in (-1, 1):
        xf = s * (bt / 2 + 0.03)
        kit.box(P + "FrT", (0.06, bw, fr), (xf, (y0 + y1) / 2, ztop - fr / 2), "WoodDark", bevel=0)
        kit.box(P + "FrB", (0.06, bw, fr), (xf, (y0 + y1) / 2, ztop - bh + fr / 2), "WoodDark", bevel=0)
        kit.box(P + "FrL", (0.06, fr, bh - 2 * fr), (xf, y0 + fr / 2, ztop - bh / 2), "WoodDark", bevel=0)
        kit.box(P + "FrR", (0.06, fr, bh - 2 * fr), (xf, y1 - fr / 2, ztop - bh / 2), "WoodDark", bevel=0)
    # small top cap (roof board) over the sign
    kit.box(P + "Cap", (bt + 0.4, bw + 0.3, 0.12), (0, (y0 + y1) / 2, ztop + 0.06), "WoodDark", bevel=0.03)


# ---------------------------------------------------------------------------
# Well, rain barrel, shrine
# ---------------------------------------------------------------------------

def prop_Well(P):
    S = "StoneFound"
    rev(P + "Course1", [(2.12, 0.0), (2.12, 1.14), (2.04, 1.22), (1.55, 1.22)], S, poly=10, phase=0, cap0=False,
        cap1=False, smooth=None)
    rev(P + "Course2", [(1.52, 1.2), (1.52, 2.24), (1.6, 2.32), (2.0, 2.32), (2.08, 2.24), (2.08, 1.2)], S, poly=10,
        phase=R(18), cap0=False, cap1=False, smooth=None)
    kit.cyl(P + "Water", 1.56, 0.04, (0, 0, 1.6), "Water", verts=12)
    W = "WoodDark"
    for s in (-1, 1):
        kit.box(P + "Post", (0.36, 0.36, 6.3), (s * 2.5, 0, 3.15), W, bevel=0.04)
        kit.box(P + "PostFoot", (0.6, 0.6, 0.3), (s * 2.5, 0, 0.15), "StoneFound", bevel=0.05)
        kit.box(P + "Strut", (0.2, 0.2, 0.7), (s * 1.4, 0, 6.6 + 0.35 - 0.05), W, bevel=0.02)
    kit.box(P + "Beam", (6.2, 0.4, 0.36), (0, 0, 6.12), W, bevel=0.04)
    # small gable roof, ridge along x
    pitch = R(28)
    run = 1.8
    for s in (-1, 1):
        rb = kit.box(P + "RoofBoard", (6.8, run / math.cos(pitch) + 0.15, 0.14), (0, 0, 0), "RoofTile", bevel=0.03)
        m = (Matrix.Translation((0, s * run / 2, 7.35 - (run / 2) * math.tan(pitch)))
             @ Matrix.Rotation(-s * pitch, 4, "X"))
        _xform_obj(rb, m)
    kit.box(P + "Ridge", (7.0, 0.32, 0.22), (0, 0, 7.45), "RoofRidge", bevel=0.05)
    kit.box(P + "Purlin", (6.4, 0.24, 0.24), (0, 0, 7.22), W, bevel=0.02)
    # pulley under the beam
    I = "IronBlack"
    kit.box(P + "Bracket", (0.12, 0.3, 0.5), (0, 0, 5.72), I, bevel=0.01)
    kit.cyl(P + "Wheel", 0.36, 0.16, (0, 0, 5.4), "WoodWarm", rot=(math.pi / 2, 0, 0), verts=12)
    kit.cyl(P + "Axle", 0.07, 0.34, (0, 0, 5.4), I, rot=(math.pi / 2, 0, 0), verts=6)
    tube(P + "RopeA", [(-0.36, 0, 5.4), (-0.36, 0, 1.55)], 0.045, "Rope", sides=5, smooth=60)
    tube(P + "RopeB", [(0.36, 0, 5.4), (0.36, 0, 3.75)], 0.045, "Rope", sides=5, smooth=60)
    # hanging bucket
    bx, bz = 0.36, 2.6
    _oke(P + "Bucket", 0.3, 0.36, 0.72, loc=(bx, 0, bz), hoops=(0.25, 0.78), lid=False, segs=10)
    arc = [V((bx + 0.36 * math.cos(a), 0, bz + 0.68 + 0.36 * math.sin(a) * 1.25)) for a in
           [k * math.pi / 6 for k in range(7)]]
    tube(P + "Bail", arc, 0.03, I, sides=4, cap0=True, smooth=60)
    col("WellCurb", (0, 0, 1.16), (4.2, 4.2, 2.32))
    col("WellPostL", (-2.5, 0, 3.15), (0.4, 0.4, 6.3))
    col("WellPostR", (2.5, 0, 3.15), (0.4, 0.4, 6.3))


def prop_RainBarrel(P):
    h = 2.6
    _oke(P, 0.92, 1.02, h, hoops=(0.15, 0.82), lid=False, water=True, segs=12)
    top = h + 0.2 + 8.0  # chain top = gutter outlet (hisashi underside z 11)
    I = "Copper"
    # gutter outlet cup / bracket at the top
    rev(P + "Outlet", [(0.16, top - 0.35), (0.22, top - 0.05), (0.22, top)], I, segs=8, cap0=True, cap1=True,
        smooth=None)
    kit.box(P + "Bracket", (0.08, 0.6, 0.08), (0, 0.3, top + 0.04), "IronBlack", bevel=0)
    tube(P + "Wire", [(0, 0, top - 0.3), (0, 0, h - 0.2)], 0.025, I, sides=4, cap0=False, smooth=None)
    z = top - 0.42
    k = 0
    while z - 0.3 > h + 0.15:
        rev(P + "Cup%d" % k, [(0.06, z - 0.3), (0.17, z - 0.17), (0.2, z)], I, segs=6, cap0=True,
            cap1=True, smooth=None)
        z -= 0.5
        k += 1
    col("RainBarrel", (0, 0, h / 2), (2.0, 2.0, h))


def prop_Hokora(P):
    S = "StoneFound"
    kit.box(P + "Plinth1", (2.8, 2.6, 0.6), (0, 0.1, 0.3), S, bevel=0.06)
    kit.box(P + "Plinth2", (2.2, 1.7, 0.6), (0, 0.35, 0.9), S, bevel=0.06)
    # shrine box
    W, D = 1.5, 1.2
    zb = 1.2
    kit.box(P + "Sill", (W + 0.2, D + 0.2, 0.14), (0, 0.4, zb + 0.07), "WoodDark", bevel=0)
    kit.box(P + "Body", (W, D, 1.2), (0, 0.4, zb + 0.14 + 0.6), "WoodWarm", bevel=0.03)
    for s in (-1, 1):
        kit.box(P + "Pillar", (0.14, 0.14, 1.26), (s * (W / 2 + 0.01), 0.4 - D / 2 - 0.01, zb + 0.14 + 0.63),
                "WoodDark", bevel=0)
    # lattice doors (frame + paper) on the front face
    fy = 0.4 - D / 2 - 0.03
    kit.box(P + "DoorPaper", (1.04, 0.03, 0.9), (0, fy + 0.005, zb + 0.14 + 0.55), "PaperShoji", bevel=0)
    for x in (-0.52, 0.0, 0.52):
        kit.box(P + "DoorV", (0.06, 0.05, 0.96), (x, fy - 0.02, zb + 0.14 + 0.55), "WoodDark", bevel=0)
    for z in (0.07, 0.4, 0.7, 1.03):
        kit.box(P + "DoorH", (1.1, 0.05, 0.05), (0, fy - 0.02, zb + 0.14 + z), "WoodDark", bevel=0)
    # gable roof (ridge along x), eaves over the front
    pitch = R(30)
    run = 1.25
    ztop = 3.35
    for s in (-1, 1):
        rb = kit.box(P + "Roof", (W + 0.9, run / math.cos(pitch) + 0.2, 0.12), (0, 0, 0), "RoofTile", bevel=0.03)
        _xform_obj(rb, Matrix.Translation((0, 0.4 + s * run / 2, ztop - (run / 2) * math.tan(pitch)))
                   @ Matrix.Rotation(-s * pitch, 4, "X"))
    kit.box(P + "Ridge", (W + 1.0, 0.24, 0.18), (0, 0.4, ztop + 0.06), "RoofRidge", bevel=0.04)
    # gable infill (triangle) on both sides
    for s in (-1, 1):
        tri = [(0.4 - run + 0.1, zb + 1.54), (0.4 + run - 0.1, zb + 1.54), (0.4, ztop - 0.06)]
        g = poly_tri = kit.poly_prism(P + "Gable", [(y, z) for y, z in tri], 0, 0.1, "WoodDark", plane="XZ")
        # poly_prism XZ uses (x, z); rebuild in the YZ plane
        g.data.transform(Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))
        g.data.transform(Matrix.Translation((s * (W / 2) - 0.05, 0, 0)))
    for x in (-0.5, 0.5):
        kit.cyl(P + "Katsuogi", 0.09, 0.6, (x, 0.4, ztop + 0.22), "WoodDark", rot=(math.pi / 2, 0, 0), verts=6)
    # small shimenawa + shide across the front
    rope = parabola((-0.8, 0.4 - D / 2 - 0.1, zb + 1.42), (0.8, 0.4 - D / 2 - 0.1, zb + 1.42), 0.12, 8)
    tube(P + "Shimenawa", rope, 0.05, "Rope", sides=5, smooth=60)
    for x in (-0.35, 0.35):
        _shide(P + "Shide", x, 0.4 - D / 2 - 0.1, zb + 1.33, scale=0.35)
    # offerings on the lower step: two vases with sakaki, a dish with a rice ball
    for s in (-1, 1):
        rev(P + "Vase", [(0.08, 0.0), (0.13, 0.12), (0.06, 0.36), (0.08, 0.44)], "Ink", segs=6,
            loc=(s * 0.85, -0.7, 0.6), cap1=False, smooth=50)
        clump(P + "Sakaki", (s * 0.85, -0.7, 1.2), 0.24, "PineGreen", scale=(0.9, 0.9, 1.2), subdiv=0, seed=90 + s)
        tube(P + "Stem", [(s * 0.85, -0.7, 0.95), (s * 0.85, -0.7, 1.1)], 0.02, "PineGreen", sides=3)
    rev(P + "Dish", [(0.1, 0.6), (0.24, 0.66), (0.26, 0.68)], "Plaster", segs=8, smooth=50)
    kit.sphere(P + "Rice", 0.13, (0, -0.6, 0.76), "Plaster", scale=(1, 1, 0.8), segs=6, rings=4)
    o = bpy.data.objects[P + "Dish"]
    o.data.transform(Matrix.Translation((0, -0.6, 0)))
    col("HokoraPlinth", (0, 0.1, 0.6), (2.8, 2.6, 1.2))
    col("HokoraShrine", (0, 0.4, 2.0), (1.7, 1.4, 1.6))


def _shide(name, x, y, z_top, scale=1.0, w=0.32, h=0.42, s=0.16, steps=4):
    """Zigzag paper streamer hanging from (x, y, z_top), flat in the XZ plane (0.03 thick)."""
    w, h, s = w * scale, h * scale, s * scale
    right, left = [(w, 0.0)], []
    for i in range(steps):
        o = s if i % 2 else 0.0
        right += [(o + w, -h * i), (o + w, -h * (i + 1))]
    last = s if (steps - 1) % 2 else 0.0
    pts = [(0.0, 0.0)] + right[1:] + [(last, -h * steps)]
    for i in range(steps - 1, -1, -1):
        o = s if i % 2 else 0.0
        left += [(o, -h * (i + 1)), (o, -h * i)]
    pts += left[1:]
    clean = []
    for p in pts:
        if not clean or (abs(clean[-1][0] - p[0]) > 1e-6 or abs(clean[-1][1] - p[1]) > 1e-6):
            clean.append(p)
    while len(clean) > 1 and abs(clean[0][0] - clean[-1][0]) < 1e-6 and abs(clean[0][1] - clean[-1][1]) < 1e-6:
        clean.pop()
    # drop collinear points
    out = []
    n = len(clean)
    for i in range(n):
        a, b, c = clean[i - 1], clean[i], clean[(i + 1) % n]
        if abs((b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])) > 1e-9:
            out.append(b)
    pts2 = [(x - w * 0.5 + px, z_top + pz) for px, pz in out]
    return kit.poly_prism(name, pts2, y - 0.015, y + 0.015, "RopeShide", plane="XZ")


# ---------------------------------------------------------------------------
# Torii
# ---------------------------------------------------------------------------

def prop_Torii(P):
    V_ = "Vermilion"
    X = 9.0          # pillar centre
    L = 13.2         # kasagi half length
    zs = 17.0        # shimaki bottom at the centre
    def lift(x):
        ax = abs(x)
        return 0.22 * (ax / L) ** 2 + 0.7 * max(0.0, (ax - 8.0) / (L - 8.0)) ** 2.2
    # stone footings + black kamaki sleeves + pillars (slight taper) + daiwa rings at the top
    for s in (-1, 1):
        x = s * X
        rev(P + "Footing", [(1.3, 0.0), (1.3, 0.38), (1.08, 0.58)], "StoneFound", poly=8, phase=R(22.5),
            loc=(x, 0, 0), smooth=None)
        rev(P + "Kamaki", [(0.9, 0.56), (0.9, 0.7), (0.82, 0.8), (0.8, 2.3), (0.86, 2.36), (0.86, 2.46),
                           (0.73, 2.5)], "Ink", segs=16, loc=(x, 0, 0), cap0=False, cap1=True, smooth=40)
        ztop = zs + lift(X) - 0.55
        rev(P + "Pillar", [(0.72, 2.45), (0.64, ztop)], V_, segs=16, loc=(x, 0, 0), cap0=False, cap1=False, smooth=40)
        rev(P + "Daiwa", [(0.64, ztop - 0.02), (0.8, ztop + 0.08), (0.8, ztop + 0.5), (0.66, ztop + 0.56)], V_,
            segs=16, loc=(x, 0, 0), cap0=False, cap1=True, smooth=40)
    # beams lofted along x with the curve
    def beam(name, half, zb, zt, hy_b, hy_t, mat, slant=0.0, n=26, top_ridge=None):
        secs = []
        for i in range(n + 1):
            u = -1 + 2 * i / n
            x = u * half
            lz = lift(x)
            sec = []
            prof = [(-hy_b, zb), (hy_b, zb), (hy_t, zt), (-hy_t, zt)]
            if top_ridge is not None:
                prof = [(-hy_b, zb), (hy_b, zb), (hy_t, zt), (0, zt + top_ridge), (-hy_t, zt)]
            for (yy, zz) in prof:
                sh = u * slant * (zz - zb) / max(zt - zb, 1e-6)
                sec.append(V((x + sh, yy, zz + lz)))
            secs.append(sec)
        return loft(name, secs, mat, cap=True, smooth=None)
    beam(P + "Shimaki", 11.6, zs, zs + 0.85, 0.55, 0.55, V_, slant=0.25)
    beam(P + "Kasagi", L - 0.4, zs + 0.85, zs + 1.6, 0.62, 0.7, V_, slant=0.45)
    beam(P + "KasagiTop", L, zs + 1.6, zs + 1.95, 0.8, 0.8, "Ink", slant=0.12, top_ridge=0.14)
    # nuki (tie beam, straight, through the pillars)
    kit.box(P + "Nuki", (22.6, 0.72, 1.0), (0, 0, 13.5), V_, bevel=0.06)
    # gakuzuka (centre strut) + blank plaque
    kit.box(P + "Gakuzuka", (0.8, 0.6, zs - 14.0 + 0.1), (0, 0, (zs + 14.0) / 2), V_, bevel=0.04)
    kit.box(P + "Plaque", (2.1, 0.2, 2.5), (0, -0.4, 15.5), "Ink", bevel=0.04)
    for (sx, sz, px, pz) in ((2.1, 0.14, 0, 16.68), (2.1, 0.14, 0, 14.32), (0.14, 2.22, -0.98, 15.5),
                             (0.14, 2.22, 0.98, 15.5)):
        kit.box(P + "PlaqueRim", (sx, 0.05, sz), (px, -0.525, pz), "Gold", bevel=0.01)
    # shimenawa: two twisted straw strands sagging under the nuki
    p0, p1 = V((-X + 0.62, -0.05, 12.75)), V((X - 0.62, -0.05, 12.75))
    NSEG = 36
    path = parabola(p0, p1, 0.95, NSEG)
    tans, norms = _frames(path)
    for k in range(2):
        pts, radii = [], []
        for i, p in enumerate(path):
            t = i / (len(path) - 1)
            a = k * math.pi + t * 2 * math.pi * 10
            bn = tans[i].cross(norms[i])
            thick = 0.55 + 0.45 * math.sin(math.pi * t)
            pts.append(p + 0.15 * thick * (math.cos(a) * norms[i] + math.sin(a) * bn))
            radii.append(0.2 * thick + 0.05)
        tube(P + "Shimenawa%d" % k, pts, radii, "Rope", sides=6, smooth=60)
    # shide paper zigzags hanging from the rope
    for xx in (-5.4, -1.8, 1.8, 5.4):
        # rope bottom height at xx
        t = (xx - p0.x) / (p1.x - p0.x)
        i = min(int(t * NSEG), NSEG - 1)
        zr = path[i].z + (path[i + 1].z - path[i].z) * (t * NSEG - i) - 0.2
        _shide(P + "Shide", xx, -0.05, zr + 0.06, scale=1.0)
    # straw tassels between the shide
    for xx in (-3.6, 0.0, 3.6):
        t = (xx - p0.x) / (p1.x - p0.x)
        i = min(int(t * NSEG), NSEG - 1)
        zr = path[i].z - 0.15
        rev(P + "Tassel", [(0.0, zr - 1.0), (0.14, zr - 0.8), (0.1, zr)], "Rope", segs=6, loc=(xx, -0.05, 0),
            smooth=50)
    opening_h = 13.0
    kit.marker(P + "Portal", (0, 0, opening_h / 2), "portal", width=2 * (X - 0.72), height=opening_h,
               clear_height_under_shide=9.8)
    for s in (-1, 1):
        col("ToriiPillar%s" % ("L" if s < 0 else "R"), (s * X, 0, 8.6), (1.6, 1.6, 17.2))


# ---------------------------------------------------------------------------
# Registry, build, render
# ---------------------------------------------------------------------------

PROPS = [  # name, builder, hanging?
    ("ChochinRed", prop_ChochinRed, True),
    ("ChochinWhite", prop_ChochinWhite, True),
    ("ChochinSmall", prop_ChochinSmall, True),
    ("LanternString", prop_LanternString, True),
    ("KasugaToro", prop_KasugaToro, False),
    ("YukimiToro", prop_YukimiToro, False),
    ("Barrel", prop_Barrel, False),
    ("KomodaruStack", prop_KomodaruStack, False),
    ("CrateStack", prop_CrateStack, False),
    ("Bench", prop_Bench, False),
    ("PlanterMaple", prop_PlanterMaple, False),
    ("MapleTree", prop_MapleTree, False),
    ("BambooClump", prop_BambooClump, False),
    ("PottedBonsai", prop_PottedBonsai, False),
    ("Nobori", prop_Nobori, False),
    ("Kanban", prop_Kanban, True),
    ("Well", prop_Well, False),
    ("RainBarrel", prop_RainBarrel, False),
    ("Torii", prop_Torii, False),
    ("Hokora", prop_Hokora, False),
]


def build_all():
    kit.reset_scene()
    for w in list(bpy.data.worlds):
        bpy.data.worlds.remove(w)
    info = {}
    for name, fn, hang in PROPS:
        cname = "PRP_" + name
        c = kit.collection(cname)
        kit.use_collection(c)
        fn(cname + "_")
        merged = kit.merge_by_material(c, cname)
        for o in merged:
            o.data.name = o.name
        mn, mx = kit.bbox(merged)
        info[name] = {
            "tris": kit.tri_count(merged),
            "size": [round(mx[i] - mn[i], 2) for i in range(3)],
            "zmin": round(mn.z, 3), "zmax": round(mx.z, 3),
            "mats": sorted(o.name[len(cname) + 1:] for o in merged),
            "markers": sorted({o.get("kind") for o in c.objects if o.type == "EMPTY"} - {None}),
            "hang": hang,
        }
    kit.use_collection(None)
    return info


def _preview_coll():
    c = kit.collection("_Preview")
    return c


def _dummy(x, y, coll):
    kit.use_collection(coll)
    m = "PlasterShadow"
    kit.box("_DummyLegL", (0.45, 0.45, 2.0), (x - 0.27, y, 1.0), m)
    kit.box("_DummyLegR", (0.45, 0.45, 2.0), (x + 0.27, y, 1.0), m)
    kit.box("_DummyTorso", (1.6, 0.8, 2.0), (x, y, 3.0), m)
    kit.box("_DummyArmL", (0.4, 0.4, 1.9), (x - 1.0, y, 3.0), m)
    kit.box("_DummyArmR", (0.4, 0.4, 1.9), (x + 1.0, y, 3.0), m)
    kit.box("_DummyHead", (0.8, 0.8, 1.0), (x, y, 4.5), m)
    kit.use_collection(None)


def _shift(cname, d):
    for o in bpy.data.collections[cname].all_objects:
        o.location = o.location + V(d)


def _string_preview(coll):
    """Instance PRP_ChochinSmall at the lantern string markers (preview only)."""
    src = [o for o in bpy.data.collections["PRP_ChochinSmall"].objects if o.type == "MESH"]
    made = []
    for m in bpy.data.collections["PRP_LanternString"].objects:
        if m.type == "EMPTY" and m.get("prop") == "PRP_ChochinSmall":
            for s in src:
                o = bpy.data.objects.new("_pv_" + s.name, s.data)
                o.matrix_world = m.matrix_world.copy()
                o.matrix_world.translation = m.matrix_world.translation.copy()
                coll.objects.link(o)
                made.append((o, m))
    return made


def _setup_preview():
    pc = _preview_coll()
    kit.use_collection(pc)
    kit.box("_Ground", (400, 400, 0.2), (0, 0, -0.1), "StonePave", bevel=0)
    kit.use_collection(None)
    kit.setup_dusk()
    # soft cool sky fill so shapes read in previews (Roblox has ambient too)
    if not bpy.data.objects.get("_Fill"):
        ld = bpy.data.lights.new("_Fill", "SUN")
        ld.energy = 0.35
        ld.color = (0.6, 0.7, 1.0)
        f = bpy.data.objects.new("_Fill", ld)
        f.rotation_euler = (R(50), 0, R(-35))
        bpy.context.scene.collection.objects.link(f)
    return pc


HANG_Z = 9.0


def _hanger_bar(pc, x, y, z, length=1.6):
    kit.use_collection(pc)
    kit.box("_Beam_%s" % x, (length, 0.4, 0.4), (x, y, z + 0.2), "WoodDark", bevel=0.03)
    kit.use_collection(None)


def render_props(names):
    pc = _setup_preview()
    paths = []
    allc = ["PRP_" + n for n, _, _ in PROPS]
    for name, fn, hang in PROPS:
        if names and name not in names:
            continue
        cn = "PRP_" + name
        for c in allc:
            bpy.data.collections[c].hide_render = (c != cn)
        kit.clear_preview_lamps()
        tmp = []
        lift = HANG_Z if hang and name != "LanternString" else (12.0 if name == "LanternString" else 0.0)
        if name == "Kanban":
            lift = 9.0
        if lift:
            _shift(cn, (0, 0, lift))
            if name == "LanternString":
                kit.use_collection(pc)
                tmp.append(kit.box("_WallL", (1, 3, 14), (-8.5, 0, 7), "PlasterAged"))
                tmp.append(kit.box("_WallR", (1, 3, 14), (8.5, 0, 7), "PlasterAged"))
                kit.use_collection(None)
                bpy.context.view_layer.update()
                for o, m in _string_preview(pc):
                    tmp.append(o)
            elif name == "Kanban":
                kit.use_collection(pc)
                tmp.append(kit.box("_Wall", (6, 1, 14), (0, 0.5, 7), "PlasterAged"))
                kit.use_collection(None)
            else:
                kit.use_collection(pc)
                tmp.append(kit.box("_Beam", (2.0, 0.4, 0.4), (0, 0, lift + 0.2), "WoodDark", bevel=0.03))
                kit.use_collection(None)
        bpy.context.view_layer.update()
        objs = [o for o in bpy.data.collections[cn].all_objects if o.type == "MESH"] + \
               [o for o in tmp if o.type == "MESH" and o.name.startswith("_pv_")]
        mn, mx = kit.bbox(objs)
        ctr = (mn + mx) / 2
        size = max(mx.x - mn.x, mx.z - mn.z, (mx.y - mn.y))
        d = size * 1.45 + 3.5
        for o in bpy.data.collections[cn].all_objects:
            if o.type == "EMPTY" and o.get("kind") == "light":
                kit.add_lamp("L_" + o.name, o.matrix_world.translation,
                             (1.0, 0.7, 0.29), float(o.get("preview_power", 40)))
        tmp.append(kit.add_lamp("_KeyFill", (ctr.x + d * 0.3, ctr.y - d * 0.7, max(6.0, ctr.z + 3)),
                                (1.0, 0.6, 0.3), 60 + d * 25, radius=1.5))
        camz = 5.5 if mx.z < 12 else 6.0
        if name == "Kanban":
            cam = (ctr.x + d * 0.9, ctr.y - d * 0.45, camz)
        else:
            cam = (ctr.x + d * 0.35, ctr.y - d, camz)
        p = os.path.join(kit.RENDER_DIR, "props_%s.png" % name)
        kit.render(p, cam, (ctr.x, ctr.y, ctr.z), lens=35, res=(1000, 750), samples=32)
        paths.append(p)
        for o in tmp:
            if o.name in bpy.data.objects:
                bpy.data.objects.remove(o, do_unlink=True)
        if lift:
            _shift(cn, (0, 0, -lift))
    for c in allc:
        bpy.data.collections[c].hide_render = False
    kit.clear_preview_lamps()
    return paths


def render_lineup():
    pc = _setup_preview()
    order = ["ChochinRed", "ChochinWhite", "ChochinSmall", "Kanban", "KasugaToro", "YukimiToro", "Barrel",
             "RainBarrel", "KomodaruStack", "CrateStack", "Bench", "PottedBonsai", "Hokora", "Nobori", "Well",
             "PlanterMaple", "BambooClump", "MapleTree", "Torii"]
    hide = {"LanternString"}
    for n in hide:
        bpy.data.collections["PRP_" + n].hide_render = True
    x = 3.5
    shifts = []
    tmp = []
    _dummy(1.0, 0, pc)
    for n in order:
        cn = "PRP_" + n
        objs = [o for o in bpy.data.collections[cn].all_objects if o.type == "MESH"]
        mn, mx = kit.bbox(objs)
        w = mx.x - mn.x
        hang = dict((a, c) for a, _, c in PROPS)[n]
        dz = 8.0 if hang else 0.0
        dx = x - mn.x
        _shift(cn, (dx, 0, dz))
        shifts.append((cn, (dx, 0, dz)))
        if hang:
            kit.use_collection(pc)
            tmp.append(kit.box("_LBeam" + n, (w + 0.6 if n != "Kanban" else 0.6, 0.4 if n != "Kanban" else 4.0, 0.4),
                               (x + w / 2 if n != "Kanban" else x + w / 2, -1.7 if n == "Kanban" else 0, dz + 0.2),
                               "WoodDark", bevel=0.03))
            kit.use_collection(None)
        x += w + 2.0
    kit.clear_preview_lamps()
    kit.lamps_from_markers()
    total = x
    p1 = os.path.join(kit.RENDER_DIR, "props_lineup.png")
    kit.render(p1, ((total - 5) * 0.5, -total * 0.95, 13), ((total - 5) * 0.5, 0, 6.5), lens=35, res=(2400, 900), samples=32)
    # close lineup of the small props (first ~half)
    p2 = os.path.join(kit.RENDER_DIR, "props_lineup_small.png")
    kit.render(p2, (14, -30, 7), (14, 0, 4.0), lens=35, res=(1800, 900), samples=32)
    for cn, d in shifts:
        _shift(cn, (-d[0], -d[1], -d[2]))
    for o in tmp:
        bpy.data.objects.remove(o, do_unlink=True)
    for n in hide:
        bpy.data.collections["PRP_" + n].hide_render = False
    kit.clear_preview_lamps()
    return [p1, p2]


def main(argv):
    info = build_all()
    out = kit.save(os.path.join(kit.BLEND_DIR, "Props.blend"))
    res = {"blend": out, "props": info}
    only = []
    for a in argv:
        if a.startswith("only="):
            only = a[5:].split(",")
    if "render" in argv:
        res["renders"] = render_props(only)
    if "lineup" in argv:
        res["lineup"] = render_lineup()
    return res


if __name__ == "__main__":
    result = main(sys.argv[1:])
