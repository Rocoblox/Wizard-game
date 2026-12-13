"""Water spray, rendered in Blender: thousands of droplets thrown up and out in a burst that arcs over and falls,
with motion blur so they streak like real water. Rendered on a transparent background, packed to a 4x4 flipbook
by pack_flipbook.py (mode alpha: greyscale, tinted in game).

    blender -b --factory-startup --python Tools/VfxTextures/blender_spray.py -- <kind> <out_dir> [frames]

kind:
  burst  droplets fountaining up off a small disc, fanning out and falling back (used: Tex.SprayBurst,
         packed with --start 1 --step 2, 34 frames)
  sheet  droplets thrown forward in a wide flat fan with a thick foamy middle (the crest of a rushing wave)
"""
import math
import os
import random
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1 :]
KIND = argv[0]
OUT = argv[1]
FRAMES = int(argv[2]) if len(argv) > 2 else 36
os.makedirs(OUT, exist_ok=True)
random.seed(4)

scene = bpy.context.scene
for o in list(scene.objects):
    bpy.data.objects.remove(o, do_unlink=True)
scene.frame_start = 1
scene.frame_end = FRAMES
scene.render.fps = 30
scene.gravity = (0, 0, -9.81)

# --- the droplet shape (kept far below the camera: particles in Object mode ignore its location)
bpy.ops.mesh.primitive_ico_sphere_add(radius=0.028, subdivisions=2, location=(0, 0, -50))
drop = bpy.context.active_object
drop.scale = (1, 1, 1.3)
drops = [drop]

water = bpy.data.materials.new("Water")
water.use_nodes = True
bsdf = water.node_tree.nodes["Principled BSDF"]
bsdf.inputs["Base Color"].default_value = (0.82, 0.9, 1.0, 1)
bsdf.inputs["Roughness"].default_value = 0.08
bsdf.inputs["Coat Weight"].default_value = 0.6
for d in drops:
    d.data.materials.append(water)

# --- emitter
if KIND == "burst":
    # a small disc facing up: the water fountains up and fans out, then falls back
    bpy.ops.mesh.primitive_circle_add(vertices=40, radius=0.25, fill_type="NGON", location=(0, 0, 0))
else:
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, 0))
    bpy.context.active_object.scale = (0.12, 0.9, 1)  # a thin line across the wave crest
em = bpy.context.active_object
ps_mod = em.modifiers.new("Spray", "PARTICLE_SYSTEM")
ps = ps_mod.particle_system.settings
em.show_instancer_for_render = False  # hide the emitter, keep its droplets
ps.count = 1500 if KIND == "burst" else 1700
ps.frame_start = 1
ps.frame_end = 4 if KIND == "burst" else 6
ps.lifetime = FRAMES
ps.lifetime_random = 0.3
ps.emit_from = "FACE"
ps.use_emit_random = True
ps.physics_type = "NEWTON"
ps.render_type = "OBJECT"
ps.instance_object = drop
ps.particle_size = 1.0
ps.size_random = 0.75
ps.use_rotations = True
ps.rotation_mode = "VEL"
ps.drag_factor = 0.25
ps.use_size_deflect = False
if KIND == "burst":
    ps.normal_factor = 5.0
    ps.factor_random = 1.9
    ps.tangent_factor = 0.0
else:
    ps.normal_factor = 1.2
    ps.object_align_factor = (3.4, 0, 1.6)  # forward (+X) and up
    ps.factor_random = 1.2

# --- the ground: droplets that land on it are gone (like water soaking in), so nothing falls out of the frame
bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, -0.12))
floor = bpy.context.active_object
floor.modifiers.new("Hit", "COLLISION")
floor.collision.use_particle_kill = True
floor.hide_render = True

# --- camera, side view
bpy.ops.object.camera_add(location=(1.6 if KIND == "sheet" else 0, -9, 1.2 if KIND == "burst" else 0.9), rotation=(math.radians(90), 0, 0))
cam = bpy.context.active_object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 5.6
scene.camera = cam
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(30), math.radians(10), math.radians(25)))
bpy.context.active_object.data.energy = 3.5
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(110), 0, math.radians(200)))
bpy.context.active_object.data.energy = 1.0
world = bpy.data.worlds.new("W")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.7, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
scene.world = world

r = scene.render
r.engine = "CYCLES"
scene.cycles.samples = 24
scene.cycles.use_denoising = True
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.get_devices()
    for dt in ("OPTIX", "CUDA"):
        prefs.compute_device_type = dt
        if any(d.type == dt for d in prefs.devices):
            for d in prefs.devices:
                d.use = True
            scene.cycles.device = "GPU"
            break
except Exception:
    pass
r.use_motion_blur = True
r.motion_blur_shutter = 0.9
r.resolution_x = 256
r.resolution_y = 256
r.film_transparent = True
r.image_settings.file_format = "PNG"
r.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Standard"
r.filepath = os.path.join(OUT, "f_")
bpy.ops.render.render(animation=True)
print("[spray] rendered", KIND, FRAMES, "frames ->", OUT)
