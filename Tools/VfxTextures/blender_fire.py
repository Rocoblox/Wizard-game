"""Real fire and smoke, simulated in Blender (Mantaflow) and rendered frame by frame, for flipbook textures.

    blender -b --factory-startup --python Tools/VfxTextures/blender_fire.py -- <kind> <out_dir> [frames]

kind:
  fire   a burst of burning fuel that flares up, rolls and billows, and burns out into thin smoke. Rendered on
         black with the flame's own blackbody colours (white-yellow core, orange, dark red edges). One particle
         of the Flame Burst stream plays this whole life (OneShot), so the stream is made of real fire.
  smoke  the same kind of burst without flame: soft rolling smoke, lit white from above, on a transparent
         background. Tinted in game: dark soot for fire, white mist/spray for water.
Frames are packed into a 4x4 sheet by pack_flipbook.py (KB YorusDevs VFX: bake to 4x4 sheets, 20-30 fps).
"""
import math
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1 :]
KIND = argv[0]
OUT = argv[1]
FRAMES = int(argv[2]) if len(argv) > 2 else 48
RES = int(os.environ.get("SIM_RES", "72"))
os.makedirs(OUT, exist_ok=True)

scene = bpy.context.scene
for o in list(scene.objects):
    bpy.data.objects.remove(o, do_unlink=True)
scene.frame_start = 1
scene.frame_end = FRAMES
scene.render.fps = 30

# --- domain: a box the gas lives in (2 wide, 2 deep, 3 tall)
bpy.ops.mesh.primitive_cube_add(size=2, location=(0, 0, 1.0))
domain = bpy.context.active_object
domain.name = "Domain"
domain.scale = (1.3, 1.3, 1.6)
bpy.ops.object.transform_apply(scale=True)
mod = domain.modifiers.new("Fluid", "FLUID")
mod.fluid_type = "DOMAIN"
ds = mod.domain_settings
ds.domain_type = "GAS"
ds.resolution_max = RES
ds.use_noise = False  # the baked data frames are read back directly (see the end)
ds.cache_type = "ALL"
ds.cache_directory = os.path.join(OUT, "_cache")
ds.cache_frame_start = 1
ds.cache_frame_end = FRAMES
ds.use_adaptive_domain = False
ds.time_scale = 0.65  # slower burn: the whole life fits a 16-frame sheet
ds.vorticity = 0.55 if KIND == "fire" else 0.35
ds.alpha = -0.05 if KIND == "fire" else 0.2  # density buoyancy (smoke sinks a little less)
ds.beta = 2.6 if KIND == "fire" else 0.6  # heat buoyancy
ds.burning_rate = 0.55
ds.flame_smoke = 0.7
ds.flame_vorticity = 1.6
ds.flame_max_temp = 3
ds.flame_ignition = 1.3
ds.dissolve_speed = 18 if KIND == "fire" else 26
ds.use_dissolve_smoke = True
ds.use_dissolve_smoke_log = True

# --- the burst: a small sphere that pours fuel for a few frames, thrown slightly outwards
bpy.ops.mesh.primitive_ico_sphere_add(radius=0.22, subdivisions=3, location=(0, 0, 0.35))
flow = bpy.context.active_object
flow.name = "Flow"
fm = flow.modifiers.new("Fluid", "FLUID")
fm.fluid_type = "FLOW"
fs = fm.flow_settings
fs.flow_type = "BOTH" if KIND == "fire" else "SMOKE"
fs.flow_behavior = "INFLOW"
fs.flow_source = "MESH"
fs.surface_distance = 0.6
fs.fuel_amount = 1.6
fs.density = 0.6 if KIND == "fire" else 1.0
fs.temperature = 2.2 if KIND == "fire" else 1.0
fs.use_initial_velocity = True
fs.velocity_normal = 1.4
fs.velocity_coord = (0, 0, 0.7)
fs.subframes = 2
# pour for the first frames, then stop (one burst, not a candle)
stop = 6 if KIND == "fire" else 7
for f, on in ((1, True), (stop, True), (stop + 1, False)):
    scene.frame_set(f)
    fs.use_inflow = on
    fs.keyframe_insert("use_inflow", frame=f)
for f, s in ((1, 1.0), (stop, 1.6), (stop + 1, 0.01)):
    flow.scale = (s, s, s)
    flow.keyframe_insert("scale", frame=f)
flow.hide_render = True

# turbulence: breaks the burst into licking tongues and curls instead of a round ball
bpy.ops.object.effector_add(type="TURBULENCE", location=(0, 0, 1.0))
turb = bpy.context.active_object
turb.field.strength = 6 if KIND == "fire" else 3
turb.field.size = 0.35
turb.field.flow = 0.5
turb.field.noise = 0.2

# --- material: real volume shading
mat = bpy.data.materials.new("Gas")
mat.use_nodes = True
nt = mat.node_tree
for n in list(nt.nodes):
    nt.nodes.remove(n)
outp = nt.nodes.new("ShaderNodeOutputMaterial")
vol = nt.nodes.new("ShaderNodeVolumePrincipled")
nt.links.new(vol.outputs[0], outp.inputs["Volume"])
vol.inputs["Density Attribute"].default_value = "density"
if KIND == "fire":
    vol.inputs["Density"].default_value = 1.2
    vol.inputs["Color"].default_value = (0.05, 0.04, 0.035, 1)  # sooty smoke in the flame
    vol.inputs["Temperature Attribute"].default_value = "temperature"
    vol.inputs["Blackbody Intensity"].default_value = 0.0
    # flame emission: the 'flame' field through a hot colour ramp (white core -> yellow -> orange -> dark red)
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = "flame"
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    els = ramp.color_ramp.elements
    els[0].position = 0.0
    els[0].color = (0, 0, 0, 1)
    els[1].position = 1.0
    els[1].color = (1.0, 0.86, 0.5, 1)
    for pos, col in ((0.06, (0.45, 0.04, 0.0, 1)), (0.3, (1.0, 0.26, 0.02, 1)), (0.65, (1.0, 0.55, 0.08, 1))):
        e = els.new(pos)
        e.color = col
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 2.0
    nt.links.new(attr.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(attr.outputs["Fac"], mul.inputs[0])
    nt.links.new(ramp.outputs["Color"], vol.inputs["Emission Color"])
    nt.links.new(mul.outputs[0], vol.inputs["Emission Strength"])
else:
    vol.inputs["Density"].default_value = 6
    vol.inputs["Color"].default_value = (0.92, 0.92, 0.92, 1)
domain.data.materials.append(mat)

# --- camera: orthographic, from the side, framing the domain
bpy.ops.object.camera_add(location=(0, -6, 1.15), rotation=(math.radians(90), 0, 0))
cam = bpy.context.active_object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 3.0
scene.camera = cam
# light for the smoke (soft key from above-front, plus a dim fill)
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(35), 0, math.radians(20)))
bpy.context.active_object.data.energy = 4.5
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(120), 0, math.radians(200)))
bpy.context.active_object.data.energy = 1.2
world = bpy.data.worlds.new("W")
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = (0, 0, 0, 1)
bg.inputs[1].default_value = 0.0 if KIND == "fire" else 0.6
scene.world = world

r = scene.render
r.engine = "CYCLES"
scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.cycles.volume_bounces = 1
scene.cycles.volume_step_rate = 1.0
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.get_devices()
    for dt in ("OPTIX", "CUDA", "HIP", "ONEAPI", "METAL"):
        try:
            prefs.compute_device_type = dt
            if any(d.type == dt for d in prefs.devices):
                for d in prefs.devices:
                    d.use = True
                scene.cycles.device = "GPU"
                break
        except Exception:
            pass
except Exception:
    pass
r.resolution_x = 256
r.resolution_y = 256
r.film_transparent = KIND != "fire"
r.image_settings.file_format = "PNG"
r.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Standard"
r.filepath = os.path.join(OUT, "f_")

# --- bake the simulation, then render every frame
bpy.context.view_layer.objects.active = domain
domain.select_set(True)
with bpy.context.temp_override(active_object=domain, object=domain):
    bpy.ops.fluid.bake_data()
print("[sim] baked", KIND, "res", RES, "device", scene.cycles.device)
# The domain doesn't display freshly baked data in a headless render, so load the baked frames back in as a
# plain volume object (an OpenVDB sequence) and render that instead.
import glob  # noqa: E402

vdbs = sorted(glob.glob(os.path.join(OUT, "_cache", "data", "fluid_data_*.vdb")))
print("[sim] vdb frames", len(vdbs))
bpy.ops.object.volume_import(
    filepath=vdbs[0],
    directory=os.path.dirname(vdbs[0]) + os.sep,
    files=[{"name": os.path.basename(v)} for v in vdbs],
    use_sequence_detection=True,
)
vol_obj = bpy.context.active_object
vol_obj.data.materials.append(mat)
vol_obj.data.frame_start = 1
vol_obj.data.sequence_mode = "CLIP"
# put it where the domain was (the VDB is stored in the domain's local space)
print("[sim] vol bbox", [tuple(round(c, 2) for c in v) for v in (vol_obj.bound_box[0], vol_obj.bound_box[6])])
domain.hide_render = True
scene.frame_set(FRAMES // 2)
grids = vol_obj.data.grids
grids.load()
print("[sim] grids", [g.name for g in grids], "obj dims", tuple(vol_obj.dimensions))
# the VDB's grid starts at the domain's lowest corner: move it back into place
mn = [min(v[i] for v in domain.bound_box) for i in range(3)]
vol_obj.location = (mn[0], mn[1], mn[2])
if os.environ.get("SIM_DEBUG"):
    # a marker up and to the right, to check which way is up in the render
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.12, location=(0.8, 0, 2.3))
    m = bpy.data.materials.new("M")
    m.use_nodes = True
    em = m.node_tree.nodes.new("ShaderNodeEmission")
    em.inputs[1].default_value = 20
    m.node_tree.links.new(em.outputs[0], m.node_tree.nodes["Material Output"].inputs[0])
    bpy.context.active_object.data.materials.append(m)
    for f in (4, 10, 16):
        scene.frame_set(f)
        r.filepath = os.path.join(OUT, "dbg_%02d.png" % f)
        bpy.ops.render.render(write_still=True)
    sys.exit(0)
bpy.ops.render.render(animation=True)
print("[sim] rendered", FRAMES, "frames ->", OUT)
