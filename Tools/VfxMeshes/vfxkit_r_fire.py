"""Fire Reaction meshes for the Rare tier (Docs/VfxReference/PHASE_E_BRIEF.md "Wave 2", 2026-12-10): the real
shapes under the particles of Plasma, Firestorm, Lava, Geyser and Solar Flare (Steam and Dark Flame are made of
smoke and flame particles plus the Phase C FlameBlade / FlameCrown).

Built from vfxkit.py's helpers (sheet, tube, join, centre). Exported alone so the upload doesn't touch the rest of
the kit.

Run in the background:
  "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit_r_fire.py
Output: Assets/Export/VfxMeshes/VfxKitRFire.fbx + VfxKitRFire.json (Roblox sizes, tris),
Assets/Blender/VfxMeshes/VfxKitRFire.blend, Assets/Blender/VfxMeshes/Renders/r_fire_meshes.png.

Axes: Blender +Z = Roblox +Y (up); the importer turns the mesh 180 degrees about Y (Roblox X = -Blender x,
Roblox Z = +Blender y). Every mesh is centred on its bounding box.

Meshes:
  PlasmaFilaments  12 thin crackling filaments from a small hub out to a sphere of radius 1 (like a plasma globe),
                   each jagged and forking near its end. ~2 x 2 x 2. Drawn Neon inside the Plasma ball, spun.
  FireVortex       a funnel of 8 thin flame ribbons twisting up round the Y axis, narrow at the foot (radius 0.55)
                   and flaring out at the top (radius 1) into ragged flame tips. ~2.2 x 2.8 x 2.2, base at -Y/2.
                   Firestorm's spinning wall (drawn see-through Neon, several copies spun at different speeds).
  LavaPool         a pool of lava crust: ~22 flat, slightly domed crust plates with open seams between them (a glowing
                   Neon disc under them shows through), and a rough raised rim; flat in XZ, radius ~1.
                   ~2.2 x 0.25 x 2.2. Lava's pool (dark Basalt over a Neon core part).
  GeyserColumn     a column of boiling water bursting up: a bulging, twisting trunk (radius ~0.35) that flares at the
                   top into a ragged crown lip with horns, with three streams peeling off it and falling back down.
                   ~1.9 x 4.4 x 1.9, base at -Y/2. Geyser's eruption (Glass + Neon foam core, like Fx/Water.luau).
  SolarLoop        a solar prominence: a loop of fire arching up from two feet (in the XY plane), made of three thin
                   strands twisting round each other. ~2.3 x 1.5 x 0.35, feet at -Y/2. Solar Flare's arcs.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfxkit as K  # noqa: E402

TAU = math.tau
rng = random.Random(7701)


def rr(a, b):
    return a + (b - a) * rng.random()


def rand_dir():
    while True:
        v = Vector((rr(-1, 1), rr(-1, 1), rr(-1, 1)))
        if 0.1 < v.length <= 1:
            return v.normalized()


def perp(d):
    ref = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    a = d.cross(ref).normalized()
    return a, d.cross(a).normalized()


# ---------------------------------------------------------------------------------------------- Plasma

def filament(name, d, r0, r1, rad0, seed, n=26):
    """A jagged thin tube from r0 to r1 along direction d, wandering sideways (noise)."""
    a, b = perp(d)

    def center(u):
        r = r0 + (r1 - r0) * u
        w = 0.16 * math.sin(math.pi * u)
        off = a * K.n1(u * 4.2, seed) * w + b * K.n1(u * 4.2, seed + 5) * w
        jag = 0.05 * K.n1(u * 15, seed + 9) * math.sin(math.pi * u)
        return tuple(d * r + off + a * jag)

    def radius(u, _a):
        return rad0 * (1 - 0.7 * u) + 0.006

    def col(u, _a):
        return 1.0 - 0.4 * u

    return K.tube(name, center, radius, n, 6, smooth=True, col=col), center


def plasma_filaments(name, count=12):
    parts = []
    for i in range(count):
        d = rand_dir()
        ob, center = filament("%s_f%d" % (name, i), d, 0.1, 1.0, 0.03, rr(0, 50))
        parts.append(ob)
        # a fork splitting off near the end
        if i % 2 == 0:
            p = Vector(center(0.62))
            fd = (d + rand_dir() * 0.6).normalized()
            reach = 1.0 - p.length

            def fcenter(u, p=p, fd=fd, reach=reach, s=rr(0, 50)):
                a, _b = perp(fd)
                q = p + fd * (reach + 0.12) * u + a * K.n1(u * 5, s) * 0.08 * math.sin(math.pi * u)
                return tuple(q)

            def frad(u, _a):
                return 0.016 * (1 - 0.7 * u) + 0.004

            parts.append(K.tube("%s_k%d" % (name, i), fcenter, frad, 12, 5, smooth=True))
    # a tiny hub where they meet
    parts.append(K.ico(name + "_hub", 1, lambda _d: 0.1, smooth=True))
    return K.join(name, parts)


# ---------------------------------------------------------------------------------------------- Firestorm

def fire_vortex(name, ribbons=8, height=2.8):
    parts = []
    for i in range(ribbons):
        a0 = i / ribbons * TAU + rr(-0.1, 0.1)
        h = height * rr(0.82, 1.0)
        width = rr(0.34, 0.48)  # angular width of the ribbon (radians)
        seed = rr(0, 40)
        twist = rr(1.1, 1.4)  # turns of twist over the height, in radians * pi

        def fn(u, v, a0=a0, h=h, width=width, seed=seed, twist=twist):
            # u = up the funnel, v = across the ribbon. The ribbon narrows to a ragged flame tip at the top.
            w = width * (1 - u ** 2.2 * 0.85)
            ang = a0 + u * math.pi * twist + (v - 0.5) * w
            r = 0.55 + 0.45 * u ** 1.4 + 0.04 * K.n1(u * 6 + v, seed)
            z = u * h + 0.08 * K.n1(v * 3 + u * 2, seed + 3) * u
            return (math.cos(ang) * r, math.sin(ang) * r, z)

        def th(u, v):
            return 0.045 * (0.4 + 0.6 * K.sinpi(v)) * (1 - 0.8 * u)

        def col(u, v):
            return 1.0 - 0.45 * u - 0.2 * abs(v - 0.5)

        parts.append(K.sheet("%s_r%d" % (name, i), fn, 26, 4, th, smooth=True, col=col))
    return K.join(name, parts)


# ---------------------------------------------------------------------------------------------- Lava

def lava_pool(name, cells=22, radius=1.0, gap=0.045):
    """Voronoi-like crust plates in a disc (Blender XY = Roblox XZ), each a thin, slightly domed slab."""
    seeds = []
    while len(seeds) < cells:
        p = Vector((rr(-1, 1), rr(-1, 1), 0)) * radius
        if p.length < radius * 0.92 and all((p - q).length > 0.24 for q in seeds):
            seeds.append(p)
    parts = []
    steps = 14
    for ci, s in enumerate(seeds):
        outline = []
        for k in range(steps):
            ang = k / steps * TAU
            d = Vector((math.cos(ang), math.sin(ang), 0))
            # march out until another seed is closer (the cell edge), or the pool's edge
            t = 0.0
            while t < 2.0:
                q = s + d * t
                if q.length > radius * 0.97:
                    break
                if any((q - o).length < (q - s).length for o in seeds if o is not s):
                    break
                t += 0.01
            t = max(t - gap, 0.03)
            outline.append(s + d * t)
        top = 0.11 + rr(-0.02, 0.025)
        b = K.Builder()
        ctop = b.v(Vector((s.x, s.y, top + 0.03)))
        cbot = b.v(Vector((s.x, s.y, 0.0)))
        ring_t = [b.v(Vector((p.x, p.y, top + rr(-0.012, 0.012)))) for p in outline]
        ring_b = [b.v(Vector((p.x, p.y, 0.0))) for p in outline]
        for k in range(steps):
            k2 = (k + 1) % steps
            uv = [(0.5, 0.5)] * 3
            b.f([ctop, ring_t[k], ring_t[k2]], uv, [1.0, 0.8, 0.8])
            b.f([cbot, ring_b[k2], ring_b[k]], uv, [0.4, 0.4, 0.4])
            b.f([ring_t[k], ring_b[k], ring_b[k2], ring_t[k2]], [(0, 0), (0, 1), (1, 1), (1, 0)], [0.6] * 4)
        parts.append(b.build("%s_c%d" % (name, ci), False))
    # the rough raised rim: crust piled up where the lava cooled first
    seed = rr(0, 30)

    def center(u):
        ang = u * TAU
        r = radius * (1.02 + 0.04 * K.n1(u * 9, seed))
        return (math.cos(ang) * r, math.sin(ang) * r, 0.09)

    def rad(u, a):
        return 0.1 + 0.05 * K.n1(u * 14 + a * 2, seed + 4) + 0.03 * math.sin(a * TAU) ** 2

    parts.append(K.tube(name + "_rim", center, rad, 60, 6, smooth=False, cap0=False, cap1=False))
    return K.join(name, parts)


# ---------------------------------------------------------------------------------------------- Geyser

def geyser_column(name, height=4.2):
    seed = rr(0, 30)
    parts = []

    def center(u):
        return (0.05 * K.n1(u * 3, seed), 0.05 * K.n1(u * 3, seed + 2), u * height)

    def rad(u, a):
        bulge = 0.06 * K.n1(u * 7 + a * 3, seed + 6) + 0.035 * math.sin(a * TAU * 3 + u * 14)
        return 0.32 + 0.1 * u + bulge

    def col(u, a):
        return 0.7 + 0.3 * u

    parts.append(K.tube(name + "_trunk", center, rad, 40, 14, smooth=True, col=col, twist=2.2))

    # the crown lip at the top: a ragged flare with horns curling out and down
    def lip(u, v):
        ang = u * TAU
        horn = max(0.0, math.sin(ang * 7 + 0.6)) ** 3 * 0.35 * (0.6 + 0.4 * K.n1(ang, seed + 8))
        r = 0.42 + v * (0.5 + horn)
        z = height + 0.3 * math.sin(math.pi * v) - (0.35 + horn) * v ** 2
        return (math.cos(ang) * r, math.sin(ang) * r, z)

    def lip_th(u, v):
        return 0.07 * (1 - 0.7 * v)

    parts.append(K.sheet(name + "_lip", lip, 56, 6, lip_th, closed_u=True, smooth=True))

    # three streams peeling off the column and falling back down
    for i in range(3):
        a0 = i / 3 * TAU + rr(-0.3, 0.3)
        top = height * rr(0.75, 0.95)
        s2 = rr(0, 40)

        def sc(u, a0=a0, top=top, s2=s2):
            out = 0.38 + 0.5 * math.sin(u * math.pi * 0.5)
            z = top + 0.3 * math.sin(u * math.pi) - u * u * top * 0.32
            ang = a0 + 0.2 * u
            return (math.cos(ang) * out + 0.04 * K.n1(u * 6, s2), math.sin(ang) * out, z)

        def sr(u, _a):
            return 0.13 * (1 - 0.8 * u) + 0.012

        parts.append(K.tube("%s_s%d" % (name, i), sc, sr, 20, 8, smooth=True))
    return K.join(name, parts)


# ---------------------------------------------------------------------------------------------- Solar Flare

def solar_loop(name, span=1.1, rise=1.4, strands=3):
    seed = rr(0, 30)
    parts = []

    def arc(u):
        ang = math.pi * u
        return Vector((-math.cos(ang) * span, 0.0, math.sin(ang) * rise))

    for k in range(strands):
        ph = k / strands * TAU

        def center(u, ph=ph, k=k):
            p = arc(u)
            t = (arc(min(1, u + 1e-3)) - arc(max(0, u - 1e-3))).normalized()
            side = Vector((0, 1, 0))
            nrm = t.cross(side).normalized()
            w = 0.09 * (0.5 + 0.5 * K.sinpi(u))
            twist = ph + u * TAU * 2.2
            q = p + (side * math.cos(twist) + nrm * math.sin(twist)) * w
            q += nrm * 0.04 * K.n1(u * 8, seed + k)
            return tuple(q)

        def rad(u, _a):
            return 0.05 * (0.55 + 0.45 * K.sinpi(u)) + 0.012

        def col(u, _a):
            return 0.6 + 0.4 * K.sinpi(u)

        parts.append(K.tube("%s_s%d" % (name, k), center, rad, 48, 6, smooth=True, col=col))
    return K.join(name, parts)


# ---------------------------------------------------------------------------------------------- output

def render(objs, path):
    scene = bpy.context.scene
    names = list(objs)
    for i, nm in enumerate(names):
        objs[nm].location = (i * 4.0, 0, 0)
        objs[nm].rotation_euler = (math.radians(-55 if nm == "LavaPool" else -15), 0, math.radians(20))
    mat = bpy.data.materials.new("Preview")
    mat.diffuse_color = (1.0, 0.6, 0.25, 1)
    for ob in objs.values():
        ob.data.materials.append(mat)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = len(names) * 4.0 + 1
    cam = bpy.data.objects.new("cam", cd)
    scene.collection.objects.link(cam)
    cam.location = ((len(names) - 1) * 2.0, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 460
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for d in (K.BLEND_DIR, K.EXPORT_DIR, K.RENDER_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {
        "PlasmaFilaments": plasma_filaments("PlasmaFilaments"),
        "FireVortex": fire_vortex("FireVortex"),
        "LavaPool": lava_pool("LavaPool"),
        "GeyserColumn": geyser_column("GeyserColumn"),
        "SolarLoop": solar_loop("SolarLoop"),
    }
    report = {"axes": "Roblox size (X, Y, Z) = Blender (x, z, y); Blender +Z = Roblox up", "meshes": {}}
    for name, ob in objs.items():
        size, c = K.centre(ob)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        report["meshes"][name] = {"size": [round(size[0], 4), round(size[2], 4), round(size[1], 4)], "tris": tris}
        print("[r_fire] %-15s tris %5d  roblox size %.2f x %.2f x %.2f" % (name, tris, size[0], size[2], size[1]))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for ob in objs.values():
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(K.EXPORT_DIR, "VfxKitRFire.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, global_scale=1.0,
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", colors_type="SRGB", axis_forward="-Z", axis_up="Y")
    with open(os.path.join(K.EXPORT_DIR, "VfxKitRFire.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.BLEND_DIR, "VfxKitRFire.blend"))
    render(objs, os.path.join(K.RENDER_DIR, "r_fire_meshes.png"))


if __name__ == "__main__":
    main()
