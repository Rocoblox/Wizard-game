"""For props that clip, find the smallest sideways move that clears everything (+ a small gap).

    python Tools/Blender/bl.py <port> Tools/SpawnAlley/solve_clearance.py PRP_Barrel.062 PRP_Bench.053 ...

Run after assemble.py (SpawnAlley.blend open). Tries 16 horizontal directions in 0.05 steps up to 2.5 studs
and keeps the shortest move with no triangle overlap against any other placed instance (Ground and the
spinning PortalFX layers skipped) and still clear after an extra GAP. Reports the new (x, y) for the
LAYOUT row in assemble.py; nothing is changed here.
"""
import math
import sys

import bpy
from mathutils import Matrix, Vector

import audit_overlaps as au

GAP = 0.12


def main(names):
    insts = {}
    for e in bpy.data.collections["Placed"].objects:
        if e.instance_type != "COLLECTION" or not e.instance_collection:
            continue
        if e.instance_collection.name in au.SKIP:
            continue
        insts[e.name] = e
    others = {}
    for n, e in insts.items():
        bvh, verts = au.build(au.inst_meshes(e))
        if bvh:
            others[n] = (bvh, au.bbox(verts))
    res = {}
    for n in names:
        e = insts[n]
        local = []  # prop geometry relative to its own origin
        inv = e.matrix_world.inverted()
        meshes = au.inst_meshes(e)
        best = None
        for step in range(1, 51):
            d = step * 0.05
            for k in range(16):
                a = 2 * math.pi * k / 16
                off = Vector((math.cos(a) * d, math.sin(a) * d, 0))
                ok = True
                for test_d in (d, d + GAP):
                    o2 = Vector((math.cos(a) * test_d, math.sin(a) * test_d, 0))
                    ms = [([v + o2 for v in vs], ps) for vs, ps in meshes]
                    bvh, verts = au.build(ms)
                    mn, mx = au.bbox(verts)
                    for on, (obvh, (omn, omx)) in others.items():
                        if on == n:
                            continue
                        if any(mx[i] < omn[i] or omx[i] < mn[i] for i in range(3)):
                            continue
                        if bvh.overlap(obvh):
                            ok = False
                            break
                    if not ok:
                        break
                if ok:
                    # prefer moves toward the walkway centre line (x = 0) on ties
                    p = e.matrix_world.translation
                    score = (d, abs(p.x + off.x))
                    if best is None or score < best[0]:
                        best = (score, off)
            if best:
                break
        p = e.matrix_world.translation
        if best:
            off = best[1] + best[1].normalized() * GAP
            res[n] = {"from": [round(p.x, 2), round(p.y, 2)], "to": [round(p.x + off.x, 2), round(p.y + off.y, 2)],
                      "moved": round(off.length, 2)}
        else:
            res[n] = {"from": [round(p.x, 2), round(p.y, 2)], "to": None}
    return res


if __name__ == "__main__":
    result = main(sys.argv[1:])
