"""Shared building kit for the Spawn Alley (wizard game hub).

Every build script imports this so all pieces share one scale, one palette and one set of helpers.

Conventions (read before building anything):
- 1 Blender unit = 1 Roblox stud. R15 character is ~5 studs tall. Ground is z = 0.
- A building/prop module is built at the origin:  x = across the front (width, centred on 0),
  y = depth (front face of the main wall at y = 0, the building goes back toward +y, the street is at -y),
  z = up. So a module's FRONT faces -Y. The assembly script rotates/moves modules into place.
- Every mesh object has exactly ONE material, and the material name is a PALETTE key. In Roblox each
  material becomes a MeshPart with that Roblox Material + Color (see PALETTE). Never invent a material name:
  add it to PALETTE first.
- Lights, vendor spots, spawn points etc. are Empties made with marker(); they become Roblox objects later.
"""
import math
import os
import bmesh
import bpy
from mathutils import Matrix, Vector, Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BLEND_DIR = os.path.join(ROOT, "Assets", "Blender", "SpawnAlley")
RENDER_DIR = os.path.join(BLEND_DIR, "Renders")
EXPORT_DIR = os.path.join(ROOT, "Assets", "Export", "SpawnAlley")

# ---------------------------------------------------------------------------
# Palette: name -> (hex colour, Roblox material, Blender roughness, emission strength, metallic)
# Dusk Edo street: warm aged plaster, dark bengara/charred wood, blue-grey kawara tiles, grey granite,
# vermilion lanterns with amber glow, indigo noren. Kept muted so the glowing shop accents read.
# ---------------------------------------------------------------------------
PALETTE = {
    # walls
    "Plaster":        ("#E8DFCC", "Plaster", 0.9, 0, 0),
    "PlasterAged":    ("#D9CCB2", "Plaster", 0.9, 0, 0),
    "PlasterShadow":  ("#BFB49E", "Plaster", 0.9, 0, 0),
    "NamakoTile":     ("#4A5058", "Slate", 0.6, 0, 0),
    "NamakoGrout":    ("#E4DCCB", "Plaster", 0.9, 0, 0),
    # wood
    "WoodDark":       ("#3B2A20", "Wood", 0.75, 0, 0),
    "WoodBengara":    ("#6E3226", "Wood", 0.7, 0, 0),
    "WoodWarm":       ("#7A5238", "Wood", 0.7, 0, 0),
    "WoodLight":      ("#A27A52", "WoodPlanks", 0.7, 0, 0),
    "WoodCharred":    ("#262021", "WoodPlanks", 0.8, 0, 0),
    "Bamboo":         ("#8E8A4E", "Wood", 0.6, 0, 0),
    "BambooDry":      ("#B59B62", "Wood", 0.6, 0, 0),
    # roofs
    "RoofTile":       ("#4C5560", "Slate", 0.55, 0, 0),
    "RoofTileDark":   ("#3A414A", "Slate", 0.55, 0, 0),
    "RoofRidge":      ("#2E343B", "Slate", 0.5, 0, 0),
    "CopperGreen":    ("#5E8C7A", "Metal", 0.5, 0, 0.6),
    # stone / ground
    "StonePave":      ("#7D7A74", "Slate", 0.85, 0, 0),
    "StonePaveDark":  ("#64625D", "Slate", 0.85, 0, 0),
    "StonePaveWarm":  ("#8A8378", "Slate", 0.85, 0, 0),
    "StoneCurb":      ("#5C5A56", "Granite", 0.85, 0, 0),
    "StoneFound":     ("#6B6761", "Cobblestone", 0.9, 0, 0),
    "StoneLantern":   ("#8C887F", "Granite", 0.85, 0, 0),
    "Gravel":         ("#5A564F", "Pebble", 0.95, 0, 0),
    "Moss":           ("#4F5E34", "Grass", 0.95, 0, 0),
    "Water":          ("#1F2F38", "Glass", 0.05, 0, 0),
    "StoneMoss":      ("#77786C", "Rock", 0.9, 0, 0),
    # fabric / paper
    "NorenIndigo":    ("#22304A", "Fabric", 0.95, 0, 0),
    "NorenTeal":      ("#1F4A4A", "Fabric", 0.95, 0, 0),
    "NorenRust":      ("#7A3B22", "Fabric", 0.95, 0, 0),
    "NorenPrint":     ("#E6DCC3", "Fabric", 0.95, 0, 0),
    "PaperShoji":     ("#F0E6CF", "SmoothPlastic", 0.9, 0.6, 0),
    "ShojiUnlit":     ("#8F8776", "SmoothPlastic", 0.9, 0, 0),   # unlit window paper at dusk (reads as paper, not wall)
    "LanternRed":     ("#C2401F", "Neon", 0.7, 2.0, 0),
    "LanternWhite":   ("#F4DDB0", "Neon", 0.7, 2.0, 0),
    "LanternGlow":    ("#FFB24A", "Neon", 0.5, 6.0, 0),
    "WindowGlow":     ("#F2A54A", "Neon", 0.5, 3.0, 0),
    "Rope":           ("#9C8559", "Fabric", 0.95, 0, 0),
    "RopeShide":      ("#F2EDE0", "Fabric", 0.9, 0, 0),
    # metal
    "IronBlack":      ("#232426", "Metal", 0.55, 0, 0.8),
    "Brass":          ("#B08A3E", "Metal", 0.35, 0, 1.0),
    "Copper":         ("#A0603A", "Metal", 0.4, 0, 1.0),
    # foliage
    "MapleRed":       ("#B8401F", "Grass", 0.9, 0, 0),
    "MapleOrange":    ("#D2702A", "Grass", 0.9, 0, 0),
    "PineGreen":      ("#33472E", "Grass", 0.9, 0, 0),
    "BambooLeaf":     ("#5E7A3A", "Grass", 0.9, 0, 0),
    "BarkDark":       ("#3A3028", "Wood", 0.9, 0, 0),
    # shop accents (glowing magic)
    "SpellGlow":      ("#57C7FF", "Neon", 0.5, 4.0, 0),
    "WandGlow":       ("#8FE3B0", "Neon", 0.5, 4.0, 0),
    "ForgeGlow":      ("#FF7A2A", "Neon", 0.5, 6.0, 0),
    "RuneGlow":       ("#6FD3FF", "Neon", 0.5, 4.0, 0),
    "Gold":           ("#C9A14A", "Metal", 0.3, 0, 1.0),
    "Ink":            ("#1A1A1C", "SmoothPlastic", 0.6, 0, 0),
    "Vermilion":      ("#B5381F", "WoodPlanks", 0.6, 0, 0),
    # battleground portal (Tools/Portal/portal.py)
    "PortalRune":     ("#8E6BFF", "Neon", 0.5, 2.2, 0),
    "PortalLip":      ("#2A2238", "Slate", 0.8, 0, 0),
}


def hex_rgb(h):
    h = h.lstrip("#")
    srgb = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    # sRGB -> linear for Blender
    return tuple((c / 12.92) if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


# ---------------------------------------------------------------------------
# Materials (Blender preview look; Roblox uses PALETTE values)
# ---------------------------------------------------------------------------
_TEXTURED = {"Wood", "WoodPlanks", "Slate", "Granite", "Cobblestone", "Plaster", "Pebble", "Grass", "Fabric"}


def mat(name):
    if name not in PALETTE:
        raise KeyError("Material %r is not in kit.PALETTE" % name)
    m = bpy.data.materials.get(name)
    if m:
        return m
    hexc, rbx, rough, emit, metal = PALETTE[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m["roblox_material"] = rbx
    m["roblox_color"] = hexc
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    col = hex_rgb(hexc)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0:
        bsdf.inputs["Base Color"].default_value = (*col, 1)
        bsdf.inputs["Emission Color"].default_value = (*col, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    elif rbx in _TEXTURED:
        # Subtle object-space noise so surfaces don't look flat in previews (Roblox materials add texture too).
        tex = nt.nodes.new("ShaderNodeTexNoise")
        tex.inputs["Scale"].default_value = 1.6 if rbx in ("Wood", "WoodPlanks") else 2.5
        tex.inputs["Detail"].default_value = 6
        coord = nt.nodes.new("ShaderNodeTexCoord")
        mapn = nt.nodes.new("ShaderNodeMapping")
        if rbx in ("Wood", "WoodPlanks"):
            mapn.inputs["Scale"].default_value = (1, 1, 8)  # grain streaks
        nt.links.new(coord.outputs["Object"], mapn.inputs["Vector"])
        nt.links.new(mapn.outputs["Vector"], tex.inputs["Vector"])
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        dark = tuple(c * 0.78 for c in col)
        ramp.color_ramp.elements[0].color = (*dark, 1)
        ramp.color_ramp.elements[1].color = (*col, 1)
        ramp.color_ramp.elements[0].position = 0.35
        ramp.color_ramp.elements[1].position = 0.65
        nt.links.new(tex.outputs["Fac"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*col, 1)
    return m


# ---------------------------------------------------------------------------
# Scene helpers
# ---------------------------------------------------------------------------
def reset_scene():
    """Empty the current file (keeps the add-ons running)."""
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in list(bpy.data.collections):
        bpy.data.collections.remove(coll)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.curves, bpy.data.lights, bpy.data.cameras,
                  bpy.data.images, bpy.data.node_groups):
        for d in list(block):
            if d.users == 0:
                block.remove(d)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    sc.unit_settings.scale_length = 1.0


def collection(name, parent=None):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(c)
    return c


_active_coll = [None]


def use_collection(c):
    """All following new objects go into collection c."""
    _active_coll[0] = c


def _link(obj):
    c = _active_coll[0] or bpy.context.scene.collection
    c.objects.link(obj)
    return obj


def mesh_obj(name, bm, material):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    me.materials.append(mat(material))
    if PALETTE[material][3] > 0:
        obj.visible_shadow = False  # glowing parts (lanterns) must not block their own light
    return _link(obj)


def _apply_xform(bm, loc=(0, 0, 0), rot=(0, 0, 0), scale=None):
    m = Matrix.Translation(Vector(loc)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    if scale is not None:
        m = m @ Matrix.Diagonal((*scale, 1))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)


def box(name, size, loc=(0, 0, 0), material="WoodDark", rot=(0, 0, 0), bevel=0.04, segments=1):
    """Axis box of `size` (x, y, z) centred at loc. Small bevel catches light so edges read."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel and bevel > 0:
        b = min(bevel, min(size) * 0.45)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, segments=segments, affect="EDGES", profile=0.5)
    _apply_xform(bm, loc, rot)
    return mesh_obj(name, bm, material)


def box_minmax(name, mn, mx, material="WoodDark", bevel=0.04, segments=1):
    size = [mx[i] - mn[i] for i in range(3)]
    loc = [(mx[i] + mn[i]) / 2 for i in range(3)]
    return box(name, size, loc, material, bevel=bevel, segments=segments)


def cyl(name, radius, depth, loc=(0, 0, 0), material="WoodDark", rot=(0, 0, 0), verts=12, radius2=None, cap=True):
    """Cylinder/cone along local Z, centred at loc."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=verts, radius1=radius,
                          radius2=radius if radius2 is None else radius2, depth=depth)
    _apply_xform(bm, loc, rot)
    return mesh_obj(name, bm, material)


def sphere(name, radius, loc=(0, 0, 0), material="LanternRed", scale=(1, 1, 1), segs=16, rings=10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    _apply_xform(bm, loc, (0, 0, 0), scale)
    return mesh_obj(name, bm, material)


def lathe(name, profile, loc=(0, 0, 0), material="StoneLantern", segs=16, rot=(0, 0, 0), caps=True):
    """Revolve a list of (radius, z) points around Z (bottom to top). With caps=True the open ends are closed
    with a flat disc; use caps=False for rings/annuli (a closed profile loop) so no disc fills the hole."""
    bm = bmesh.new()
    rings = []
    for (r, z) in profile:
        ring = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if caps and profile[0][0] > 1e-4:
        bm.faces.new(list(reversed(rings[0])))
    if caps and profile[-1][0] > 1e-4:
        bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _apply_xform(bm, loc, rot)
    return mesh_obj(name, bm, material)


def poly_prism(name, pts2d, z0, z1, material="WoodDark", plane="XZ", offset=0.0):
    """Extrude a closed 2D polygon. plane 'XZ': points are (x, z), extruded along +y from offset (thickness z1-z0
    measured in y; z0/z1 are the y range). plane 'XY': points are (x, y), extruded z0..z1 in z."""
    bm = bmesh.new()
    if plane == "XY":
        bot = [bm.verts.new((x, y, z0)) for x, y in pts2d]
        top = [bm.verts.new((x, y, z1)) for x, y in pts2d]
    else:
        bot = [bm.verts.new((x, z0, z)) for x, z in pts2d]
        top = [bm.verts.new((x, z1, z)) for x, z in pts2d]
    bm.faces.new(bot)
    bm.faces.new(list(reversed(top)))
    n = len(pts2d)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((bot[i], bot[j], top[j], top[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_obj(name, bm, material)


def marker(name, loc, kind, rot=(0, 0, 0), **props):
    """Empty that becomes a Roblox object later. kind: 'light', 'vendor', 'spawn', 'portal', 'prompt', 'sound',
    'collision', 'prop' ... extra props (e.g. color, range, brightness) are stored as custom properties."""
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "SPHERE" if kind == "light" else "ARROWS"
    e.empty_display_size = 0.4
    e.location = loc
    e.rotation_euler = rot
    e["kind"] = kind
    for k, v in props.items():
        e[k] = v
    return _link(e)


def join(objs, name=None):
    """Join objects that share a material into one mesh. Returns the joined object."""
    objs = [o for o in objs if o is not None]
    if not objs:
        return None
    if len(objs) == 1:
        if name:
            objs[0].name = name
        return objs[0]
    ctx = bpy.context.copy()
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    if name:
        o.name = name
    return o


def merge_by_material(coll, prefix):
    """Join every mesh in coll (recursively) into one object per material, named <prefix>_<Material>.
    Use at the end of a module build so each Roblox MeshPart = one material. Keeps empties."""
    by_mat = {}
    for o in list(coll.all_objects):
        if o.type != "MESH":
            continue
        # apply transforms so the join is clean
        mname = o.data.materials[0].name if o.data.materials else "WoodDark"
        by_mat.setdefault(mname, []).append(o)
    out = []
    for mname, objs in sorted(by_mat.items()):
        o = join(objs, "%s_%s" % (prefix, mname))
        out.append(o)
    return out


def tri_count(objs=None):
    dg = bpy.context.evaluated_depsgraph_get()
    total = 0
    for o in (objs or bpy.context.scene.objects):
        if o.type != "MESH":
            continue
        me = o.evaluated_get(dg).to_mesh()
        me.calc_loop_triangles()
        total += len(me.loop_triangles)
        o.evaluated_get(dg).to_mesh_clear()
    return total


# ---------------------------------------------------------------------------
# Preview lighting + rendering (dusk)
# ---------------------------------------------------------------------------
def setup_dusk(strength=0.35, sun_elev_deg=2.0, sun_rot_deg=200.0, night=False):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    try:
        sc.eevee.use_raytracing = True
        sc.eevee.use_shadows = True
    except AttributeError:
        pass
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    world = bpy.data.worlds.get("Dusk") or bpy.data.worlds.new("Dusk")
    sc.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    sky = nt.nodes.new("ShaderNodeTexSky")
    try:
        sky.sky_type = "MULTIPLE_SCATTERING"
    except TypeError:
        sky.sky_type = "NISHITA"
    sky.sun_elevation = math.radians(sun_elev_deg)
    sky.sun_rotation = math.radians(sun_rot_deg)
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Strength"].default_value = strength * (0.25 if night else 1.0)
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(sky.outputs["Color"], bg.inputs["Color"])
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
    # low warm sun
    sun = bpy.data.objects.get("PreviewSun")
    if sun is None:
        ld = bpy.data.lights.new("PreviewSun", "SUN")
        sun = bpy.data.objects.new("PreviewSun", ld)
        bpy.context.scene.collection.objects.link(sun)
    sun.data.energy = 1.2 if not night else 0.15
    sun.data.color = (1.0, 0.72, 0.48)
    sun.data.angle = math.radians(2)
    sun.rotation_euler = (math.radians(90 - sun_elev_deg - 18), 0, math.radians(sun_rot_deg + 90))


def add_lamp(name, loc, color=(1.0, 0.62, 0.28), power=60, radius=0.3):
    ld = bpy.data.lights.new(name, "POINT")
    ld.energy = power
    ld.color = color
    ld.shadow_soft_size = radius
    o = bpy.data.objects.new(name, ld)
    o.location = loc
    o["preview_only"] = True
    bpy.context.scene.collection.objects.link(o)
    return o


def lamps_from_markers(power_scale=1.0):
    """Preview point lights at every 'light' marker (Roblox uses PointLights there)."""
    made = []
    for o in list(bpy.context.scene.objects):
        if o.type == "EMPTY" and o.get("kind") == "light":
            col = o.get("color", "#FFB24A")
            rgb = tuple(int(col.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4))
            p = float(o.get("preview_power", 40)) * power_scale
            made.append(add_lamp("L_" + o.name, o.matrix_world.translation, rgb, p))
    return made


def clear_preview_lamps():
    for o in list(bpy.data.objects):
        if o.get("preview_only"):
            bpy.data.objects.remove(o, do_unlink=True)


def render(path, cam_loc, look_at, lens=28, res=(1600, 900), samples=48):
    """Render a preview still to path (PNG)."""
    sc = bpy.context.scene
    cam = bpy.data.objects.get("PreviewCam")
    if cam is None:
        cd = bpy.data.cameras.new("PreviewCam")
        cam = bpy.data.objects.new("PreviewCam", cd)
        bpy.context.scene.collection.objects.link(cam)
    cam.data.lens = lens
    cam.data.clip_end = 2000
    cam.location = cam_loc
    d = Vector(look_at) - Vector(cam_loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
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


def save(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=path, check_existing=False)
    return path


def bbox(objs):
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, w))
            mx = Vector(map(max, mx, w))
    return mn, mx
