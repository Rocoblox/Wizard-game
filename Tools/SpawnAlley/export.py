"""Export a kit .blend (Buildings / Props / Shops / Ground) to FBX + JSON for Roblox.

Run in the background (never touches the open Blender windows):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b Assets/Blender/SpawnAlley/Props.blend \
      --python Tools/SpawnAlley/export.py -- Props

Every top-level collection is a module. Every mesh in it becomes one MeshPart in Roblox; its mesh is
re-centred on its own bounding box before export (MeshPart pivot = bbox centre). The JSON lists, per module,
each part's centre/size and every marker, in ROBLOX module-local axes:

    Roblox (X, Y, Z) = (-x, z, y)   [Blender x, y, z]

so a module's front (Blender -Y) faces Roblox -Z, which is the Roblox "front" convention. This is the same
turn Roblox's FBX importer applies (seen in Normandy Tools/AmmoBox), verified again on the first upload.
"""
import json
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kit  # noqa: E402

P = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Blender -> Roblox axes (det +1, a pure rotation)


def to_rbx(v):
    return list(P @ Vector(v))


def rot_rbx(m3):
    r = P @ m3 @ P.transposed()
    return [round(r[i][j], 6) for i in range(3) for j in range(3)]


def size_rbx(s):
    return [s[0], s[2], s[1]]


def rnd(v, n=4):
    return [round(float(x), n) for x in v]


def module_collections():
    scene_coll = bpy.context.scene.collection
    if not scene_coll.children:
        # a library-only file (Decor.blend from assemble.py) has its collections unlinked: link the roots
        child = {c.name for p in bpy.data.collections for c in p.children}
        for c in bpy.data.collections:
            if c.name not in child:
                scene_coll.children.link(c)
    # preview-only collections (e.g. PortalPreviewLife, _Preview) are never exported
    return [c for c in scene_coll.children if "Preview" not in c.name and not c.name.startswith("_")]


def export(kit_name):
    out_dir = kit.EXPORT_DIR
    os.makedirs(out_dir, exist_ok=True)
    data = {"kit": kit_name, "axes": "roblox = (-x, z, y) of blender", "modules": {}}
    export_objs = []
    names_seen = set()
    for coll in module_collections():
        mod = {"parts": [], "markers": []}
        for o in coll.all_objects:
            if o.type == "MESH":
                if o.name in names_seen:
                    raise RuntimeError("duplicate mesh name %s" % o.name)
                names_seen.add(o.name)
                # bake world transform into the mesh, then move the origin to the bbox centre
                me = o.data
                if me.users > 1:
                    o.data = me = me.copy()
                me.transform(o.matrix_world)
                if o.matrix_world.determinant() < 0:
                    me.flip_normals()  # a mirrored object: keep its faces pointing outward
                o.matrix_world = Matrix.Identity(4)
                xs = [v.co for v in me.vertices]
                if not xs:
                    continue
                mn = Vector((min(v.x for v in xs), min(v.y for v in xs), min(v.z for v in xs)))
                mx = Vector((max(v.x for v in xs), max(v.y for v in xs), max(v.z for v in xs)))
                c = (mn + mx) / 2
                me.transform(Matrix.Translation(-c))
                o.location = c
                mat = me.materials[0] if me.materials else None
                mname = mat.name if mat else "WoodDark"
                hexc, rbx_mat, _r, emit, _m = kit.PALETTE.get(mname, ("#808080", "SmoothPlastic", 0, 0, 0))
                me.calc_loop_triangles()
                mod["parts"].append({
                    "name": o.name, "material": mname, "roblox_material": rbx_mat, "color": hexc,
                    "glow": emit > 0, "center": rnd(to_rbx(c)), "size": rnd(size_rbx(mx - mn)),
                    "tris": len(me.loop_triangles),
                })
                if o.get("kind"):
                    pr = {k: (o[k] if isinstance(o[k], (int, float, str)) else list(o[k]))
                          for k in o.keys() if not k.startswith("_")}
                    mod["parts"][-1]["props"] = pr
                export_objs.append(o)
            elif o.type == "EMPTY" and o.get("kind"):
                mw = o.matrix_world
                entry = {"name": o.name, "kind": o["kind"], "pos": rnd(to_rbx(mw.translation)),
                         "rot": rot_rbx(mw.to_3x3().normalized())}
                if o["kind"] == "collision":
                    s = mw.to_scale()
                    entry["size"] = rnd(size_rbx((abs(s.x) * 2, abs(s.y) * 2, abs(s.z) * 2)))
                for k in o.keys():
                    if k in ("kind",) or k.startswith("_"):
                        continue
                    v = o[k]
                    try:
                        json.dumps(v)
                        entry.setdefault("props", {})[k] = v
                    except TypeError:
                        entry.setdefault("props", {})[k] = list(v) if hasattr(v, "__len__") else str(v)
                mod["markers"].append(entry)
        if mod["parts"] or mod["markers"]:
            data["modules"][coll.name] = mod

    # FBX: only the meshes
    for o in bpy.context.view_layer.objects:
        o.select_set(o in export_objs)
    fbx = os.path.join(out_dir, kit_name + ".fbx")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                             global_scale=1.0, mesh_smooth_type="FACE", use_mesh_modifiers=True,
                             add_leaf_bones=False, bake_anim=False, path_mode="AUTO")
    js = os.path.join(out_dir, kit_name + ".json")
    with open(js, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    total = sum(p["tris"] for m in data["modules"].values() for p in m["parts"])
    print("[export] %s: %d modules, %d meshes, %d tris -> %s" % (kit_name, len(data["modules"]), len(export_objs), total, fbx))
    big = [p["name"] for m in data["modules"].values() for p in m["parts"] if p["tris"] > 20000]
    if big:
        print("[export] WARNING meshes over 20k tris (Roblox limit):", big)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    export(argv[0] if argv else os.path.splitext(os.path.basename(bpy.data.filepath))[0])
