"""Find props that clip into walls, buildings or each other in the assembled alley.

    python Tools/Blender/bl.py <port> Tools/SpawnAlley/audit_overlaps.py [json=out.json]

Run in a window that has SpawnAlley.blend open. For every placed instance it builds a world-space BVH of
its visible meshes, then tests each PROP/decor instance against every other instance whose bounding box
it touches (the Ground module is skipped: props stand on it). For each clipping pair it reports how deep
the prop goes in: the share of the prop's vertices that sit inside the other object's mesh, and the
deepest one (distance to the other's surface). Touching (a lantern bracket on a wall) gives ~0 depth.
"""
import json
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SKIP = {"Ground", "PortalFX"}  # PortalFX discs sit inside the ring stone on purpose
PROP_PREFIX = ("PRP_", "Decor")


def inst_meshes(e):
    """(world verts, polys) of every visible mesh in an instance (recursing into nested instances)."""
    out = []
    def walk(coll, mat):
        for o in coll.all_objects:
            if o.type == "MESH" and not o.name.startswith("COL_"):
                if o.hide_render:
                    continue
                m = mat @ o.matrix_world
                me = o.data
                out.append(([m @ v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons]))
            elif o.type == "EMPTY" and o.instance_type == "COLLECTION" and o.instance_collection:
                walk(o.instance_collection, mat @ o.matrix_world)
    walk(e.instance_collection, e.matrix_world)
    return out


def build(meshes):
    verts, polys = [], []
    for vs, ps in meshes:
        base = len(verts)
        verts += vs
        polys += [tuple(base + i for i in p) for p in ps]
    if not polys:
        return None, verts
    return BVHTree.FromPolygons(verts, polys, all_triangles=False, epsilon=0.0), verts


def bbox(verts):
    mn = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
    mx = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
    return mn, mx


def inside(bvh, p):
    """Ray-parity test: count hits along +X (with a small jitter so we don't graze edges)."""
    d = Vector((1, 0.0137, 0.0071)).normalized()
    hits, o = 0, p.copy()
    for _ in range(40):
        loc, nrm, idx, dist = bvh.ray_cast(o, d)
        if loc is None:
            break
        hits += 1
        o = loc + d * 1e-4
    return hits % 2 == 1


def main(argv):
    insts = []
    for e in bpy.data.collections["Placed"].objects:
        if e.instance_type != "COLLECTION" or not e.instance_collection:
            continue
        name = e.instance_collection.name
        if name in SKIP:
            continue
        ms = inst_meshes(e)
        bvh, verts = build(ms)
        if bvh is None:
            continue
        insts.append({"e": e, "mod": name, "bvh": bvh, "verts": verts, "bb": bbox(verts)})
    # decor kit (ropes) lives as plain objects
    dec = bpy.data.collections.get("Decor")
    if dec:
        for o in dec.all_objects:
            if o.type == "MESH":
                vs = [o.matrix_world @ v.co for v in o.data.vertices]
                bvh = BVHTree.FromPolygons(vs, [tuple(p.vertices) for p in o.data.polygons])
                insts.append({"e": o, "mod": "Decor:" + o.name, "bvh": bvh, "verts": vs, "bb": bbox(vs)})
    issues = []
    for i, a in enumerate(insts):
        if not a["mod"].startswith(PROP_PREFIX):
            continue
        for j, b in enumerate(insts):
            if i == j:
                continue
            if b["mod"].startswith(PROP_PREFIX) and j < i:
                continue  # prop-prop pairs once
            amn, amx = a["bb"]
            bmn, bmx = b["bb"]
            if any(amx[k] < bmn[k] or bmx[k] < amn[k] for k in range(3)):
                continue
            pairs = a["bvh"].overlap(b["bvh"])
            if not pairs:
                continue
            # depth: verts of A inside B
            vin, deepest, at = 0, 0.0, None
            step = max(1, len(a["verts"]) // 400)
            sample = a["verts"][::step]
            for v in sample:
                if bmn.x <= v.x <= bmx.x and bmn.y <= v.y <= bmx.y and bmn.z <= v.z <= bmx.z and inside(b["bvh"], v):
                    vin += 1
                    loc, nrm, idx, dist = b["bvh"].find_nearest(v)
                    if dist and dist > deepest:
                        deepest, at = dist, v
            issues.append({
                "prop": a["e"].name, "prop_mod": a["mod"], "other": b["e"].name, "other_mod": b["mod"],
                "tri_pairs": len(pairs), "verts_inside_pct": round(100 * vin / max(1, len(sample)), 1),
                "deepest": round(deepest, 3), "at": [round(c, 2) for c in (at or a["e"].matrix_world.translation)],
                "prop_pos": [round(c, 2) for c in a["e"].matrix_world.translation],
            })
    issues.sort(key=lambda d: (-d["deepest"], -d["tri_pairs"]))
    out = None
    for arg in argv:
        if arg.startswith("json="):
            out = arg[5:]
            with open(out, "w", encoding="utf-8") as f:
                json.dump(issues, f, indent=1)
    return {"instances": len(insts), "issues": len(issues), "top": issues[:60], "json": out}


if __name__ == "__main__":
    result = main(sys.argv[1:])
