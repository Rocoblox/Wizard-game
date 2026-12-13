"""Render every wand standing upright side by side (review sheet), one image per half of the set + a full one.

  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/Wands/lineup.py
Output: Assets/Blender/Wands/Renders/_lineup_all.png, _lineup_1.png (W01-W11), _lineup_2.png (W12-W21)
"""
import glob
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import wandkit as K  # noqa: E402

GAP = 0.95


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    out = []
    for f in sorted(glob.glob(os.path.join(K.BLEND_DIR, "W*.blend"))):
        wid = os.path.splitext(os.path.basename(f))[0]
        with bpy.data.libraries.load(f, link=False) as (src, dst):
            dst.collections = [c for c in src.collections if c == wid]
        for c in dst.collections:
            if c:
                bpy.context.scene.collection.children.link(c)
                out.append(c)
    return out


def place(colls):
    up = Matrix.Rotation(math.radians(-90), 4, "X")  # tip (-Y) -> +Z
    for i, c in enumerate(colls):
        m = Matrix.Translation((i * GAP, 0, 0.75)) @ up
        for o in c.all_objects:
            o.matrix_world = m @ o.matrix_world


def lights(x0, x1):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    w = bpy.data.worlds.new("Dark")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.012, 0.014, 0.02, 1)
    sc.world = w
    cx = (x0 + x1) / 2
    for name, loc, e, col, size in (("Key", (cx, -4, 4), 900, (1, 0.95, 0.88), 6),
                                    ("Fill", (cx, -5, 0.5), 250, (0.7, 0.8, 1), 8),
                                    ("Rim", (cx, 4, 4), 500, (0.85, 0.9, 1), 6)):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy, ld.color, ld.size = e, col, size
        o = bpy.data.objects.new(name, ld)
        o.location = loc
        o.rotation_euler = (Vector((cx, 0, 1.5)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(o)


def shot(path, x0, x1):
    sc = bpy.context.scene
    cam = bpy.data.objects.get("Cam") or bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(3.2, (x1 - x0) + 1.2)
    cx = (x0 + x1) / 2
    cam.location = (cx, -8, 1.55)
    cam.rotation_euler = (math.radians(90), 0, 0)
    sc.camera = cam
    span = (x1 - x0) + 1.2
    sc.render.resolution_x = 2400
    sc.render.resolution_y = int(2400 * 3.2 / max(span, 3.2))
    sc.render.filepath = path
    sc.eevee.taa_render_samples = 48
    bpy.ops.render.render(write_still=True)


def main():
    colls = load()
    place(colls)
    n = len(colls)
    lights(0, (n - 1) * GAP)
    shot(os.path.join(K.RENDER_DIR, "_lineup_all.png"), 0, (n - 1) * GAP)
    half = (n + 1) // 2
    shot(os.path.join(K.RENDER_DIR, "_lineup_1.png"), 0, (half - 1) * GAP)
    shot(os.path.join(K.RENDER_DIR, "_lineup_2.png"), half * GAP, (n - 1) * GAP)
    print("[lineup] %d wands" % n)


main()
