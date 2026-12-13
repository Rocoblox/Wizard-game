"""Shared wand kit (Wizard Game). Every wand script imports this: one scale, one palette, one set of helpers.

READ Tools/Wands/WANDS.md FIRST (sizes, rules, the 20 designs, FX presets).

WAND SPACE (what every helper here uses):
- 1 unit = 1 Roblox stud.
- The wand lies along +Z: z = 0 is the GRIP CENTRE (middle of the fist), the butt/pommel is at negative z,
  the tip is at positive z. +Y is the wand's "up" side (top of the wand when held), +X is its right side.
- finish() turns the whole wand so the tip points to Blender -Y (= Roblox -Z, forward) and wand +Y becomes
  Blender +Z (= Roblox up). Never rotate the wand yourself.
- Every mesh object has exactly ONE material, a PALETTE key. In Roblox each material (per spin group)
  becomes one MeshPart with that Roblox Material + Color.
"""
import json
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, Euler, Quaternion

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BLEND_DIR = os.path.join(ROOT, "Assets", "Blender", "Wands")
RENDER_DIR = os.path.join(BLEND_DIR, "Renders")
EXPORT_DIR = os.path.join(ROOT, "Assets", "Export", "Wands")
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")

# ---------------------------------------------------------------------------
# Size rules (studs). Checked by finish().
# ---------------------------------------------------------------------------
GRIP_ZONE = (-0.42, 0.42)      # the fist covers this: keep it a plain, round handle
GRIP_MAX_R = 0.125             # max radius of anything inside the grip zone (hand is ~1 x 0.32 x 1 studs)
GRIP_MIN_R = 0.062             # thinner than this looks like a toothpick in an R15 fist
BUTT_RANGE = (-0.75, -0.45)    # where the butt/pommel must end
TIP_RANGE = (1.25, 2.05)       # where the tip marker must be
HEAD_MAX_R = 0.48              # max radius of anything (head ornaments, floating rings)
TRI_BUDGET = {"Common": 3000, "Uncommon": 4500, "Rare": 6500, "Epic": 8500, "Legendary": 10000, "Mythic": 12000}

# ---------------------------------------------------------------------------
# Palette: name -> (hex colour, Roblox material, roughness, emission strength, metallic, transparency)
# Roblox look: Neon = glow (bloom), Glass = see-through gem, ForceField = shimmering magic shell.
# NO PINK anywhere (owner rule W-027). Glow colours are toned so Roblox Neon does not blow out.
# ---------------------------------------------------------------------------
PALETTE = {
    # woods
    "WoodBirch":     ("#D8CBB0", "Wood", 0.75, 0, 0, 0),
    "WoodBirchBark": ("#3A3532", "Wood", 0.85, 0, 0, 0),
    "WoodOak":       ("#6B4A2F", "Wood", 0.7, 0, 0, 0),
    "WoodAsh":       ("#B7976C", "Wood", 0.65, 0, 0, 0),
    "WoodWillow":    ("#8C7350", "Wood", 0.7, 0, 0, 0),
    "WoodWalnut":    ("#4A3122", "Wood", 0.6, 0, 0, 0),
    "WoodEbony":     ("#1E1A1A", "Wood", 0.45, 0, 0, 0),
    "WoodCharred":   ("#211C1B", "WoodPlanks", 0.85, 0, 0, 0),
    "WoodPale":      ("#E6DDCB", "Wood", 0.6, 0, 0, 0),
    "WoodFrost":     ("#A9B7C2", "Wood", 0.6, 0, 0, 0),
    "WoodDrift":     ("#9A9288", "Wood", 0.85, 0, 0, 0),
    "WoodRed":       ("#5E2620", "Wood", 0.55, 0, 0, 0),
    # wraps
    "Leather":       ("#4B3226", "Leather", 0.8, 0, 0, 0),
    "LeatherDark":   ("#2A201C", "Leather", 0.8, 0, 0, 0),
    "LeatherBlue":   ("#22324A", "Leather", 0.8, 0, 0, 0),
    "Twine":         ("#A68E62", "Fabric", 0.95, 0, 0, 0),
    "ClothWhite":    ("#E7E2D6", "Fabric", 0.9, 0, 0, 0),
    # metals
    "Iron":          ("#3C3E42", "Metal", 0.5, 0, 0.9, 0),
    "IronDark":      ("#1F2023", "Metal", 0.45, 0, 0.9, 0),
    "Steel":         ("#9AA2AC", "Metal", 0.3, 0, 1.0, 0),
    "Silver":        ("#C9CED6", "Metal", 0.2, 0, 1.0, 0),
    "Brass":         ("#B08A3E", "Metal", 0.3, 0, 1.0, 0),
    "Copper":        ("#B06A3E", "Metal", 0.35, 0, 1.0, 0),
    "CopperAged":    ("#5E8C7A", "Metal", 0.55, 0, 0.6, 0),
    "Gold":          ("#D4AA4F", "Metal", 0.2, 0, 1.0, 0),
    "GoldDark":      ("#9C7A33", "Metal", 0.3, 0, 1.0, 0),
    "BlackGold":     ("#2B2622", "Metal", 0.25, 0, 1.0, 0),
    # stone / bone / shell / misc solids
    "Obsidian":      ("#141218", "Glass", 0.05, 0, 0, 0.0),
    "Basalt":        ("#2C2B2E", "Basalt", 0.8, 0, 0, 0),
    "Marble":        ("#E9E6DF", "Marble", 0.3, 0, 0, 0),
    "Slate":         ("#4D5156", "Slate", 0.8, 0, 0, 0),
    "Bone":          ("#E3D9C1", "SmoothPlastic", 0.6, 0, 0, 0),
    "Shell":         ("#E8DCCB", "Marble", 0.35, 0, 0, 0),
    "Pearl":         ("#EFEDE6", "SmoothPlastic", 0.15, 0, 0.3, 0),
    "Scale":         ("#3B1C18", "Slate", 0.5, 0, 0.2, 0),
    "Ice":           ("#BFE4F2", "Ice", 0.1, 0, 0, 0.15),
    # gems (Glass = see-through; pair with a Neon core inside for the glow)
    "GlassClear":    ("#DDEFF7", "Glass", 0.02, 0, 0, 0.55),
    "GlassBlue":     ("#5FB8E8", "Glass", 0.02, 0, 0, 0.35),
    "GlassAqua":     ("#3FD0C9", "Glass", 0.02, 0, 0, 0.35),
    "GlassGreen":    ("#5ED38A", "Glass", 0.02, 0, 0, 0.35),
    "GlassAmber":    ("#E8A23A", "Glass", 0.02, 0, 0, 0.3),
    "GlassViolet":   ("#8A5CE0", "Glass", 0.02, 0, 0, 0.3),
    "GlassRed":      ("#D8342C", "Glass", 0.02, 0, 0, 0.3),
    "GlassGold":     ("#F2C75A", "Glass", 0.02, 0, 0, 0.3),
    "GlassDark":     ("#2A2238", "Glass", 0.02, 0, 0, 0.2),
    "MagicShell":    ("#8FD8FF", "ForceField", 0.1, 0, 0, 0),
    "MagicShellRed": ("#C81E16", "ForceField", 0.1, 0, 0, 0),
    "MagicShellGold":("#FFD36B", "ForceField", 0.1, 0, 0, 0),
    "MagicShellViolet": ("#9C7BFF", "ForceField", 0.1, 0, 0, 0),
    # glows (Neon)
    "GlowWhite":     ("#E8F4FF", "Neon", 0.5, 5.0, 0, 0),
    "GlowArcane":    ("#6FC8FF", "Neon", 0.5, 5.0, 0, 0),
    "GlowBlue":      ("#3E8CFF", "Neon", 0.5, 5.0, 0, 0),
    "GlowFrost":     ("#A8E6FF", "Neon", 0.5, 5.0, 0, 0),
    "GlowAqua":      ("#2FD6C8", "Neon", 0.5, 5.0, 0, 0),
    "GlowGreen":     ("#56E08A", "Neon", 0.5, 5.0, 0, 0),
    "GlowLime":      ("#B8F25A", "Neon", 0.5, 5.0, 0, 0),
    "GlowAmber":     ("#FFB347", "Neon", 0.5, 6.0, 0, 0),
    "GlowEmber":     ("#FF6A1F", "Neon", 0.5, 6.0, 0, 0),
    "GlowRed":       ("#FF3326", "Neon", 0.5, 6.0, 0, 0),
    "GlowCrimson":   ("#C8102E", "Neon", 0.5, 6.0, 0, 0),
    "GlowGold":      ("#FFD15C", "Neon", 0.5, 6.0, 0, 0),
    "GlowViolet":    ("#8E5BFF", "Neon", 0.5, 5.0, 0, 0),
    "GlowStorm":     ("#9FD4FF", "Neon", 0.5, 6.0, 0, 0),
    "VoidBlack":     ("#07060A", "SmoothPlastic", 0.3, 0, 0, 0),
}

GLOW_HEX = {k: v[0] for k, v in PALETTE.items() if v[1] == "Neon"}


def hex_rgb(h):
    h = h.lstrip("#")
    srgb = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((c / 12.92) if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


_TEXTURED = {"Wood", "WoodPlanks", "Slate", "Basalt", "Leather", "Fabric", "Marble"}


def mat(name):
    if name not in PALETTE:
        raise KeyError("Material %r is not in wandkit.PALETTE (add it there first)" % name)
    m = bpy.data.materials.get(name)
    if m:
        return m
    hexc, rbx, rough, emit, metal, transp = PALETTE[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m["roblox_material"] = rbx
    m["roblox_color"] = hexc
    m["roblox_transparency"] = float(transp)
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    col = hex_rgb(hexc)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Base Color"].default_value = (*col, 1)
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = (*col, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    elif rbx == "Glass":
        bsdf.inputs["Transmission Weight"].default_value = 0.85 if transp > 0 else 0.3
        bsdf.inputs["IOR"].default_value = 1.5
    elif rbx == "ForceField":
        bsdf.inputs["Emission Color"].default_value = (*col, 1)
        bsdf.inputs["Emission Strength"].default_value = 1.5
        bsdf.inputs["Alpha"].default_value = 0.35
        try:
            m.surface_render_method = "BLENDED"
        except AttributeError:
            m.blend_method = "BLEND"
    elif rbx in _TEXTURED:
        tex = nt.nodes.new("ShaderNodeTexNoise")
        tex.inputs["Scale"].default_value = 6.0 if rbx in ("Wood", "WoodPlanks") else 12.0
        tex.inputs["Detail"].default_value = 6
        coord = nt.nodes.new("ShaderNodeTexCoord")
        mapn = nt.nodes.new("ShaderNodeMapping")
        if rbx in ("Wood", "WoodPlanks"):
            mapn.inputs["Scale"].default_value = (6, 6, 0.6)  # grain along the wand (wand axis = local Z before finish)
        nt.links.new(coord.outputs["Object"], mapn.inputs["Vector"])
        nt.links.new(mapn.outputs["Vector"], tex.inputs["Vector"])
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        dark = tuple(c * 0.75 for c in col)
        ramp.color_ramp.elements[0].color = (*dark, 1)
        ramp.color_ramp.elements[1].color = (*col, 1)
        ramp.color_ramp.elements[0].position = 0.35
        ramp.color_ramp.elements[1].position = 0.65
        nt.links.new(tex.outputs["Fac"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return m


# ---------------------------------------------------------------------------
# Scene
# ---------------------------------------------------------------------------
_active = [None]


def reset_scene():
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in list(bpy.data.collections):
        bpy.data.collections.remove(coll)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.curves, bpy.data.lights, bpy.data.cameras,
                  bpy.data.images, bpy.data.node_groups, bpy.data.worlds):
        for d in list(block):
            if d.users == 0:
                block.remove(d)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    sc.unit_settings.scale_length = 1.0


def begin(wand_id):
    """Start a wand: empty scene + a collection named wand_id that all new objects go into."""
    reset_scene()
    c = bpy.data.collections.new(wand_id)
    bpy.context.scene.collection.children.link(c)
    _active[0] = c
    random.seed(hash(wand_id) & 0xFFFF)
    return c


def _link(obj):
    (_active[0] or bpy.context.scene.collection).objects.link(obj)
    return obj


def mesh_obj(name, bm, material, smooth=True, sharp_angle=40):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    me.materials.append(mat(material))
    if smooth:
        try:
            me.shade_smooth()
            me.set_sharp_from_angle(angle=math.radians(sharp_angle))
        except AttributeError:
            for p in me.polygons:
                p.use_smooth = True
    if PALETTE[material][3] > 0 or PALETTE[material][1] in ("Glass", "ForceField"):
        obj.visible_shadow = False
    return _link(obj)


def xform(bm, loc=(0, 0, 0), rot=(0, 0, 0), scale=None):
    m = Matrix.Translation(Vector(loc)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    if scale is not None:
        m = m @ Matrix.Diagonal((*scale, 1))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)


# ---------------------------------------------------------------------------
# Primitive builders (all in wand space)
# ---------------------------------------------------------------------------
def lathe(name, profile, material, segs=24, loc=(0, 0, 0), rot=(0, 0, 0), caps=True, smooth=True, sharp_angle=40):
    """Revolve (radius, z) points (from butt side to tip side) around the wand axis.
    caps=False for a closed loop profile (rings)."""
    bm = bmesh.new()
    rings = []
    for (r, z) in profile:
        ring = []
        if r < 1e-5:
            v = bm.verts.new((0, 0, z))
            ring = [v] * segs
        else:
            for i in range(segs):
                a = 2 * math.pi * i / segs
                ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            vs = [a[i], a[j], b[j], b[i]]
            uniq = []
            for v in vs:
                if v not in uniq:
                    uniq.append(v)
            if len(uniq) >= 3:
                try:
                    bm.faces.new(uniq)
                except ValueError:
                    pass
    if caps and profile[0][0] > 1e-4:
        bm.faces.new(list(reversed(rings[0])))
    if caps and profile[-1][0] > 1e-4:
        bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    xform(bm, loc, rot)
    return mesh_obj(name, bm, material, smooth, sharp_angle)


def shaft(name, z0, z1, r0, r1, material, segs=16, steps=24, bend=None, noise=0.0, flutes=0, flute_depth=0.0,
          twist=0.0, ease=1.0, cap0=True, cap1=True):
    """A wand shaft from z0 (radius r0) to z1 (radius r1).
    bend(t) -> (dx, dy) offsets the centre line (organic curve, t = 0..1).
    noise: random bumpiness (bark/knots), as a fraction of the radius.
    flutes/flute_depth/twist: carved grooves (n flutes), twisted by `twist` turns along the shaft.
    ease: >1 makes the taper hold its thickness longer."""
    bm = bmesh.new()
    rings = []
    for s in range(steps + 1):
        t = s / steps
        z = z0 + (z1 - z0) * t
        r = r0 + (r1 - r0) * (t ** ease)
        cx, cy = bend(t) if bend else (0.0, 0.0)
        ring = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            rr = r
            if flutes:
                rr *= 1 - flute_depth * (0.5 + 0.5 * math.cos(flutes * (a + 2 * math.pi * twist * t)))
            if noise:
                rr *= 1 + noise * (random.random() - 0.5) * 2
            ring.append(bm.verts.new((cx + rr * math.cos(a), cy + rr * math.sin(a), z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if cap0:
        bm.faces.new(list(reversed(rings[0])))
    if cap1:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_obj(name, bm, material)


def tube(name, points, radius, material, segs=8, caps=True, smooth=True):
    """Sweep a circle along a polyline. radius: number or f(t) (t = 0..1 along the path)."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    if n < 2:
        raise ValueError("tube needs 2+ points")
    rad = radius if callable(radius) else (lambda t, r=radius: r)
    tangents = []
    for i in range(n):
        if i == 0:
            d = pts[1] - pts[0]
        elif i == n - 1:
            d = pts[-1] - pts[-2]
        else:
            d = pts[i + 1] - pts[i - 1]
        tangents.append(d.normalized())
    # parallel-transport frames
    up = Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((1, 0, 0))
    nrm = tangents[0].cross(up).normalized()
    frames = []
    for i in range(n):
        if i > 0:
            q = tangents[i - 1].rotation_difference(tangents[i])
            nrm = (q @ nrm).normalized()
        bin_ = tangents[i].cross(nrm).normalized()
        frames.append((nrm.copy(), bin_))
    bm = bmesh.new()
    rings = []
    for i in range(n):
        t = i / (n - 1)
        r = rad(t)
        nv, bv = frames[i]
        ring = []
        for k in range(segs):
            a = 2 * math.pi * k / segs
            ring.append(bm.verts.new(pts[i] + (nv * math.cos(a) + bv * math.sin(a)) * max(r, 1e-4)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(segs):
            j = (k + 1) % segs
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if caps:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_obj(name, bm, material, smooth)


def bezier_pts(p0, p1, p2, p3=None, steps=16):
    """Points on a quadratic (p0,p1,p2) or cubic (p0..p3) Bezier curve."""
    p0, p1, p2 = Vector(p0), Vector(p1), Vector(p2)
    out = []
    for s in range(steps + 1):
        t = s / steps
        if p3 is None:
            out.append((1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2)
        else:
            q = Vector(p3)
            out.append((1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * q)
    return out


def helix_pts(z0, z1, radius, turns, phase=0.0, steps=None):
    """Points on a helix around the wand axis. radius: number or f(t)."""
    steps = steps or max(12, int(abs(turns) * 24))
    rf = radius if callable(radius) else (lambda t, r=radius: r)
    out = []
    for s in range(steps + 1):
        t = s / steps
        a = phase + 2 * math.pi * turns * t
        r = rf(t)
        out.append((r * math.cos(a), r * math.sin(a), z0 + (z1 - z0) * t))
    return out


def helix(name, z0, z1, radius, turns, wire_r, material, phase=0.0, segs=6, steps=None):
    """Wire/vine spiralling around the shaft. radius = distance of the wire centre from the axis
    (use shaft radius + wire_r * 0.6 so it sits on the surface)."""
    return tube(name, helix_pts(z0, z1, radius, turns, phase, steps), wire_r, material, segs)


def torus(name, R, r, material, z=0.0, loc=None, rot=(0, 0, 0), segs=32, rsegs=8, scale=None):
    """Ring around the wand axis at height z (major radius R, tube radius r). rot tilts it."""
    bm = bmesh.new()
    rings = []
    for i in range(segs):
        a = 2 * math.pi * i / segs
        c = Vector((R * math.cos(a), R * math.sin(a), 0))
        d = Vector((math.cos(a), math.sin(a), 0))
        ring = []
        for k in range(rsegs):
            b = 2 * math.pi * k / rsegs
            ring.append(bm.verts.new(c + d * (r * math.cos(b)) + Vector((0, 0, r * math.sin(b)))))
        rings.append(ring)
    for i in range(segs):
        a, b = rings[i], rings[(i + 1) % segs]
        for k in range(rsegs):
            j = (k + 1) % rsegs
            bm.faces.new((a[k], b[k], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    xform(bm, loc if loc is not None else (0, 0, z), rot, scale)
    return mesh_obj(name, bm, material)


def sphere(name, radius, material, loc=(0, 0, 0), scale=(1, 1, 1), segs=16, rings=10, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    xform(bm, loc, rot, scale)
    return mesh_obj(name, bm, material)


def ico(name, radius, material, loc=(0, 0, 0), subdiv=1, scale=(1, 1, 1), rot=(0, 0, 0), smooth=False):
    """Faceted ball (gems, rocks, cores)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=radius)
    xform(bm, loc, rot, scale)
    return mesh_obj(name, bm, material, smooth)


def crystal(name, radius, length, material, loc=(0, 0, 0), direction=(0, 0, 1), sides=6, point=0.35, base_point=0.12,
            twist=0.0, jitter=0.0):
    """Faceted crystal (hex prism with a pointed tip and a short point at the base).
    length = full length; point / base_point = fraction of the length used by the two points."""
    bm = bmesh.new()
    zb = 0.0
    zp0 = length * base_point
    zp1 = length * (1 - point)
    zt = length
    bot = bm.verts.new((0, 0, zb))
    top = bm.verts.new((0, 0, zt))
    r0, r1 = [], []
    for i in range(sides):
        a = 2 * math.pi * i / sides
        rr = radius * (1 + jitter * (random.random() - 0.5))
        r0.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), zp0)))
        a2 = a + twist
        r1.append(bm.verts.new((rr * math.cos(a2), rr * math.sin(a2), zp1)))
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((bot, r0[j], r0[i]))
        bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
        bm.faces.new((r1[i], r1[j], top))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    q = Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())
    bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(loc)) @ q.to_matrix().to_4x4(), verts=bm.verts)
    return mesh_obj(name, bm, material, smooth=False)


def gem(name, radius, material, loc=(0, 0, 0), facets=8, crown=0.35, pavilion=0.8, table=0.55, direction=(0, 0, 1),
        scale=(1, 1, 1)):
    """Cut gem (brilliant style): table on top (+direction), pointed pavilion below."""
    bm = bmesh.new()
    gird = [bm.verts.new((radius * math.cos(2 * math.pi * i / facets), radius * math.sin(2 * math.pi * i / facets), 0))
            for i in range(facets)]
    tab = [bm.verts.new((radius * table * math.cos(2 * math.pi * (i + 0.5) / facets),
                         radius * table * math.sin(2 * math.pi * (i + 0.5) / facets), radius * crown))
           for i in range(facets)]
    cul = bm.verts.new((0, 0, -radius * pavilion))
    for i in range(facets):
        j = (i + 1) % facets
        bm.faces.new((gird[i], gird[j], tab[i]))
        bm.faces.new((tab[i], gird[j], tab[j]))
        bm.faces.new((gird[j], gird[i], cul))
    bm.faces.new(tab)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    xform(bm, (0, 0, 0), (0, 0, 0), scale)
    q = Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())
    bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(loc)) @ q.to_matrix().to_4x4(), verts=bm.verts)
    return mesh_obj(name, bm, material, smooth=False)


def blade(name, outline, thickness, material, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0.0, edge_thin=0.0, smooth=False):
    """Flat shape (leaf, fin, feather, flame, crescent, star point) from a closed 2D outline [(x, y), ...]
    in its own XY plane, thickness along its Z. edge_thin (0..1) makes it lens-shaped (thin edges).
    Then rotated by rot (XYZ Euler) and moved to loc (wand space)."""
    bm = bmesh.new()
    h = thickness / 2
    if edge_thin > 0:
        cx = sum(p[0] for p in outline) / len(outline)
        cy = sum(p[1] for p in outline) / len(outline)
        top_c = bm.verts.new((cx, cy, h))
        bot_c = bm.verts.new((cx, cy, -h))
        e = [bm.verts.new((x, y, 0)) for x, y in outline]
        n = len(e)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((e[i], e[j], top_c))
            bm.faces.new((e[j], e[i], bot_c))
    else:
        top = [bm.verts.new((x, y, h)) for x, y in outline]
        bot = [bm.verts.new((x, y, -h)) for x, y in outline]
        bm.faces.new(top)
        bm.faces.new(list(reversed(bot)))
        n = len(outline)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((bot[i], bot[j], top[j], top[i]))
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES", profile=0.5,
                            clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    xform(bm, loc, rot)
    return mesh_obj(name, bm, material, smooth)


def box(name, size, material, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0.01):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size) * 0.45), segments=1, affect="EDGES",
                        profile=0.5)
    xform(bm, loc, rot)
    return mesh_obj(name, bm, material, smooth=False)


def around(obj, n, start=0.0, keep=True):
    """Copy obj n times around the wand axis (obj itself is copy 0). Returns all copies."""
    out = [obj]
    for i in range(1, n):
        c = obj.copy()
        c.data = obj.data.copy()
        _link(c)
        out.append(c)
    for i, o in enumerate(out):
        a = start + 2 * math.pi * i / n
        rz = Matrix.Rotation(a, 4, "Z")
        o.data.transform(rz)
    return out


def rotate_about_axis(obj, angle):
    obj.data.transform(Matrix.Rotation(angle, 4, "Z"))
    return obj


def mirror_x(obj):
    c = obj.copy()
    c.data = obj.data.copy()
    _link(c)
    c.data.transform(Matrix.Scale(-1, 4, Vector((1, 0, 0))))
    c.data.flip_normals()
    return c


# ---------------------------------------------------------------------------
# Markers, spin groups, FX
# ---------------------------------------------------------------------------
def marker(name, loc, kind="fx", **props):
    """Empty that becomes an Attachment in Roblox (the Tip, light spots, particle spots, beam ends).
    kind: 'tip' (exactly one, where spells come out), 'fx' (particles/light/beam anchor).
    Extra props are stored (e.g. group='Ring1' to make it spin with a spin group)."""
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "SPHERE" if kind == "tip" else "PLAIN_AXES"
    e.empty_display_size = 0.05
    e.location = loc
    e["kind"] = kind
    for k, v in props.items():
        e[k] = v
    return _link(e)


def spin(objs, group, speed=90.0, axis=(0, 0, 1), center=(0, 0, 0), bob=0.0, bob_speed=1.0):
    """Mark meshes as a moving group: in Roblox they rotate `speed` degrees per second around `axis`
    (wand space) through `center`, and bob along the wand axis by `bob` studs. Keep groups few (<= 3)."""
    if not isinstance(objs, (list, tuple)):
        objs = [objs]
    for o in objs:
        o["group"] = group
        o["spin"] = float(speed)
        o["spin_axis"] = list(axis)
        o["spin_center"] = list(center)
        o["bob"] = float(bob)
        o["bob_speed"] = float(bob_speed)
    return objs


# ---------------------------------------------------------------------------
# Finish: merge, rotate into Blender/Roblox axes, check sizes, save, render
# ---------------------------------------------------------------------------
WAND_TO_BLENDER = Matrix.Rotation(math.radians(90), 4, "X")  # wand +Z (tip) -> Blender -Y, wand +Y -> Blender +Z


def _join(objs, name):
    if len(objs) == 1:
        objs[0].name = name
        objs[0].data.name = name
        return objs[0]
    # data-API join (no operators: works in background and with any selection state)
    bm = bmesh.new()
    for src in objs:
        tmp = src.data.copy()
        tmp.transform(src.matrix_world)
        bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
    o = objs[0]
    bm.to_mesh(o.data)
    bm.free()
    o.matrix_world = Matrix.Identity(4)
    for src in objs[1:]:
        me = src.data
        bpy.data.objects.remove(src, do_unlink=True)
        if me.users == 0:
            bpy.data.meshes.remove(me)
    o.name = name
    o.data.name = name
    return o


def _radial_max(objs, zlo, zhi):
    m = 0.0
    for o in objs:
        if o.type != "MESH":
            continue
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            if zlo <= w.z <= zhi:
                m = max(m, math.hypot(w.x, w.y))
    return m


def finish(wand_id, info, fx):
    """Call at the end of a wand script (still in wand space). Merges meshes into one object per
    (spin group, material), checks the size rules, rotates into Blender axes, writes out/<id>.json,
    saves the .blend and renders the previews. Returns a report dict (put it in `result`)."""
    coll = _active[0]
    objs = [o for o in coll.all_objects]
    meshes = [o for o in objs if o.type == "MESH"]
    for o in meshes:  # bake transforms
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
    problems = []
    zs = [(o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices]
    zmin, zmax = min(zs), max(zs)
    grip_r = _radial_max(meshes, GRIP_ZONE[0], GRIP_ZONE[1])
    grip_r_min = min((_radial_max(meshes, z - 0.14, z + 0.14) for z in (GRIP_ZONE[0] + 0.05, 0.0, GRIP_ZONE[1] - 0.05)))
    head_r = _radial_max(meshes, -10, 10)
    tips = [o for o in objs if o.type == "EMPTY" and o.get("kind") == "tip"]
    if len(tips) != 1:
        problems.append("need exactly one tip marker (found %d)" % len(tips))
    else:
        tz = tips[0].location.z
        if not (TIP_RANGE[0] <= tz <= TIP_RANGE[1]):
            problems.append("tip z %.2f outside %s" % (tz, TIP_RANGE))
    if not (BUTT_RANGE[0] <= zmin <= BUTT_RANGE[1]):
        problems.append("butt end z %.2f outside %s" % (zmin, BUTT_RANGE))
    if grip_r > GRIP_MAX_R + 1e-3:
        problems.append("grip zone too thick: radius %.3f > %.3f" % (grip_r, GRIP_MAX_R))
    if grip_r_min < GRIP_MIN_R - 1e-3:
        problems.append("grip too thin: radius %.3f < %.3f" % (grip_r_min, GRIP_MIN_R))
    if head_r > HEAD_MAX_R + 1e-3:
        problems.append("something sticks out too far: radius %.3f > %.3f" % (head_r, HEAD_MAX_R))

    # merge by (group, material)
    groups = {}
    for o in meshes:
        g = o.get("group", "")
        mname = o.data.materials[0].name
        groups.setdefault((g, mname), []).append(o)
    merged = []
    for (g, mname), lst in sorted(groups.items()):
        props = {k: lst[0][k] for k in ("group", "spin", "spin_axis", "spin_center", "bob", "bob_speed") if k in lst[0]}
        o = _join(lst, "%s_%s%s" % (wand_id, (g + "_") if g else "", mname))
        for k, v in props.items():
            o[k] = v
        merged.append(o)
    tris = 0
    for o in merged:
        o.data.calc_loop_triangles()
        tris += len(o.data.loop_triangles)
    budget = TRI_BUDGET.get(info.get("tier", "Common"), 6000)
    if tris > budget:
        problems.append("%d tris > %s budget %d" % (tris, info.get("tier"), budget))
    if len(merged) > 14:
        problems.append("%d MeshParts (max 14: use fewer materials)" % len(merged))

    # rotate into Blender axes (meshes and markers)
    for o in merged:
        o.data.transform(WAND_TO_BLENDER)
        o.data.update()
    for o in coll.all_objects:
        if o.type == "EMPTY":
            o.location = WAND_TO_BLENDER @ o.location
    coll["wand_id"] = wand_id
    for k, v in info.items():
        coll[k] = v

    report = {
        "id": wand_id, "name": info.get("name"), "tier": info.get("tier"),
        "length": round(zmax - zmin, 3), "butt_z": round(zmin, 3), "tip_end_z": round(zmax, 3),
        "grip_radius": round(grip_r, 3), "max_radius": round(head_r, 3), "tris": tris,
        "meshparts": [o.name for o in merged], "problems": problems,
    }
    os.makedirs(OUT_DIR, exist_ok=True)
    with open(os.path.join(OUT_DIR, wand_id + ".json"), "w", encoding="utf-8") as f:
        json.dump({"info": info, "fx": fx, "report": report}, f, indent=1)
    save(os.path.join(BLEND_DIR, wand_id + ".blend"))
    report["renders"] = preview(wand_id)
    return report


# ---------------------------------------------------------------------------
# Preview renders (dark studio + the wand's own glow)
# ---------------------------------------------------------------------------
def _studio(fx):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    try:
        sc.eevee.use_raytracing = True
    except AttributeError:
        pass
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    world = bpy.data.worlds.get("WandStudio") or bpy.data.worlds.new("WandStudio")
    sc.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.012, 0.014, 0.02, 1)
    bg.inputs["Strength"].default_value = 1.0
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
    for o in list(bpy.data.objects):
        if o.get("preview_only"):
            bpy.data.objects.remove(o, do_unlink=True)

    def lamp(name, kind, loc, energy, color=(1, 1, 1), size=1.0, rot=None):
        ld = bpy.data.lights.new(name, kind)
        ld.energy = energy
        ld.color = color
        if kind == "AREA":
            ld.size = size
        else:
            ld.shadow_soft_size = size
        o = bpy.data.objects.new(name, ld)
        o.location = loc
        if rot is None:
            d = Vector((0, -0.7, 0)) - Vector(loc)
            o.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        o["preview_only"] = True
        bpy.context.scene.collection.objects.link(o)
        return o

    lamp("Key", "AREA", (2.0, 0.6, 2.2), 120, (1.0, 0.95, 0.88), 1.5)
    lamp("Fill", "AREA", (-2.2, -1.0, 0.8), 35, (0.7, 0.8, 1.0), 2.0)
    lamp("Rim", "AREA", (0.0, -3.5, 1.6), 80, (0.85, 0.9, 1.0), 1.0)
    # the wand's own light (FX light) at the tip
    lt = (fx or {}).get("light")
    if isinstance(lt, list):
        lt = lt[0] if lt else None
    tip = next((o for o in bpy.data.objects if o.type == "EMPTY" and o.get("kind") == "tip"), None)
    if lt and tip:
        rgb = hex_rgb(lt.get("color", "#FFFFFF"))
        lamp("WandLight", "POINT", tip.location, 4.0 * float(lt.get("brightness", 1.0)), rgb, 0.05)


def _cam(cam_loc, look_at, lens):
    cam = bpy.data.objects.get("PreviewCam")
    if cam is None:
        cd = bpy.data.cameras.new("PreviewCam")
        cam = bpy.data.objects.new("PreviewCam", cd)
        cam["preview_only_cam"] = True
        bpy.context.scene.collection.objects.link(cam)
    cam.data.lens = lens
    cam.data.clip_start = 0.01
    cam.location = cam_loc
    d = Vector(look_at) - Vector(cam_loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam


def _render(path, res=(1400, 800), samples=32):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    try:
        sc.eevee.taa_render_samples = samples
    except AttributeError:
        pass
    sc.render.image_settings.file_format = "PNG"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


def hand_proxy(show=True):
    """Grey blocks the size of an R15 hand + lower arm, placed where the wand sits in the fist
    (Config.Wand grip: hand-space (0, -0.2, -0.1))."""
    names = ("_HandProxy", "_ArmProxy")
    for n in names:
        o = bpy.data.objects.get(n)
        if o:
            bpy.data.objects.remove(o, do_unlink=True)
    if not show:
        return []
    m = bpy.data.materials.get("_ProxySkin") or bpy.data.materials.new("_ProxySkin")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.42, 0.32, 1)
    out = []
    for name, size, loc in (("_HandProxy", (0.98, 1.03, 0.32), (0, 0.1, 0.2)),
                            ("_ArmProxy", (1.0, 1.0, 1.12), (0, 0.1, 0.92))):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(name, me)
        me.materials.append(m)
        o["preview_only"] = True
        bpy.context.scene.collection.objects.link(o)
        out.append(o)
    return out


def preview(wand_id, fx=None):
    """Renders: hero 3/4 view, side view, tip close-up, hand check. Returns the file paths."""
    if fx is None:
        p = os.path.join(OUT_DIR, wand_id + ".json")
        fx = json.load(open(p, encoding="utf-8")).get("fx") if os.path.exists(p) else {}
    _studio(fx)
    tip = next((o for o in bpy.data.objects if o.type == "EMPTY" and o.get("kind") == "tip"), None)
    ty = tip.location.y if tip else -1.6
    mid = (0, (0.6 + ty) / 2, 0)
    paths = {}
    hand_proxy(False)
    _cam((2.3, mid[1] + 0.9, 0.95), mid, 40)
    paths["hero"] = _render(os.path.join(RENDER_DIR, wand_id + "_hero.png"))
    _cam((0.0, mid[1], 3.6), mid, 40)
    paths["top"] = _render(os.path.join(RENDER_DIR, wand_id + "_top.png"), res=(1400, 500))
    _cam((0.55, ty - 0.55, 0.35), (0, ty + 0.1, 0), 50)
    paths["tip"] = _render(os.path.join(RENDER_DIR, wand_id + "_tip.png"), res=(900, 900))
    hand_proxy(True)
    _cam((4.2, mid[1] - 0.2, 0.9), (0, mid[1] - 0.2, 0.35), 35)
    paths["hand"] = _render(os.path.join(RENDER_DIR, wand_id + "_hand.png"), res=(1200, 800))
    hand_proxy(False)
    return paths


def save(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=path, check_existing=False)
    return path
