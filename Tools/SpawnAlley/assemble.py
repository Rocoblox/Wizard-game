"""Assemble the whole Spawn Alley from the kits, render review views, write Layout.json + Decor kit.

    python Tools/Blender/bl.py 9880 Tools/SpawnAlley/assemble.py [norender] [views=a,b,...]

Reads Ground.blend, Buildings.blend, Props.blend, Shops.blend (built by their own scripts), places every
module as a collection instance (so the review renders show exactly what Roblox will get), builds the
unique decor (lantern-string ropes) and writes:
  Assets/Blender/SpawnAlley/SpawnAlley.blend      the assembled alley (review file)
  Assets/Blender/SpawnAlley/Decor.blend           the unique decor meshes, kit "Decor" (export like any kit)
  Assets/Export/SpawnAlley/Layout.json            every instance (module + CFrame in hub space, Roblox axes)

Layout: SPAWN_ALLEY_PLAN.md §2. Blender axes, +Y = north (portal). A module's front faces -Y at rot 0;
rot 90 faces +X (west rows), rot -90 faces -X (east rows), rot 180 faces +Y (south row).
"""
import importlib
import json
import math
import os
import random
import re
import sys

import bpy
from mathutils import Matrix, Vector

import kit
importlib.reload(kit)
import props as props_mod
importlib.reload(props_mod)

KITS = ("Ground", "Buildings", "Props", "Shops")
# extra kits outside Assets/Blender/SpawnAlley: (blend path, collections to load)
EXTRA_KITS = ((os.path.join("Portal", "Portal.blend"), ("PRP_Portal", "PortalFX")),)
P = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Blender -> Roblox axes (export.py)
PZ = 2.0  # plaza level
# Light budget (Roblox: keep about 24 real PointLights). Lights whose marker name matches NEON_ONLY stay
# glowing Neon without a PointLight (make_studio.py uses the same rule). Hook lanterns get no PointLight
# except REAL_HOOK_LANTERNS of them, picked to fill the darkest gaps between the other real lights.
NEON_ONLY = re.compile(r"^BLD_.*_Glow\d+$|_ChimneyGlow$|_FurnaceInner$")
REAL_HOOK_LANTERNS = 6

# Invisible boundary walls along every street-side facade (Blender x/y, straight segments), so nobody
# climbs onto the roofs or out of the alley. 80 studs tall, 1 thick, from z 0.
BOUNDS = [
    ((-18, 0), (18, 0)),                                      # square, south row
    ((-18, 0), (-18, 32)), ((18, 0), (18, 32)),               # square, west / east rows
    ((-18, 32), (-8, 32)), ((8, 32), (18, 32)),               # square, north corners
    ((-8, 32), (-8, 75)), ((8, 32), (8, 75)),                 # lane
    ((-18, 75), (-8, 75)), ((8, 75), (18, 75)),               # plaza, south corners
    ((-18, 75), (-18, 102.5)), ((18, 75), (18, 102.5)),       # plaza, west / east rows
    ((-18, 102.5), (18, 102.5)),                              # plaza, north row
]
BOUNDS_HEIGHT = 80

# (module, x, y, z, rot_deg, group[, scale])
LAYOUT = [
    ("Ground", 0, 0, 0, 0, "Ground"),

    # --- spawn square (x -18..18, y 0..32) ---
    # south row, faces north (dead end): gate in the middle
    ("BLD_Gate_18", 0, 0, 0, 180, "Square"),
    ("BLD_Koshi_18", -18, 0, 0, 180, "Square"),
    ("BLD_Koshi_12", 15, 0, 0, 180, "Square"),
    # west row (faces +X): Spell Shop in the middle
    ("BLD_Koshi_12", -18, 2, 0, 90, "Square"),
    ("SHOP_Spell", -18, 17, 0, 90, "Shops"),
    ("BLD_Koshi_12", -18, 32, 0, 90, "Square"),
    # east row (faces -X): an ordinary townhouse where the Wand Shop was (owner 2026-12-12)
    ("BLD_Kura_12", 18, 2, 0, -90, "Square"),
    ("BLD_Town_18", 18, 17, 0, -90, "Square"),
    ("BLD_Tall_15", 18, 33.5, 0, -90, "Square"),

    # --- lane (x -8..8, y 32..70) ---
    ("BLD_Corner_18", -8, 41, 0, 90, "Lane"),
    ("BLD_Tall_12", -8, 56, 0, 90, "Lane"),
    ("BLD_Corner_15", 8, 39.5, 0, -90, "Lane"),
    ("SHOP_Forge", 8, 57, 0, -90, "Shops"),
    # plaza corners (stand at plaza level on stone bases, gable sides to the lane)
    ("BLD_Corner_18_D13", -17, 75, PZ, 180, "Plaza"),
    ("BLD_Corner_18_D8", 17, 75, PZ, 180, "Plaza"),

    # --- portal plaza (x -18..18, y 75..103, z 2) ---
    ("BLD_Shutter_15", -18, 82.5, PZ, 90, "Plaza"),
    ("BLD_Kura_12", -18, 96, PZ, 90, "Plaza"),
    ("BLD_Tall_15", 18, 82.5, PZ, -90, "Plaza"),
    ("BLD_Koshi_12", 18, 96, PZ, -90, "Plaza"),
    ("BLD_Gate_18", 0, 102.5, PZ, 0, "Plaza"),
    ("BLD_Koshi_12", -15, 102.5, PZ, 0, "Plaza"),
    ("BLD_Koshi_18", 18, 102.5, PZ, 0, "Plaza"),

    # --- background skyline ---
    ("BG_Rooftops", -38, 15, 0, 90, "Backdrop"),
    ("BG_Rooftops", -38, 75, 0, 90, "Backdrop"),
    ("BG_Rooftops", 38, 15, 0, -90, "Backdrop"),
    ("BG_Rooftops", 38, 75, 0, -90, "Backdrop"),
    ("BG_Rooftops", 0, -20, 0, 180, "Backdrop"),
    ("BG_Rooftops", 0, 120, PZ, 0, "Backdrop"),
    ("BG_Pagoda", -17, 134, PZ, 0, "Backdrop"),

    # --- props: spawn square ---
    ("PRP_BambooClump", 0, -9, 0, 0, "Props"),        # peeks over the closed gate
    ("PRP_PlanterMaple", -8.0, 2.7, 0, 180, "Props"),  # flank the gate (clear of the bamboo skirts)
    ("PRP_PlanterMaple", 8.0, 2.7, 0, 180, "Props"),
    ("PRP_Well", 13.0, 4.5, 0, -90, "Props"),
    ("PRP_Bench", -14.0, 2.35, 0, 180, "Props"),
    ("PRP_KasugaToro", -10.5, 29.4, 0, 0, "Props"),    # frame the lane entrance
    ("PRP_KasugaToro", 10.5, 29.4, 0, 0, "Props"),
    ("PRP_Nobori", -15.15, 6.6, 0, 90, "Props"),       # flags at the shop edges (clear of eaves/skirts)
    ("PRP_Nobori", -16.1, 26.7, 0, 90, "Props"),
    ("PRP_Nobori", 15.15, 6.6, 0, -90, "Props"),
    ("PRP_Nobori", 15.15, 27.4, 0, -90, "Props"),
    ("PRP_PottedBonsai", -16.0, 30.0, 0, 90, "Props"),

    # --- props: lane ---
    ("PRP_RainBarrel", -6.3, 31.65, 0, 90, "Props"),
    ("PRP_Barrel", 5.6, 34.6, 0, 0, "Props"),
    ("PRP_Barrel", 5.75, 36.95, 0, 40, "Props"),
    ("PRP_PottedBonsai", -5.8, 47.5, 0, 90, "Props"),
    ("PRP_KomodaruStack", -5.55, 56.0, 0, 90, "Props"),

    # --- props: plaza ---
    ("PRP_Torii", 0, 95, PZ + 0.53, 0, "Props"),
    # battleground portal (Tools/Portal/portal.py) on the torii platform, just behind the torii (W-018).
    # PortalFX = the spinning vortex layers (a client script spins them in Roblox).
    ("PRP_Portal", 0, 99, PZ + 0.53, 0, "Props"),
    ("PortalFX", 0, 99, PZ + 0.53, 0, "Portal"),
    ("PRP_KasugaToro", -6.6, 85.6, PZ, 0, "Props"),    # flank the path in front of the torii platform
    ("PRP_KasugaToro", 6.6, 85.6, PZ, 0, "Props"),
    ("PRP_MapleTree", -12.1, 81.3, PZ, 30, "Props", 0.66),  # frame the plaza entrance
    ("PRP_MapleTree", 12.2, 81.0, PZ, -60, "Props", 0.66),
    ("PRP_YukimiToro", -11.0, 78.4, PZ, 20, "Props"),  # under the maples
    ("PRP_YukimiToro", 11.0, 78.4, PZ, -20, "Props"),
    ("PRP_Hokora", 14.3, 99.4, PZ, 0, "Props"),
    ("PRP_Bench", -12.6, 99.6, PZ, 0, "Props"),
]

# lantern strings across the lane / square / plaza: (name, p0, p1, sag)
STRINGS = [
    ("Str_Square_S", (-18.0, 4.0, 16.0), (18.0, 4.0, 16.0), 2.4),
    ("Str_Square_N", (-18.0, 28.0, 16.0), (18.0, 28.0, 16.0), 2.4),
    ("Str_Lane_1", (-8.0, 35.0, 15.0), (8.0, 35.0, 15.0), 1.4),
    ("Str_Lane_2", (-8.0, 41.0, 15.0), (8.0, 41.0, 15.0), 1.4),
    ("Str_Lane_3", (-8.0, 53.0, 15.0), (8.0, 53.0, 15.0), 1.4),
    ("Str_Lane_4", (-8.0, 59.0, 15.0), (8.0, 59.0, 15.0), 1.4),
    ("Str_Lane_5", (-8.0, 65.0, 15.0), (8.0, 65.0, 15.0), 1.4),
    ("Str_Plaza", (-18.0, 79.0, PZ + 15.5), (18.0, 79.0, PZ + 15.5), 2.2),
]


def rot_z(deg):
    return Matrix.Rotation(math.radians(deg), 4, "Z")


def load_kits():
    """Append every module collection of every kit into a hidden LIB collection."""
    lib = kit.collection("LIB")
    for k in KITS:
        path = os.path.join(kit.BLEND_DIR, k + ".blend")
        with bpy.data.libraries.load(path, link=False) as (src, dst):
            dst.collections = [c for c in src.collections]
        for c in dst.collections:
            if c is None:
                continue
            # only top-level module collections (children come along inside them)
            if any(c.name in [ch.name for ch in other.children] for other in dst.collections if other):
                continue
            lib.children.link(c)
    for rel, names in EXTRA_KITS:
        path = os.path.join(os.path.dirname(kit.BLEND_DIR), rel)
        if not os.path.exists(path):
            continue
        with bpy.data.libraries.load(path, link=False) as (src, dst):
            dst.collections = [c for c in src.collections if c in names]
        for c in dst.collections:
            if c is not None:
                lib.children.link(c)
    bpy.context.view_layer.layer_collection.children["LIB"].exclude = True
    return {c.name: c for c in lib.children}


def instance(name, module_coll, mw, parent):
    e = bpy.data.objects.new(name, None)
    e.instance_type = "COLLECTION"
    e.instance_collection = module_coll
    e.matrix_world = mw
    e["module"] = module_coll.name
    parent.objects.link(e)
    return e


# hook lanterns that would hang inside a neighbouring building (corner overlaps): (x, y) in hub space
SKIP_HOOKS_AT = ((-15.8, 32.3),)


def local_mw(o):
    """A kit object's matrix inside its module, computed from its own transform (and parents').
    Never use o.matrix_world on kit objects: LIB is excluded from the view layer, so Blender never
    re-evaluates it and markers saved before an update read as identity (all hook lanterns of a
    module then landed on the module origin, inside the front wall at ground level)."""
    m = o.matrix_basis.copy()
    if o.parent:
        m = local_mw(o.parent) @ o.matrix_parent_inverse @ m
    return m


def markers_of(coll, kind):
    return [o for o in coll.all_objects if o.type == "EMPTY" and o.get("kind") == kind]


def build():
    kit.reset_scene()
    # switch this window to SpawnAlley.blend first (Blender cannot append from the file it has open)
    kit.save(os.path.join(kit.BLEND_DIR, "SpawnAlley.blend"))
    mods = load_kits()
    placed = kit.collection("Placed")
    instances = []  # (module, matrix_world, group, scale, lights)
    hooks = []  # indices into instances of hook lanterns (no PointLight unless picked below)

    def place(mod, mw, group, scale=1.0, lights=True):
        if mod not in mods:
            raise KeyError("module %s not found in the kits" % mod)
        m = mw @ Matrix.Diagonal((scale, scale, scale, 1.0))
        e = instance("%s.%03d" % (mod, len(instances)), mods[mod], m, placed)
        e["lights"] = lights
        instances.append((mod, mw, group, scale, lights))
        return e

    rnd = random.Random(11)
    for row in LAYOUT:
        mod, x, y, z, r, group = row[:6]
        scale = row[6] if len(row) > 6 else 1.0
        mw = Matrix.Translation((x, y, z)) @ rot_z(r)
        place(mod, mw, group, scale)
        # lanterns on every hook of buildings (red / white mix; gate gets white)
        for hk in markers_of(mods[mod], "lantern_hook"):
            hp = (mw @ local_mw(hk)).translation
            if any(abs(hp.x - sx) < 0.4 and abs(hp.y - sy) < 0.4 for sx, sy in SKIP_HOOKS_AT):
                continue
            lantern = "PRP_ChochinWhite" if (mod.startswith("BLD_Gate") or rnd.random() < 0.35) else "PRP_ChochinRed"
            hooks.append((len(instances), place(lantern, mw @ local_mw(hk), "Lanterns", lights=False)))

    pick_real_hooks(mods, instances, hooks)

    # lantern strings: rope meshes into the Decor collection, small lanterns as instances
    decor = kit.collection("Decor")
    kit.use_collection(decor)
    for name, p0, p1, sag in STRINGS:
        before = set(bpy.data.objects)
        props_mod.lantern_string(name, p0, p1, sag, 3.0)
        bpy.context.view_layer.update()  # new empties' matrix_world is identity until this
        new = [o for o in bpy.data.objects if o not in before]
        for o in new:
            if o.type == "EMPTY" and o.get("kind") == "prop":
                place(o["prop"], o.matrix_world.copy(), "Lanterns")
                bpy.data.objects.remove(o, do_unlink=True)
            elif o.type == "MESH":
                for c in list(o.users_collection):
                    c.objects.unlink(o)
                decor.objects.link(o)
    kit.use_collection(None)
    # one mesh per material for the decor kit
    kit.merge_by_material(decor, "Decor")
    place_decor = ("Decor", Matrix.Identity(4), "Lanterns", 1.0, True)
    instances.append(place_decor)
    return mods, instances


def real_lights_of(coll):
    return [mk for mk in markers_of(coll, "light") if not NEON_ONLY.search(mk.name.split(".")[0])]


def pick_real_hooks(mods, instances, hooks):
    """Give REAL_HOOK_LANTERNS hook lanterns a PointLight: each time the one furthest from every real light."""
    lit = []
    for mod, mw, group, scale, lights in instances:
        if lights:
            lit += [(mw @ local_mw(mk).translation).xy for mk in real_lights_of(mods[mod])]
    for _ in range(min(REAL_HOOK_LANTERNS, len(hooks))):
        best, best_d = None, -1.0
        for k, (idx, e) in enumerate(hooks):
            p = instances[idx][1].translation.xy
            d = min(((p - q).length for q in lit), default=1e9)
            if d > best_d:
                best, best_d = k, d
        idx, e = hooks.pop(best)
        mod, mw, group, scale, _ = instances[idx]
        instances[idx] = (mod, mw, group, scale, True)
        e["lights"] = True
        lit.append(mw.translation.xy)


def write_layout(instances):
    out = []
    for mod, mw, group, scale, lights in instances:
        t = P @ mw.translation
        r = P @ mw.to_3x3() @ P.transposed()
        out.append({"module": mod, "group": group, "scale": round(scale, 4), "lights": lights,
                    "pos": [round(v, 4) for v in t], "rot": [round(r[i][j], 6) for i in range(3) for j in range(3)]})
    os.makedirs(kit.EXPORT_DIR, exist_ok=True)
    path = os.path.join(kit.EXPORT_DIR, "Layout.json")
    with open(path, "w", encoding="utf-8") as f:
        bounds = []
        for (x0, y0), (x1, y1) in BOUNDS:
            c = P @ Vector(((x0 + x1) / 2, (y0 + y1) / 2, BOUNDS_HEIGHT / 2))
            length = math.hypot(x1 - x0, y1 - y0) + 1.0
            along_x = abs(x1 - x0) > abs(y1 - y0)  # Blender x -> Roblox x, Blender y -> Roblox z
            size = [length, BOUNDS_HEIGHT, 1.0] if along_x else [1.0, BOUNDS_HEIGHT, length]
            bounds.append({"pos": [round(v, 4) for v in c], "size": size})
        json.dump({"axes": "roblox = (-x, z, y) of blender", "instances": out, "bounds": bounds}, f, indent=1)
    return path, len(out)


def save_decor():
    """Decor.blend holds only the Decor collection (exported as kit 'Decor')."""
    path = os.path.join(kit.BLEND_DIR, "Decor.blend")
    bpy.data.libraries.write(path, {bpy.data.collections["Decor"]}, fake_user=True)
    return path


VIEWS = {
    # name: (camera, look-at, lens)
    "spawn": ((0, 3.5, 6.5), (0, 60, 7), 24),
    "spawn_back": ((0, 24, 6.0), (0, -2, 7), 24),
    "spell": ((6, 8, 6.0), (-18, 17, 9), 24),
    "wand": ((-6, 8, 6.0), (18, 17, 9), 24),
    "lane": ((0, 30, 6.0), (0, 80, 8), 26),
    "forge": ((-5, 44, 5.5), (8, 57, 8), 24),
    "plaza": ((0, 73, 8.5), (0, 100, 12), 24),
    "plaza_back": ((0, 100, 9.0), (0, 55, 6), 24),
    "aerial": ((48, -30, 62), (0, 50, 0), 26),
    "aerial_n": ((-40, 140, 60), (0, 45, 0), 26),
    "top": ((0, 50, 160), (0, 50.01, 0), 32),
}


def render_views(names):
    kit.setup_dusk(strength=0.22, sun_elev_deg=1.0)
    kit.clear_preview_lamps()
    # preview lamps at every light marker inside every instance
    n = 0
    for e in bpy.data.collections["Placed"].objects:
        coll = e.instance_collection
        if not coll:
            continue
        if not e.get("lights", True):
            continue
        for mk in real_lights_of(coll):
            col = mk.get("color", "#FFB24A")
            rgb = tuple(int(col.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4))
            kit.add_lamp("L%d" % n, e.matrix_world @ local_mw(mk).translation, rgb,
                         float(mk.get("preview_power", 40)))
            n += 1
    paths = []
    for name in names:
        cam, look, lens = VIEWS[name]
        paths.append(kit.render(os.path.join(kit.RENDER_DIR, "alley_%s.png" % name), cam, look, lens=lens,
                                res=(1600, 900), samples=32))
    return paths, n


def main():
    args = sys.argv[1:]
    mods, instances = build()
    lay, count = write_layout(instances)
    decor = save_decor()
    path = kit.save(os.path.join(kit.BLEND_DIR, "SpawnAlley.blend"))
    res = {"layout": lay, "instances": count, "saved": path, "decor": decor}
    if "norender" not in args:
        views = list(VIEWS)
        for a in args:
            if a.startswith("views="):
                views = a[6:].split(",")
        res["renders"], res["preview_lights"] = render_views(views)
    return res


if __name__ == "__main__":
    result = main()
