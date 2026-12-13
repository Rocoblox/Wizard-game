"""Collect every finished wand (Assets/Blender/Wands/W*.blend) into one FBX + JSON for Roblox.

Run in the background (never touches the open Blender windows):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup \
      --python Tools/Wands/export.py

Output: Assets/Export/Wands/Wands.fbx (all meshes, each re-centred on its own bounding box, unique names
<WandId>_<group_><Material>) and Wands.json, which lists per wand every part (centre, size, Roblox material,
colour, transparency, spin data) and every marker (Attachment), all in ROBLOX axes relative to the grip:

    Roblox (X, Y, Z) = (-x, z, y)  [Blender x, y, z]     (tip points to Roblox -Z, wand top = Roblox +Y)
"""
import glob
import json
import re
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
BLEND_DIR = os.path.join(ROOT, "Assets", "Blender", "Wands")
EXPORT_DIR = os.path.join(ROOT, "Assets", "Export", "Wands")
OUT_DIR = os.path.join(HERE, "out")

P = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))           # Blender -> Roblox axes
W2B = Matrix.Rotation(1.5707963267948966, 3, "X")        # wand space -> Blender (same as wandkit.finish)


def rbx(v):
    return [round(float(x), 4) for x in (P @ Vector(v))]


def size_rbx(s):
    return [round(float(s[0]), 4), round(float(s[2]), 4), round(float(s[1]), 4)]


def main():
    files = sorted(f for f in glob.glob(os.path.join(BLEND_DIR, "W*.blend")) if not f.endswith(".blend1"))
    # start from an empty file
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wand_colls = []
    for f in files:
        wid = os.path.splitext(os.path.basename(f))[0]
        with bpy.data.libraries.load(f, link=False) as (src, dst):
            dst.collections = [c for c in src.collections if c == wid]
        for c in dst.collections:
            if c is None:
                continue
            bpy.context.scene.collection.children.link(c)
            wand_colls.append(c)
    bpy.context.view_layer.update()  # matrix_world of loaded objects is only valid after this
    data = {"axes": "roblox = (-x, z, y) of blender; origin = grip centre", "wands": {}}
    export_objs = []
    for coll in wand_colls:
        wid = coll.name
        info_path = os.path.join(OUT_DIR, wid + ".json")
        info = json.load(open(info_path, encoding="utf-8")) if os.path.exists(info_path) else {}
        w = {"info": info.get("info", {}), "fx": info.get("fx", {}), "report": info.get("report", {}),
             "parts": [], "markers": []}
        for o in coll.all_objects:
            if o.type == "MESH":
                me = o.data
                if me.users > 1:
                    o.data = me = me.copy()
                me.transform(o.matrix_world)
                o.matrix_world = Matrix.Identity(4)
                if not me.vertices:
                    continue
                xs = [v.co for v in me.vertices]
                mn = Vector((min(v.x for v in xs), min(v.y for v in xs), min(v.z for v in xs)))
                mx = Vector((max(v.x for v in xs), max(v.y for v in xs), max(v.z for v in xs)))
                c = (mn + mx) / 2
                me.transform(Matrix.Translation(-c))
                o.location = c
                m = me.materials[0] if me.materials else None
                mname = m.name if m else "Unknown"
                hexc = (m.get("roblox_color") if m else None) or "#808080"
                rmat = (m.get("roblox_material") if m else None) or "SmoothPlastic"
                transp = float(m.get("roblox_transparency", 0.0)) if m else 0.0
                me.calc_loop_triangles()
                part = {"name": o.name, "material": mname, "roblox_material": rmat, "color": hexc,
                        "transparency": transp, "center": rbx(c), "size": size_rbx(mx - mn),
                        "tris": len(me.loop_triangles)}
                if o.get("group"):
                    axis = P @ (W2B @ Vector(o.get("spin_axis", (0, 0, 1))))
                    center = P @ (W2B @ Vector(o.get("spin_center", (0, 0, 0))))
                    part["group"] = o["group"]
                    part["spin"] = float(o.get("spin", 0))
                    part["spin_axis"] = [round(float(x), 4) for x in axis.normalized()]
                    part["spin_center"] = [round(float(x), 4) for x in center]
                    part["bob"] = float(o.get("bob", 0))
                    part["bob_speed"] = float(o.get("bob_speed", 1))
                w["parts"].append(part)
                export_objs.append(o)
            elif o.type == "EMPTY" and o.get("kind"):
                entry = {"name": re.sub(r"\.\d{3}$", "", o.name), "kind": o["kind"], "pos": rbx(o.matrix_world.translation if o.matrix_world.translation.length > 0 else o.location)}
                for k in o.keys():
                    if k == "kind" or k.startswith("_"):
                        continue
                    v = o[k]
                    try:
                        json.dumps(v)
                    except TypeError:
                        v = list(v) if hasattr(v, "__len__") else str(v)
                    entry.setdefault("props", {})[k] = v
                w["markers"].append(entry)
        data["wands"][wid] = w

    os.makedirs(EXPORT_DIR, exist_ok=True)
    for o in bpy.context.view_layer.objects:
        o.select_set(o in export_objs)
    fbx = os.path.join(EXPORT_DIR, "Wands.fbx")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                             global_scale=1.0, mesh_smooth_type="OFF", use_mesh_modifiers=True,
                             add_leaf_bones=False, bake_anim=False, path_mode="AUTO")
    with open(os.path.join(EXPORT_DIR, "Wands.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    tris = sum(p["tris"] for w in data["wands"].values() for p in w["parts"])
    print("[export] %d wands, %d meshes, %d tris -> %s" % (len(data["wands"]), len(export_objs), tris, fbx))


if __name__ == "__main__":
    main()
