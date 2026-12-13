"""Ground of the Spawn Alley: stone paving, gutters, steps, spawn pad, portal plaza.

Layout (SPAWN_ALLEY_PLAN.md Â§2), Blender axes, +Y = north (toward the portal):
  spawn square x -18..18, y 0..32, z 0
  lane         x -8..8,   y 32..70, z 0  (paving -6.5..6.5, gutters at the sides)
  steps        x -8..8,   y 70..75, 4 x 0.5 rise
  portal plaza x -18..18, y 75..103, z 2  (raked gravel, stone path, torii platform)

Run alone:  python Tools/Blender/bl.py 9880 Tools/SpawnAlley/ground.py   (builds + renders a check view)
Imported by assemble.py:  ground.build(coll)
"""
import importlib
import math
import random

import bmesh
import bpy
from mathutils import Vector

import kit
importlib.reload(kit)

PAVE_MATS = ("StonePave", "StonePaveDark", "StonePaveWarm")
PLAZA_Z = 2.0
SPAWN_CENTRE = (0.0, 10.0)
LANE_END = 70.0     # lane y 32..70
PLAZA_Y0 = 75.0     # steps y 70..75 (4 x 0.5 rise, 1.25 tread)
PLAZA_Y1 = 103.0    # plaza y 75..103
PLAT_Y0 = 87.0      # torii platform y 87..101
TORII_Y = 95.0


class Batch:
    """Collects many small boxes per material into one bmesh each (fast, one object per material)."""

    def __init__(self, prefix):
        self.prefix = prefix
        self.bms = {}

    def box(self, mn, mx, material, bevel=0.07, drop_bottom=True):
        bm = self.bms.setdefault(material, bmesh.new())
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1.0)
        size = Vector([mx[i] - mn[i] for i in range(3)])
        centre = Vector([(mx[i] + mn[i]) / 2 for i in range(3)])
        bmesh.ops.scale(tmp, vec=size, verts=tmp.verts)
        if drop_bottom:
            bottom = [f for f in tmp.faces if f.normal.z < -0.9]
            bmesh.ops.delete(tmp, geom=bottom, context="FACES_ONLY")
        if bevel:
            b = min(bevel, min(size) * 0.4)
            edges = [e for e in tmp.edges if not e.is_boundary]
            bmesh.ops.bevel(tmp, geom=edges, offset=b, segments=1, affect="EDGES", profile=0.5)
        bmesh.ops.translate(tmp, vec=centre, verts=tmp.verts)
        me = bpy.data.meshes.new("_tmp")
        tmp.to_mesh(me)
        tmp.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)

    def add_obj(self, material, obj):
        """Append an existing object's mesh (world space) and delete the object."""
        bm = self.bms.setdefault(material, bmesh.new())
        me = obj.data.copy()
        me.transform(obj.matrix_world)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        bpy.data.objects.remove(obj, do_unlink=True)

    def finish(self):
        out = []
        for material, bm in sorted(self.bms.items()):
            out.append(kit.mesh_obj("%s_%s" % (self.prefix, material), bm, material))
        self.bms = {}
        return out


def pave_rect(batch, rnd, x0, x1, y0, y1, z, length=(1.7, 3.3), width=(1.1, 1.7), gap=0.12,
              along="x", skip=None, mats=PAVE_MATS, jitter=0.025):
    """Running-bond setts filling a rectangle. along='x': stones' long side runs along x, rows step in y."""
    if along == "x":
        a0, a1, b0, b1 = x0, x1, y0, y1
    else:
        a0, a1, b0, b1 = y0, y1, x0, x1
    b = b0
    row = 0
    while b < b1 - 0.3:
        w = min(rnd.uniform(*width), b1 - b)
        a = a0 - (rnd.uniform(0.3, 1.2) if row % 2 else 0)
        a = max(a, a0)
        first = True
        while a < a1 - 0.3:
            ln = rnd.uniform(*length)
            if first and row % 2:
                ln *= 0.55
            first = False
            ln = min(ln, a1 - a)
            if a1 - (a + ln) < 0.6:  # avoid a sliver at the row end
                ln = a1 - a
            top = z + rnd.uniform(-jitter, jitter)
            if along == "x":
                mn = (a + gap / 2, b + gap / 2, z - 0.35)
                mx = (a + ln - gap / 2, b + w - gap / 2, top)
            else:
                mn = (b + gap / 2, a + gap / 2, z - 0.35)
                mx = (b + w - gap / 2, a + ln - gap / 2, top)
            cx, cy = (mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2
            if not (skip and skip(cx, cy)):
                batch.box(mn, mx, rnd.choice(mats))
            a += ln
        b += w
        row += 1


def build_spawn_pad(coll):
    """Two-tier octagonal granite pad with a glowing rune circle. Top at z 1.0."""
    cx, cy = SPAWN_CENTRE
    objs = []
    rot = (0, 0, math.radians(22.5))
    # radius here = circumradius of the octagon
    r1, r2 = 5.6, 4.4
    objs.append(kit.lathe("Pad_Lower", [(r1, -0.3), (r1, 0.42), (r1 - 0.08, 0.5), (0, 0.5)], (cx, cy, 0), "StoneCurb", segs=8, rot=rot))
    objs.append(kit.lathe("Pad_Upper", [(r2, 0.45), (r2, 0.92), (r2 - 0.08, 1.0), (0, 1.0)], (cx, cy, 0), "StoneLantern", segs=8, rot=rot))
    # rune circle: two thin glowing rings, 8 radial ticks, 4 diamond sigils (invented shapes)
    glow = []
    for (ra, rb) in ((3.55, 3.75), (2.35, 2.47)):
        glow.append(kit.lathe("Rune_Ring", [(ra, 1.0), (rb, 1.0), (rb, 1.03), (ra, 1.03), (ra, 1.0)], (cx, cy, 0), "RuneGlow", segs=48, caps=False))
    for i in range(8):
        a = i * math.pi / 4
        mid = 3.05
        glow.append(kit.box("Rune_Tick", (0.12, 0.85, 0.03), (cx + mid * math.cos(a), cy + mid * math.sin(a), 1.015),
                            "RuneGlow", rot=(0, 0, a - math.pi / 2), bevel=0))
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        p = (cx + 3.05 * math.cos(a), cy + 3.05 * math.sin(a), 1.015)
        glow.append(kit.box("Rune_Diamond", (0.5, 0.5, 0.03), p, "RuneGlow", rot=(0, 0, a + math.pi / 4), bevel=0))
    glow.append(kit.lathe("Rune_Core", [(0.0, 1.0), (0.7, 1.0), (0.7, 1.03), (0.0, 1.03)], (cx, cy, 0), "RuneGlow", segs=24))
    # dark inlay ring between the glows
    objs.append(kit.lathe("Pad_Inlay", [(2.6, 1.0), (3.4, 1.0), (3.4, 1.012), (2.6, 1.012), (2.6, 1.0)], (cx, cy, 0), "StoneCurb", segs=48, caps=False))
    # spawn points on top (6 around the centre) + a light
    for i in range(6):
        a = i * math.pi / 3
        kit.marker("Spawn_%d" % i, (cx + 1.6 * math.cos(a), cy + 1.6 * math.sin(a), 1.0), "spawn", rot=(0, 0, 0))
    kit.marker("Light_SpawnPad", (cx, cy, 2.0), "light", color="#6FD3FF", preview_power=60, range=14, brightness=1.2)
    return objs + glow


def build_steps(batch, rnd):
    """Four granite steps from the lane (z 0) up to the plaza (z 2), y 70..75, each step in 3-4 stones."""
    for i in range(4):
        top = 0.5 * (i + 1)
        y0 = LANE_END + 1.25 * i
        x = -8.0
        while x < 8.0 - 0.1:
            ln = min(rnd.uniform(3.2, 4.6), 8.0 - x)
            if 8.0 - (x + ln) < 1.0:
                ln = 8.0 - x
            batch.box((x + 0.05, y0 + 0.03, top - 0.55), (x + ln - 0.05, PLAZA_Y0, top), "StoneCurb", bevel=0.08)
            x += ln


def build(coll, seed=7):
    kit.use_collection(coll)
    rnd = random.Random(seed)
    batch = Batch("Ground")
    out = []

    # base slab under everything (dark grout seen between stones)
    out.append(kit.box_minmax("Ground_Base_Square", (-26, -6, -0.6), (26, 32, -0.12), "StoneCurb", bevel=0))
    out.append(kit.box_minmax("Ground_Base_Lane", (-12, 32, -0.6), (12, LANE_END, -0.12), "StoneCurb", bevel=0))

    # --- spawn square: perimeter band of long kerb slabs + running-bond setts ---
    cx, cy = SPAWN_CENTRE
    def under_pad(x, y):
        return math.hypot(x - cx, y - cy) < 5.2
    band = 1.3
    # band along west / east facades
    for xs in ((-18.0, -18.0 + band), (18.0 - band, 18.0)):
        y = 0.0
        while y < 32.0 - 0.1:
            ln = min(rnd.uniform(2.6, 3.6), 32.0 - y)
            batch.box((xs[0] + 0.05, y + 0.05, -0.35), (xs[1] - 0.05, y + ln - 0.05, rnd.uniform(-0.02, 0.02)), "StonePaveDark")
            y += ln
    # band along the south backdrop
    x = -18.0 + band
    while x < 18.0 - band - 0.1:
        ln = min(rnd.uniform(2.6, 3.6), 18.0 - band - x)
        batch.box((x + 0.05, 0.05, -0.35), (x + ln - 0.05, band - 0.05, rnd.uniform(-0.02, 0.02)), "StonePaveDark")
        x += ln
    pave_rect(batch, rnd, -18 + band, 18 - band, band, 32.0, 0.0, along="x", skip=under_pad)

    # --- lane: centre paving + gutters ---
    pave_rect(batch, rnd, -6.5, 6.5, 32.0, LANE_END, 0.0, along="x")
    for side in (-1, 1):
        # kerb stones beside the paving
        y = 32.0
        while y < LANE_END - 0.1:
            ln = min(rnd.uniform(2.2, 3.2), LANE_END - y)
            xa, xb = (6.55, 6.95) if side > 0 else (-6.95, -6.55)
            batch.box((xa, y + 0.04, -0.4), (xb, y + ln - 0.04, 0.03), "StoneCurb", bevel=0.05)
            y += ln
        # gutter channel (dark gravel, 0.25 low) with flat cover stones every ~4 studs
        xa, xb = (6.95, 8.0) if side > 0 else (-8.0, -6.95)
        out.append(kit.box_minmax("Gutter", (xa, 32.0, -0.6), (xb, LANE_END, -0.25), "Gravel", bevel=0))
        y = 33.0
        while y < LANE_END - 1.0:
            batch.box((xa + 0.03, y, -0.32), (xb - 0.03, y + 1.6, -0.02), "StonePaveDark", bevel=0.05)
            y += 4.0

    build_steps(batch, rnd)

    # stone bases under the two plaza-corner buildings (they stand at plaza level, z 2, and show their
    # gable sides to the lane): the base is flush with the lane facade line (x = +-8), faced with
    # rough blocks in two courses
    for (x0, x1, y0) in ((-26.0, -8.0, 62.0), (8.0, 26.0, 67.0)):
        out.append(kit.box_minmax("CornerBase", (x0, y0, -0.6), (x1, PLAZA_Y0, PLAZA_Z - 0.02), "StoneFound", bevel=0))
        face = x1 if x1 < 0 else x0
        out_dir = 1 if x1 < 0 else -1  # toward the lane
        for course, (z0, z1) in enumerate(((-0.1, 0.97), (0.97, 2.0))):
            y = y0 - (0.0 if course == 0 else 0.9)
            while y < PLAZA_Y0 - 0.1:
                ln = min(rnd.uniform(1.7, 2.6), PLAZA_Y0 - y)
                ya = max(y, y0)
                if y + ln - ya > 0.5:
                    xa, xb = sorted((face - out_dir * 0.02, face + out_dir * 0.22))
                    batch.box((xa, ya + 0.04, z0 + 0.03), (xb, y + ln - 0.04, z1 - 0.03),
                              rnd.choice(("StoneCurb", "StoneFound", "StonePaveDark")), bevel=0.07)
                y += ln

    # --- portal plaza (z 2): raised base, raked gravel, stone path, torii platform ---
    out.append(kit.box_minmax("Plaza_Base", (-26, PLAZA_Y0, -0.6), (26, PLAZA_Y1 + 8, PLAZA_Z - 0.2), "StoneFound", bevel=0))
    out.append(kit.box_minmax("Plaza_Gravel", (-18, PLAZA_Y0, PLAZA_Z - 0.25), (18, PLAZA_Y1, PLAZA_Z - 0.05), "Gravel", bevel=0))
    # kerb around the gravel
    for (mn, mx) in (((-18, PLAZA_Y0, PLAZA_Z - 0.4), (-16.9, PLAZA_Y1, PLAZA_Z + 0.06)), ((16.9, PLAZA_Y0, PLAZA_Z - 0.4), (18, PLAZA_Y1, PLAZA_Z + 0.06)),
                     ((-16.9, PLAZA_Y1 - 1.1, PLAZA_Z - 0.4), (16.9, PLAZA_Y1, PLAZA_Z + 0.06))):
        batch.box(mn, mx, "StoneCurb", bevel=0.06)
    # landing at the top of the steps (full lane width) then a 7-wide path of big slabs to the platform
    pave_rect(batch, rnd, -8.0, 8.0, PLAZA_Y0, PLAZA_Y0 + 4, PLAZA_Z, length=(2.6, 3.4), width=(1.3, 1.6), along="x")
    y = PLAZA_Y0 + 4
    while y < PLAT_Y0 - 0.2:
        w = min(rnd.uniform(1.8, 2.4), PLAT_Y0 - y)
        # three slabs across the path in alternating splits
        splits = (-3.5, -0.8, 1.4, 3.5) if int(y) % 2 else (-3.5, -1.3, 1.0, 3.5)
        for a, b in zip(splits, splits[1:]):
            batch.box((a + 0.05, y + 0.05, PLAZA_Z - 0.35), (b - 0.05, y + w - 0.05, PLAZA_Z + rnd.uniform(0.0, 0.03)),
                      rnd.choice(PAVE_MATS))
        y += w
    # torii platform: 24 x 14, one step up (z 2.5), granite slabs
    batch.box((-12, PLAT_Y0, PLAZA_Z - 0.4), (12, PLAT_Y0 + 14, PLAZA_Z + 0.5), "StoneCurb", bevel=0.1)
    pave_rect(batch, rnd, -11.6, 11.6, PLAT_Y0 + 0.4, PLAT_Y0 + 13.6, PLAZA_Z + 0.53, length=(2.8, 3.6), width=(2.0, 2.6), along="x",
              mats=("StonePave", "StonePaveWarm"))
    # small step in front of the platform
    batch.box((-4.5, PLAT_Y0 - 1.1, PLAZA_Z - 0.3), (4.5, PLAT_Y0 + 0.05, PLAZA_Z + 0.25), "StoneCurb", bevel=0.08)
    # moss tufts along the plaza kerbs (low, cheap)
    for i in range(14):
        side = rnd.choice((-1, 1))
        x = side * rnd.uniform(15.6, 16.8)
        y = rnd.uniform(PLAZA_Y0 + 2, PLAZA_Y1 - 2)
        batch.box((x - 0.6, y - 0.9, PLAZA_Z - 0.1), (x + 0.6, y + 0.9, PLAZA_Z + 0.08), "Moss", bevel=0.15)

    # markers: torii spot, reserved portal spots, plaza light
    kit.marker("Spot_Torii", (0, TORII_Y, PLAZA_Z + 0.53), "torii")
    for i, x in enumerate((-8.0, 0.0, 8.0)):
        kit.marker("Spot_Portal_%d" % i, (x, TORII_Y, PLAZA_Z + 0.53), "portal_reserved")

    out += batch.finish()
    out += build_spawn_pad(coll)
    build_collision()
    return out


def col_box(name, mn, mx, **props):
    c = [(mn[i] + mx[i]) / 2 for i in range(3)]
    e = kit.marker(name, c, "collision", **props)
    e.empty_display_type = "CUBE"
    e.scale = [(mx[i] - mn[i]) / 2 for i in range(3)]
    return e


def build_collision():
    """Flat, simple collision for walking (the stone meshes themselves get no collision)."""
    col_box("COL_Square", (-26, -6, -2), (26, 32, 0))
    col_box("COL_Lane", (-12, 32, -2), (12, LANE_END, 0))
    for i in range(4):
        col_box("COL_Step%d" % i, (-8, LANE_END + 1.25 * i, -2), (8, PLAZA_Y0, 0.5 * (i + 1)))
    col_box("COL_CornerBaseW", (-26, 62, -2), (-7.78, PLAZA_Y0, PLAZA_Z))
    col_box("COL_CornerBaseE", (7.78, 67, -2), (26, PLAZA_Y0, PLAZA_Z))
    col_box("COL_Plaza",(-26, PLAZA_Y0, -2), (26, PLAZA_Y1 + 8, PLAZA_Z))
    col_box("COL_ToriiStep", (-4.5, PLAT_Y0 - 1.1, PLAZA_Z - 0.3), (4.5, PLAT_Y0 + 0.05, PLAZA_Z + 0.25))
    col_box("COL_ToriiPlatform", (-12, PLAT_Y0, PLAZA_Z - 0.4), (12, PLAT_Y0 + 14, PLAZA_Z + 0.53))
    cx, cy = SPAWN_CENTRE
    # octagon tiers as cylinders (Roblox Part Shape = Cylinder); inradius of each octagon
    for name, r, z0, z1 in (("COL_PadLower", 5.6 * math.cos(math.pi / 8), -0.3, 0.5),
                            ("COL_PadUpper", 4.4 * math.cos(math.pi / 8), 0.45, 1.0)):
        col_box(name, (cx - r, cy - r, z0), (cx + r, cy + r, z1), shape="cylinder")


if __name__ == "__main__":
    kit.reset_scene()
    c = kit.collection("Ground")
    objs = build(c)
    # merge per material so the counts are realistic
    merged = kit.merge_by_material(c, "Ground")
    kit.setup_dusk()
    kit.lamps_from_markers()
    import os
    r1 = kit.render(os.path.join(kit.RENDER_DIR, "ground_overview.png"), (34, -22, 40), (0, 40, 0), lens=24, res=(1600, 900), samples=24)
    r2 = kit.render(os.path.join(kit.RENDER_DIR, "ground_spawn.png"), (0, -4, 5), (0, 40, 2), lens=24, res=(1600, 900), samples=24)
    kit.save(os.path.join(kit.BLEND_DIR, "Ground.blend"))
    result = {"objects": [(o.name, len(o.data.polygons)) for o in merged], "tris": kit.tri_count(merged), "renders": [r1, r2]}
