"""Spawn Alley hero shop fronts: SHOP_Spell (scroll house), SHOP_Wand (wand atelier), SHOP_Forge (spell forge).

Run (Blender window on port 9883):
    python Tools/Blender/bl.py 9883 Tools/SpawnAlley/shops.py [all|spell|wand|forge|none] [quick]
Builds all three into Assets/Blender/SpawnAlley/Shops.blend (one top-level collection each, merged per material,
objects <Shop>_<Material>), then renders the chosen shop(s) to Assets/Blender/SpawnAlley/Renders/shops_*.png.

Module convention (same as kit.py): built at the origin, front face of the ground-floor wall at y = 0, depth +y,
street at -y, centred on x = 0, ground z = 0. Style numbers follow SPAWN_ALLEY_PLAN.md section 3.
No interior: open shop front with a vendor counter (top z 3.2), a shallow recess (back wall at y = 3) and markers:
'vendor' (NPC feet), 'prompt' (x3, z 3), 'light', 'smoke' (forge chimney) and 'collision' boxes (COL_*).
All rune / crest shapes are invented geometry, never real characters.
"""
import importlib
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

import kit
importlib.reload(kit)

# ---------------------------------------------------------------------------
# Street style numbers (SPAWN_ALLEY_PLAN.md section 3)
# ---------------------------------------------------------------------------
PLINTH = 0.8            # stone plinth height (sticks out 0.3 in front)
HISASHI_Z = 11.0        # pent roof underside at the facade
HISASHI_PROJ = 2.5
HISASHI_PITCH = 19.0
WALL2_TOP = 18.5
WALL3_TOP = 25.5
PITCH = 24.0
EAVE = 3.0
GABLE_EAVE = 1.5
POST = 0.7
COUNTER_TOP = 3.2
NOREN_BOTTOM = 6.0
OPEN_TOP = 8.8          # top of the 8-high shop opening (floor of the recess = plinth top 0.8)
RECESS_BACK = 3.0       # back wall of the shallow recess (y)
FLOOR = 0.86            # recess floor boards top
VENDOR_Y = 1.3          # counter front at -0.2 -> vendor 1.5 behind it

SPELL_CYAN = "#57C7FF"
WAND_JADE = "#8FE3B0"
FORGE_ORANGE = "#FF7A2A"
WARM = "#F2A54A"

_n = [0]


def nm(base):
    _n[0] += 1
    return "%s.%04d" % (base, _n[0])


# ---------------------------------------------------------------------------
# Geometry helpers (extra to kit)
# ---------------------------------------------------------------------------
def B(mn, mx, m, bevel=0.0):
    return kit.box_minmax(nm(m), mn, mx, m, bevel=bevel)


def _basis(xdir, up):
    x = Vector(xdir).normalized()
    u = Vector(up)
    if abs(x.dot(u.normalized())) > 0.98:
        u = Vector((0, 1, 0)) if abs(x.y) < 0.9 else Vector((1, 0, 0))
    z = (u - x * x.dot(u)).normalized()
    y = z.cross(x)
    return Matrix((x, y, z)).transposed()


def beam(p0, p1, w, h, m, up=(0, 0, 1), extend=0.0):
    """Box from p0 to p1 (length axis), width w, height h (h measured along `up`)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0)
    L = d.length + 2 * extend
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector((L, w, h)), verts=bm.verts)
    M = _basis(d, up).to_4x4()
    M.translation = (p0 + p1) / 2
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return kit.mesh_obj(nm(m), bm, m)


def cylb(p0, p1, r, m, verts=8, r2=None, cap=True):
    """Cylinder/cone from p0 (radius r) to p1 (radius r2)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    z = d.normalized()
    a = Vector((1, 0, 0)) if abs(z.x) < 0.9 else Vector((0, 1, 0))
    x = (a - z * z.dot(a)).normalized()
    y = z.cross(x)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=verts, radius1=r,
                          radius2=r if r2 is None else r2, depth=d.length)
    M = Matrix((x, y, z)).transposed().to_4x4()
    M.translation = (p0 + p1) / 2
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return kit.mesh_obj(nm(m), bm, m)


def lathe_along(profile, p0, direction, m, segs=12, roll=0.0):
    """kit.lathe profile (radius, t) revolved around the axis starting at p0 along direction."""
    o = kit.lathe(nm(m), profile, (0, 0, 0), m, segs=segs, rot=(0, 0, roll))
    z = Vector(direction).normalized()
    a = Vector((1, 0, 0)) if abs(z.x) < 0.9 else Vector((0, 1, 0))
    x = (a - z * z.dot(a)).normalized()
    y = z.cross(x)
    M = Matrix((x, y, z)).transposed().to_4x4()
    M.translation = Vector(p0)
    o.data.transform(M)
    return o


def prism_yz(pts, x0, x1, m):
    """Closed (y, z) polygon extruded along x from x0 to x1."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in pts]
    b = [bm.verts.new((x1, y, z)) for y, z in pts]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return kit.mesh_obj(nm(m), bm, m)


def prism_xz(pts, y0, y1, m):
    return kit.poly_prism(nm(m), pts, y0, y1, m, plane="XZ")


def ring_xz(cx, cz, r_out, r_in, y0, y1, m, segs=24, a0=0.0, a1=360.0):
    """Flat ring (or arc band) in the XZ plane, y0 = front face."""
    full = abs(a1 - a0) >= 359.9
    n = segs if full else segs + 1
    bm = bmesh.new()
    rings = []
    for r, y in ((r_out, y0), (r_in, y0), (r_in, y1), (r_out, y1)):
        ring = []
        for i in range(n):
            a = math.radians(a0 + (a1 - a0) * i / segs)
            ring.append(bm.verts.new((cx + r * math.cos(a), y, cz + r * math.sin(a))))
        rings.append(ring)
    for k in range(4):
        A, Bn = rings[k], rings[(k + 1) % 4]
        for i in range(segs):
            j = (i + 1) % n
            bm.faces.new((A[i], A[j], Bn[j], Bn[i]))
    if not full:
        bm.faces.new([rings[k][0] for k in range(4)])
        bm.faces.new([rings[k][n - 1] for k in reversed(range(4))])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return kit.mesh_obj(nm(m), bm, m)


def disk_xz(cx, cz, r, y0, y1, m, segs=16):
    return cylb((cx, y0, cz), (cx, y1, cz), r, m, verts=segs)


def frustum(c, bot, top, h, m):
    """Rectangular frustum (ingot) standing on c=(x,y,z); bot/top = (sx, sy)."""
    bm = bmesh.new()
    cx, cy, cz = c
    vb = [bm.verts.new((cx + sx * bot[0] / 2, cy + sy * bot[1] / 2, cz)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    vt = [bm.verts.new((cx + sx * top[0] / 2, cy + sy * top[1] / 2, cz + h)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    bm.faces.new(list(reversed(vb)))
    bm.faces.new(vt)
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return kit.mesh_obj(nm(m), bm, m)


def xform(objs, M):
    for o in objs:
        if o is not None:
            o.data.transform(M)
    return objs


def to_yz(objs, x, y, plus_x=True):
    """Move geometry built facing -Y around the origin onto a plane facing +X (or -X) at (x, y)."""
    rot = Matrix.Rotation(math.radians(90 if plus_x else -90), 4, "Z")
    return xform(objs, Matrix.Translation((x, y, 0)) @ rot)


# ---------------------------------------------------------------------------
# Invented rune glyphs (unit square -1..1). Deliberately not any real script.
# ---------------------------------------------------------------------------
GLYPHS = [
    dict(s=[((0, -1), (0, 1)), ((-0.6, 0.15), (0, 0.75)), ((0.6, 0.15), (0, 0.75))], d=[(0, -0.55)]),
    dict(s=[((0, 1), (0.7, 0)), ((0.7, 0), (0, -1)), ((0, -1), (-0.7, 0)), ((-0.7, 0), (0, 1))], d=[(0, 0)]),
    # staff: spine through a lozenge, dot above
    dict(s=[((0, -1), (0, 0.6)), ((0, 0.62), (0.42, 0.15)), ((0.42, 0.15), (0, -0.32)), ((0, -0.32), (-0.42, 0.15)),
            ((-0.42, 0.15), (0, 0.62))], d=[(0, 0.95)]),
    # downward triangle with a dot above
    dict(s=[((-0.7, 0.45), (0.7, 0.45)), ((0.7, 0.45), (0, -0.75)), ((0, -0.75), (-0.7, 0.45))], d=[(0, 0.95)]),
    # two stacked down-chevrons and a dot
    dict(s=[((-0.7, 0.95), (0, 0.35)), ((0, 0.35), (0.7, 0.95)), ((-0.7, 0.15), (0, -0.45)), ((0, -0.45), (0.7, 0.15))],
         d=[(0, -0.92)]),
    # key: lozenge head, spine, slanted ward
    dict(s=[((0, 1), (0.35, 0.65)), ((0.35, 0.65), (0, 0.3)), ((0, 0.3), (-0.35, 0.65)), ((-0.35, 0.65), (0, 1)),
            ((0, 0.3), (0, -1)), ((-0.55, -0.45), (0.55, -0.75))], d=[]),
    # crescent with a dot inside
    dict(s=[((0.8 * math.cos(math.radians(a)), 0.8 * math.sin(math.radians(a))),
             (0.8 * math.cos(math.radians(a + 60)), 0.8 * math.sin(math.radians(a + 60)))) for a in (60, 120, 180, 240)],
         d=[(0.12, 0)]),
    dict(s=[((-0.7, 0.3), (0, 1)), ((0, 1), (0.7, 0.3)), ((-0.7, -0.3), (0, -1)), ((0, -1), (0.7, -0.3))], d=[(0, 0)]),
]


def glyph(idx, cx, cy, cz, size, m, plane="XZ", depth=0.06, weight=0.13):
    g = GLYPHS[idx % len(GLYPHS)]
    h = size / 2
    w = size * weight
    out = []

    def P(u, v):
        return (cx + u * h, cy, cz + v * h) if plane == "XZ" else (cx + u * h, cy + v * h, cz)
    up = (0, 1, 0) if plane == "XZ" else (0, 0, 1)
    for a, b in g["s"]:
        out.append(beam(P(*a), P(*b), w, depth, m, up=up, extend=w / 2))
    for u, v in g["d"]:
        c = Vector(P(u, v))
        d = Vector((1, 0, 1)) if plane == "XZ" else Vector((1, 1, 0))
        out.append(beam(c - d * w * 0.9, c + d * w * 0.9, w * 1.8, depth, m, up=up))
    return out


# ---------------------------------------------------------------------------
# Building parts
# ---------------------------------------------------------------------------
def main_roof(W, D, zt, soffit="WoodDark", rafters=True, ridge_h=1.0, oni_s=1.0, step=0.95, hafu="WoodDark",
              gable="Plaster", tile_r=0.24):
    """Hira-iri kawara roof (ridge parallel to the street). Underside passes through the facade wall top (y=0, zt)."""
    tn = math.tan(math.radians(PITCH))
    cs = math.cos(math.radians(PITCH))
    yr = D / 2
    zr = zt + yr * tn
    xL, xR = -W / 2 - GABLE_EAVE, W / 2 + GABLE_EAVE
    ts, o_t, tt = 0.25 / cs, 0.2 / cs, 0.34 / cs
    top = o_t + tt

    def U(s):
        return zt + s * tn

    for front in (True, False):
        def Y(s, front=front):
            return s if front else D - s
        s0, s1 = -EAVE, yr + 0.3
        prism_yz([(Y(s0), U(s0)), (Y(s1), U(s1)), (Y(s1), U(s1) + ts), (Y(s0), U(s0) + ts)], xL, xR, soffit)
        prism_yz([(Y(s0), U(s0) + o_t), (Y(s1), U(s1) + o_t), (Y(s1), U(s1) + top), (Y(s0), U(s0) + top)],
                 xL, xR, "RoofTileDark")
        # round tile rows (real ridged geometry) + eave end tiles
        span = xR - xL - 2.0
        n = int(span / step)
        x_first = (xL + xR) / 2 - (n - 1) * step / 2
        sa, sb = -EAVE - 0.04, yr - 0.5
        for i in range(n):
            x = x_first + i * step
            pa = Vector((x, Y(sa), U(sa) + top + 0.05))
            pb = Vector((x, Y(sb), U(sb) + top + 0.05))
            cylb(pa, pb, tile_r, "RoofTile", verts=6)
            if front:
                d = (pb - pa).normalized()
                cylb(pa - d * 0.08, pa + d * 0.1, tile_r + 0.07, "RoofTile", verts=8)
        # fascia board
        fy = Y(-EAVE)
        if front:
            B((xL, fy - 0.14, U(-EAVE) - 0.32), (xR, fy + 0.16, U(-EAVE) + 0.2), "WoodDark")
        else:
            B((xL, fy - 0.16, U(-EAVE) - 0.32), (xR, fy + 0.14, U(-EAVE) + 0.2), "WoodDark")
        # descending gable ridges
        for gx in (xL + 0.45, xR - 0.45):
            beam((gx, Y(-EAVE + 0.12), U(-EAVE + 0.12) + top + 0.2), (gx, Y(yr - 0.55), U(yr - 0.55) + top + 0.2),
                 0.62, 0.55, "RoofRidge")
            beam((gx, Y(-EAVE + 0.12), U(-EAVE + 0.12) + top + 0.5), (gx, Y(yr - 0.55), U(yr - 0.55) + top + 0.5),
                 0.4, 0.22, "RoofRidge")
    # rafters under the front eave
    if rafters:
        x = xL + 0.6
        while x < xR - 0.5:
            beam((x, -EAVE + 0.2, U(-EAVE + 0.2) - 0.15), (x, 0.4, U(0.4) - 0.15), 0.26, 0.32, "WoodDark")
            x += 1.15
    # barge boards (hafu) on both gables
    bl, bt = 0.42, top - 0.04
    pts = [(-EAVE, U(-EAVE) - bl), (yr, zr - bl), (D + EAVE, U(-EAVE) - bl),
           (D + EAVE, U(-EAVE) + bt), (yr, zr + bt), (-EAVE, U(-EAVE) + bt)]
    prism_yz(pts, xL - 0.12, xL + 0.2, hafu)
    prism_yz(pts, xR - 0.2, xR + 0.12, hafu)
    # gable plaster triangles (tops tucked into the soffit, no light leaks)
    for gx0, gx1 in ((-W / 2, -W / 2 + 1.0), (W / 2 - 1.0, W / 2)):
        prism_yz([(0.0, zt - 0.2), (D, zt - 0.2), (D, zt + 0.1), (yr, zr + 0.1), (0.0, zt + 0.1)], gx0, gx1, gable)
    # ridge: stacked noshi tiles, white mortar line, round cap, onigawara end tiles
    z0 = zr + top
    h = ridge_h
    B((xL + 0.3, yr - 0.62, z0 - 0.4), (xR - 0.3, yr + 0.62, z0 + 0.45 * h), "RoofRidge")
    B((xL + 0.35, yr - 0.66, z0 - 0.02), (xR - 0.35, yr + 0.66, z0 + 0.14), "NamakoGrout")
    B((xL + 0.4, yr - 0.48, z0 + 0.45 * h), (xR - 0.4, yr + 0.48, z0 + 0.85 * h), "RoofRidge")
    cylb((xL + 0.45, yr, z0 + 0.9 * h), (xR - 0.45, yr, z0 + 0.9 * h), 0.36 * h, "RoofTileDark", verts=8)
    s = oni_s
    oni = [(-0.85, 0), (0.85, 0), (0.85, 1.0), (1.1, 1.95), (0.55, 1.45), (0, 1.7), (-0.55, 1.45), (-1.1, 1.95), (-0.85, 1.0)]
    for ex, sgn in ((xL, 1), (xR, -1)):
        xa, xb = ex + sgn * 0.12, ex + sgn * 0.62
        prism_yz([(yr + p[0] * s, z0 - 0.4 + p[1] * s) for p in oni], min(xa, xb), max(xa, xb), "RoofRidge")
        cylb((ex + sgn * 0.14, yr, z0 - 0.4 + 0.95 * s), (ex - sgn * 0.02, yr, z0 - 0.4 + 0.95 * s), 0.32 * s,
             "RoofTile", verts=10)
    return dict(zr=zr, top=top, U=U, z_ridge_top=z0 + 1.26 * h, xL=xL, xR=xR)


def hisashi(x0, x1, z0=HISASHI_Z, proj=HISASHI_PROJ, step=0.9, brackets=(), soffit="WoodDark"):
    """Pent roof across the facade: underside z0 at the wall, projects `proj` toward -y."""
    tn = math.tan(math.radians(HISASHI_PITCH))
    cs = math.cos(math.radians(HISASHI_PITCH))
    ts, o_t, tt = 0.2 / cs, 0.16 / cs, 0.26 / cs
    top = o_t + tt
    ya, yb = -proj, 0.6

    def U(y):
        return z0 + y * tn
    prism_yz([(ya, U(ya)), (yb, U(yb)), (yb, U(yb) + ts), (ya, U(ya) + ts)], x0, x1, soffit)
    prism_yz([(ya, U(ya) + o_t), (yb, U(yb) + o_t), (yb, U(yb) + top), (ya, U(ya) + top)], x0, x1, "RoofTileDark")
    n = int((x1 - x0 - 0.7) / step)
    xf = (x0 + x1) / 2 - (n - 1) * step / 2
    for i in range(n):
        x = xf + i * step
        pa = Vector((x, ya - 0.04, U(ya - 0.04) + top + 0.04))
        pb = Vector((x, -0.35, U(-0.35) + top + 0.04))
        cylb(pa, pb, 0.21, "RoofTile", verts=6)
        d = (pb - pa).normalized()
        cylb(pa - d * 0.07, pa + d * 0.08, 0.27, "RoofTile", verts=8)
    B((x0, -0.55, U(-0.55) + top - 0.1), (x1, 0.3, U(0) + top + 0.34), "RoofRidge")
    cylb((x0, -0.12, U(0) + top + 0.36), (x1, -0.12, U(0) + top + 0.36), 0.2, "RoofTileDark", verts=6)
    B((x0, ya - 0.12, U(ya) - 0.3), (x1, ya + 0.14, U(ya) + 0.16), "WoodDark")
    # purlin + cantilever beams so nothing floats
    pz = U(ya + 0.6) + 0.02
    B((x0 + 0.15, ya + 0.22, pz - 0.36), (x1 - 0.15, ya + 0.58, pz), "WoodDark")
    for bx in brackets:
        B((bx - 0.17, ya + 0.15, pz - 0.36 - 0.38), (bx + 0.17, 0.4, pz - 0.34), "WoodDark", bevel=0.03)
    # side boards
    for sx0, sx1 in ((x0, x0 + 0.2), (x1 - 0.2, x1)):
        prism_yz([(ya - 0.12, U(ya) - 0.3), (0.1, U(0.1) - 0.3), (0.1, U(0.1) + top + 0.05), (ya - 0.12, U(ya) + top + 0.05)],
                 sx0, sx1, "WoodDark")
    return dict(U=U, top=top)


def mushiko(x0, x1, z0, z1, glow="WindowGlow"):
    """Mushiko-mado: plastered vertical slats in a thick plaster frame, warm light behind."""
    B((x0, -0.08, z0), (x1, 0.05, z1), glow)
    n = max(3, int(round((x1 - x0) / 0.62)))
    p = (x1 - x0) / n
    for i in range(1, n):
        x = x0 + i * p
        B((x - 0.16, -0.34, z0), (x + 0.16, -0.06, z1), "PlasterAged")
    fw = 0.34
    B((x0 - fw, -0.44, z0 - fw), (x1 + fw, 0.05, z0), "Plaster")
    B((x0 - fw, -0.44, z1), (x1 + fw, 0.05, z1 + fw), "Plaster")
    B((x0 - fw, -0.44, z0), (x0, 0.05, z1), "Plaster")
    B((x1, -0.44, z0), (x1 + fw, 0.05, z1), "Plaster")
    B((x0 - fw - 0.08, -0.56, z0 - fw - 0.16), (x1 + fw + 0.08, 0.05, z0 - fw + 0.02), "WoodDark")


def koshi(x0, x1, z0, z1, mat="WoodBengara", glow="WindowGlow"):
    """Kyoto koshi lattice with warm light behind."""
    B((x0, -0.1, z0), (x1, 0.05, z1), glow)
    n = max(3, int(round((x1 - x0) / 0.34)))
    p = (x1 - x0) / n
    for i in range(1, n):
        x = x0 + i * p
        B((x - 0.075, -0.34, z0), (x + 0.075, -0.08, z1), mat)
    for zz in (z0, z0 + (z1 - z0) * 0.72, z1):
        B((x0 - 0.05, -0.4, zz - 0.12), (x1 + 0.05, -0.02, zz + 0.12), mat)
    B((x0 - 0.15, -0.46, z0 - 0.32), (x1 + 0.15, 0.05, z0 - 0.08), mat)


def plank_panel(x0, x1, z0, z1, mat="WoodDark", y=-0.1):
    B((x0, y, z0), (x1, 0.05, z1), mat)
    n = max(2, int((x1 - x0) / 0.5))
    p = (x1 - x0) / n
    for i in range(1, n):
        x = x0 + i * p
        B((x - 0.035, y - 0.04, z0), (x + 0.035, y + 0.02, z1), "WoodCharred")


def chochin(cx, cy, z_top, z_hook, body, light_color, mname, h=1.7, r=0.58, cap="WoodDark", power=70):
    """Hanging paper lantern on a short iron hanger. Returns light marker."""
    zb = z_top - 0.16 - h
    prof = [(r * 0.62, 0), (r * 0.9, h * 0.14), (r, h * 0.42), (r * 0.98, h * 0.6), (r * 0.86, h * 0.86), (r * 0.62, h)]
    kit.lathe(nm(body), prof, (cx, cy, zb), body, segs=12)
    cylb((cx, cy, zb - 0.16), (cx, cy, zb + 0.04), r * 0.66, cap, verts=12)
    cylb((cx, cy, zb + h - 0.04), (cx, cy, zb + h + 0.16), r * 0.66, cap, verts=12)
    cylb((cx, cy, zb - 0.36), (cx, cy, zb - 0.16), 0.08, cap, verts=6)  # tassel knob
    cylb((cx, cy, z_top - 0.02), (cx, cy, z_hook + 0.06), 0.045, "IronBlack", verts=6)
    return kit.marker(mname, (cx, cy, zb + h * 0.5), "light", color=light_color, preview_power=power, range=14,
                      brightness=1.2)


def counter(x0, x1, top_mat="WoodDark", body="WoodWarm", front=-0.2, depth=1.15):
    B((x0 + 0.1, front, PLINTH), (x1 - 0.1, front + depth, COUNTER_TOP - 0.2), body)
    n = max(2, int(round((x1 - x0) / 2.6)))
    p = (x1 - x0 - 0.2) / n
    for i in range(n + 1):
        x = x0 + 0.1 + i * p
        B((x - 0.14, front - 0.1, PLINTH), (x + 0.14, front + 0.05, COUNTER_TOP - 0.2), "WoodDark")
    B((x0 + 0.1, front - 0.12, PLINTH), (x1 - 0.1, front + 0.05, PLINTH + 0.3), "WoodDark")
    B((x0 + 0.1, front - 0.08, COUNTER_TOP - 0.55), (x1 - 0.1, front + 0.05, COUNTER_TOP - 0.38), "WoodDark")
    B((x0 - 0.12, front - 0.28, COUNTER_TOP - 0.2), (x1 + 0.12, front + depth + 0.1, COUNTER_TOP), top_mat, bevel=0.04)


def noren(x0, x1, ztop, mat, n=3, y=-0.5, rod="WoodDark"):
    """Split noren curtain, bottom edge at z 6. Returns (panel centres, front y)."""
    cylb((x0 - 0.35, y, ztop + 0.1), (x1 + 0.35, y, ztop + 0.1), 0.09, rod, verts=8)
    gap = 0.09
    pw = (x1 - x0 - (n - 1) * gap) / n
    cents = []
    for i in range(n):
        a = x0 + i * (pw + gap)
        B((a, y - 0.035, NOREN_BOTTOM), (a + pw, y + 0.035, ztop + 0.12), mat)
        # loops over the rod
        for lx in (a + 0.25, a + pw / 2, a + pw - 0.25):
            B((lx - 0.1, y - 0.13, ztop - 0.02), (lx + 0.1, y + 0.13, ztop + 0.24), mat)
        cents.append(a + pw / 2)
    return cents, y - 0.035


def recess(ow, back_glow=True):
    """Shallow recess behind the counter: dark back wall, dark ceiling, side liners, floor boards."""
    hx = ow / 2
    B((-hx - 0.05, RECESS_BACK - 0.2, PLINTH), (hx + 0.05, RECESS_BACK + 0.05, OPEN_TOP), "WoodCharred")
    B((-hx - 0.05, -0.05, OPEN_TOP - 0.18), (hx + 0.05, RECESS_BACK + 0.05, OPEN_TOP + 0.02), "WoodDark")
    for k in range(1, 5):
        yy = RECESS_BACK * k / 5
        B((-hx, yy - 0.1, OPEN_TOP - 0.4), (hx, yy + 0.1, OPEN_TOP - 0.17), "WoodDark")
    for sx in (-1, 1):
        a, b = sx * (hx - 0.15), sx * (hx + 0.05)
        B((min(a, b), 0.35, PLINTH), (max(a, b), RECESS_BACK, OPEN_TOP), "WoodDark")
    B((-hx, 0.1, PLINTH - 0.05), (hx, RECESS_BACK - 0.15, FLOOR), "WoodWarm")


def shoji_glow(x0, x1, z0, z1, y_back=RECESS_BACK - 0.2, glow="WindowGlow", cell=(0.9, 1.15)):
    """Warm paper backlight on the recess back wall, kumiko grid in front."""
    B((x0, y_back - 0.06, z0), (x1, y_back + 0.02, z1), glow)
    fw = 0.16
    for (a, b) in (((x0 - fw, z0 - fw), (x1 + fw, z0)), ((x0 - fw, z1), (x1 + fw, z1 + fw)),
                   ((x0 - fw, z0), (x0, z1)), ((x1, z0), (x1 + fw, z1))):
        B((a[0], y_back - 0.2, a[1]), (b[0], y_back + 0.02, b[1]), "WoodDark")
    nx = max(1, int(round((x1 - x0) / cell[0])))
    nz = max(1, int(round((z1 - z0) / cell[1])))
    for i in range(1, nx):
        x = x0 + (x1 - x0) * i / nx
        B((x - 0.04, y_back - 0.16, z0), (x + 0.04, y_back - 0.05, z1), "WoodDark")
    for i in range(1, nz):
        z = z0 + (z1 - z0) * i / nz
        B((x0, y_back - 0.16, z - 0.04), (x1, y_back - 0.05, z + 0.04), "WoodDark")


def facade_shell(W, D, ow, zt, plinth_mat="StoneFound"):
    """Solid plaster mass with the open recess cut in. Front face y = 0."""
    hw, hx = W / 2, ow / 2
    B((-hw, -0.3, 0), (hw, D, PLINTH), plinth_mat, bevel=0.06)
    B((-hw, RECESS_BACK, PLINTH), (hw, D, HISASHI_Z), "Plaster")
    B((-hw, 0, PLINTH), (-hx, RECESS_BACK, HISASHI_Z), "Plaster")
    B((hx, 0, PLINTH), (hw, RECESS_BACK, HISASHI_Z), "Plaster")
    B((-hx, 0, OPEN_TOP), (hx, RECESS_BACK, HISASHI_Z), "Plaster")
    B((-hw, 0, HISASHI_Z), (hw, D, zt + 0.3), "Plaster")
    recess(ow)


def col(name, mn, mx):
    c = [(mn[i] + mx[i]) / 2 for i in range(3)]
    e = kit.marker("COL_" + name, c, "collision")
    e.empty_display_type = "CUBE"
    e.empty_display_size = 1.0
    e.scale = tuple((mx[i] - mn[i]) / 2 for i in range(3))
    return e


def shop_markers(prefix, ow, light_z=7.6):
    kit.marker(prefix + "_Vendor", (0, VENDOR_Y, FLOOR), "vendor", facing="-Y")
    for i, x in enumerate((-3.5, 0.0, 3.5)):
        kit.marker("%s_Prompt%d" % (prefix, i + 1), (x, -1.4, 3.0), "prompt")
    kit.marker(prefix + "_ShopLight", (0, 1.7, light_z), "light", color=WARM, preview_power=140, range=12,
               brightness=1.0)


def shop_collisions(prefix, W, D, ow, zt_total):
    hw, hx = W / 2, ow / 2
    col(prefix + "_Mass", (-hw, 0, 0), (hw, D, zt_total))
    col(prefix + "_Recess", (-hx, 0, 0), (hx, RECESS_BACK, OPEN_TOP))   # nobody walks into the recess
    col(prefix + "_Counter", (-hx, -0.5, 0), (hx, 1.0, 6.0))            # tall so players can't jump over
    col(prefix + "_Plinth", (-hw, -0.3, 0), (hw, 0, PLINTH))


def corner_posts(W, z1, z0=PLINTH):
    for sx in (-1, 1):
        x = sx * (W / 2 - POST / 2)
        B((x - POST / 2, -0.16, z0), (x + POST / 2, 0.55, z1), "WoodDark", bevel=0.05)


# ---------------------------------------------------------------------------
# SHOP_Spell - scroll house
# ---------------------------------------------------------------------------
def build_spell():
    P = "SHOP_Spell"
    W, D, ow, zt = 18.0, 14.0, 11.0, WALL3_TOP
    hw, hx = W / 2, ow / 2
    facade_shell(W, D, ow, zt)
    corner_posts(W, zt - 0.7)
    # ground floor frame
    for sx in (-1, 1):
        x = sx * (hx + 0.3)
        B((x - 0.3, -0.14, PLINTH), (x + 0.3, 0.5, OPEN_TOP), "WoodDark", bevel=0.04)
    B((-hw + 0.7, -0.22, OPEN_TOP), (hw - 0.7, 0.5, OPEN_TOP + 0.75), "WoodDark", bevel=0.05)
    plank_panel(-hw + 0.7, hw - 0.7, OPEN_TOP + 0.75, HISASHI_Z + 0.2)
    # left bay: dark boards + tate-kanban; right bay: koshi lattice glow
    plank_panel(-hw + 0.7, -hx - 0.6, PLINTH, OPEN_TOP)
    koshi(hx + 0.6, hw - 0.7, 1.55, OPEN_TOP - 0.2)
    # vertical kanban with a round seal
    kx0, kx1, kz0, kz1, ky = -8.05, -6.55, 1.7, 8.0, -0.42
    B((kx0, ky, kz0), (kx1, -0.12, kz1), "WoodCharred")
    for a, b in (((kx0 - 0.1, kz0 - 0.1), (kx1 + 0.1, kz0 + 0.08)), ((kx0 - 0.1, kz1 - 0.08), (kx1 + 0.1, kz1 + 0.1)),
                 ((kx0 - 0.1, kz0), (kx0 + 0.08, kz1)), ((kx1 - 0.08, kz0), (kx1 + 0.1, kz1))):
        B((a[0], ky - 0.08, a[1]), (b[0], -0.12, b[1]), "WoodDark")
    prism_yz([(ky - 0.35, kz1 + 0.1), (-0.1, kz1 + 0.1), (-0.1, kz1 + 0.55)], kx0 - 0.25, kx1 + 0.25, "RoofTileDark")
    kc = (kx0 + kx1) / 2
    ring_xz(kc, 6.75, 0.62, 0.5, ky - 0.06, ky + 0.02, "SpellGlow", segs=20)
    glyph(1, kc, ky - 0.03, 6.75, 0.62, "SpellGlow", depth=0.06)
    for i, z in enumerate((5.1, 3.95, 2.8)):
        glyph(i + 2, kc, ky - 0.03, z, 0.75, "Gold", depth=0.06, weight=0.11)
    # hisashi
    hisashi(-hw, hw, brackets=(-hw + 1.2, -hx - 0.3, hx + 0.3, hw - 1.2))
    # upper floors: beams, posts, windows
    for z0, z1 in ((11.75, 12.4), (18.2, 18.85)):
        B((-hw + 0.7, -0.18, z0), (hw - 0.7, 0.5, z1), "WoodDark", bevel=0.04)
    B((-hw, -0.26, zt - 0.75), (hw, 0.6, zt + 0.05), "WoodDark", bevel=0.04)
    for sx in (-1, 1):
        B((sx * 3.0 - 0.25, -0.12, 12.4), (sx * 3.0 + 0.25, 0.5, zt - 0.75), "WoodDark")
    for sx in (-1, 1):
        cx = sx * 5.85
        mushiko(cx - 1.75, cx + 1.75, 13.9, 16.6)
        # round window on the 3rd floor
        disk_xz(cx, 21.7, 1.45, -0.08, 0.05, "WindowGlow", segs=20)
        ring_xz(cx, 21.7, 1.75, 1.42, -0.42, 0.05, "WoodDark", segs=20)
        for dx in (-0.55, 0.0, 0.55):
            hh = math.sqrt(1.45 ** 2 - dx ** 2)
            B((cx + dx - 0.06, -0.3, 21.7 - hh), (cx + dx + 0.06, -0.08, 21.7 + hh), "WoodDark")
        B((cx - 1.45, -0.3, 21.64), (cx + 1.45, -0.08, 21.76), "WoodDark")
        B((cx - 1.8, -0.5, 19.75), (cx + 1.8, 0.05, 19.95), "WoodDark")
    # side elevations above the neighbours
    for sx in (-1, 1):
        x0, x1 = (sx * hw - 0.12, sx * hw + 0.05) if sx > 0 else (sx * hw - 0.05, sx * hw + 0.12)
        for z0, z1 in ((18.2, 18.85), (zt - 0.75, zt)):
            B((min(x0, x1), 0.4, z0), (max(x0, x1), D - 0.4, z1), "WoodDark")
        for yy in (D / 2, D - 0.35):
            B((min(x0, x1), yy - 0.3, 18.85), (max(x0, x1), yy + 0.3, zt - 0.75), "WoodDark")
    # main roof
    roof = main_roof(W, D, zt)
    # --- the giant hanging scroll ---
    sy = -0.52
    zt_s, zb_s = 24.35, 12.7
    B((-2.05, sy, zb_s + 0.1), (2.05, sy + 0.08, zt_s - 0.12), "NorenIndigo")
    B((-1.55, sy - 0.05, 13.7), (1.55, sy + 0.03, 23.2), "Ink")
    for x0 in (-1.66, 1.56):
        B((x0, sy - 0.07, 13.6), (x0 + 0.1, sy + 0.02, 23.3), "Gold")
    for z0 in (13.6, 23.2):
        B((-1.66, sy - 0.07, z0), (1.66, sy + 0.02, z0 + 0.1), "Gold")
    B((-2.05, sy - 0.03, 23.7), (2.05, sy + 0.04, 23.85), "Gold")  # ichimonji band
    cylb((-2.45, sy + 0.04, zt_s), (2.45, sy + 0.04, zt_s), 0.17, "WoodDark", verts=8)
    cylb((-2.42, sy + 0.04, zb_s), (2.42, sy + 0.04, zb_s), 0.22, "WoodDark", verts=8)
    for ex in (-1, 1):
        cylb((ex * 2.45, sy + 0.04, zt_s), (ex * 2.65, sy + 0.04, zt_s), 0.22, "Gold", verts=8)
        cylb((ex * 2.42, sy + 0.04, zb_s), (ex * 2.68, sy + 0.04, zb_s), 0.27, "Gold", verts=8)
        # hanging cords from the wall plate
        beam((ex * 1.4, sy + 0.04, zt_s), (ex * 0.6, -0.1, zt - 0.7), 0.06, 0.06, "Rope")
    beam((-0.6, -0.1, zt - 0.7), (0.6, -0.1, zt - 0.7), 0.12, 0.12, "IronBlack")
    # runes: a sigil circle at the top, a column of glyphs below
    gy = sy - 0.1
    ring_xz(0, 21.75, 1.12, 0.98, gy - 0.02, gy + 0.08, "SpellGlow", segs=28)
    ring_xz(0, 21.75, 0.78, 0.7, gy - 0.02, gy + 0.08, "SpellGlow", segs=20)
    for k in range(6):
        a = math.radians(90 + k * 60)
        beam((0.78 * math.cos(a), gy + 0.03, 21.75 + 0.78 * math.sin(a)),
             (0.98 * math.cos(a), gy + 0.03, 21.75 + 0.98 * math.sin(a)), 0.1, 0.1, "SpellGlow", up=(0, 1, 0))
    glyph(7, 0, gy + 0.03, 21.75, 0.9, "SpellGlow")
    for i, z in enumerate((19.6, 18.15, 16.7, 15.25, 13.95)):
        glyph(i, 0, gy + 0.03, z, 1.05 if i < 4 else 0.8, "SpellGlow")
    # ofuda talismans hanging from the main eave fascia
    ez = roof["U"](-EAVE) - 0.32
    for i, x in enumerate((-9.6, -8.1, -6.6, -5.1, -3.6, 3.6, 5.1, 6.6, 8.1, 9.6)):
        L = 1.6 + 0.35 * ((i * 7) % 3) / 2
        ang = math.radians(((i * 37) % 13) - 6)
        Rz = Matrix.Translation((x, -EAVE - 0.2, 0)) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Translation((-x, EAVE + 0.2, 0))
        parts = [B((x - 0.27, -EAVE - 0.23, ez - 0.25 - L), (x + 0.27, -EAVE - 0.18, ez - 0.25), "NorenPrint"),
                 beam((x, -EAVE - 0.2, ez - 0.25), (x, -EAVE - 0.2, ez + 0.02), 0.05, 0.05, "Rope"),
                 B((x - 0.18, -EAVE - 0.27, ez - 0.45), (x + 0.18, -EAVE - 0.22, ez - 0.38), "SpellGlow")]
        parts += glyph(i + 3, x, -EAVE - 0.255, ez - 0.35 - L * 0.55, 0.36, "SpellGlow", depth=0.04, weight=0.16)
        xform(parts, Rz)
    # cyan lanterns under the hisashi
    U = lambda y: HISASHI_Z + y * math.tan(math.radians(HISASHI_PITCH))
    for i, sx in enumerate((-1, 1)):
        chochin(sx * 7.3, -1.75, 10.0, U(-1.75), "SpellGlow", SPELL_CYAN, "%s_Lantern%d" % (P, i + 1), cap="WoodDark")
        B((sx * 7.3 - 0.35, -1.85, 9.95), (sx * 7.3 + 0.35, -1.65, U(-1.75) + 0.05), "WoodDark")
    # noren
    cents, nfy = noren(-hx + 0.1, hx - 0.1, OPEN_TOP - 0.3, "NorenIndigo", n=3)
    for sx in (-1, 1):
        B((sx * (hx + 0.1) - 0.08, nfy - 0.1, OPEN_TOP - 0.3), (sx * (hx + 0.1) + 0.08, 0.0, OPEN_TOP - 0.1), "IronBlack")
    ring_xz(0, 7.35, 0.88, 0.72, nfy - 0.05, nfy + 0.02, "NorenPrint", segs=24)
    glyph(1, 0, nfy - 0.02, 7.35, 0.85, "NorenPrint", depth=0.05)
    # --- counter + goods ---
    counter(-5.2, 5.2)
    ct = COUNTER_TOP
    B((2.4, 0.15, ct), (3.35, 0.7, ct + 0.16), "Ink")                         # ink stone
    B((2.5, 0.22, ct + 0.16), (2.85, 0.6, ct + 0.17), "StoneCurb")            # wet well
    cylb((3.55, 0.05, ct + 0.06), (4.6, 0.35, ct + 0.06), 0.06, "Bamboo", verts=6)
    cylb((3.25, -0.03, ct + 0.06), (3.55, 0.05, ct + 0.06), 0.02, "Ink", verts=6, r2=0.07)
    B((-2.6, -0.15, ct), (0.6, 0.6, ct + 0.03), "NorenPrint")                 # open scroll
    for x in (-2.7, 0.7):
        cylb((x, -0.2, ct + 0.1), (x, 0.65, ct + 0.1), 0.1, "WoodDark", verts=6)
    for i, x in enumerate((-1.9, -1.0, -0.1)):
        glyph(i + 4, x, 0.22, ct + 0.05, 0.55, "SpellGlow", plane="XY", depth=0.04)
    for k in range(4):
        B((-4.6 - 0.01 * k, 0.1, ct + 0.04 * k), (-3.8, 0.55, ct + 0.04 * k + 0.035), "NorenPrint")
    # recess: cubbies left, shelves right, glowing paper backlight + seal centre
    shoji_glow(-5.3, 5.3, 1.3, 8.3)
    yb, yf = 1.95, RECESS_BACK - 0.3
    for x in (-5.3, -4.05, -2.8, -1.55):
        B((x - 0.06, yb, FLOOR), (x + 0.06, yf, 7.6), "WoodDark")
    for z in (FLOOR, 2.2, 3.55, 4.9, 6.25, 7.6):
        B((-5.36, yb, z - 0.06), (-1.49, yf, z + 0.06), "WoodDark")
    cell = 0
    for ci, x in enumerate((-4.675, -3.425, -2.175)):
        for ri, z in enumerate((2.2, 3.55, 4.9, 6.25)):
            for k, dx in enumerate((-0.27, 0.27)):
                m = "RuneGlow" if (cell * 5 + k) % 7 == 3 else ("PaperShoji" if (cell + k) % 2 else "NorenPrint")
                cylb((x + dx, yb - 0.2, z + 0.25), (x + dx, yf - 0.05, z + 0.25), 0.19, m, verts=8)
                cylb((x + dx, yb - 0.24, z + 0.25), (x + dx, yb - 0.19, z + 0.25), 0.08, "WoodDark", verts=6)
            cylb((x, yb - 0.1, z + 0.62), (x, yf - 0.05, z + 0.62), 0.18, "NorenPrint", verts=8)
            cell += 1
    for x in (1.55, 5.3):
        B((x - 0.08, yb, FLOOR), (x + 0.08, yf, 7.6), "WoodDark")
    for z in (2.6, 4.4, 6.2, 7.6):
        B((1.47, yb, z - 0.07), (5.38, yf, z + 0.07), "WoodDark")
    books = ["NorenIndigo", "WoodBengara", "NorenTeal", "NorenRust", "Ink"]
    for si, z in enumerate((2.67, 4.47, 6.27)):
        x = 1.85
        for bi in range(5):
            m = books[(bi + si * 2) % len(books)]
            hgt = 0.85 + 0.15 * ((bi * 3 + si) % 3)
            B((x, 2.0, z), (x + 0.32, 2.6, z + hgt), m)
            x += 0.36
        for vx in (4.2, 4.65):
            cylb((vx, 2.3, z), (vx, 2.3, z + 0.5), 0.14, "SpellGlow", verts=8)
            cylb((vx, 2.3, z + 0.5), (vx, 2.3, z + 0.65), 0.07, "Brass", verts=6)
    ring_xz(0, 7.35, 0.7, 0.6, RECESS_BACK - 0.42, RECESS_BACK - 0.3, "SpellGlow", segs=20)
    glyph(5, 0, RECESS_BACK - 0.38, 7.35, 0.7, "SpellGlow")
    shop_markers(P, ow)
    kit.marker(P + "_ScrollGlow", (0, -3.0, 19.0), "light", color=SPELL_CYAN, preview_power=260, range=16,
               brightness=1.0)
    shop_collisions(P, W, D, ow, roof["z_ridge_top"])
    return dict(W=W, D=D, top=roof["z_ridge_top"])


# ---------------------------------------------------------------------------
# SHOP_Wand - wand atelier
# ---------------------------------------------------------------------------
def build_wand():
    P = "SHOP_Wand"
    W, D, ow, zt = 18.0, 14.0, 11.0, WALL2_TOP
    hw, hx = W / 2, ow / 2
    facade_shell(W, D, ow, zt)
    corner_posts(W, zt - 0.7)
    for sx in (-1, 1):
        x = sx * (hx + 0.3)
        B((x - 0.3, -0.14, PLINTH), (x + 0.3, 0.5, OPEN_TOP), "WoodDark", bevel=0.04)
        koshi(min(sx * (hx + 0.6), sx * (hw - 0.7)), max(sx * (hx + 0.6), sx * (hw - 0.7)), 1.55, OPEN_TOP - 0.2)
    B((-hw + 0.7, -0.22, OPEN_TOP), (hw - 0.7, 0.5, OPEN_TOP + 0.75), "WoodDark", bevel=0.05)
    plank_panel(-hw + 0.7, hw - 0.7, OPEN_TOP + 0.75, HISASHI_Z + 0.2)
    hisashi(-hw, hw, brackets=(-hw + 1.2, -hx - 0.3, hx + 0.3, hw - 1.2))
    B((-hw + 0.7, -0.18, 11.75), (hw - 0.7, 0.5, 12.4), "WoodDark", bevel=0.04)
    B((-hw, -0.26, zt - 0.75), (hw, 0.6, zt + 0.05), "WoodDark", bevel=0.04)
    for x in (-0.0,):
        B((x - 0.25, -0.12, 12.4), (x + 0.25, 0.5, zt - 0.75), "WoodDark")
    for sx in (-1, 1):
        cx = sx * 4.45
        mushiko(cx - 3.0, cx + 3.0, 13.5, 16.3)
    roof = main_roof(W, D, zt)
    U, top = roof["U"], roof["top"]
    yr = D / 2
    # --- rooftop signboard (yane-kanban) standing on the ridge ---
    zrt = roof["z_ridge_top"]
    bz0, bz1 = zrt + 1.1, zrt + 4.2
    bx = 6.6
    for sx in (-1, 1):
        B((sx * 5.0 - 0.22, yr - 0.22, zrt - 0.9), (sx * 5.0 + 0.22, yr + 0.22, bz1 + 0.2), "WoodDark", bevel=0.03)
        beam((sx * 5.0, yr + 0.1, bz0 + 0.6), (sx * 5.0, yr + 2.6, U(D - yr - 2.6) + top + 0.1), 0.24, 0.24, "WoodDark")
    B((-bx, yr - 0.1, bz0), (bx, yr + 0.15, bz1), "WoodCharred")
    for a, b in (((-bx - 0.18, bz0 - 0.18), (bx + 0.18, bz0 + 0.05)), ((-bx - 0.18, bz1 - 0.05), (bx + 0.18, bz1 + 0.18)),
                 ((-bx - 0.18, bz0), (-bx + 0.05, bz1)), ((bx - 0.05, bz0), (bx + 0.18, bz1))):
        B((a[0], yr - 0.26, a[1]), (b[0], yr + 0.2, b[1]), "WoodDark")
    B((-bx + 0.35, yr - 0.16, bz0 + 0.3), (bx - 0.35, yr - 0.1, bz0 + 0.38), "Gold")
    B((-bx + 0.35, yr - 0.16, bz1 - 0.38), (bx - 0.35, yr - 0.1, bz1 - 0.3), "Gold")
    # little roof on the sign
    prism_yz([(yr - 0.75, bz1 + 0.12), (yr, bz1 + 0.55), (yr + 0.75, bz1 + 0.12), (yr + 0.75, bz1 + 0.3), (yr, bz1 + 0.75),
              (yr - 0.75, bz1 + 0.3)], -bx - 0.5, bx + 0.5, "RoofTileDark")
    cylb((-bx - 0.5, yr, bz1 + 0.75), (bx + 0.5, yr, bz1 + 0.75), 0.15, "RoofRidge", verts=6)
    # crest on the sign (right of the wand): invented leaf-and-star mark
    cx, cz, cy = 3.9, (bz0 + bz1) / 2, yr - 0.16
    ring_xz(cx, cz, 1.12, 0.98, cy - 0.06, cy + 0.02, "Gold", segs=24)
    for k in range(5):
        a = math.radians(90 + k * 72)
        beam((cx, cy - 0.02, cz), (cx + 0.82 * math.cos(a), cy - 0.02, cz + 0.82 * math.sin(a)), 0.13, 0.07, "WandGlow",
             up=(0, 1, 0))
    disk_xz(cx, cz, 0.2, cy - 0.08, cy + 0.02, "Gold", segs=10)
    # --- the giant wand across the sign ---
    wy = yr - 0.72
    p0 = Vector((-9.7, wy, bz0 - 1.55))
    p1 = Vector((9.6, wy, bz1 + 2.4))
    d = (p1 - p0).normalized()
    L = (p1 - p0).length

    def at(t):
        return p0 + d * t
    k = 1.45   # radius scale: reads as a solid object from 40 studs
    lathe_along([(0, 0), (0.3 * k, 0.04), (0.5 * k, 0.3), (0.46 * k, 0.62), (0.3 * k, 0.8)], at(0), d, "Brass", segs=12)
    grip = [(0.3 * k, 0)]
    t = 0.0
    while t < 3.6:
        grip += [(0.38 * k, t + 0.12), (0.42 * k, t + 0.3), (0.38 * k, t + 0.48)]
        t += 0.6
    grip += [(0.36 * k, 3.7)]
    lathe_along(grip, at(0.78), d, "WoodDark", segs=10)
    lathe_along([(0.34 * k, 0), (0.48 * k, 0.1), (0.48 * k, 0.55), (0.42 * k, 0.7), (0.46 * k, 0.85), (0.38 * k, 1.0)],
                at(4.45), d, "Brass", segs=12)
    shaft_len = L - 6.9 - 1.6
    lathe_along([(0.37 * k, 0), (0.33 * k, 3.0), (0.26 * k, 8.0), (0.18 * k, shaft_len)], at(5.4), d, "WoodDark", segs=10)
    tc = L - 1.75
    lathe_along([(0.17 * k, 0), (0.27 * k, 0.1), (0.27 * k, 0.35), (0.21 * k, 0.5)], at(tc - 0.5), d, "Brass", segs=10)
    lathe_along([(0.22 * k, 0), (0.4 * k, 0.55), (0.34 * k, 1.15), (0, 1.75)], at(tc), d, "WandGlow", segs=6)
    for tt in (tc - 1.4, tc - 2.3, tc - 3.0):
        r = (0.37 - 0.19 * (tt - 5.4) / shaft_len) * k + 0.05
        lathe_along([(r - 0.07, 0), (r, 0.04), (r, 0.16), (r - 0.07, 0.2)], at(tt), d, "WandGlow", segs=10)
    # mounts: iron cradles from the sign + a post on the roof under the handle
    for t in (7.2, 13.2):
        q = at(t)
        if q.z > bz1 - 0.1:
            continue
        beam((q.x, q.y + 0.2, q.z), (q.x, yr - 0.24, q.z), 0.18, 0.5, "IronBlack")
        ring_xz(q.x, q.z, 0.5, 0.38, q.y - 0.12, q.y + 0.12, "IronBlack", segs=10)
    q = at(1.6)
    zroof = U(q.y) + top + 0.15
    B((q.x - 0.14, q.y - 0.14, zroof - 0.6), (q.x + 0.14, q.y + 0.14, q.z - 0.3), "IronBlack")
    ring_xz(q.x, q.z, 0.56, 0.42, q.y - 0.12, q.y + 0.12, "IronBlack", segs=10)
    kit.marker(P + "_WandTip", tuple(at(L - 0.7)), "light", color=WAND_JADE, preview_power=320, range=20,
               brightness=1.5)
    # jade lanterns
    Uh = lambda y: HISASHI_Z + y * math.tan(math.radians(HISASHI_PITCH))
    for i, sx in enumerate((-1, 1)):
        chochin(sx * 7.3, -1.75, 10.0, Uh(-1.75), "WandGlow", WAND_JADE, "%s_Lantern%d" % (P, i + 1), cap="IronBlack")
        B((sx * 7.3 - 0.35, -1.85, 9.95), (sx * 7.3 + 0.35, -1.65, Uh(-1.75) + 0.05), "WoodDark")
    # jade glass wind chimes (furin) along the hisashi eave
    for x in (-4.6, -2.3, 2.3, 4.6):
        yy = -2.2
        zt_ = Uh(yy)
        cylb((x, yy, zt_ + 0.05), (x, yy, zt_ - 0.55), 0.025, "Rope", verts=4)
        kit.lathe(nm("WandGlow"), [(0.3, 0), (0.28, 0.2), (0.2, 0.42), (0, 0.5)], (x, yy, zt_ - 1.05), "WandGlow", segs=10)
        cylb((x, yy, zt_ - 1.05), (x, yy, zt_ - 1.4), 0.02, "Rope", verts=4)
        B((x - 0.13, yy - 0.02, zt_ - 2.25), (x + 0.13, yy + 0.02, zt_ - 1.4), "NorenPrint")
    # noren with a wand-and-spark crest
    cents, nfy = noren(-hx + 0.1, hx - 0.1, OPEN_TOP - 0.3, "NorenTeal", n=3)
    for sx in (-1, 1):
        B((sx * (hx + 0.1) - 0.08, nfy - 0.1, OPEN_TOP - 0.3), (sx * (hx + 0.1) + 0.08, 0.0, OPEN_TOP - 0.1), "IronBlack")
    ring_xz(0, 7.3, 0.9, 0.75, nfy - 0.05, nfy + 0.02, "NorenPrint", segs=24)
    beam((0, nfy - 0.02, 6.72), (0, nfy - 0.02, 7.22), 0.15, 0.05, "NorenPrint", up=(0, 1, 0))
    for k in range(4):
        a = math.radians(k * 90)
        beam((0.3 * math.cos(a), nfy - 0.02, 7.6 + 0.3 * math.sin(a)),
             (0.3 * math.cos(a + math.pi / 2), nfy - 0.02, 7.6 + 0.3 * math.sin(a + math.pi / 2)), 0.1, 0.05,
             "NorenPrint", up=(0, 1, 0), extend=0.05)
    for dx in (-0.45, 0.45):
        disk_xz(dx, 7.25, 0.08, nfy - 0.06, nfy + 0.02, "NorenPrint", segs=6)
    # --- counter: open kiri boxes with wands, grinding wheel ---
    counter(-5.2, 5.2)
    ct = COUNTER_TOP
    for i, (x, rz) in enumerate(((-3.4, 4), (-0.4, -3), (2.2, 2))):
        R = Matrix.Translation((x, 0.25, ct)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
        parts = [B((-1.25, -0.3, 0), (1.25, 0.3, 0.26), "WoodLight"),
                 B((-1.12, -0.2, 0.2), (1.12, 0.2, 0.27), "NorenTeal")]
        parts.append(cylb((-0.75, 0.0, 0.37), (0.8, 0.0, 0.37), 0.09, "WoodDark" if i != 1 else "WoodWarm", verts=6, r2=0.06))
        parts.append(cylb((0.8, 0.0, 0.37), (1.08, 0.0, 0.37), 0.07, "WandGlow", verts=6, r2=0.02))
        parts.append(cylb((-1.08, 0.0, 0.37), (-0.75, 0.0, 0.37), 0.12, "Brass", verts=6))
        parts.append(beam((-1.25, 0.32, 0.04), (1.25, 0.32, 0.04), 0.08, 0.6, "WoodLight", up=(0, -0.45, 1)))  # lid leaning
        xform(parts, R)
    # grindstone on a stand at the right end
    gx = 4.35
    B((gx - 0.45, 0.05, ct), (gx + 0.45, 0.65, ct + 0.12), "WoodWarm")
    for dy in (0.08, 0.62):
        B((gx - 0.07, dy - 0.05, ct + 0.12), (gx + 0.07, dy + 0.05, ct + 0.85), "WoodWarm")
    cylb((gx, 0.2, ct + 0.75), (gx, 0.5, ct + 0.75), 0.55, "StoneLantern", verts=14)
    cylb((gx, -0.05, ct + 0.75), (gx, 0.75, ct + 0.75), 0.06, "IronBlack", verts=6)
    beam((gx, -0.05, ct + 0.75), (gx, -0.05, ct + 0.35), 0.07, 0.07, "IronBlack")
    # bamboo cuttings in a barrel, in front of the right bay
    bx_, by_ = 7.4, -1.05
    kit.lathe(nm("WoodWarm"), [(0.55, 0), (0.66, 0.6), (0.55, 1.25)], (bx_, by_, 0), "WoodWarm", segs=12)
    for hz in (0.2, 1.05):
        cylb((bx_, by_, hz), (bx_, by_, hz + 0.1), 0.66 - 0.06 * (hz > 1), "IronBlack", verts=12)
    for k, (dx, dy, hgt) in enumerate(((0, 0, 3.6), (0.25, 0.18, 3.0), (-0.22, 0.2, 2.6), (0.2, -0.24, 3.3), (-0.25, -0.15, 2.2),
                                        (0.02, 0.32, 2.4))):
        cylb((bx_ + dx, by_ + dy, 0.4), (bx_ + dx * 1.3, by_ + dy * 1.3, 0.4 + hgt), 0.09,
             "Bamboo" if k % 3 else "BambooDry", verts=6)
    # recess: wand rack on the back wall + boxes on shelves
    shoji_glow(-5.3, 5.3, 1.3, 8.3)
    yb, yf = 1.95, RECESS_BACK - 0.3
    for x in (-5.0, -1.6, 1.6, 5.0):
        B((x - 0.12, yb + 0.2, FLOOR), (x + 0.12, yf, 7.9), "WoodDark")
    woods = ["WoodDark", "WoodWarm", "WoodLight", "BarkDark"]
    for side in (-1, 1):
        xa, xb = (-5.0, -1.6) if side < 0 else (1.6, 5.0)
        for ri, z in enumerate((4.0, 5.0, 6.0, 7.0)):
            for px in (xa + 0.12, xb - 0.12):
                cylb((px, yb + 0.2, z), (px, yb - 0.15, z), 0.06, "Brass", verts=6)
            m = woods[(ri + (side > 0)) % 4]
            cylb((xa - 0.2, yb - 0.05, z + 0.14), (xa + 0.4, yb - 0.05, z + 0.14), 0.12, "Brass" if ri % 2 else m, verts=6)
            cylb((xa + 0.4, yb - 0.05, z + 0.14), (xb + 0.05, yb - 0.05, z + 0.14), 0.1, m, verts=6, r2=0.06)
            cylb((xb + 0.05, yb - 0.05, z + 0.14), (xb + 0.3, yb - 0.05, z + 0.14), 0.07,
                 "WandGlow" if (ri + side) % 2 else "Brass", verts=6, r2=0.02)
        B((xa - 0.1, yb, 2.55), (xb + 0.1, yf, 2.7), "WoodDark")
        for bxx in range(3):
            x0 = xa + 0.25 + bxx * 1.05
            for k in range(2):
                B((x0, yb + 0.1, 2.7 + k * 0.32), (x0 + 0.9, yf - 0.1, 2.7 + k * 0.32 + 0.3),
                  "WoodLight" if (bxx + k) % 2 else "WoodWarm")
    shop_markers(P, ow)
    shop_collisions(P, W, D, ow, roof["z_ridge_top"])
    col(P + "_RoofSign", (-bx - 0.6, yr - 1.4, zrt - 0.5), (bx + 0.6, yr + 0.5, bz1 + 0.9))
    col(P + "_Barrel", (bx_ - 0.7, by_ - 0.7, 0), (bx_ + 0.7, by_ + 0.7, 1.3))
    return dict(W=W, D=D, top=at(L).z)


# ---------------------------------------------------------------------------
# SHOP_Forge - spell forge (kura style)
# ---------------------------------------------------------------------------
def namako(x0, x1, z0, z1, y_face=-0.1, s=0.85):
    """Namako-kabe: dark square tiles set diagonally, raised white grout lines, plaster border."""
    B((x0, y_face, z0), (x1, 0.05, z1), "NamakoTile")
    w, yg0, yg1 = 0.15, y_face - 0.12, y_face + 0.03
    dc = s * math.sqrt(2)
    for sgn in (1, -1):
        c = (x0 - z1 if sgn > 0 else x0 + z0) + dc / 2
        cend = x1 - z0 if sgn > 0 else x1 + z1
        while c < cend:
            if sgn > 0:
                xa, xb = max(x0, z0 + c), min(x1, z1 + c)
                pa, pb = (xa, xa - c), (xb, xb - c)
            else:
                xa, xb = max(x0, c - z1), min(x1, c - z0)
                pa, pb = (xa, c - xa), (xb, c - xb)
            if xb - xa > 0.15:
                beam((pa[0], (yg0 + yg1) / 2, pa[1]), (pb[0], (yg0 + yg1) / 2, pb[1]), w, yg1 - yg0, "NamakoGrout",
                     up=(0, 1, 0))
            c += dc
    fw = 0.28
    for a, b in (((x0 - fw, z0 - fw), (x1 + fw, z0)), ((x0 - fw, z1), (x1 + fw, z1 + fw)),
                 ((x0 - fw, z0), (x0, z1)), ((x1, z0), (x1 + fw, z1))):
        B((a[0], y_face - 0.2, a[1]), (b[0], 0.05, b[1]), "Plaster", bevel=0.03)


def kura_window(cx, z0, w, h):
    x0, x1, z1 = cx - w / 2, cx + w / 2, z0 + h
    B((x0, -0.1, z0), (x1, 0.05, z1), "WindowGlow")
    for i in range(1, 5):
        x = x0 + w * i / 5
        cylb((x, -0.3, z0), (x, -0.3, z1), 0.07, "IronBlack", verts=6)
    for step, (fw, fy) in enumerate(((0.35, -0.38), (0.7, -0.2))):
        m = "PlasterShadow" if step == 0 else "Plaster"
        for a, b in (((x0 - fw, z0 - fw), (x1 + fw, z0)), ((x0 - fw, z1), (x1 + fw, z1 + fw)),
                     ((x0 - fw, z0), (x0, z1)), ((x1, z0), (x1 + fw, z1))):
            B((a[0], fy, a[1]), (b[0], 0.05, b[1]), m, bevel=0.03)
    # opened thick plaster shutters (kannon-biraki) lying against the wall
    sw = w / 2 + 0.25
    for sx in (-1, 1):
        xa = cx + sx * (w / 2 + 0.75)
        xb = xa + sx * sw
        B((min(xa, xb), -0.62, z0 - 0.45), (max(xa, xb), -0.05, z1 + 0.45), "Plaster", bevel=0.05)
        B((min(xa, xb) + 0.25, -0.78, z0 - 0.2), (max(xa, xb) - 0.25, -0.6, z1 + 0.2), "PlasterShadow", bevel=0.03)
        for zz in (z0 + 0.2, z1 - 0.2):
            B((min(xa, xb) - 0.02, -0.66, zz - 0.07), (max(xa, xb) + 0.02, -0.1, zz + 0.07), "IronBlack")
    B((x0 - 0.9, -0.95, z0 - 0.95), (x1 + 0.9, 0.05, z0 - 0.7), "PlasterShadow", bevel=0.03)


def build_forge():
    P = "SHOP_Forge"
    W, D, ow, zt = 20.0, 16.0, 12.0, 19.5
    hw, hx = W / 2, ow / 2
    facade_shell(W, D, ow, zt, plinth_mat="StoneFound")
    # namako-kabe bays + low band on the corners
    for sx in (-1, 1):
        a, b = sx * (hx + 1.5), sx * (hw - 0.45)
        namako(min(a, b), max(a, b), 1.15, 7.4)
    # heavy iron-banded opening surround
    jw = 1.1
    for sx in (-1, 1):
        a, b = sx * hx, sx * (hx + jw)
        B((min(a, b), -0.48, PLINTH), (max(a, b), 0.5, 10.2), "Plaster", bevel=0.05)
        a2 = sx * (hx - 0.05)
        B((min(a2, a), -0.2, PLINTH), (max(a2, a), RECESS_BACK, OPEN_TOP), "PlasterShadow")
        for z in (2.0, 4.6, 7.2):
            B((min(a, b) - 0.03, -0.56, z), (max(a, b) + 0.03, 0.3, z + 0.34), "IronBlack")
            for rx in (0.25, 0.55, 0.85):
                xr = sx * (hx + rx)
                B((xr - 0.08, -0.62, z + 0.09), (xr + 0.08, -0.5, z + 0.25), "IronBlack")
    B((-hx - jw, -0.48, OPEN_TOP), (hx + jw, 0.5, 10.2), "Plaster", bevel=0.05)
    B((-hx - jw - 0.2, -0.7, 10.2), (hx + jw + 0.2, 0.5, 10.45), "PlasterShadow", bevel=0.03)
    for x in (-4.5, -1.5, 1.5, 4.5):
        B((x - 0.17, -0.56, OPEN_TOP - 0.05), (x + 0.17, 0.3, 10.2), "IronBlack")
        for zr in (9.15, 9.75):
            B((x - 0.08, -0.62, zr), (x + 0.08, -0.5, zr + 0.16), "IronBlack")
    B((-hx - 0.3, -0.58, OPEN_TOP - 0.05), (hx + 0.3, 0.3, OPEN_TOP + 0.28), "IronBlack")
    for sx in (-1, 1):
        a, b = sx * (hx - 0.05), sx * (hx + 0.3)
        B((min(a, b), -0.58, PLINTH), (max(a, b), 0.3, OPEN_TOP + 0.28), "IronBlack")
        for z in (1.3, 3.3, 5.3, 7.3, 8.95):
            xr = sx * (hx + 0.15)
            B((xr - 0.08, -0.66, z), (xr + 0.08, -0.55, z + 0.16), "IronBlack")
    hisashi(-hw, hw, brackets=(-hw + 1.0, -hx - 0.55, hx + 0.55, hw - 1.0), soffit="WoodDark")
    # upper floor: stepped plaster bands, kura windows, plaster cornice (hachimaki)
    B((-hw, -0.25, 11.85), (hw, 0.5, 12.35), "PlasterShadow", bevel=0.03)
    for sx in (-1, 1):
        kura_window(sx * 4.3, 13.6, 2.4, 2.6)
    B((-hw, -0.35, zt - 1.6), (hw, 0.5, zt), "Plaster", bevel=0.04)
    B((-hw, -0.75, zt - 0.95), (hw, 0.5, zt + 0.1), "Plaster", bevel=0.04)
    B((-hw, -0.42, zt - 1.75), (hw, 0.4, zt - 1.6), "PlasterShadow")
    # crest medallion on the cornice centre: hammer-and-rune in plaster/iron
    disk_xz(0, zt - 1.0, 0.85, -0.95, -0.7, "PlasterShadow", segs=20)
    ring_xz(0, zt - 1.0, 0.75, 0.62, -1.02, -0.9, "IronBlack", segs=20)
    beam((-0.35, -1.0, zt - 1.35), (0.35, -1.0, zt - 0.65), 0.12, 0.1, "IronBlack", up=(0, 1, 0))
    beam((0.12, -1.0, zt - 0.6), (0.52, -1.0, zt - 1.0), 0.26, 0.1, "IronBlack", up=(0, 1, 0))
    roof = main_roof(W, D, zt, soffit="Plaster", rafters=False, ridge_h=1.35, oni_s=1.35, hafu="Plaster")
    U, top = roof["U"], roof["top"]
    # --- chimney ---
    cx0, cx1, cy0, cy1 = 4.9, 8.1, 8.6, 11.8
    ctop = 32.0
    B((cx0, cy0, zt), (cx1, cy1, ctop - 0.6), "StoneFound", bevel=0.05)
    for z in (25.2, 28.2):
        B((cx0 - 0.15, cy0 - 0.15, z), (cx1 + 0.15, cy1 + 0.15, z + 0.4), "StoneCurb", bevel=0.04)
    B((cx0 - 0.3, cy0 - 0.3, ctop - 0.6), (cx1 + 0.3, cy1 + 0.3, ctop), "IronBlack", bevel=0.04)
    B((cx0 - 0.2, cy0 - 0.2, ctop - 2.6), (cx1 + 0.2, cy1 + 0.2, ctop - 2.05), "StoneCurb", bevel=0.04)
    for k in range(3):
        x = cx0 + 0.6 + k * 0.75
        B((x - 0.16, cy0 - 0.34, ctop - 1.9), (x + 0.16, cy0 + 0.2, ctop - 0.85), "ForgeGlow")
    B((cx0 - 0.1, cy0 - 0.2, ctop - 2.05), (cx1 + 0.1, cy0 + 0.1, ctop - 1.9), "IronBlack")
    B((cx0 + 0.25, cy0 + 0.25, ctop - 0.5), (cx1 - 0.25, cy1 - 0.25, ctop + 0.05), "ForgeGlow")
    for x in (cx0 - 0.15, cx1 + 0.15):
        for y in (cy0 - 0.15, cy1 + 0.15):
            B((x - 0.08, y - 0.08, ctop), (x + 0.08, y + 0.08, ctop + 0.7), "IronBlack")
    B((cx0 - 0.1, cy0 - 0.1, ctop + 0.6), (cx1 + 0.1, cy1 + 0.1, ctop + 0.8), "IronBlack")
    kit.marker(P + "_Smoke", ((cx0 + cx1) / 2, (cy0 + cy1) / 2, ctop + 1.0), "smoke", color="#4A4440")
    kit.marker(P + "_ChimneyGlow", ((cx0 + cx1) / 2, cy0 - 0.8, ctop - 1.3), "light", color=FORGE_ORANGE,
               preview_power=180, range=12, brightness=1.2)
    # --- hanging kanban perpendicular to the facade (sticks out ~3 into the lane) ---
    kx = 8.4
    kz0, kz1, ky0, ky1 = 12.9, 16.1, -3.35, -0.95
    arm_z = 16.85
    B((kx - 0.12, -3.75, arm_z - 0.12), (kx + 0.12, 0.4, arm_z + 0.12), "IronBlack")
    beam((kx, 0.2, arm_z - 2.1), (kx, -2.4, arm_z - 0.05), 0.16, 0.16, "IronBlack", up=(1, 0, 0))
    cylb((kx, -3.75, arm_z), (kx, -3.95, arm_z), 0.16, "IronBlack", verts=6)
    for yy in (ky0 + 0.35, ky1 - 0.35):
        B((kx - 0.04, yy - 0.04, kz1 + 0.05), (kx + 0.04, yy + 0.04, arm_z - 0.1), "IronBlack")
    B((kx - 0.16, ky0, kz0), (kx + 0.16, ky1, kz1), "WoodCharred")
    for a, b in (((ky0 - 0.12, kz0 - 0.12), (ky1 + 0.12, kz0 + 0.06)), ((ky0 - 0.12, kz1 - 0.06), (ky1 + 0.12, kz1 + 0.12)),
                 ((ky0 - 0.12, kz0), (ky0 + 0.06, kz1)), ((ky1 - 0.06, kz0), (ky1 + 0.12, kz1))):
        B((kx - 0.22, a[0], a[1]), (kx + 0.22, b[0], b[1]), "WoodDark")
    kc_y, kc_z = (ky0 + ky1) / 2, (kz0 + kz1) / 2
    for plus in (True, False):
        parts = [ring_xz(0, kc_z, 1.0, 0.86, -0.08, 0.02, "ForgeGlow", segs=20)]
        for k in range(4):
            a = math.radians(45 + k * 90)
            parts.append(beam((0.86 * math.cos(a), -0.03, kc_z + 0.86 * math.sin(a)),
                              (1.12 * math.cos(a), -0.03, kc_z + 1.12 * math.sin(a)), 0.12, 0.08, "ForgeGlow", up=(0, 1, 0)))
        parts.append(beam((-0.5, -0.05, kc_z - 0.55), (0.3, -0.05, kc_z + 0.3), 0.14, 0.08, "Gold", up=(0, 1, 0)))
        parts.append(beam((0.05, -0.07, kc_z + 0.62), (0.62, -0.07, kc_z + 0.05), 0.34, 0.1, "Gold", up=(0, 1, 0)))
        to_yz(parts, kx + (0.16 if plus else -0.16), kc_y, plus_x=plus)
    # --- noren (short split, rust) with crest ---
    cents, nfy = noren(-hx + 0.15, hx - 0.15, OPEN_TOP - 0.32, "NorenRust", n=5, y=-0.72, rod="IronBlack")
    for sx in (-1, 1):
        B((sx * (hx + 0.1) - 0.08, nfy - 0.1, OPEN_TOP - 0.32), (sx * (hx + 0.1) + 0.08, -0.45, OPEN_TOP - 0.12), "IronBlack")
    cz = 7.35
    ring_xz(0, cz, 0.82, 0.68, nfy - 0.05, nfy + 0.02, "NorenPrint", segs=24)
    beam((-0.4, nfy - 0.02, cz - 0.45), (0.25, nfy - 0.02, cz + 0.25), 0.12, 0.05, "NorenPrint", up=(0, 1, 0))
    beam((0.02, nfy - 0.02, cz + 0.5), (0.5, nfy - 0.02, cz + 0.02), 0.28, 0.05, "NorenPrint", up=(0, 1, 0))
    # --- counter, ingot tray ---
    counter(-5.3, 5.3, top_mat="WoodDark", body="WoodCharred")
    ct = COUNTER_TOP
    B((-1.9, 0.05, ct), (1.1, 0.75, ct + 0.1), "IronBlack")
    for i, (x, m) in enumerate(((-1.4, "SpellGlow"), (-0.5, "WandGlow"), (0.4, "ForgeGlow"))):
        frustum((x, 0.4, ct + 0.1), (0.75, 0.42), (0.58, 0.28), 0.22, m)
    # hammer on the counter
    cylb((-4.3, 0.1, ct + 0.08), (-2.9, 0.45, ct + 0.08), 0.07, "WoodWarm", verts=6)
    B((-4.65, -0.05, ct), (-4.2, 0.45, ct + 0.32), "IronBlack", bevel=0.03)
    # recess: furnace right, cooling shelf + tongs left, paper glow left
    shoji_glow(-5.6, -0.9, 1.3, 8.2)
    fx0, fx1, fy0 = 1.2, 5.85, 1.75
    my0, mx0, mx1, mz0, mz1 = fy0, 2.35, 4.75, 3.4, 5.7
    r_in = (mx1 - mx0) / 2
    mcx = (mx0 + mx1) / 2
    B((fx0, fy0, FLOOR - 0.05), (fx1, RECESS_BACK, mz0), "StoneFound", bevel=0.04)
    B((fx0, fy0, mz0), (mx0, RECESS_BACK, OPEN_TOP - 0.15), "StoneFound", bevel=0.04)
    B((mx1, fy0, mz0), (fx1, RECESS_BACK, OPEN_TOP - 0.15), "StoneFound", bevel=0.04)
    arc = [(mcx + r_in * math.cos(math.radians(a)), mz1 + r_in * math.sin(math.radians(a))) for a in range(180, -1, -15)]
    zt_arch = mz1 + r_in + 0.6
    prism_xz([(mx0, zt_arch)] + arc + [(mx1, zt_arch)], fy0, RECESS_BACK, "StoneFound")
    B((mx0, fy0, zt_arch), (mx1, RECESS_BACK, OPEN_TOP - 0.15), "StoneFound")
    ring_xz(mcx, mz1, r_in + 0.42, r_in - 0.02, fy0 - 0.12, fy0 + 0.1, "StoneCurb", segs=12, a0=0, a1=180)
    B((mx0 - 0.3, fy0 - 0.15, mz0 - 0.3), (mx1 + 0.3, fy0 + 0.3, mz0), "StoneCurb", bevel=0.03)
    B((mx0, RECESS_BACK - 0.55, mz0), (mx1, RECESS_BACK - 0.45, mz0 + 1.25), "ForgeGlow")
    B((mx0, RECESS_BACK - 0.5, mz0 + 1.25), (mx1, RECESS_BACK - 0.4, mz1 + r_in), "WoodCharred")
    B((mx0, fy0 + 0.2, mz0 - 0.05), (mx1, RECESS_BACK - 0.5, mz0 + 0.22), "ForgeGlow")
    for k in range(5):
        frustum((mx0 + 0.3 + k * 0.45, fy0 + 0.45 + 0.2 * (k % 2), mz0 + 0.2), (0.4, 0.35), (0.15, 0.12),
                0.25 + 0.12 * (k % 3), "ForgeGlow")
    kit.marker(P + "_FurnaceInner", (mcx, RECESS_BACK - 0.9, mz0 + 0.9), "light", color=FORGE_ORANGE,
               preview_power=120, range=8, brightness=1.0)
    for z in (2.0, 7.4):
        B((fx0 - 0.04, fy0 - 0.07, z), (fx1 + 0.04, RECESS_BACK, z + 0.22), "IronBlack")
    kit.marker(P + "_FurnaceLight", (mcx, fy0 - 0.4, (mz0 + mz1) / 2), "light", color=FORGE_ORANGE,
               preview_power=420, range=18, brightness=2.0)
    # cooling shelf with spell ingots
    sy0, sy1 = 2.0, RECESS_BACK - 0.25
    for x in (-5.5, -1.0):
        B((x - 0.07, sy0, FLOOR), (x + 0.07, sy1, 5.6), "IronBlack")
    ing = ["ForgeGlow", "SpellGlow", "WandGlow", "ForgeGlow", "RuneGlow"]
    for si, z in enumerate((3.9, 5.4)):
        B((-5.57, sy0, z - 0.1), (-0.93, sy1, z), "IronBlack")
        for k in range(5):
            frustum((-5.0 + k * 0.88, 2.4, z), (0.62, 0.36, ), (0.46, 0.22), 0.2, ing[(k + si * 2) % 5])
    # tongs rack above
    B((-5.5, sy1 - 0.2, 7.3), (-1.0, sy1 + 0.05, 7.5), "IronBlack")
    for k, x in enumerate((-5.0, -4.1, -3.2, -2.3, -1.5)):
        for sgn in (-1, 1):
            beam((x + 0.06 * sgn, 2.55, 7.3), (x - 0.03 * sgn, 2.55, 6.15), 0.07, 0.07, "IronBlack", up=(0, 1, 0))
            beam((x - 0.03 * sgn, 2.55, 6.15), (x + 0.12 * sgn, 2.55, 5.65), 0.09, 0.09, "IronBlack", up=(0, 1, 0))
        ring_xz(x, 7.38, 0.14, 0.08, 2.5, 2.6, "IronBlack", segs=6)
    # anvil on a stump, beside the counter (in front of the right bay)
    ax, ay = 7.7, -1.05
    kit.lathe(nm("WoodWarm"), [(0.7, 0), (0.62, 0.2), (0.6, 1.35), (0.62, 1.45), (0, 1.47)], (ax, ay, 0), "WoodWarm", segs=12)
    cylb((ax, ay, 0.2), (ax, ay, 0.32), 0.66, "IronBlack", verts=12)
    anv = [(-0.75, 0), (0.75, 0), (0.75, 0.18), (0.4, 0.35), (0.35, 0.7), (0.85, 0.82), (0.85, 1.15), (-0.55, 1.15),
           (-1.35, 1.02), (-0.6, 0.85), (-0.35, 0.7), (-0.4, 0.35), (-0.75, 0.18)]
    prism_xz([(ax + p[0], 1.47 + p[1]) for p in anv], ay - 0.28, ay + 0.28, "IronBlack")
    cylb((ax + 0.2, ay - 0.6, 2.67), (ax + 0.9, ay - 0.15, 2.67), 0.05, "WoodWarm", verts=6)
    B((ax + 0.05, ay - 0.78, 2.62), (ax + 0.35, ay - 0.42, 2.9), "IronBlack")
    frustum((ax - 0.25, ay, 2.62), (0.5, 0.3), (0.4, 0.2), 0.12, "ForgeGlow")
    # quench tub, left
    qx, qy = -7.7, -1.0
    kit.lathe(nm("WoodWarm"), [(0.72, 0), (0.78, 0.6), (0.82, 1.15), (0.74, 1.17), (0.72, 0.6), (0, 0.6)], (qx, qy, 0),
              "WoodWarm", segs=14)
    for hz in (0.15, 0.9):
        cylb((qx, qy, hz), (qx, qy, hz + 0.1), 0.81 + 0.02 * (hz > 0.5), "IronBlack", verts=14)
    cylb((qx, qy, 0.95), (qx, qy, 1.0), 0.74, "Ink", verts=14)
    for sgn in (-1, 1):
        beam((qx + 0.3 * sgn, qy + 0.1, 0.95), (qx + 0.05 * sgn, qy - 0.55, 2.4), 0.07, 0.07, "IronBlack")
    # orange lanterns: iron cage lanterns
    Uh = lambda y: HISASHI_Z + y * math.tan(math.radians(HISASHI_PITCH))
    for i, sx in enumerate((-1, 1)):
        lx, ly = sx * 8.3, -1.75
        z1 = 9.9
        B((lx - 0.42, ly - 0.42, z1 - 1.35), (lx + 0.42, ly + 0.42, z1 - 0.2), "ForgeGlow")
        for cxs in (-1, 1):
            for cys in (-1, 1):
                B((lx + cxs * 0.47 - 0.06, ly + cys * 0.47 - 0.06, z1 - 1.5), (lx + cxs * 0.47 + 0.06, ly + cys * 0.47 + 0.06, z1 - 0.1),
                  "IronBlack")
        frustum((lx, ly, z1 - 0.2), (1.15, 1.15), (0.3, 0.3), 0.45, "IronBlack")
        B((lx - 0.55, ly - 0.55, z1 - 1.62), (lx + 0.55, ly + 0.55, z1 - 1.45), "IronBlack")
        cylb((lx, ly, z1 + 0.25), (lx, ly, Uh(ly) + 0.06), 0.05, "IronBlack", verts=6)
        kit.marker("%s_Lantern%d" % (P, i + 1), (lx, ly, z1 - 0.8), "light", color=FORGE_ORANGE, preview_power=70,
                   range=14, brightness=1.2)
    shop_markers(P, ow, light_z=7.9)
    shop_collisions(P, W, D, ow, roof["z_ridge_top"])
    col(P + "_Chimney", (cx0 - 0.3, cy0 - 0.3, zt), (cx1 + 0.3, cy1 + 0.3, ctop + 0.8))
    col(P + "_Anvil", (ax - 1.35, ay - 0.75, 0), (ax + 0.9, ay + 0.7, 2.7))
    col(P + "_QuenchTub", (qx - 0.85, qy - 0.85, 0), (qx + 0.85, qy + 0.85, 1.2))
    return dict(W=W, D=D, top=ctop)


# ---------------------------------------------------------------------------
# Build, save, render
# ---------------------------------------------------------------------------
SHOPS = [("SHOP_Spell", build_spell), ("SHOP_Wand", build_wand), ("SHOP_Forge", build_forge)]


def build_all():
    kit.reset_scene()
    info = {}
    for name, fn in SHOPS:
        c = kit.collection(name)
        kit.use_collection(c)
        meta = fn()
        kit.merge_by_material(c, name)
        meshes = [o for o in c.all_objects if o.type == "MESH"]
        mn, mx = kit.bbox(meshes)
        info[name] = dict(
            tris=kit.tri_count(meshes),
            bbox=[[round(v, 2) for v in mn], [round(v, 2) for v in mx]],
            materials=sorted(o.name[len(name) + 1:] for o in meshes),
            markers={o.name: [round(v, 2) for v in o.location] + [o.get("kind")] for o in c.all_objects if o.type == "EMPTY"},
        )
    kit.use_collection(None)
    return info


def _shift(coll, dx):
    for o in coll.all_objects:
        o.location.x += dx


def lamps_for(colls):
    kit.clear_preview_lamps()
    for c in colls:
        for o in c.all_objects:
            if o.type == "EMPTY" and o.get("kind") == "light":
                col_ = o.get("color", "#FFB24A")
                rgb = tuple(int(col_.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4))
                kit.add_lamp("L_" + o.name, o.location.copy(), rgb, float(o.get("preview_power", 40)))


def preview_scene():
    pc = kit.collection("_Preview")
    kit.use_collection(pc)
    kit.box("_Ground", (140, 90, 0.2), (0, -20, -0.1), "StonePave", bevel=0)
    for name, _ in SHOPS:
        c = bpy.data.collections[name]
        kit.box("_Dummy_" + name, (1.6, 0.9, 5.0), (0, VENDOR_Y, FLOOR + 2.5), "Ink", bevel=0.1)
    kit.use_collection(None)
    return pc


def show_only(names):
    for name, _ in SHOPS:
        c = bpy.data.collections[name]
        c.hide_render = name not in names
        c.hide_viewport = name not in names


def preview_emission(level=1.15):
    """Preview only (after saving): AgX clips strong emission to white/salmon; cap it so the accent hues read
    roughly like Roblox Neon. The saved file keeps the kit values."""
    for mname, (hexc, rbx, rough, emit, metal) in kit.PALETTE.items():
        m = bpy.data.materials.get(mname)
        if m and emit > 0:
            m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = min(emit, level)
            if rbx == "Neon":
                m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 0, 1)


def render_shop(name, quick=False):
    res = (1280, 720) if quick else (1600, 900)
    smp = 24 if quick else 48
    short = name.split("_")[1].lower()
    c = bpy.data.collections[name]
    show_only([name])
    dummy = bpy.data.objects["_Dummy_" + name]
    for o in bpy.data.objects:
        if o.name.startswith("_Dummy_"):
            o.hide_render = o is not dummy
    lamps_for([c])
    out = []
    out.append(kit.render(os.path.join(kit.RENDER_DIR, "shops_%s_a_street.png" % short), (7.5, -27.5, 6.0), (0, 0, 13.5),
                          lens=19, res=res, samples=smp))
    out.append(kit.render(os.path.join(kit.RENDER_DIR, "shops_%s_b_counter.png" % short), (2.5, -10.0, 5.0), (0, 1.0, 4.3),
                          lens=24, res=res, samples=smp))
    if short == "forge":
        out.append(kit.render(os.path.join(kit.RENDER_DIR, "shops_forge_d_lane.png"), (-12.0, -20.0, 6.0), (2.0, -1.0, 13.0),
                              lens=20, res=res, samples=smp))
    return out


def render_lineup(quick=False):
    res = (1280, 720) if quick else (1800, 800)
    names = [n for n, _ in SHOPS]
    offs = {"SHOP_Spell": -21.0, "SHOP_Wand": 0.0, "SHOP_Forge": 22.0}
    show_only(names)
    for n in names:
        _shift(bpy.data.collections[n], offs[n])
    for o in bpy.data.objects:
        if o.name.startswith("_Dummy_"):
            o.hide_render = False
            o.location.x += offs[o.name[len("_Dummy_"):]]
    lamps_for([bpy.data.collections[n] for n in names])
    p = kit.render(os.path.join(kit.RENDER_DIR, "shops_c_lineup.png"), (0, -52, 7.5), (0, 0, 14.5), lens=22, res=res,
                   samples=24 if quick else 48)
    for n in names:
        _shift(bpy.data.collections[n], -offs[n])
    for o in bpy.data.objects:
        if o.name.startswith("_Dummy_"):
            o.location.x -= offs[o.name[len("_Dummy_"):]]
    return p


if __name__ == "__main__":
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    quick = "quick" in sys.argv[2:]
    info = build_all()
    blend = kit.save(os.path.join(kit.BLEND_DIR, "Shops.blend"))
    renders = []
    if which != "none":
        preview_scene()
        kit.setup_dusk()
        preview_emission()
        targets = [n for n, _ in SHOPS] if which == "all" else ([] if which == "lineup" else ["SHOP_" + which.capitalize()])
        for n in targets:
            renders += render_shop(n, quick)
        if which in ("all", "lineup"):
            renders.append(render_lineup(quick))
    result = {"blend": blend, "info": {k: {kk: vv for kk, vv in v.items() if kk != "markers"} for k, v in info.items()},
              "renders": renders}
