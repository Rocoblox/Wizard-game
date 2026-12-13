"""Legendary batch 4 meshes (vault Wizard Legendary Abilities.md "Batch 4", W-072): A5 Aegis Sanctum, D8 Warlord's
Flail. Same helpers and conventions as vfxkit_legend_batch1/2/3.py.
Each Legendary is exported alone: Assets/Export/VfxMeshes/VfxKit<Aegis|Flail>.fbx (+ .json: Roblox sizes and group
offsets, Roblox axes).
Run:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_legend_batch4.py

Units: Blender units = studs. Axes: Roblox X = -Blender x, Roblox Y = Blender z, Roblox Z = Blender y.
Held weapons: origin = the grip, long axis +Y. Flat / dome pieces: up = Roblox +Y.
No stars, crosses or pentagrams anywhere (kids' game); demons menacing but stylised, no gore.

Aegis Sanctum (Angel: white marble, gold, sky)
  AegisShield      a tall tower shield (~2.4 x 4.2), curved, its face toward Roblox -Z, origin = its centre.
  AegisShieldTrim  its gold rim and the emblem (a hexagon in a ring, two small wings), same origin.
  AegisSword       a short sword (~2.6): grip at the origin, blade up +Y, the guard swept up like two small wings.
  AegisSwordEdge   its glowing edges (Neon).
  AegisDome        the dome's glass: hexagon (and a few pentagon) panels on a half sphere of radius 1.
  AegisDomeFrame   the white frame between the panels, same size.
  AegisShard       one glass shard (long axis +Y).
  AegisWingL/R     wings wrapped forward round the body like a cloak (group offsets from the back).
Warlord's Flail (Demon: black iron, lava)
  FlailHandle      the flail's handle (~3): grip at the origin, up +Y, a spiked collar and a ring the chain hangs from.
  FlailBall        the spiked iron ball, radius ~1 (spikes to ~1.6).  FlailBallCracks: lava cracks on it (Neon).
  WarlordHorns     a pair of huge curved horns (origin = the head's centre).
  (the chain reuses ChainLink from the base kit)
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402
from vfxkit_legend_batch1 import (  # noqa: E402
    P,
    TAU,
    UP,
    assemble,
    export_kit,
    hide_all,
    make_mats,
    place,
    render,
    ringed_tube,
    setup_scene,
    show,
    tri_solid,
)
from vfxkit_legend_batch2 import bar, cone  # noqa: E402
from vfxkit_legend_seraph import feather, quad_solid  # noqa: E402


def moved(ob, offset):
    ob.location = offset
    bpy.context.view_layer.update()
    ob.data.transform(ob.matrix_world)
    ob.location = (0, 0, 0)
    return ob


# ======================================================================================================
# Aegis Sanctum
# ======================================================================================================

SH_W, SH_H, SH_BULGE = 1.2, 2.1, 0.22  # half width, half height, how far the middle bulges forward


def shield_outline(t):
    """The shield's edge, t = 0..1 round it: square shoulders, straight sides, a pointed foot. (x, z)"""
    pts = [(-SH_W, SH_H), (SH_W, SH_H), (SH_W, -SH_H * 0.45), (0.0, -SH_H), (-SH_W, -SH_H * 0.45)]
    # (resampled below)
    return pts


def shield_point(x, z, out=0.0):
    """A point on the curved face: bulges toward Blender -y (Roblox -Z, the front)."""
    k = x / SH_W
    return Vector((x, -SH_BULGE * (1 - k * k) - out, z))


def shield_poly(n_side=14):
    corners = shield_outline(0)
    poly = []
    for i in range(len(corners)):
        a, c = corners[i], corners[(i + 1) % len(corners)]
        for j in range(n_side):
            t = j / n_side
            poly.append((a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t))
    return poly


def aegis_shield(name):
    b = K.Builder()
    poly = shield_poly()
    # a fan from the centre over the curved face, front and back faces joined at the edge (thickness 0.14)
    nf, nb = [], []
    for x, z in poly:
        nf.append(b.v(shield_point(x, z, 0.07)))
        nb.append(b.v(shield_point(x, z, -0.07)))
    cf = b.v(shield_point(0, 0, 0.07))
    cb = b.v(shield_point(0, 0, -0.07))
    m = len(poly)
    for i in range(m):
        j = (i + 1) % m
        b.f([cf, nf[i], nf[j]])
        b.f([cb, nb[j], nb[i]])
        b.f([nf[i], nb[i], nb[j], nf[j]])
    return b.build(name, smooth=True)


def aegis_trim(name):
    b = K.Builder()
    poly = shield_poly(20)
    nrm = Vector((0, -1, 0))
    # the gold rim just in front of the face, a little inside the edge
    pts = [shield_point(x * 0.97, z * 0.98, 0.1) for x, z in poly] + [shield_point(poly[0][0] * 0.97,
                                                                                  poly[0][1] * 0.98, 0.1)]
    for p, q in zip(pts, pts[1:]):
        bar(b, p, q, 0.07, nrm)
    # the emblem: a ring, a hexagon inside it, two small wings out of the ring's sides
    cz = 0.35
    ring = [shield_point(0.62 * math.cos(a), cz + 0.62 * math.sin(a), 0.12) for a in
            [k / 40 * TAU for k in range(41)]]
    for p, q in zip(ring, ring[1:]):
        bar(b, p, q, 0.05, nrm)
    hexp = [shield_point(0.38 * math.cos(a), cz + 0.38 * math.sin(a), 0.13) for a in
            [k / 6 * TAU + math.pi / 6 for k in range(7)]]
    for p, q in zip(hexp, hexp[1:]):
        bar(b, p, q, 0.045, nrm)
    for side in (-1, 1):
        for k in range(4):  # feathers fanning out and down from the ring
            a0 = math.radians(10 + 18 * k)
            p = shield_point(side * 0.66, cz + 0.05 - 0.08 * k, 0.12)
            q = shield_point(side * (0.66 + 0.4 - 0.05 * k), cz + 0.05 - 0.08 * k - 0.35 * math.sin(a0), 0.12)
            bar(b, p, q, 0.035, nrm)
    # a band down the middle below the emblem, ending in a point above the foot
    mid = [shield_point(0, z, 0.11) for z in (cz - 0.66, -SH_H * 0.7)]
    bar(b, mid[0], mid[1], 0.04, nrm)
    return b.build(name, smooth=False)


def aegis_sword(name):
    grip = ringed_tube(name + "_g", -0.45, 0.25, 0.07, [(0.15, 0.02, 0.05), (0.85, 0.02, 0.05)], wrap=(0.2, 0.8, 5),
                       nu=40, nr=8)
    pommel = moved(K.ico(name + "_o", 1, lambda d: 0.11), (0, 0, -0.52))
    b = K.Builder()
    # the guard: two small wings swept up (not a flat bar)
    for side in (-1, 1):
        for k in range(3):
            root = Vector((side * 0.06, 0, 0.27 + 0.02 * k))
            d = Vector((side * 0.9, 0, 0.45 + 0.25 * k)).normalized()
            s = Vector((0, 1, 0))
            feather(b, root, d, s, 0.55 - 0.12 * k, 0.12, 0.05, curve=0.05, col0=1.0, col1=0.9, notches=0,
                    seed=600 + k)
    # the blade: a leaf shape, diamond section
    L, W, T = 2.0, 0.17, 0.05
    nu = 24
    top, bot = [], []
    for i in range(nu + 1):
        u = i / nu
        w = W * (1 + 0.25 * math.sin(math.pi * u * 0.9)) * (1 - u ** 3)
        z = 0.32 + L * u
        top.append([Vector((-w, 0, z)), Vector((0, -T, z)), Vector((w, 0, z)), Vector((0, T, z))])
    for i in range(nu):
        for k in range(4):
            k2 = (k + 1) % 4
            b.f([b.v(top[i][k]), b.v(top[i][k2]), b.v(top[i + 1][k2]), b.v(top[i + 1][k])])
    return K.join(name, [grip, pommel, b.build(name + "_b", smooth=False)])


def aegis_sword_edge(name):
    b = K.Builder()
    L, W = 2.0, 0.17
    nu = 24
    for side in (-1, 1):
        pts = []
        for i in range(nu + 1):
            u = i / nu
            w = W * (1 + 0.25 * math.sin(math.pi * u * 0.9)) * (1 - u ** 3)
            pts.append(Vector((side * (w + 0.012), 0, 0.32 + L * u)))
        for p, q in zip(pts, pts[1:]):
            bar(b, p, q, 0.018, Vector((0, -1, 0)))
    return b.build(name, smooth=False)


def dome_cells(subdiv=2):
    """The dual of an icosphere: one polygon (hexagon, a few pentagons) per vertex on the upper half."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    bm.verts.ensure_lookup_table()
    cells = []
    for v in bm.verts:
        if v.co.z < -0.12:
            continue
        n = v.co.normalized()
        cs = [f.calc_center_median().normalized() for f in v.link_faces]
        ref = (Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0)))
        e1 = (ref - n * ref.dot(n)).normalized()
        e2 = n.cross(e1)
        cs.sort(key=lambda c: math.atan2((c - n).dot(e2), (c - n).dot(e1)))
        # keep the dome on the ground: nothing below z = 0
        cs = [Vector((c.x, c.y, max(c.z, 0.0))) for c in cs]
        cells.append((n, cs))
    bm.free()
    return cells


def aegis_dome(name):
    b = K.Builder()
    for n, cs in dome_cells():
        c = sum(cs, Vector()) / len(cs)
        inner = [c + (p - c) * 0.88 for p in cs]
        quad_solid(b, [p * 1.004 for p in inner], [p * 0.996 for p in inner], [0.9] * len(inner))
    return b.build(name, smooth=False)


def aegis_dome_frame(name):
    b = K.Builder()
    done = set()
    for n, cs in dome_cells():
        for p, q in zip(cs, cs[1:] + cs[:1]):
            key = tuple(sorted([(round(p.x, 3), round(p.y, 3), round(p.z, 3)), (round(q.x, 3), round(q.y, 3),
                                                                                  round(q.z, 3))]))
            if key in done or (p - q).length < 1e-4:
                continue
            done.add(key)
            mid = ((p + q) / 2).normalized()
            bar(b, p * 1.006, q * 1.006, 0.018, mid)
    # a ring round the foot
    foot = [P(1.0, k / 64 * TAU, 0.01) for k in range(65)]
    for p, q in zip(foot, foot[1:]):
        bar(b, p, q, 0.03, Vector((p.x, p.y, 0)).normalized())
    return b.build(name, smooth=False)


def aegis_shard(name, seed=611):
    rng = random.Random(seed)
    b = K.Builder()
    tip = Vector((0, 0, 1.0))
    base = [Vector((0.18 * math.cos(a) * rng.uniform(0.6, 1.2), 0.05 * math.sin(a), 0)) for a in
            [k / 5 * TAU for k in range(5)]]
    vb = [b.v(p) for p in base]
    vt = b.v(tip)
    vo = b.v(Vector((0, 0, -0.25)))
    for i in range(5):
        j = (i + 1) % 5
        b.f([vb[i], vb[j], vt])
        b.f([vb[j], vb[i], vo])
    return b.build(name, smooth=False)


def aegis_wing(name, side, seed=621):
    """Wrapped forward: the arm curls from the back round the side to the front; feathers hang down like a cloak."""
    rng = random.Random(seed)
    b = K.Builder()

    def arm(u):
        a = math.radians(20) + u * math.radians(130)  # angle round the body, from behind to the front
        r = 0.75 + 0.35 * math.sin(math.pi * u)
        return Vector((side * r * math.sin(a), r * math.cos(a) + 0.1, 1.45 + 0.35 * math.sin(math.pi * u * 0.8)))

    n_f = 16
    for i in range(n_f):
        f = i / (n_f - 1)
        root = arm(f)
        out = Vector((root.x, root.y - 0.1, 0)).normalized()
        d = (Vector((0, 0, -1)) + out * 0.18).normalized()
        s = out.cross(d).normalized()
        length = 2.2 + 0.6 * math.sin(math.pi * f) + rng.uniform(-0.05, 0.05)
        feather(b, root, d, s, length, 0.5, 0.05, curve=0.06, col0=1.0, col1=0.85, notches=0, seed=seed + i)
    for i in range(10):  # coverts over the arm
        f = i / 9
        root = arm(f) + Vector((0, 0, 0.12))
        out = Vector((root.x, root.y - 0.1, 0)).normalized()
        d = (Vector((0, 0, -1)) + out * 0.3).normalized()
        s = out.cross(d).normalized()
        feather(b, root, d, s, 0.8, 0.26, 0.05, curve=0.03, col0=1.0, col1=0.95, notches=0, seed=seed + 40 + i)
    arm_tube = K.tube(name + "_a", arm, lambda u, a: 0.07, 30, 7, smooth=True)
    return K.join(name, [b.build(name + "_f", smooth=False), arm_tube])


# ======================================================================================================
# Warlord's Flail
# ======================================================================================================


def flail_handle(name):
    pole = ringed_tube(name + "_p", -0.6, 2.4, 0.11, [(0.05, 0.05, 0.03), (0.4, 0.04, 0.03), (0.92, 0.07, 0.05)],
                       wrap=(0.1, 0.38, 6), nu=70, nr=10)
    parts = [pole]
    for j in range(6):  # a spiked collar near the top
        a = j / 6 * TAU
        parts.append(cone(name + "_k%d" % j, P(0.14, a, 2.05), P(0.42, a, 2.25), 0.06, 5))
    loop = K.tube(name + "_r", lambda u: Vector((0.16 * math.cos(u * TAU), 0, 2.6 + 0.16 * math.sin(u * TAU))),
                  lambda u, a: 0.045, 24, 6, smooth=True, cap0=False, cap1=False)
    parts.append(loop)
    parts.append(moved(K.ico(name + "_o", 1, lambda d: 0.16, scale=(1, 1, 1.1)), (0, 0, -0.68)))
    return K.join(name, parts)


def ball_dirs(n=14, seed=631):
    rng = random.Random(seed)
    out = []
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(1 - z * z)
        a = golden * i + rng.uniform(-0.1, 0.1)
        out.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    return out


def flail_ball(name):
    core = K.ico(name + "_c", 3, lambda d: 1.0 + 0.03 * math.sin(d.x * 9) * math.sin(d.y * 7))
    parts = [core]
    for i, d in enumerate(ball_dirs()):
        parts.append(cone(name + "_s%d" % i, d * 0.9, d * 1.65, 0.2, 6))
    # the ring the chain hangs from (on top, +z)
    parts.append(K.tube(name + "_r", lambda u: Vector((0.22 * math.cos(u * TAU), 0, 1.15 + 0.22 * math.sin(u * TAU))),
                        lambda u, a: 0.06, 24, 6, smooth=True, cap0=False, cap1=False))
    return K.join(name, parts)


def flail_cracks(name, seed=641):
    rng = random.Random(seed)
    b = K.Builder()
    for k in range(9):
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()
        t = d.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
        pts = []
        p = d
        for j in range(7):
            pts.append(p.normalized() * 1.03)
            p = (p + t * 0.16 + Vector((rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06),
                                        rng.uniform(-0.06, 0.06)))).normalized()
        for a, c in zip(pts, pts[1:]):
            bar(b, a, c, 0.028, ((a + c) / 2).normalized())
    return b.build(name, smooth=False)


def warlord_horns(name):
    """Big bull horns: out from the temples, then sweeping up and a little forward, ridged near the root."""
    parts = []
    for side in (-1, 1):
        def c(u, side=side):
            return Vector((side * (0.42 + 1.25 * math.sin(u * math.pi / 2)), -0.15 - 0.45 * u ** 2,
                           0.35 + 0.15 * u + 1.25 * u ** 2.2))

        def r(u, a):
            base = 0.27 * (1 - u) ** 0.85 + 0.015
            ridge = 0.025 * max(0.0, math.sin(u * 40)) * (1 - u) if u < 0.6 else 0.0
            return base + ridge

        parts.append(K.tube(name + ("_l" if side > 0 else "_r"), c, r, 60, 12, smooth=True))
    return K.join(name, parts)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    setup_scene()
    M = make_mats()

    # Aegis Sanctum
    g = {"Shield": {"AegisShield": aegis_shield("AegisShield"), "AegisShieldTrim": aegis_trim("AegisShieldTrim")},
         "Sword": {"AegisSword": aegis_sword("AegisSword"), "AegisSwordEdge": aegis_sword_edge("AegisSwordEdge")},
         "WingL": {"AegisWingL": aegis_wing("AegisWingL", 1)},
         "WingR": {"AegisWingR": aegis_wing("AegisWingR", -1)}}
    s = {"AegisDome": aegis_dome("AegisDome"), "AegisDomeFrame": aegis_dome_frame("AegisDomeFrame"),
         "AegisShard": aegis_shard("AegisShard")}
    rep = export_kit("Aegis", g, s)
    hide_all()
    assemble({"AegisShield": (g["Shield"]["AegisShield"], M["white"]),
              "AegisShieldTrim": (g["Shield"]["AegisShieldTrim"], M["gold"])}, rep["groups"]["Shield"], M,
             Vector((-7, 0, 1)))
    assemble({"AegisSword": (g["Sword"]["AegisSword"], M["silver"]),
              "AegisSwordEdge": (g["Sword"]["AegisSwordEdge"], M["goldglow"])}, rep["groups"]["Sword"], M,
             Vector((-4, 0, 0)))
    assemble({"AegisWingL": (g["WingL"]["AegisWingL"], M["white"])}, rep["groups"]["WingL"], M, Vector((0, 0, 0)))
    assemble({"AegisWingR": (g["WingR"]["AegisWingR"], M["white"])}, rep["groups"]["WingR"], M, Vector((0, 0, 0)))
    place(s["AegisDome"], M["sky"], (6, 0, -2), (0, 0, 0), 3)
    place(s["AegisDomeFrame"], M["white"], (6, 0, -2), (0, 0, 0), 3)
    place(s["AegisShard"], M["sky"], (10.5, 0, 1))
    show(list(g["Shield"].values()) + list(g["Sword"].values()) + [g["WingL"]["AegisWingL"], g["WingR"]["AegisWingR"]]
         + list(s.values()))
    render("aegis_meshes.png", (1, -30, 0.5), (90, 0, 0), 22)
    render("aegis_wings.png", (-9, -9, 2.5), (85, 0, -45), 6)

    # Warlord's Flail
    g = {"Handle": {"FlailHandle": flail_handle("FlailHandle")},
         "Ball": {"FlailBall": flail_ball("FlailBall"), "FlailBallCracks": flail_cracks("FlailBallCracks")},
         "Horns": {"WarlordHorns": warlord_horns("WarlordHorns")}}
    rep = export_kit("Flail", g, {})
    hide_all()
    assemble({"FlailHandle": (g["Handle"]["FlailHandle"], M["iron"])}, rep["groups"]["Handle"], M,
             Vector((-4, 0, -1)))
    assemble({"FlailBall": (g["Ball"]["FlailBall"], M["iron"]),
              "FlailBallCracks": (g["Ball"]["FlailBallCracks"], M["magma"])}, rep["groups"]["Ball"], M,
             Vector((0, 0, 0)))
    assemble({"WarlordHorns": (g["Horns"]["WarlordHorns"], M["horn"])}, rep["groups"]["Horns"], M,
             Vector((4.5, 0, -0.5)))
    show(list(g["Handle"].values()) + list(g["Ball"].values()) + list(g["Horns"].values()))
    render("flail_meshes.png", (0, -30, 0.3), (90, 0, 0), 12)
    render("flail_horns.png", (4.5 - 7, -7, 1), (80, 0, -45), 5)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitBatch4.blend"))


if __name__ == "__main__":
    main()
