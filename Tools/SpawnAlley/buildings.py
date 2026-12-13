"""Spawn Alley building kit (machiya modules) -> Assets/Blender/SpawnAlley/Buildings.blend

Run in the Blender window on port 9881:
    python Tools/Blender/bl.py 9881 Tools/SpawnAlley/buildings.py [--norender] [--only A,B] [--noview] [--flex]

Module convention (kit.py): built at the origin, centred on x = 0, front face of the ground-floor wall at y = 0,
building goes back to +y (depth), street at -y, ground z = 0. Each module = one top-level collection, merged per
material into objects named <Module>_<Material>. Markers: 'light', 'lantern_hook', 'plant_hook', 'collision'.

Other scripts may import build_machiya():
    import buildings; buildings.build_machiya("BLD_X", 15, 2, "koshi", seed=3, depth=10, corner=True)
Style numbers follow SPAWN_ALLEY_PLAN.md section 3.
"""
import importlib
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

import kit
importlib.reload(kit)

# ---------------------------------------------------------------------------
# Style numbers (plan section 3)
# ---------------------------------------------------------------------------
DEPTH = 14.0
PLINTH_H = 0.8
PLINTH_OUT = 0.3
HIS_Z = 11.0          # hisashi underside at the facade
HIS_PROJ = 2.5
HIS_DEG = 19.0
WT = {2: 18.5, 3: 25.5}
ROOF_DEG = 24.0
EAVE = 3.0
GABLE = 1.5
POST = 0.7            # corner post (square)
IP = 0.45             # inner post width
FW = 1.3              # front wall layer thickness (y 0..FW), walls >= 1 thick
CORE_Y = 1.2          # solid core starts here (reveal depth of openings ~1.1)
DOOR_W, DOOR_TOP = 5.0, 8.8   # door 8 high x 5 wide (from plinth top 0.8)
KAMOI = (8.8, 9.5)
HIS_BEAM = (10.35, 11.0)

CFG_ROOF = dict(tb=0.15, tt=0.30, r=0.22, sp=1.0, soffit="WoodWarm", fascia="WoodDark", rafters=True,
                purlins=True, courses=3, k=1.0, hafu_h=0.5)
CFG_HIS = dict(tb=0.12, tt=0.22, r=0.19, sp=0.85, soffit="WoodWarm", fascia="WoodDark", rafters=True, disc_n=8)
CFG_KURA = dict(tb=0.2, tt=0.40, r=0.27, sp=1.08, soffit="Plaster", fascia="Plaster", rafters=False,
                purlins=False, courses=4, k=1.2, hafu_h=0.7, hafu_mat="Plaster")
CFG_SMALL = dict(tb=0.12, tt=0.2, r=0.16, sp=0.72, soffit="WoodWarm", fascia="WoodDark", rafters=True,
                 purlins=False, courses=2, k=0.7, hafu_h=0.35)

GLOW_HEX = "#F2A54A"


# ---------------------------------------------------------------------------
# Geometry accumulator: one mesh per material per module
# ---------------------------------------------------------------------------
def _bm_box(mn, mx):
    bm = bmesh.new()
    x0, y0, z0 = mn
    x1, y1, z1 = mx
    v = [bm.verts.new(p) for p in ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                                   (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))]
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        bm.faces.new([v[i] for i in f])
    return bm


def semicircle(r, n=4):
    return [(r * math.cos(math.pi * i / n), r * math.sin(math.pi * i / n)) for i in range(n + 1)]


def circle(r, n=8):
    return [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]


class Mod:
    """Collects geometry per material for one module (collection)."""

    def __init__(self, name):
        self.name = name
        self.coll = kit.collection(name)
        kit.use_collection(self.coll)
        self.geo = {}
        self.M = Matrix.Identity(4)
        self._stack = []

    # transform stack -------------------------------------------------------
    def push(self, M):
        self._stack.append(self.M)
        self.M = self.M @ M

    def pop(self):
        self.M = self._stack.pop()

    # core -------------------------------------------------------------------
    def add_bm(self, mat, bm, recalc=True):
        if mat not in kit.PALETTE:
            raise KeyError("Material %r is not in kit.PALETTE" % mat)
        bmesh.ops.transform(bm, matrix=self.M, verts=bm.verts)
        if recalc:
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        elif self.M.determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.verts.index_update()
        V, F, S = self.geo.setdefault(mat, ([], [], []))
        o = len(V)
        V.extend(tuple(v.co) for v in bm.verts)
        for f in bm.faces:
            F.append([v.index + o for v in f.verts])
            S.append(bool(f.smooth))
        bm.free()

    def box(self, mat, mn, mx, bev=0.0, force_bev=False):
        if any(mx[i] - mn[i] <= 1e-5 for i in range(3)):
            return
        bm = _bm_box(mn, mx)
        dims = sorted(mx[i] - mn[i] for i in range(3))
        if bev > 0 and (dims[0] < 0.3 or dims[2] < 1.5) and not force_bev:
            bev = 0.0   # small parts: no bevel (triangle budget); edges of big parts still catch light
        if bev > 0:
            b = min(bev, 0.4 * min(mx[i] - mn[i] for i in range(3)))
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, segments=1, affect="EDGES", profile=0.5)
        self.add_bm(mat, bm)

    def prism(self, mat, pts, axis, a0, a1):
        """Extrude polygon pts (u, v) along axis from a0 to a1. axis x: (y, z); y: (x, z); z: (x, y)."""
        bm = bmesh.new()

        def P(u, v, w):
            return (w, u, v) if axis == "x" else ((u, w, v) if axis == "y" else (u, v, w))
        bot = [bm.verts.new(P(u, v, a0)) for u, v in pts]
        top = [bm.verts.new(P(u, v, a1)) for u, v in pts]
        bm.faces.new(bot)
        bm.faces.new(top[::-1])
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((bot[i], bot[j], top[j], top[i]))
        self.add_bm(mat, bm)

    def sweep(self, mat, path, prof, up=(0, 0, 1), side=None, caps=True, smooth=True, closed=True):
        """Tube along path with profile (a along side, b along up), CCW profile. caps: True / 'start' / False."""
        bm = bmesh.new()
        rings = []
        n = len(path)
        P = [Vector(p) for p in path]
        for i, p in enumerate(P):
            t = (P[1] - P[0]) if i == 0 else ((P[-1] - P[-2]) if i == n - 1 else (P[i + 1] - P[i - 1]))
            t.normalize()
            if side is not None:
                sv = Vector(side)
                sv = (sv - t * sv.dot(t)).normalized()
                uv = sv.cross(t).normalized()
            else:
                u = Vector(up)
                sv = t.cross(u)
                if sv.length < 1e-6:
                    sv = t.cross(Vector((0, 1, 0)))
                sv.normalize()
                uv = sv.cross(t).normalized()
            rings.append([bm.verts.new(p + sv * a + uv * b) for a, b in prof])
        m = len(prof)
        for A, Bv in zip(rings, rings[1:]):
            for j in range(m if closed else m - 1):
                k = (j + 1) % m
                f = bm.faces.new((A[j], Bv[j], Bv[k], A[k]))
                f.smooth = smooth
        if caps:
            bm.faces.new(rings[0])
            if caps is True:
                bm.faces.new(list(reversed(rings[-1])))
        self.add_bm(mat, bm, recalc=False)

    def cyl(self, mat, p0, p1, r, n=8, smooth=True, caps=True):
        d = Vector(p1) - Vector(p0)
        up = (0, 1, 0) if abs(d.normalized().z) > 0.9 else (0, 0, 1)
        self.sweep(mat, [p0, p1], circle(r, n), up=up, smooth=smooth, caps=caps)

    def marker(self, name, loc, kind, **props):
        kit.use_collection(self.coll)
        p = self.M @ Vector(loc)
        return kit.marker("%s_%s" % (self.name, name), tuple(p), kind, **props)

    def collision(self, what, mn, mx):
        """Invisible collision box as a CUBE empty (drawn cube == the box)."""
        kit.use_collection(self.coll)
        c = self.M @ Vector([(mn[i] + mx[i]) / 2 for i in range(3)])
        e = kit.marker("COL_%s_%s" % (self.name, what), tuple(c), "collision")
        e.empty_display_type = "CUBE"
        e.empty_display_size = 1.0
        e.scale = tuple((mx[i] - mn[i]) / 2 for i in range(3))
        return e

    def wall(self, mat, x0, x1, z0, z1, y0, y1, holes):
        """Box wall with rectangular openings (holes: (x0, x1, z0, z1)), decomposed into columns of boxes."""
        hs = [h for h in holes if h[0] < x1 and h[1] > x0 and h[2] < z1 and h[3] > z0]
        xs = sorted({x0, x1} | {h[i] for h in hs for i in (0, 1) if x0 < h[i] < x1})
        cols = []
        for a, b in zip(xs, xs[1:]):
            mid = (a + b) / 2
            segs, cur = [], z0
            for hz0, hz1 in sorted((h[2], h[3]) for h in hs if h[0] < mid < h[1]):
                if hz0 > cur + 1e-6:
                    segs.append((cur, min(hz0, z1)))
                cur = max(cur, hz1)
            if cur < z1 - 1e-6:
                segs.append((cur, z1))
            if cols and cols[-1][2] == segs:
                cols[-1][1] = b
            else:
                cols.append([a, b, segs])
        for a, b, segs in cols:
            for s0, s1 in segs:
                self.box(mat, (a, y0, s0), (b, y1, s1))

    def finish(self):
        for mname, (V, F, S) in sorted(self.geo.items()):
            nm = "%s_%s" % (self.name, mname)
            me = bpy.data.meshes.new(nm)
            me.from_pydata(V, [], F)
            if len(me.polygons) == len(S):
                me.polygons.foreach_set("use_smooth", S)
            me.validate()
            me.update()
            ob = bpy.data.objects.new(nm, me)
            me.materials.append(kit.mat(mname))
            if kit.PALETTE[mname][3] > 0:
                ob.visible_shadow = False
            self.coll.objects.link(ob)
        kit.merge_by_material(self.coll, self.name)
        return self.coll


def slope_frame(origin, ang_deg):
    """Local (u, s, h): u along x, s up-slope toward +y, h along the roof normal."""
    a = math.radians(ang_deg)
    c, s = math.cos(a), math.sin(a)
    ox, oy, oz = origin
    return Matrix(((1, 0, 0, ox), (0, c, -s, oy), (0, s, c, oz), (0, 0, 0, 1)))


def mirror_y(yc):
    return Matrix(((1, 0, 0, 0), (0, -1, 0, 2 * yc), (0, 0, 1, 0), (0, 0, 0, 1)))


def mirror_x():
    return Matrix(((-1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1)))


# ---------------------------------------------------------------------------
# Roof parts
# ---------------------------------------------------------------------------
def tile_row(B, u, s0, s1, h, r, cap=True):
    """Round sleeve-tile row: open half tube (no hidden faces), eave end capped unless an end disc hides it."""
    B.sweep("RoofTile", [(u, s0, h - 0.02), (u, s1, h - 0.02)], semicircle(r, 4), closed=False,
            caps="start" if cap else False)


def roof_slope(B, x0, x1, L, cfg, s_wall, verge=(False, False), rafters=True, discs=True):
    """One tiled slope in the current slope frame (u, s, h). Eave edge at s = 0, wall line at s = s_wall."""
    tb, tt, r, sp = cfg["tb"], cfg["tt"], cfg["r"], cfg["sp"]
    T = tb + tt
    B.box(cfg["soffit"], (x0, 0, 0), (x1, L, tb))
    B.box("RoofTileDark", (x0, -0.14, tb), (x1, L, T))
    B.box(cfg["fascia"], (x0, 0, -0.24), (x1, 0.17, tb + 0.03), bev=0.02)
    m0 = x0 + (0.62 if verge[0] else 0.1)
    m1 = x1 - (0.62 if verge[1] else 0.1)
    n = max(1, int(round((m1 - m0) / sp)))
    step = (m1 - m0) / n
    for i in range(n):
        u = m0 + step * (i + 0.5)
        tile_row(B, u, -0.1 if discs else -0.14, L, T, r, cap=not discs)
        if discs:
            B.sweep("RoofTile", [(u, -0.24, T), (u, -0.08, T)], circle(r * 1.22, cfg.get("disc_n", 6)), caps="start",
                    smooth=False)
    if rafters and cfg.get("rafters", True):
        nr = max(2, int(round((x1 - x0) / 1.25)))
        st = (x1 - x0) / nr
        for i in range(nr):
            u = x0 + st * (i + 0.5)
            B.box("WoodDark", (u - 0.1, 0.18, -0.24), (u + 0.1, s_wall + 0.4, 0.01))
    hh = cfg.get("hafu_h", 0.5)
    hm = cfg.get("hafu_mat", "WoodDark")
    for side, on in ((0, verge[0]), (1, verge[1])):
        if not on:
            continue
        xa, xb = (x0 - 0.02, x0 + 0.2) if side == 0 else (x1 - 0.2, x1 + 0.02)
        B.box(hm, (xa, -0.05, -hh), (xb, L, T + 0.05), bev=0.03)
        uc = x0 + 0.3 if side == 0 else x1 - 0.3
        tile_row(B, uc, -0.1 if discs else -0.14, L, T, r * 1.15, cap=not discs)
        if discs:
            B.sweep("RoofTile", [(uc, -0.24, T + 0.02), (uc, -0.08, T + 0.02)], circle(r * 1.35, 6), caps="start",
                    smooth=False)


def onigawara(B, x_out, x_in, yc, zb, k=1.0):
    """Ridge end tile (plate in the YZ plane) between x_in and x_out, base centre (yc, zb)."""
    pts = [(-1.0, 0), (1.0, 0), (0.95, 1.05), (1.2, 1.62), (0.78, 1.5), (0.52, 1.82), (0, 1.95),
           (-0.52, 1.82), (-0.78, 1.5), (-1.2, 1.62), (-0.95, 1.05)]
    pts = [(yc + a * k, zb + b * k * 1.15) for a, b in pts]
    B.prism("RoofRidge", pts, "x", min(x_in, x_out), max(x_in, x_out))
    # raised round boss on the outer face
    d = 1 if x_out > x_in else -1
    B.cyl("RoofTile", (x_out - d * 0.02, yc, zb + 1.1 * k), (x_out + d * 0.1, yc, zb + 1.1 * k), 0.38 * k, n=10)


def gable_roof(B, W, D, wt, cfg=CFG_ROOF, ang=ROOF_DEG, eave=EAVE, gable=(GABLE, GABLE),
               rafters=(True, False), oni=(True, True), verge=(True, True), purlins=True):
    """Kirizuma roof, ridge along x, over walls x in [-W/2, W/2], y in [0, D], wall top wt (underside at wall)."""
    a = math.radians(ang)
    ta, ca = math.tan(a), math.cos(a)
    tb, tt = cfg["tb"], cfg["tt"]
    T = tb + tt
    xl, xr = -W / 2 - gable[0], W / 2 + gable[1]
    L = (eave + D / 2) / ca + T * ta
    s_wall = eave / ca
    for back in (False, True):
        M = slope_frame((0, -eave, wt - eave * ta), ang)
        if back:
            M = mirror_y(D / 2) @ M
        B.push(M)
        roof_slope(B, xl, xr, L, cfg, s_wall, verge=verge, rafters=rafters[1 if back else 0],
                   discs=(not back) or rafters[1])
        B.pop()
    yc = D / 2
    z_ta = wt + (D / 2) * ta + T / ca
    k = cfg.get("k", 1.0)
    # ridge: base, stacked noshi courses, round cap
    B.box("RoofRidge", (xl + 0.25, yc - 0.75 * k, z_ta - 0.6 * k), (xr - 0.25, yc + 0.75 * k, z_ta + 0.1), bev=0.03)
    z = z_ta + 0.1
    for i in range(cfg.get("courses", 3)):
        hw = (0.62 - 0.05 * i) * k
        h = 0.25 * k
        B.box("RoofRidge", (xl + 0.3, yc - hw, z), (xr - 0.3, yc + hw, z + h), bev=0.035)
        z += h
    rc = 0.4 * k
    B.sweep("RoofTile", [(xl + 0.32, yc, z - 0.03), (xr - 0.32, yc, z - 0.03)], semicircle(rc, 6))
    zb = z_ta - 0.6 * k
    if oni[0]:
        onigawara(B, xl + 0.02, xl + 0.4 * k, yc, zb, k)
    if oni[1]:
        onigawara(B, xr - 0.02, xr - 0.4 * k, yc, zb, k)
    # purlin ends showing under the gable overhang
    if purlins and cfg.get("purlins", True):
        for side, g in ((-1, gable[0]), (1, gable[1])):
            if g < 0.6:
                continue
            for yp in (D / 2, D / 4, 3 * D / 4):
                hw = 0.25
                ztop = wt + (min(yp, D - yp) - (0.0 if abs(yp - D / 2) > 0.1 else hw)) * ta - 0.02
                if abs(yp - D / 2) > 0.1:
                    ztop = wt + (min(yp - hw, D - yp - hw)) * ta - 0.02
                xa, xb = W / 2 - 0.1, W / 2 + g - 0.3
                if side < 0:
                    xa, xb = -xb, -xa
                B.box("WoodDark", (xa, yp - hw, ztop - 0.5), (xb, yp + hw, ztop), bev=0.03)
    return z_ta, z + rc


def hisashi(B, x0, x1, z=HIS_Z, proj=HIS_PROJ, ang=HIS_DEG, cfg=CFG_HIS, brackets=(), keta=True,
            ends=(True, True)):
    """Pent roof on the facade (wall face y = 0). Returns keta bottom z (for hooks)."""
    a = math.radians(ang)
    ta, ca = math.tan(a), math.cos(a)
    T = cfg["tb"] + cfg["tt"]
    L = proj / ca + 0.35
    B.push(slope_frame((0, -proj, z - proj * ta), ang))
    roof_slope(B, x0, x1, L, cfg, proj / ca, rafters=cfg.get("rafters", True))
    if cfg.get("rafters", True):
        for xe, on in ((x0, ends[0]), (x1, ends[1])):
            if on:
                xa, xb = (xe, xe + 0.14) if xe == x0 else (xe - 0.14, xe)
                B.box("WoodDark", (xa, -0.05, -0.22), (xb, L - 0.3, T + 0.04), bev=0.02)
    B.pop()
    # flashing ridge where the hisashi meets the wall
    z_top_wall = z + T / ca
    zf0 = z_top_wall - 0.45 * ta - 0.14
    zf1 = z_top_wall + 0.32
    B.box("RoofRidge", (x0, -0.45, zf0), (x1, 0.06, zf1), bev=0.03)
    B.sweep("RoofTile", [(x0 + 0.02, -0.2, zf1 - 0.02), (x1 - 0.02, -0.2, zf1 - 0.02)], semicircle(0.2, 4))
    kb = None
    if keta:
        dr = 0.25 / ca
        kt = z - (proj - 0.47) * ta - dr
        kb = kt - 0.38
        B.box("WoodDark", (x0 + 0.02, -proj + 0.12, kb), (x1 - 0.02, -proj + 0.47, kt), bev=0.03)
        for bx in brackets:
            B.box("WoodDark", (bx - 0.18, -proj + 0.02, kb - 0.34), (bx + 0.18, 0.15, kb + 0.01), bev=0.03)
    return kb, zf1 + 0.2


# ---------------------------------------------------------------------------
# Facade parts
# ---------------------------------------------------------------------------
def backing(B, x0, x1, z0, z1, mat):
    B.box(mat, (x0 - 0.05, 1.06, z0 - 0.05), (x1 + 0.05, CORE_Y + 0.02, z1 + 0.05))


def koshi_lattice(B, x0, x1, z0, z1, back="WoodCharred"):
    """Kyoto oyako-goshi: bengara frame, thick full bars, thin bars in the top band."""
    backing(B, x0, x1, z0, z1, back)
    m = "WoodBengara"
    B.box(m, (x0, -0.08, z0), (x0 + 0.22, 0.4, z1), bev=0.02)
    B.box(m, (x1 - 0.22, -0.08, z0), (x1, 0.4, z1), bev=0.02)
    B.box(m, (x0, -0.08, z0), (x1, 0.4, z0 + 0.25), bev=0.02)
    B.box(m, (x0, -0.08, z1 - 0.25), (x1, 0.4, z1), bev=0.02)
    zt = z1 - 1.65
    B.box(m, (x0 + 0.22, 0.02, zt), (x1 - 0.22, 0.32, zt + 0.16))
    B.box(m, (x0 + 0.22, 0.3, z0 + (z1 - z0) * 0.32), (x1 - 0.22, 0.44, z0 + (z1 - z0) * 0.32 + 0.14))
    a, b = x0 + 0.22, x1 - 0.22
    n = max(2, int(round((b - a) / 0.6)))
    st = (b - a) / n
    cs = [a + st * (i + 0.5) for i in range(n)]
    for c in cs:
        B.box(m, (c - 0.1, -0.05, z0 + 0.25), (c + 0.1, 0.3, z1 - 0.25))
    for c0, c1 in zip(cs, cs[1:]):
        for f in (1 / 3, 2 / 3):
            c = c0 + (c1 - c0) * f
            B.box(m, (c - 0.04, 0.0, zt + 0.16), (c + 0.04, 0.24, z1 - 0.25))


def sliding_door(B, x0, x1, z0, z1, paper="PaperShoji"):
    """Two sliding lattice/shoji doors on two tracks inside the opening, wood jambs."""
    B.box("WoodDark", (x0, -0.02, z0), (x0 + 0.16, FW, z1))
    B.box("WoodDark", (x1 - 0.16, -0.02, z0), (x1, FW, z1))
    B.box("WoodDark", (x0, 0.2, z0), (x1, 1.2, z0 + 0.12))                    # threshold
    w = (x1 - x0 - 0.32) / 2 + 0.08
    for i, (xa, ya) in enumerate(((x0 + 0.16, 0.5), (x1 - 0.16 - w, 0.68))):
        xb, yb = xa + w, ya + 0.16
        zz0 = z0 + 0.12
        m = "WoodWarm"
        B.box(m, (xa, ya, zz0), (xa + 0.26, yb, z1), bev=0.02)
        B.box(m, (xb - 0.26, ya, zz0), (xb, yb, z1), bev=0.02)
        B.box(m, (xa, ya, z1 - 0.28), (xb, yb, z1))
        B.box(m, (xa + 0.26, ya + 0.03, zz0), (xb - 0.26, yb - 0.03, zz0 + 2.1))   # kick board
        B.box(m, (xa, ya, zz0 + 2.1), (xb, yb, zz0 + 2.35))
        B.box(paper, (xa + 0.2, yb - 0.05, zz0 + 2.3), (xb - 0.2, yb - 0.01, z1 - 0.22))
        nv = 4
        for j in range(1, nv):
            c = xa + 0.26 + (w - 0.52) * j / nv
            B.box(m, (c - 0.035, ya + 0.02, zz0 + 2.35), (c + 0.035, yb - 0.05, z1 - 0.28))
        for j in range(1, 5):
            c = zz0 + 2.35 + (z1 - 0.28 - zz0 - 2.35) * j / 5
            B.box(m, (xa + 0.26, ya + 0.02, c - 0.035), (xb - 0.26, yb - 0.05, c + 0.035))


def board_door(B, x0, x1, z0, z1):
    """Closed sliding plank doors (residential)."""
    B.box("WoodDark", (x0, -0.02, z0), (x0 + 0.16, FW, z1))
    B.box("WoodDark", (x1 - 0.16, -0.02, z0), (x1, FW, z1))
    B.box("WoodDark", (x0, 0.2, z0), (x1, 1.2, z0 + 0.12))
    w = (x1 - x0 - 0.32) / 2 + 0.08
    for i, (xa, ya) in enumerate(((x0 + 0.16, 0.5), (x1 - 0.16 - w, 0.68))):
        xb, yb = xa + w, ya + 0.16
        zz0 = z0 + 0.12
        np_ = 4
        for j in range(np_):
            pa = xa + w * j / np_
            B.box("WoodWarm", (pa + 0.015, ya, zz0), (pa + w / np_ - 0.015, yb, z1))
        B.box("WoodCharred", (xa, yb - 0.04, zz0), (xb, yb + 0.02, z1))
        for zz in (zz0 + 0.8, zz0 + 3.6, z1 - 0.9):
            B.box("WoodDark", (xa + 0.05, ya - 0.08, zz), (xb - 0.05, ya + 0.01, zz + 0.22), bev=0.02)
        hx = xb - 0.45 if i == 0 else xa + 0.45
        B.box("IronBlack", (hx - 0.08, ya - 0.06, zz0 + 4.2), (hx + 0.08, ya + 0.01, zz0 + 4.9), bev=0.02)


def amado(B, x0, x1, z0, z1):
    """Closed dark rain shutters: framed panels with horizontal battens."""
    n = max(1, int(round((x1 - x0) / 1.9)))
    pw = (x1 - x0) / n
    for i in range(n):
        a, b = x0 + pw * i, x0 + pw * (i + 1)
        B.box("WoodDark", (a, 0.25, z0), (a + 0.16, 0.58, z1), bev=0.02)
        B.box("WoodDark", (b - 0.16, 0.25, z0), (b, 0.58, z1), bev=0.02)
        B.box("WoodDark", (a, 0.25, z0), (b, 0.58, z0 + 0.2), bev=0.02)
        B.box("WoodDark", (a, 0.25, z1 - 0.2), (b, 0.58, z1), bev=0.02)
        B.box("WoodCharred", (a + 0.1, 0.33, z0 + 0.1), (b - 0.1, 0.52, z1 - 0.1))
        k = int((z1 - z0) / 1.25)
        for j in range(1, k):
            zz = z0 + (z1 - z0) * j / k
            B.box("WoodDark", (a + 0.16, 0.28, zz - 0.05), (b - 0.16, 0.34, zz + 0.05))


def kumiko(B, x0, x1, z0, z1, nx=3, nz=2):
    """Thin shoji frame grid just in front of a paper backing (so the paper reads as shoji, not wall)."""
    y0, y1 = 0.96, 1.04
    for i in range(1, nx + 1):
        c = x0 + (x1 - x0) * i / (nx + 1)
        B.box("WoodWarm", (c - 0.035, y0, z0), (c + 0.035, y1, z1))
    for j in range(1, nz + 1):
        c = z0 + (z1 - z0) * j / (nz + 1)
        B.box("WoodWarm", (x0, y0, c - 0.035), (x1, y1, c + 0.035))


def renji_window(B, x0, x1, z0, z1, back="ShojiUnlit"):
    backing(B, x0, x1, z0, z1, back)
    if back in ("ShojiUnlit", "PaperShoji"):
        kumiko(B, x0, x1, z0, z1, nx=max(2, int((x1 - x0) / 1.1)), nz=1)
    B.box("WoodDark", (x0 - 0.16, -0.1, z0 - 0.16), (x1 + 0.16, 0.12, z0 + 0.02), bev=0.02)
    B.box("WoodDark", (x0 - 0.16, -0.1, z1 - 0.02), (x1 + 0.16, 0.12, z1 + 0.16), bev=0.02)
    n = max(3, int(round((x1 - x0) / 0.32)))
    for i in range(1, n):
        x = x0 + (x1 - x0) * i / n
        B.cyl("Bamboo", (x, 0.3, z0 - 0.01), (x, 0.3, z1 + 0.01), 0.055, n=5, caps=False)


def mushiko(B, x0, x1, z0, z1, back="WoodCharred"):
    """Plaster slat window (mushiko-mado): thick plaster slats + raised plaster lip."""
    backing(B, x0, x1, z0, z1, back)
    n = max(3, int(round((x1 - x0) / 0.62)))
    st = (x1 - x0) / n
    for i in range(1, n):
        c = x0 + st * i
        B.box("Plaster", (c - 0.15, 0.1, z0 - 0.02), (c + 0.15, 0.8, z1 + 0.02))
    lip = 0.3
    B.box("Plaster", (x0 - lip, -0.1, z0 - lip), (x0 + 0.02, 0.1, z1 + lip), bev=0.06)
    B.box("Plaster", (x1 - 0.02, -0.1, z0 - lip), (x1 + lip, 0.1, z1 + lip), bev=0.06)
    B.box("Plaster", (x0 - lip, -0.1, z1 - 0.02), (x1 + lip, 0.1, z1 + lip), bev=0.06)
    B.box("Plaster", (x0 - lip, -0.16, z0 - lip), (x1 + lip, 0.1, z0 + 0.02), bev=0.06)


def koshi_window(B, x0, x1, z0, z1, back="ShojiUnlit"):
    """Projecting bengara lattice window on an upper floor (deg-koshi)."""
    backing(B, x0, x1, z0, z1, back)
    if back in ("ShojiUnlit", "PaperShoji"):
        kumiko(B, x0, x1, z0, z1, nx=max(2, int((x1 - x0) / 1.2)), nz=2)
    m = "WoodBengara"
    B.box(m, (x0 - 0.22, -0.6, z0 - 0.05), (x0 + 0.03, 0.3, z1 + 0.05), bev=0.02)
    B.box(m, (x1 - 0.03, -0.6, z0 - 0.05), (x1 + 0.22, 0.3, z1 + 0.05), bev=0.02)
    B.box("WoodDark", (x0 - 0.35, -0.75, z0 - 0.3), (x1 + 0.35, 0.3, z0 + 0.02), bev=0.03)   # sill board
    B.box("WoodDark", (x0 - 0.35, -0.75, z1 - 0.02), (x1 + 0.35, 0.3, z1 + 0.22), bev=0.03)  # head board
    n = max(3, int(round((x1 - x0) / 0.42)))
    st = (x1 - x0) / n
    for i in range(1, n):
        c = x0 + st * i
        B.box(m, (c - 0.07, -0.5, z0), (c + 0.07, -0.3, z1))
    for f in (0.3, 0.72):
        zz = z0 + (z1 - z0) * f
        B.box(m, (x0, -0.3, zz - 0.05), (x1, -0.18, zz + 0.05))
    # side cheeks close the projecting box
    B.box(m, (x0 - 0.22, -0.6, z0), (x0 + 0.03, -0.45, z1))
    B.box(m, (x1 - 0.03, -0.6, z0), (x1 + 0.22, -0.45, z1))


def shoji_window(B, x0, x1, z0, z1, glow_idx=(), n=4):
    """Sliding shoji panels in an upper opening (lit ones use WindowGlow)."""
    B.box("WoodDark", (x0, -0.02, z0), (x1, FW, z0 + 0.16))
    B.box("WoodDark", (x0, -0.02, z1 - 0.16), (x1, FW, z1))
    pw = (x1 - x0) / n
    for i in range(n):
        ya = 0.5 if i % 2 == 0 else 0.66
        xa, xb = x0 + pw * i - (0.04 if i else 0), x0 + pw * (i + 1) + (0.04 if i < n - 1 else 0)
        za, zb = z0 + 0.16, z1 - 0.16
        m = "WoodWarm"
        paper = "WindowGlow" if i in glow_idx else "ShojiUnlit"
        B.box(paper, (xa + 0.1, ya + 0.1, za + 0.1), (xb - 0.1, ya + 0.14, zb - 0.1))
        B.box(m, (xa, ya, za), (xa + 0.13, ya + 0.14, zb))
        B.box(m, (xb - 0.13, ya, za), (xb, ya + 0.14, zb))
        B.box(m, (xa, ya, za), (xb, ya + 0.14, za + 0.15))
        B.box(m, (xa, ya, zb - 0.15), (xb, ya + 0.14, zb))
        for j in (1, 2):
            c = xa + (xb - xa) * j / 3
            B.box(m, (c - 0.03, ya + 0.02, za), (c + 0.03, ya + 0.1, zb))
        for j in (1, 2, 3):
            c = za + (zb - za) * j / 4
            B.box(m, (xa, ya + 0.02, c - 0.03), (xb, ya + 0.1, c + 0.03))


def balcony(B, x0, x1, zf, depth, rail_h=2.4, sides=(True, True)):
    """Small wooden balcony with railing on the facade. Returns rail top z."""
    B.box("WoodDark", (x0, -depth, zf), (x1, 0.05, zf + 0.22), bev=0.03)
    for bx in (x0 + 0.3, x1 - 0.3):
        B.box("WoodDark", (bx - 0.14, -depth + 0.1, zf - 0.34), (bx + 0.14, 0.1, zf), bev=0.02)
    zt = zf + 0.22 + rail_h
    yf0, yf1 = -depth + 0.05, -depth + 0.25
    m = "WoodWarm"
    npst = max(2, int(math.ceil((x1 - x0) / 2.2)) + 1)
    for i in range(npst):
        px = x0 + 0.12 + (x1 - x0 - 0.24) * i / (npst - 1)
        B.box(m, (px - 0.1, yf0, zf + 0.22), (px + 0.1, yf1, zt), bev=0.02)
    B.box(m, (x0, yf0 - 0.04, zt - 0.16), (x1, yf1 + 0.04, zt + 0.02), bev=0.02)
    B.box(m, (x0, yf0 + 0.03, zf + 0.34), (x1, yf1 - 0.03, zf + 0.48))
    nb = int((x1 - x0) / 0.34)
    for i in range(1, nb):
        px = x0 + (x1 - x0) * i / nb
        B.box(m, (px - 0.035, yf0 + 0.06, zf + 0.48), (px + 0.035, yf1 - 0.06, zt - 0.16))
    for side, on in ((0, sides[0]), (1, sides[1])):
        if not on:
            continue
        xa = x0 if side == 0 else x1 - 0.2
        B.box(m, (xa, -depth, zt - 0.16), (xa + 0.2, 0.05, zt + 0.02), bev=0.02)
        B.box(m, (xa + 0.03, -depth, zf + 0.34), (xa + 0.17, 0.05, zf + 0.48))
        for f in (0.33, 0.66):
            B.box(m, (xa + 0.06, -depth + depth * f - 0.035, zf + 0.48),
                  (xa + 0.14, -depth + depth * f + 0.035, zt - 0.16))
    return zt


def inuyarai(B, x0, x1):
    """Curved bamboo skirt: 2 high, curving out 1.2 at the ground."""
    def yz(z):
        return -0.22 - 1.2 * (1 - z / 2.0) ** 2
    zs = [0.03, 0.55, 1.2, 2.0]
    n = max(3, int(round((x1 - x0) / 0.3)))
    prof = [(-0.07, 0.03), (0.0, -0.035), (0.07, 0.03)]
    for i in range(n + 1):
        x = x0 + 0.08 + (x1 - x0 - 0.16) * i / n
        B.sweep("BambooDry", [(x, yz(z), z) for z in zs], prof, side=(1, 0, 0), smooth=False)
    B.cyl("Bamboo", (x0, -0.15, 2.0), (x1, -0.15, 2.0), 0.07, n=6)
    B.cyl("Bamboo", (x0 + 0.02, yz(1.0) - 0.085, 1.0), (x1 - 0.02, yz(1.0) - 0.085, 1.0), 0.06, n=6)
    B.cyl("Bamboo", (x0 + 0.02, -1.42, 0.07), (x1 - 0.02, -1.42, 0.07), 0.07, n=6)


def noren(B, x0, x1, ztop, mat="NorenIndigo", zbot=6.0):
    """Split shop curtain hanging from a rod in front of the door, crest on the middle panel."""
    y = -0.5
    B.cyl("Bamboo", (x0 - 0.25, y, ztop), (x1 + 0.25, y, ztop), 0.07, n=6)
    for xh in (x0 - 0.15, x1 + 0.15):
        B.box("IronBlack", (xh - 0.05, y - 0.05, ztop - 0.02), (xh + 0.05, -0.1, ztop + 0.08))
    n = 3
    gap = 0.08
    w = (x1 - x0 - gap * (n - 1)) / n
    for i in range(n):
        a = x0 + i * (w + gap)
        B.box(mat, (a, y - 0.03, zbot), (a + w, y + 0.03, ztop - 0.04))
    cx = (x0 + x1) / 2
    zc = zbot + (ztop - zbot) * 0.5
    B.cyl("NorenPrint", (cx, y - 0.075, zc), (cx, y - 0.035, zc), min(0.55, w * 0.3), n=12, smooth=False)


# ---------------------------------------------------------------------------
# Ground-floor bays
# ---------------------------------------------------------------------------
def bays_layout(W, bays):
    x0, x1 = -W / 2 + POST, W / 2 - POST
    span = x1 - x0
    n = len(bays)
    fixed = sum(b["w"] for b in bays if b.get("w"))
    wsum = sum(b.get("weight", 1.0) for b in bays if not b.get("w")) or 1.0
    free = span - IP * (n - 1) - fixed
    out, x = [], x0
    for b in bays:
        w = b["w"] if b.get("w") else free * b.get("weight", 1.0) / wsum
        out.append((x, x + w, b))
        x += w + IP
    return out


FRONT_PRESETS = {
    # ground floor bays per front style; door width fixed (5), others share the rest
    "koshi": [dict(k="koshi", inu=True, glow=True), dict(k="koshi", inu=True), dict(k="door", w=DOOR_W)],
    "koshi_narrow": [dict(k="door", w=DOOR_W), dict(k="koshi", inu=True, glow=True)],
    "shutter": [dict(k="amado", inu=True), dict(k="boarddoor", w=DOOR_W), dict(k="amado")],
    "tall": [dict(k="koshi", glow=True), dict(k="door", w=DOOR_W), dict(k="plaster_win", weight=0.6)],
    "corner": [dict(k="amado"), dict(k="door", w=DOOR_W), dict(k="koshi", glow=True, inu=True)],
}


def fit_bays(W, bays):
    """Drop/merge bays so every bay is at least ~2.4 wide (width 10..24 support)."""
    bays = [dict(b) for b in bays]
    while True:
        lay = bays_layout(W, bays)
        small = [i for i, (a, b, d) in enumerate(lay) if (b - a) < 2.4 and not d.get("w")]
        if not small or len(bays) <= 1:
            return lay
        bays.pop(small[-1])


# ---------------------------------------------------------------------------
# Machiya builder
# ---------------------------------------------------------------------------
def build_machiya(name, width, storeys=2, front="koshi", seed=1, depth=DEPTH, corner=False, **opts):
    """Build one machiya module into collection `name`.
    width 10..24, depth 8..16, storeys 2 or 3, front: preset name (FRONT_PRESETS) or a bay list.
    corner=True: both short ends get decorated gables (timber in plaster) and finished side walls.
    opts: noren (material or None), upper (list of window dicts, see default_upper), core_mat,
          balcony2 (bool), side_balcony3 (bool), glow_upper (bool)."""
    rng = random.Random(seed)
    W, D = float(width), float(depth)
    wt = WT[storeys]
    B = Mod(name)
    a = math.radians(ROOF_DEG)
    ta = math.tan(a)
    core_mat = opts.get("wall_mat", "Plaster")
    hooks, lights = [], []

    # plinth + core -------------------------------------------------------
    B.box("StoneFound", (-W / 2, -PLINTH_OUT, 0), (W / 2, D, PLINTH_H), bev=0.06)
    core = [(CORE_Y, PLINTH_H - 0.05), (D, PLINTH_H - 0.05), (D, wt), (D / 2, wt + D / 2 * ta),
            (CORE_Y, wt + CORE_Y * ta)]
    B.prism(core_mat, core, "x", -W / 2, W / 2)
    # wedge that closes the front wall top up to the roof underside
    B.prism(core_mat, [(0.02, wt - 0.3), (CORE_Y + 0.05, wt - 0.3), (CORE_Y + 0.05, wt + (CORE_Y + 0.05) * ta),
                        (0.02, wt + 0.02 * ta)], "x", -W / 2 + 0.01, W / 2 - 0.01)

    # ground floor bays ---------------------------------------------------------
    bays = FRONT_PRESETS[front] if isinstance(front, str) else front
    lay = fit_bays(W, bays)
    holes = []
    door_x = None
    inu_bays = []
    glow_lattice = None
    for (x0, x1, b) in lay:
        k = b["k"]
        if k == "door":
            holes.append((x0, x1, PLINTH_H, DOOR_TOP))
            sliding_door(B, x0, x1, PLINTH_H, DOOR_TOP, paper="PaperShoji")
            door_x = (x0, x1)
            nm = opts.get("noren", "NorenIndigo")
            if nm:
                noren(B, x0 + 0.25, x1 - 0.25, DOOR_TOP - 0.1, nm)
            B.box("StonePaveWarm", (x0 + 0.35, -1.3, 0), (x1 - 0.35, -PLINTH_OUT + 0.05, 0.45), bev=0.08)
        elif k == "boarddoor":
            holes.append((x0, x1, PLINTH_H, DOOR_TOP))
            board_door(B, x0, x1, PLINTH_H, DOOR_TOP)
            door_x = (x0, x1)
            B.box("StonePaveWarm", (x0 + 0.35, -1.3, 0), (x1 - 0.35, -PLINTH_OUT + 0.05, 0.45), bev=0.08)
        elif k == "koshi":
            holes.append((x0, x1, 1.3, DOOR_TOP))
            glow = b.get("glow") and opts.get("glow_ground", True)
            koshi_lattice(B, x0, x1, 1.3, DOOR_TOP, back="WindowGlow" if glow else "WoodCharred")
            if glow and glow_lattice is None:
                glow_lattice = (x0 + x1) / 2
        elif k == "amado":
            holes.append((x0, x1, 1.3, DOOR_TOP))
            amado(B, x0, x1, 1.3, DOOR_TOP)
        elif k == "plaster_win":
            cx = (x0 + x1) / 2
            hw = min(1.1, (x1 - x0) / 2 - 0.5)
            holes.append((cx - hw, cx + hw, 4.4, 6.9))
            renji_window(B, cx - hw, cx + hw, 4.4, 6.9, back="ShojiUnlit")
        if b.get("inu") and k in ("koshi", "amado", "plaster", "plaster_win"):
            inuyarai(B, x0 + 0.05, x1 - 0.05)
            inu_bays.append((x0, x1))
    # inner posts, sill, head beam, hisashi beam
    zp_top = HIS_BEAM[0]
    for (a0, a1, _), (b0, b1, _) in zip(lay, lay[1:]):
        xm = (a1 + b0) / 2
        B.box("WoodDark", (xm - IP / 2, -0.12, PLINTH_H), (xm + IP / 2, 0.35, zp_top), bev=0.03)
    for (x0, x1, b) in lay:
        if b["k"] not in ("door", "boarddoor"):
            B.box("WoodDark", (x0 - 0.2, -0.12, PLINTH_H), (x1 + 0.2, 0.3, 1.3), bev=0.03)
    B.box("WoodDark", (-W / 2 + 0.3, -0.15, KAMOI[0]), (W / 2 - 0.3, 0.3, KAMOI[1]), bev=0.03)
    B.box("WoodDark", (-W / 2 + 0.3, -0.22, HIS_BEAM[0]), (W / 2 - 0.3, 0.3, HIS_BEAM[1]), bev=0.03)

    # upper floors --------------------------------------------------------------
    upper = opts.get("upper") or default_upper(W, storeys, front, rng)
    for wdef in upper:
        t = wdef["t"]
        x0, x1 = wdef["x"]
        z0, z1 = wdef["z"]
        bk = wdef.get("back", "WoodCharred")
        if t == "mushiko":
            holes.append((x0, x1, z0, z1))
            mushiko(B, x0, x1, z0, z1, back=bk)
        elif t == "koshi_win":
            holes.append((x0, x1, z0, z1))
            koshi_window(B, x0, x1, z0, z1, back=bk)
        elif t == "shoji":
            holes.append((x0, x1, z0, z1))
            shoji_window(B, x0, x1, z0, z1, glow_idx=wdef.get("glow", ()), n=wdef.get("n", 4))
        elif t == "amado":
            holes.append((x0, x1, z0, z1))
            amado(B, x0, x1, z0, z1)
        if bk == "WindowGlow" or wdef.get("glow"):
            lights.append(((x0 + x1) / 2, -0.9, (z0 + z1) / 2))
    # front wall layer with all openings
    B.wall(core_mat, -W / 2, W / 2, PLINTH_H, wt, 0.0, FW, holes)

    # corner posts (front; back too when corner) -------------------------------
    prt = 0.1 if corner else 0.0
    beam_top = wt - 0.263 if True else wt
    post_top = beam_top - 0.55
    for sx in (-1, 1):
        xa, xb = sorted((sx * (W / 2 - POST + prt), sx * (W / 2 + prt)))
        B.box("WoodDark", (xa, -0.2, PLINTH_H), (xb, 0.5, post_top), bev=0.04)
        if corner:
            B.box("WoodDark", (xa, D - 0.6, PLINTH_H), (xb, D + 0.1, wt - 0.2), bev=0.04)
    # eave beam (front) under the rafters
    B.box("WoodDark", (-W / 2, -0.3, beam_top - 0.6), (W / 2, 0.1, beam_top), bev=0.03)
    if storeys == 3:
        B.box("WoodDark", (-W / 2 + 0.3, -0.2, WT[2] - 0.3), (W / 2 - 0.3, 0.3, WT[2] + 0.35), bev=0.03)

    # hisashi -----------------------------------------------------------------
    kb, _ = hisashi(B, -W / 2, W / 2, brackets=(-W / 2 + POST / 2, W / 2 - POST / 2))
    # lantern hooks under the hisashi keta, beside the door
    if door_x:
        hx = door_x[0] - 0.6 if door_x[0] - 0.6 > -W / 2 + 1.2 else door_x[1] + 0.6
        hooks.append((hx, -HIS_PROJ + 0.3, kb))
    for i, h in enumerate(hooks):
        B.marker("Hook%d" % i, h, "lantern_hook")

    # upper extras --------------------------------------------------------------
    plant = []
    if opts.get("balcony2"):
        bx0, bx1 = opts["balcony2"]
        zt = balcony(B, bx0, bx1, 12.35, 1.0)
        for f in (0.2, 0.5, 0.8):
            plant.append((bx0 + (bx1 - bx0) * f, -1.08, zt - 0.1))
    if opts.get("side_balcony3"):
        bx0, bx1 = opts["side_balcony3"]
        zt = balcony(B, bx0, bx1, WT[2] + 0.35, 1.8)
        plant.append((bx0 + 0.6, -1.88, zt - 0.1))
    for i, p in enumerate(plant):
        B.marker("PlantHook%d" % i, p, "plant_hook")

    # roof ---------------------------------------------------------------------
    z_ta, z_top = gable_roof(B, W, D, wt, rafters=(True, False), gable=opts.get("gable", (GABLE, GABLE)),
                             oni=opts.get("oni", (True, True)))

    # corner: decorated gables + finished side walls -------------------------------
    if corner:
        for sx in (-1, 1):
            gable_end(B, sx, W, D, wt, rng)

    # glow lights (sparingly) ---------------------------------------------------
    if glow_lattice is not None:
        lights.insert(0, (glow_lattice, -1.0, 5.2))
    for i, l in enumerate(lights[:2]):
        B.marker("Glow%d" % i, l, "light", color=GLOW_HEX, preview_power=30)

    # collision -------------------------------------------------------------------
    B.collision("Mass", (-W / 2, -PLINTH_OUT, 0), (W / 2, D, max(30.0, z_top + 2)))
    for i, (x0, x1) in enumerate(inu_bays):
        B.collision("Inuyarai%d" % i, (x0 - 0.1, -1.5, 0), (x1 + 0.1, -PLINTH_OUT, 2.2))
    B.finish()
    return B.coll


def default_upper(W, storeys, front, rng):
    """Upper-floor windows sized from the width (works for 10..24)."""
    hw = W / 2
    up = []
    if front == "koshi_narrow":
        g = 0.8
        w = min(3.8, hw - g - 1.3)
        up += [dict(t="koshi_win", x=(-g - w, -g), z=(13.0, 16.0), back="WindowGlow"),
               dict(t="koshi_win", x=(g, g + w), z=(13.0, 16.0), back="ShojiUnlit")]
    elif front == "shutter":
        m = min(hw - 1.7, 5.4)
        up += [dict(t="shoji", x=(-m, m), z=(12.95, 16.9), glow=(1,), n=max(2, int(round(2 * m / 2.6))))]
    elif front == "tall":
        m = min(hw - 1.8, 5.6)
        up += [dict(t="koshi_win", x=(-m, m), z=(12.9, 16.4), back="WindowGlow")]
    elif front == "corner":
        m = min(hw - 2.5, 5.0)
        up += [dict(t="mushiko", x=(-m, m), z=(13.0, 15.9), back="WoodCharred")]  # dark room behind the slats
    else:
        m = min(hw - 2.2, 6.4)
        up += [dict(t="mushiko", x=(-m, m), z=(13.0, 16.0), back="WoodCharred")]
    if storeys == 3:
        if front == "tall":
            up += [dict(t="koshi_win", x=(-hw + 1.6, -0.6), z=(20.2, 23.6), back="WoodCharred"),
                   dict(t="shoji", x=(1.6, hw - 1.6), z=(19.6, 24.0), glow=(0,), n=2)]
        else:
            m = min(hw - 2.2, 5.0)
            up += [dict(t="koshi_win", x=(-m, m), z=(20.2, 23.6), back="WoodCharred")]
    return up


def gable_end(B, sx, W, D, wt, rng):
    """Finished side wall + tsuma (exposed timber frame in the gable plaster) on side sx (-1 left, +1 right)."""
    ta = math.tan(math.radians(ROOF_DEG))
    xf = sx * W / 2

    def bx(mat, y0, y1, z0, z1, out=0.15, inset=0.05, bev=0.0):
        xa, xb = sorted((xf - sx * inset, xf + sx * out))
        B.box(mat, (xa, y0, z0), (xb, y1, z1), bev=bev)

    def under(y):
        return wt + min(y, D - y) * ta

    # timber frame on the side wall
    yposts = [D / 3, 2 * D / 3] if D >= 9 else [D / 2]
    bx("WoodDark", 0.5, D - 0.6, PLINTH_H, 1.3)                   # sill
    bx("WoodDark", 0.5, D - 0.6, 10.45, 11.05)                    # floor beam
    bx("WoodDark", 0.5, D - 0.6, wt - 0.6, wt)                    # tie beam (gable base)
    for yp in yposts:
        bx("WoodDark", yp - 0.22, yp + 0.22, 1.3, wt - 0.6, out=0.12)
    # gable: king post, struts, upper tie beam
    apex_u = under(D / 2)
    bx("WoodDark", D / 2 - 0.25, D / 2 + 0.25, wt, apex_u - 0.05, out=0.12)
    zn = wt + (apex_u - wt) * 0.48
    yn = (zn + 0.3 - wt) / ta
    if D / 2 - yn > 0.8:
        bx("WoodDark", yn, D - yn, zn - 0.25, zn + 0.05, out=0.13)
    for yp in (D / 4, 3 * D / 4):
        top = under(yp) - 0.04 - 0.2 * ta
        if top - wt > 0.6:
            bx("WoodDark", yp - 0.18, yp + 0.18, wt, top, out=0.1)
    # gegyo (hanging board) under the bargeboard apex
    xg0, xg1 = sorted((xf + sx * 1.3, xf + sx * 1.58))
    zt = apex_u - 0.05
    pts = [(D / 2 - 0.95, zt + 0.1), (D / 2 + 0.95, zt + 0.1), (D / 2 + 0.6, zt - 0.75), (D / 2, zt - 1.3),
           (D / 2 - 0.6, zt - 0.75)]
    B.prism("WoodDark", pts, "x", xg0, xg1)
    # upper-floor side window between posts + small barred ground window
    ys = [0.7] + yposts + [D - 0.7]
    spans = sorted(((ys[i + 1] - ys[i], ys[i], ys[i + 1]) for i in range(len(ys) - 1)), reverse=True)
    _, ya, yb = spans[0]
    ya, yb = ya + 0.8, yb - 0.8
    if yb - ya > 1.6:
        _side_mushiko(B, sx, xf, ya, yb, 13.0, 15.6)
    _, ya, yb = spans[-1] if len(spans) > 1 else spans[0]
    if yb - ya > 2.4:
        yc = (ya + yb) / 2
        _side_renji(B, sx, xf, yc - 0.9, yc + 0.9, 4.6, 6.6)


def _side_mushiko(B, sx, xf, y0, y1, z0, z1):
    def bxx(mat, oa, ob, ya, yb, za, zb, bev=0.0):
        xa, xb = sorted((xf + sx * oa, xf + sx * ob))
        B.box(mat, (xa, ya, za), (xb, yb, zb), bev=bev)
    bxx("WoodCharred", -0.02, 0.06, y0, y1, z0, z1)
    lip = 0.3
    bxx("Plaster", -0.05, 0.3, y0 - lip, y0, z0 - lip, z1 + lip, 0.05)
    bxx("Plaster", -0.05, 0.3, y1, y1 + lip, z0 - lip, z1 + lip, 0.05)
    bxx("Plaster", -0.05, 0.3, y0, y1, z1, z1 + lip, 0.05)
    bxx("Plaster", -0.05, 0.36, y0, y1, z0 - lip, z0, 0.05)
    n = max(3, int(round((y1 - y0) / 0.75)))
    for i in range(1, n):
        c = y0 + (y1 - y0) * i / n
        bxx("Plaster", 0.0, 0.26, c - 0.15, c + 0.15, z0, z1)


def _side_renji(B, sx, xf, y0, y1, z0, z1):
    def bxx(mat, oa, ob, ya, yb, za, zb, bev=0.0):
        xa, xb = sorted((xf + sx * oa, xf + sx * ob))
        B.box(mat, (xa, ya, za), (xb, yb, zb), bev=bev)
    bxx("ShojiUnlit", -0.02, 0.05, y0, y1, z0, z1)
    bxx("WoodDark", -0.05, 0.22, y0 - 0.16, y1 + 0.16, z0 - 0.16, z0, 0.02)
    bxx("WoodDark", -0.05, 0.22, y0 - 0.16, y1 + 0.16, z1, z1 + 0.16, 0.02)
    bxx("WoodDark", -0.05, 0.22, y0 - 0.16, y0, z0, z1, 0.02)
    bxx("WoodDark", -0.05, 0.22, y1, y1 + 0.16, z0, z1, 0.02)
    n = 5
    for i in range(1, n):
        y = y0 + (y1 - y0) * i / n
        p0 = (xf + sx * 0.14, y, z0)
        p1 = (xf + sx * 0.14, y, z1)
        B.cyl("Bamboo", p0, p1, 0.055, n=5, caps=False)


# ---------------------------------------------------------------------------
# Special modules
# ---------------------------------------------------------------------------
def namako_panel(B, X0, X1, Z0, Z1, spacing=0.9, axis="y", face=0.0, out=-1):
    """Namako-kabe on a wall face: dark tile panel + raised white diagonal grout + grout border.
    axis 'y': panel in the XZ plane at y = face, sticking out toward y*out."""
    def P(u, d, z):  # u along the wall, d outward distance
        return (u, face + out * d, z) if axis == "y" else (face + out * d, u, z)

    def bx(mat, u0, u1, d0, d1, z0, z1, bev=0.0):
        a, b = P(u0, d0, z0), P(u1, d1, z1)
        B.box(mat, tuple(min(a[i], b[i]) for i in range(3)), tuple(max(a[i], b[i]) for i in range(3)), bev)
    bx("NamakoTile", X0, X1, -0.03, 0.12, Z0, Z1)
    bw = 0.32
    bx("NamakoGrout", X0 - bw, X0 + 0.02, -0.03, 0.24, Z0 - bw, Z1 + bw, 0.05)
    bx("NamakoGrout", X1 - 0.02, X1 + bw, -0.03, 0.24, Z0 - bw, Z1 + bw, 0.05)
    bx("NamakoGrout", X0, X1, -0.03, 0.24, Z1 - 0.02, Z1 + bw, 0.05)
    bx("NamakoGrout", X0, X1, -0.03, 0.24, Z0 - bw, Z0 + 0.02, 0.05)
    step = spacing * math.sqrt(2)
    prof = [(-0.05, -0.085), (0.02, -0.085), (0.06, -0.035), (0.06, 0.035), (0.02, 0.085), (-0.05, 0.085)]
    side = P(0, 1, 0)
    side = Vector(side) - Vector(P(0, 0, 0))
    for sgn in (1, -1):
        cmin = (X0 - Z1) if sgn == 1 else (X0 + Z0)
        cmax = (X1 - Z0) if sgn == 1 else (X1 + Z1)
        c = cmin + step / 2
        while c < cmax:
            if sgn == 1:   # z = u - c
                ua, ub = max(X0, Z0 + c), min(X1, Z1 + c)
                pa, pb = (ua, ua - c), (ub, ub - c)
            else:          # z = c - u
                ua, ub = max(X0, c - Z1), min(X1, c - Z0)
                pa, pb = (ua, c - ua), (ub, c - ub)
            if ub - ua > 0.05:
                e = 0.12 / math.sqrt(2)
                pa = (pa[0] - e, pa[1] - e * sgn)
                pb = (pb[0] + e, pb[1] + e * sgn)
                B.sweep("NamakoGrout", [P(pa[0], 0.12, pa[1]), P(pb[0], 0.12, pb[1])], prof,
                        side=tuple(side), smooth=False)
            c += step


def build_kura(name="BLD_Kura_12", W=12.0, D=DEPTH, wt=16.5, seed=5):
    """Storehouse: thick white plaster, namako-kabe lower third, black-plaster gable facing the street
    (tsuma-iri), small heavy iron-shuttered window under a tiled hood, heavier roof."""
    B = Mod(name)
    ang = ROOF_DEG
    ta = math.tan(math.radians(ang))
    FWK = 1.6
    B.box("StoneFound", (-W / 2 - 0.3, -PLINTH_OUT, 0), (W / 2 + 0.3, D, PLINTH_H), bev=0.06)
    # core (ridge along y) + thick front wall with the window opening
    core = [(-W / 2, PLINTH_H - 0.05), (W / 2, PLINTH_H - 0.05), (W / 2, wt), (0, wt + W / 2 * ta), (-W / 2, wt)]
    B.prism("Plaster", core, "y", 1.5, D)
    win = (-1.2, 1.2, 9.9, 12.3)
    B.wall("Plaster", -W / 2, W / 2, PLINTH_H, wt, 0.0, FWK, [win])
    # black plaster gable triangle + white cornice (hachimaki)
    B.prism("Ink", [(-W / 2 + 0.05, wt), (W / 2 - 0.05, wt), (0, wt + (W / 2 - 0.05) * ta)], "y", 0.0, FWK)
    B.box("Plaster", (-W / 2 - 0.15, -0.25, wt - 1.0), (W / 2 + 0.15, 0.2, wt - 0.5), bev=0.06)
    B.box("Plaster", (-W / 2 - 0.3, -0.45, wt - 0.5), (W / 2 + 0.3, 0.2, wt + 0.02), bev=0.06)
    for sx in (-1, 1):
        xa, xb = sorted((sx * (W / 2 - 0.2), sx * (W / 2 + 0.15)))
        B.box("Plaster", (xa, -0.25, wt - 1.0), (xb, D, wt - 0.5), bev=0.06)
        xa, xb = sorted((sx * (W / 2 - 0.2), sx * (W / 2 + 0.3)))
        B.box("Plaster", (xa, -0.45, wt - 0.5), (xb, D, wt + 0.02), bev=0.06)
    # crest on the black gable
    zc = wt + W / 2 * ta * 0.42
    B.cyl("Plaster", (0, -0.12, zc), (0, 0.05, zc), 0.85, n=16, smooth=False)
    B.cyl("Ink", (0, -0.16, zc), (0, -0.1, zc), 0.5, n=16, smooth=False)
    B.cyl("Plaster", (0, -0.2, zc), (0, -0.14, zc), 0.22, n=12, smooth=False)
    # namako-kabe lower third: front + sides (plaster corner strips stay white)
    namako_panel(B, -W / 2 + 0.7, W / 2 - 0.7, PLINTH_H + 0.45, 6.0, axis="y", face=0.0, out=-1)
    for sx in (-1, 1):
        namako_panel(B, 0.9, D - 0.9, PLINTH_H + 0.45, 6.0, axis="x", face=sx * W / 2, out=sx)
    # iron-shuttered window: stepped plaster frame, two iron leaves, bars, studs
    x0, x1, z0, z1 = win
    for d, o in ((0.95, (-0.32, 0.02)), (0.55, (-0.6, -0.28))):
        B.box("Plaster", (x0 - d, o[0], z0 - d), (x0, o[1], z1 + d), bev=0.07)
        B.box("Plaster", (x1, o[0], z0 - d), (x1 + d, o[1], z1 + d), bev=0.07)
        B.box("Plaster", (x0, o[0], z1), (x1, o[1], z1 + d), bev=0.07)
        B.box("Plaster", (x0, o[0], z0 - d), (x1, o[1], z0), bev=0.07)
    B.box("WoodCharred", (x0 - 0.05, 0.25, z0 - 0.05), (x1 + 0.05, 0.4, z1 + 0.05))
    for xa, xb in ((x0, -0.02), (0.02, x1)):
        B.box("IronBlack", (xa, -0.12, z0), (xb, 0.25, z1), bev=0.04)
        for zz in (z0 + 0.45, z1 - 0.45):
            B.box("IronBlack", (xa + 0.08, -0.2, zz - 0.07), (xb - 0.08, -0.1, zz + 0.07), bev=0.02)
            for f in (0.25, 0.75):
                xs = xa + (xb - xa) * f
                B.box("Brass", (xs - 0.06, -0.26, zz - 0.06), (xs + 0.06, -0.18, zz + 0.06), bev=0.02)
    B.box("IronBlack", (-0.1, -0.3, (z0 + z1) / 2 - 0.25), (0.1, -0.1, (z0 + z1) / 2 + 0.25), bev=0.02)
    # tiled hood over the window
    cfg_h = dict(CFG_HIS, soffit="Plaster", fascia="Plaster", rafters=False)
    B.push(Matrix.Translation((0, -0.55, 0)))
    hisashi(B, -2.5, 2.5, z=z1 + 1.35, proj=1.1, ang=22, cfg=cfg_h, keta=False)
    B.pop()
    B.box("Plaster", (-2.5, -0.6, z1 + 0.95), (2.5, 0.05, z1 + 1.35), bev=0.05)   # hood base on the frame
    # roof: tsuma-iri (ridge along y), plastered eaves, heavier tiles
    T = Matrix.Translation((W / 2, D / 2, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z") @ \
        Matrix.Translation((0, 0, 0))
    # local frame: ridge along local x (= world y), local y 0..W maps to world x  W/2..-W/2
    M = Matrix.Translation((W / 2, D / 2, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z") @ \
        Matrix.Translation((0, 0, 0))
    M = Matrix(((0, -1, 0, W / 2), (1, 0, 0, D / 2), (0, 0, 1, 0), (0, 0, 0, 1)))
    B.push(M)
    z_ta, z_top = gable_roof(B, D, W, wt, cfg=CFG_KURA, eave=2.0, gable=(1.2, 0.6), rafters=(False, False))
    B.pop()
    B.collision("Mass", (-W / 2 - 0.3, -PLINTH_OUT, 0), (W / 2 + 0.3, D, 30.0))
    B.finish()
    return B.coll


def build_gate(name="BLD_Gate_18", W=18.0):
    """Closed wooden double gate (10 w x 10 h) between two plaster walls with tiled copings."""
    B = Mod(name)
    gx = 4.95            # gate opening half width
    pw = 1.1             # post width
    wy0, wy1 = 0.0, 1.6  # wall thickness
    # threshold + wall plinths
    B.box("StoneFound", (-gx - pw, -0.3, 0), (gx + pw, 1.9, 0.15), bev=0.04)
    for sx in (-1, 1):
        xa, xb = sorted((sx * (gx + pw), sx * W / 2))
        B.box("StoneFound", (xa, -0.25, 0), (xb, wy1 + 0.25, 1.3), bev=0.06)
        B.box("Plaster", (xa, wy0, 1.3), (xb, wy1, 8.0))
        B.box("WoodDark", (xa, -0.12, 7.35), (xb, wy1 + 0.12, 8.0), bev=0.03)   # coping beam
        # end post at the outer end
        xo = sorted((sx * (W / 2 - 0.6), sx * W / 2))
        B.box("WoodDark", (xo[0], -0.15, 1.3), (xo[1], wy1 + 0.15, 7.35), bev=0.03)
        # small tiled roof on the wall
        cx = (xa + xb) / 2
        B.push(Matrix.Translation((cx, -0.0, 0)))
        gable_roof(B, xb - xa, wy1, 8.0, cfg=CFG_SMALL, ang=28, eave=0.85,
                   gable=(0.0, 0.0) if sx < 0 else (0.0, 0.0), rafters=(True, False),
                   oni=(sx < 0, sx > 0), verge=(False, False))
        B.pop()
    # gate posts, cross beam (kasagi), tie beam
    for sx in (-1, 1):
        xa, xb = sorted((sx * gx, sx * (gx + pw)))
        B.box("WoodDark", (xa, 0.2, 0), (xb, 1.4, 11.3), bev=0.05)
        B.box("StoneFound", (xa - 0.12, 0.08, 0), (xb + 0.12, 1.52, 0.5), bev=0.05)
    B.box("WoodDark", (-gx - pw - 1.0, 0.15, 10.0), (gx + pw + 1.0, 1.45, 10.75), bev=0.05)
    B.box("WoodDark", (-gx, 0.35, 10.75), (gx, 1.25, 11.3), bev=0.03)
    # door leaves: planks over a dark back, iron-studded battens, ring pulls
    for sx in (-1, 1):
        xa, xb = sorted((sx * 0.02, sx * gx))
        np_ = 5
        pwid = (xb - xa) / np_
        for j in range(np_):
            B.box("WoodWarm", (xa + pwid * j + 0.025, 0.5, 0.15), (xa + pwid * (j + 1) - 0.025, 0.82, 10.0),
                  bev=0.02)
        B.box("WoodCharred", (xa, 0.78, 0.15), (xb, 0.95, 10.0))
        for zz in (1.3, 5.0, 8.7):
            B.box("WoodDark", (xa + 0.06, 0.36, zz - 0.2), (xb - 0.06, 0.52, zz + 0.2), bev=0.03)
            for j in range(5):
                xs = xa + 0.4 + (xb - xa - 0.8) * j / 4
                B.box("IronBlack", (xs - 0.09, 0.3, zz - 0.09), (xs + 0.09, 0.37, zz + 0.09))
            # hinge straps toward the post
            hx0, hx1 = sorted((sx * (gx - 0.05), sx * (gx - 1.5)))
            B.box("IronBlack", (hx0, 0.31, zz - 0.12), (hx1, 0.36, zz + 0.12), bev=0.01)
        rx = sx * 0.75
        B.cyl("IronBlack", (rx, 0.36, 5.55), (rx, 0.5, 5.55), 0.22, n=10)
        B.sweep("IronBlack", [(rx + 0.38 * math.sin(2 * math.pi * i / 12), 0.28,
                               5.15 - 0.38 + 0.38 * math.cos(2 * math.pi * i / 12) + 0.38) for i in range(13)],
                circle(0.045, 4), side=(0, 1, 0), smooth=True)
    B.box("WoodDark", (-0.12, 0.42, 0.15), (0.12, 0.6, 10.0), bev=0.02)   # meeting cover strip
    # gate roof (kirizuma) on the kasagi
    B.push(Matrix.Translation((0, 0.15, 0)))
    gable_roof(B, 2 * (gx + pw) + 0.4, 1.3, 11.3, cfg=dict(CFG_SMALL, k=0.85, courses=3), ang=27, eave=1.7,
               gable=(0.5, 0.5), rafters=(True, True), purlins=False)
    B.pop()
    B.marker("HookL", (-gx - pw / 2, -1.2, 10.1), "lantern_hook")
    B.marker("HookR", (gx + pw / 2, -1.2, 10.1), "lantern_hook")
    B.collision("Mass", (-W / 2, -0.3, 0), (W / 2, 1.9, 30.0))
    B.finish()
    return B.coll


def build_roji(name="BLD_Roji_7", W=7.0):
    """Closed side-passage entrance: return walls 1.5 deep, wooden fence-gate set back 1.5 with a small tiled
    roof (~10 high), bamboo tops behind."""
    B = Mod(name)
    rw = 1.0       # return wall thickness
    yb = 1.5       # gate set back
    for sx in (-1, 1):
        xa, xb = sorted((sx * (W / 2 - rw), sx * W / 2))
        B.box("StoneFound", (xa, -PLINTH_OUT, 0), (xb, yb + 0.6, PLINTH_H), bev=0.05)
        B.box("Plaster", (xa, 0.0, PLINTH_H), (xb, yb + 0.6, 6.6))
        B.box("WoodDark", (xa - 0.0, -0.12, 6.0), (xb, yb + 0.6, 6.6), bev=0.03)
        xo = sorted((sx * (W / 2 - 0.55), sx * W / 2))
        B.box("WoodDark", (xo[0], -0.15, PLINTH_H), (xo[1], 0.45, 6.0), bev=0.03)
        B.push(Matrix.Translation(((xa + xb) / 2, 0, 0)))
        gable_roof(B, rw, yb + 0.6, 6.6, cfg=dict(CFG_SMALL, courses=1), ang=28, eave=0.55, gable=(0.25, 0.25),
                   rafters=(False, False), oni=(False, False), verge=(True, True), purlins=False)
        B.pop()
    # paving step into the gate
    gx = W / 2 - rw
    B.box("StonePaveWarm", (-gx, -0.3, 0), (gx, yb + 0.5, 0.2), bev=0.05)
    # gate posts + kasagi beam
    for sx in (-1, 1):
        xa, xb = sorted((sx * (gx - 0.5), sx * gx))
        B.box("WoodDark", (xa, yb, 0.2), (xb, yb + 0.5, 8.4), bev=0.04)
    B.box("WoodDark", (-gx - 0.2, yb - 0.05, 7.8), (gx + 0.2, yb + 0.55, 8.4), bev=0.04)
    B.box("WoodDark", (-gx + 0.5, yb + 0.05, 6.55), (gx - 0.5, yb + 0.45, 6.85), bev=0.02)   # head rail
    # two leaves: vertical boards with gaps (glimpse through), rails
    ix = gx - 0.5
    for sx in (-1, 1):
        xa, xb = sorted((sx * 0.02, sx * ix))
        B.box("WoodWarm", (xa, yb + 0.1, 0.35), (xb, yb + 0.3, 0.6), bev=0.02)
        B.box("WoodWarm", (xa, yb + 0.1, 3.0), (xb, yb + 0.3, 3.25), bev=0.02)
        B.box("WoodWarm", (xa, yb + 0.1, 6.15), (xb, yb + 0.3, 6.4), bev=0.02)
        B.box("WoodWarm", (xa, yb + 0.05, 0.35), (xa + 0.18, yb + 0.35, 6.4), bev=0.02)
        B.box("WoodWarm", (xb - 0.18, yb + 0.05, 0.35), (xb, yb + 0.35, 6.4), bev=0.02)
        n = 7
        for j in range(n):
            c = xa + 0.18 + (xb - xa - 0.36) * (j + 0.5) / n
            B.box("WoodLight", (c - 0.1, yb + 0.0, 0.6), (c + 0.1, yb + 0.12, 6.15))
    # transom lattice between head rail and kasagi
    for j in range(9):
        c = -ix + 0.4 + (2 * ix - 0.8) * j / 8
        B.box("WoodDark", (c - 0.05, yb + 0.15, 6.85), (c + 0.05, yb + 0.35, 7.8))
    # small gate roof (top ~10)
    B.push(Matrix.Translation((0, yb, 0)))
    gable_roof(B, 2 * gx, 0.5, 8.4, cfg=dict(CFG_SMALL, k=0.75), ang=27, eave=1.3, gable=(0.25, 0.25),
               rafters=(True, True), purlins=False)
    B.pop()
    # bamboo + greenery behind the fence
    rng = random.Random(7)
    for i in range(7):
        x = -gx + 0.5 + (2 * gx - 1.0) * i / 6 + rng.uniform(-0.25, 0.25)
        y = yb + 2.2 + rng.uniform(0, 2.0)
        h = rng.uniform(11.0, 14.5)
        lean = rng.uniform(-0.5, 0.5)
        B.cyl("Bamboo", (x, y, 0), (x + lean, y, h), 0.09, n=6)
        for j in range(6):
            zz = h - 0.1 - 0.85 * j
            xx = x + lean * zz / h
            leaf_cluster(B, (xx, y, zz), 1.5 + 0.2 * j, rng.uniform(0, 6.3),
                         "Moss" if (i + j) % 3 else "PineGreen", rng, n=7, xlim=W / 2 - 0.15)
    B.box("Gravel", (-gx, yb + 0.5, 0), (gx, yb + 5.0, 0.15))
    B.box("Moss", (-gx, yb + 1.6, 0.15), (gx, yb + 5.0, 0.3))
    B.marker("Hook0", (0, 0.45, 7.25), "lantern_hook")
    for sx in (-1, 1):
        xa, xb = sorted((sx * (W / 2 - rw), sx * W / 2))
        B.collision("Return%s" % ("L" if sx < 0 else "R"), (xa, -PLINTH_OUT, 0), (xb, yb + 0.6, 30.0))
    B.collision("Gate", (-W / 2, yb - 0.1, 0), (W / 2, yb + 5.0, 30.0))
    B.finish()
    return B.coll


def leaf_cluster(B, c, size, yaw0, mat, rng, n=6, xlim=None):
    """Bamboo leaf spray: a fan of narrow drooping diamond leaves (8 tris each) from point c."""
    for i in range(n):
        L = size * rng.uniform(0.75, 1.15)
        w = 0.16 * size
        bm = bmesh.new()
        v = [bm.verts.new(p) for p in ((0, 0, 0), (L * 0.4, -w, 0), (L * 0.4, 0, 0.035), (L * 0.4, w, 0),
                                       (L * 0.4, 0, -0.035), (L, 0, 0))]
        for f in ((0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1), (5, 2, 1), (5, 3, 2), (5, 4, 3), (5, 1, 4)):
            bm.faces.new([v[k] for k in f])
        yaw = yaw0 + 2 * math.pi * i / n + rng.uniform(-0.3, 0.3)
        pitch = rng.uniform(0.25, 0.7)
        if xlim is not None:   # keep leaves inside the module width (neighbour walls)
            dx = math.cos(yaw) * math.cos(pitch)
            if abs(dx) > 1e-3:
                room = (xlim - c[0]) / dx if dx > 0 else (-xlim - c[0]) / dx
                if room < L:
                    s_ = max(0.2, room) / L
                    for vv in v:
                        vv.co.x *= s_
        M = Matrix.Translation(c) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(pitch, 4, "Y")
        bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
        B.add_bm(mat, bm)


def build_rooftops(name="BG_Rooftops", length=60.0):
    """Cheap background roof silhouettes (<= 1500 tris for 60 wide). Front at y = 0."""
    B = Mod(name)
    houses = [(-30, -18.5, 17.0, "h"), (-18.5, -7.5, 20.5, "t"), (-7.5, 7.0, 18.0, "h"), (7.0, 17.0, 22.5, "h"),
              (17.0, 30.0, 16.0, "t")]
    D = 10.0
    for i, (x0, x1, wt, kind) in enumerate(houses):
        w = x1 - x0
        cx = (x0 + x1) / 2
        dy = (i % 2) * 1.5
        B.box("PlasterShadow", (x0, dy, 0), (x1, dy + D, wt))
        ta = math.tan(math.radians(25))
        if kind == "h":
            e = 1.4
            sec = [(dy - e, wt - e * ta), (dy + D / 2, wt + D / 2 * ta), (dy + D + e, wt - e * ta),
                   (dy + D + e, wt - e * ta + 0.45), (dy + D / 2, wt + D / 2 * ta + 0.5), (dy - e, wt - e * ta + 0.45)]
            B.prism("RoofTileDark", sec, "x", x0 - 0.6, x1 + 0.6)
            zr = wt + D / 2 * ta + 0.5
            B.box("RoofRidge", (x0 - 0.4, dy + D / 2 - 0.5, zr - 0.3), (x1 + 0.4, dy + D / 2 + 0.5, zr + 0.6))
            for xo in (x0 - 0.5, x1 + 0.5):
                B.box("RoofRidge", (xo - 0.25, dy + D / 2 - 0.8, zr - 0.3), (xo + 0.25, dy + D / 2 + 0.8, zr + 1.3))
            n = int(w / 1.5)
            Lr = (e + D / 2)
            for j in range(n + 1):
                x = x0 - 0.3 + (w + 0.6) * j / n
                B.sweep("RoofTile", [(x, dy - e, wt - e * ta + 0.42), (x, dy + D / 2 - 0.3, wt + (D / 2 - 0.3) * ta + 0.42)],
                        [(0.2, 0), (0, 0.2), (-0.2, 0)], smooth=False)
        else:
            e = 1.0
            hw = w / 2
            sec = [(x0 - e, wt - e * ta), (cx, wt + hw * ta), (x1 + e, wt - e * ta), (x1 + e, wt - e * ta + 0.45),
                   (cx, wt + hw * ta + 0.5), (x0 - e, wt - e * ta + 0.45)]
            B.prism("RoofTileDark", sec, "y", dy - 0.8, dy + D + 0.8)
            B.prism("PlasterShadow", [(x0, wt), (x1, wt), (cx, wt + hw * ta)], "y", dy, dy + D)
            B.prism("WoodDark", [(x0 - e, wt - e * ta - 0.3), (cx, wt + hw * ta - 0.25), (x1 + e, wt - e * ta - 0.3),
                                 (x1 + e, wt - e * ta + 0.5), (cx, wt + hw * ta + 0.55), (x0 - e, wt - e * ta + 0.5)],
                    "y", dy - 0.95, dy - 0.75)
            zr = wt + hw * ta + 0.5
            B.box("RoofRidge", (cx - 0.5, dy - 0.6, zr - 0.3), (cx + 0.5, dy + D + 0.6, zr + 0.6))
            B.box("RoofRidge", (cx - 0.8, dy - 0.9, zr - 0.3), (cx + 0.8, dy - 0.4, zr + 1.3))
            B.box("WoodDark", (x0 + 0.5, dy - 0.15, wt - 0.6), (x1 - 0.5, dy + 0.05, wt))
            B.box("WoodDark", (cx - 0.2, dy - 0.15, wt), (cx + 0.2, dy + 0.05, wt + hw * ta - 0.4))
    B.finish()
    return B.coll


def pagoda_roof(B, cy, e, zin_half, z_e, z_in, inner_b, z_inb, up=1.0, thick=0.55, n=6):
    """Square eave ring with upturned corners. Top: outer (half e, z_e) -> inner (zin_half, z_in).
    Underside: outer bottom -> (inner_b, z_inb)."""
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]

    def ring(half, zf, kick=0.0):
        pts = []
        for k in range(4):
            a, b = corners[k], corners[(k + 1) % 4]
            for j in range(n):
                t = j / n
                x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                u = abs(2 * t - 1)
                f = 1 + kick * u ** 3
                pts.append((x * half * f, cy + y * half * f, zf(u)))
        return pts
    ot = ring(e, lambda u: z_e + up * u ** 2.5, kick=0.05)
    ob = ring(e, lambda u: z_e - thick + up * u ** 2.5 * 1.05, kick=0.05)
    it = ring(zin_half, lambda u: z_in)
    ib = ring(inner_b, lambda u: z_inb)

    def strip(mat, A, Bs):
        bm = bmesh.new()
        va = [bm.verts.new(p) for p in A]
        vb = [bm.verts.new(p) for p in Bs]
        m = len(A)
        for j in range(m):
            k = (j + 1) % m
            bm.faces.new((va[j], va[k], vb[k], vb[j]))
        B.add_bm(mat, bm, recalc=False)
    strip("RoofTile", ot, it)
    strip("WoodDark", ob, ot)
    strip("WoodWarm", ib, ob)
    # hip ridges
    for k in range(4):
        po = Vector(ot[k * n])
        pi = Vector(it[k * n])
        po.z += 0.12
        pi.z += 0.12
        B.sweep("RoofRidge", [tuple(po), tuple(pi)], circle(0.24, 4), smooth=False, caps=False)
        B.sweep("RoofRidge", [tuple(po + (po - pi).normalized() * 0.35), tuple(po)], circle(0.3, 6), caps="start")


def build_pagoda(name="BG_Pagoda"):
    """5-tier pagoda silhouette ~55 tall for the skyline (<= 3000 tris). Centre (0, 8), front of base y = 0."""
    B = Mod(name)
    cy = 8.0
    B.box("StoneFound", (-8, cy - 8, 0), (8, cy + 8, 1.2), bev=0.1)
    B.box("StoneFound", (-6.6, cy - 6.6, 1.2), (6.6, cy + 6.6, 1.9), bev=0.08)
    halves = [4.6, 4.05, 3.55, 3.05, 2.6]
    hb = [5.8, 4.1, 3.9, 3.7, 3.5]
    z = 1.9
    for i in range(5):
        b = halves[i]
        B.box("WoodDark", (-b, cy - b, z - 0.3), (b, cy + b, z + hb[i]), bev=0.08)
        # white panels + central door on each face
        for ang in range(4):
            R = Matrix.Translation((0, cy, 0)) @ Matrix.Rotation(math.radians(90 * ang), 4, "Z") @ \
                Matrix.Translation((0, -cy, 0))
            B.push(R)
            pw = b * 0.3
            B.box("WoodBengara", (-pw, cy - b - 0.1, z + 0.2), (pw, cy - b + 0.1, z + hb[i] - 1.3))
            for sx in (-1, 1):
                B.box("WoodCharred", (sx * b * 0.55 - b * 0.16, cy - b - 0.06, z + hb[i] * 0.35),
                      (sx * b * 0.55 + b * 0.16, cy - b + 0.1, z + hb[i] - 1.5))
            B.pop()
        zb = z + hb[i]
        B.box("PlasterShadow", (-(b + 0.08), cy - (b + 0.08), zb - 1.05), (b + 0.08, cy + b + 0.08, zb - 0.35))
        B.box("WoodWarm", (-(b + 0.55), cy - (b + 0.55), zb), (b + 0.55, cy + b + 0.55, zb + 0.9), bev=0.08)
        ze = zb + 0.9 + 0.2
        e = b + 3.3 - 0.2 * i
        if i < 4:
            nb = halves[i + 1]
            zin = ze + 1.9
            pagoda_roof(B, cy, e, nb - 0.1, ze, zin, b + 0.55, zb + 0.9, up=1.0 - 0.06 * i)
            z = zin
        else:
            zin = ze + 3.4
            pagoda_roof(B, cy, e, 0.55, ze, zin, b + 0.55, zb + 0.9, up=0.9)
            z = zin
    # roban + sorin spire
    B.box("WoodDark", (-0.9, cy - 0.9, z - 0.4), (0.9, cy + 0.9, z + 0.6), bev=0.08)
    B.cyl("IronBlack", (0, cy, z + 0.6), (0, cy, z + 15.5), 0.22, n=8)
    for k in range(9):
        zz = z + 2.4 + k * 1.05
        B.cyl("Brass", (0, cy, zz), (0, cy, zz + 0.22), 0.95 - 0.04 * k, n=10)
    B.cyl("Brass", (0, cy, z + 0.6), (0, cy, z + 1.6), 1.1, n=10)
    B.cyl("Brass", (0, cy, z + 12.4), (0, cy, z + 14.6), 0.6, n=8)
    B.cyl("Brass", (0, cy, z + 15.5), (0, cy, z + 16.2), 0.3, n=8)
    B.finish()
    return B.coll


# ---------------------------------------------------------------------------
# Module list
# ---------------------------------------------------------------------------
def build_all():
    kit.reset_scene()
    built = []
    built.append(build_machiya("BLD_Koshi_18", 18, 2, "koshi", seed=1, noren="NorenIndigo"))
    built.append(build_machiya("BLD_Koshi_12", 12, 2, "koshi_narrow", seed=2, noren="NorenTeal"))
    built.append(build_machiya("BLD_Shutter_15", 15, 2, "shutter", seed=3, noren=None, balcony2=(-5.9, 5.9)))
    built.append(build_machiya("BLD_Tall_15", 15, 3, "tall", seed=4, noren="NorenIndigo",
                               side_balcony3=(1.2, 6.4)))
    built.append(build_kura())
    built.append(build_gate())
    built.append(build_machiya("BLD_Corner_18", 18, 2, "corner", seed=6, corner=True, noren="NorenRust"))
    built.append(build_roji())
    built.append(build_rooftops())
    built.append(build_pagoda())
    # layout variants (assemble.py): corners that fit the lane/plaza corners exactly, a 3-storey 12
    built.append(build_machiya("BLD_Corner_15", 15, 2, "corner", seed=7, corner=True, noren="NorenIndigo"))
    built.append(build_machiya("BLD_Corner_18_D13", 18, 2, "corner", seed=8, depth=13, corner=True, noren="NorenTeal"))
    built.append(build_machiya("BLD_Corner_18_D8", 18, 2, "corner", seed=9, depth=8, corner=True, noren="NorenIndigo"))
    built.append(build_machiya("BLD_Tall_12", 12, 3, "tall", seed=10, noren="NorenRust"))
    # replaces the Wand Shop in the spawn square (owner 2026-12-12): an ordinary townhouse, no shop
    built.append(build_machiya(
        "BLD_Town_18", 18, 2,
        [dict(k="koshi", inu=True, glow=True), dict(k="door", w=DOOR_W), dict(k="amado", inu=True)],
        seed=11, noren="NorenTeal", balcony2=(-7.4, -0.4),
        upper=[dict(t="shoji", x=(-7.0, -0.8), z=(12.95, 16.9), glow=(1,), n=3),
               dict(t="koshi_win", x=(1.6, 6.4), z=(13.0, 16.0), back="ShojiUnlit")]))
    return built


MODULES = ["BLD_Koshi_18", "BLD_Koshi_12", "BLD_Shutter_15", "BLD_Tall_15", "BLD_Kura_12", "BLD_Gate_18",
           "BLD_Corner_18", "BLD_Roji_7", "BG_Rooftops", "BG_Pagoda",
           "BLD_Corner_15", "BLD_Corner_18_D13", "BLD_Corner_18_D8", "BLD_Tall_12", "BLD_Town_18"]


def stats(colls):
    out = {}
    for c in colls:
        objs = [o for o in c.all_objects if o.type == "MESH"]
        mn, mx = kit.bbox(objs)
        out[c.name] = dict(
            tris=kit.tri_count(objs),
            bbox=[round(v, 2) for v in (*mn, *mx)],
            mats=sorted(o.data.materials[0].name for o in objs),
            markers=sorted("%s:%s" % (o.name.replace(c.name + "_", ""), o.get("kind")) for o in c.all_objects
                           if o.type == "EMPTY"))
    return out


# ---------------------------------------------------------------------------
# Preview renders (after saving; preview objects are never saved)
# ---------------------------------------------------------------------------
def _preview_ground():
    pc = kit.collection("_Preview")
    kit.use_collection(pc)
    g = kit.box("_PreviewGround", (400, 300, 1), (0, 0, -0.5), "StonePave", bevel=0)
    return pc


def _hook_lamps():
    for o in list(bpy.context.scene.objects):
        if o.type == "EMPTY" and o.get("kind") == "lantern_hook":
            p = o.matrix_world.translation.copy()
            p.z -= 1.3
            kit.add_lamp("L_" + o.name, p, (1.0, 0.6, 0.28), 60, 0.4)


def _views(name, mn, mx):
    h = mx.z
    w = mx.x - mn.x
    if name == "BG_Pagoda":
        return [((-45, -75, 5), (0, 8, 24), 30)]
    if name == "BLD_Roji_7":
        return [((-9, -17, 4.5), (0, 1, 6.5), 30), ((8, -12, 4), (0, 1.5, 5), 30)]
    if name == "BG_Rooftops":
        return [((-25, -55, 5), (0, 5, 14), 30)]
    d = max(34.0, h * 1.45, w * 1.45)
    look = (0, 2, min(h * 0.5, 13.5))
    v = [((-0.55 * d, -0.84 * d, 5), look, 30), ((0.45 * d, -0.6 * d, 5), (0, 0, min(h * 0.4, 9.5)), 30)]
    if name in ("BLD_Corner_18",):
        v.append(((d * 1.2, d * 0.1, 5), (2, 6, min(h * 0.5, 12)), 30))
    return v


def render_all(only=None, overview=True, res=(1280, 720), samples=32):
    scene = bpy.context.scene
    mods = [c for c in scene.collection.children if c.name in MODULES or c.name.startswith("FLEX_")]
    _preview_ground()
    kit.setup_dusk()
    paths = []
    for c in mods:
        if only and c.name not in only:
            continue
        for o in mods:
            if o is not c and o.name in scene.collection.children:
                scene.collection.children.unlink(o)
        kit.clear_preview_lamps()
        kit.lamps_from_markers()
        _hook_lamps()
        mn, mx = kit.bbox([o for o in c.all_objects])
        for i, (cam, look, lens) in enumerate(_views(c.name, mn, mx)):
            p = os.path.join(kit.RENDER_DIR, "buildings_%s_%d.png" % (c.name, i))
            kit.render(p, cam, look, lens=lens, res=res, samples=samples)
            paths.append(p)
        for o in mods:
            if o.name not in scene.collection.children:
                scene.collection.children.link(o)
    if overview:
        # all modules side by side (temporary offsets, file already saved)
        order = [m for m in MODULES if m in bpy.data.collections and m not in ("BG_Pagoda", "BG_Rooftops")]
        x = 0.0
        offs = {}
        for m in order:
            c = bpy.data.collections[m]
            mn, mx = kit.bbox(c.all_objects)
            offs[m] = x - mn.x
            x += (mx.x - mn.x) + 2.0
        total = x
        for m, dx in offs.items():
            for o in bpy.data.collections[m].all_objects:
                o.location.x += dx - total / 2
        for o in bpy.data.collections["BG_Rooftops"].all_objects:
            o.location.y += 26
            o.location.x += -20
        for o in bpy.data.collections["BG_Pagoda"].all_objects:
            o.location.y += 70
            o.location.x += 25
        bpy.context.view_layer.update()
        kit.clear_preview_lamps()
        kit.lamps_from_markers()
        _hook_lamps()
        p = os.path.join(kit.RENDER_DIR, "buildings_overview.png")
        kit.render(p, (-10, -118, 8), (0, 10, 12), lens=30, res=(1600, 900), samples=32)
        paths.append(p)
        p = os.path.join(kit.RENDER_DIR, "buildings_overview_top.png")
        kit.render(p, (0, -40, 160), (0, 8, 0), lens=30, res=(1600, 900), samples=16)
        paths.append(p)
    return paths


def flex_check():
    """Build build_machiya at several widths/depths side by side and render (not saved)."""
    specs = [("FLEX_W10_D10", 10, 2, "koshi_narrow", True, 10), ("FLEX_W15_D10", 15, 2, "koshi", True, 10),
             ("FLEX_W24_D14", 24, 2, "koshi", False, 14), ("FLEX_W13_D8", 13, 3, "tall", True, 8),
             ("FLEX_W20_D16", 20, 2, "shutter", False, 16)]
    x = -55
    made = []
    for nm, w, st, fr, cor, d in specs:
        c = build_machiya(nm, w, st, fr, seed=9, depth=d, corner=cor)
        for o in c.all_objects:
            o.location.x += x + w / 2
        x += w + 4
        made.append(c)
    bpy.context.view_layer.update()
    return made


def main():
    args = sys.argv[1:]
    only = None
    if "--only" in args:
        only = set(args[args.index("--only") + 1].split(","))
    built = build_all()
    st = stats(built)
    path = kit.save(os.path.join(kit.BLEND_DIR, "Buildings.blend"))
    renders = []
    if "--flex" in args:
        for c in list(bpy.data.collections):
            if c.name in MODULES:
                bpy.context.scene.collection.children.unlink(c)
        flex = flex_check()
        _preview_ground()
        kit.setup_dusk()
        kit.clear_preview_lamps()
        kit.lamps_from_markers()
        _hook_lamps()
        renders.append(kit.render(os.path.join(kit.RENDER_DIR, "buildings_flex.png"), (-20, -70, 6), (-5, 5, 10),
                                  lens=30, res=(1600, 900), samples=32))
        renders.append(kit.render(os.path.join(kit.RENDER_DIR, "buildings_flex_back.png"), (30, 55, 20), (-5, 5, 8),
                                  lens=30, res=(1600, 900), samples=24))
        st.update({"flex": stats(flex)})
    elif "--norender" not in args:
        renders = render_all(only=only, overview=("--noview" not in args))
    return dict(saved=path, stats=st, renders=renders)


if __name__ == "__main__":
    result = main()
