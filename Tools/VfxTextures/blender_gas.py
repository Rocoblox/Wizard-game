"""HD gas flipbooks (fire, smoke, explosion, mist, dust), simulated with Mantaflow and rendered with Cycles.

    blender -b --factory-startup --python Tools/VfxTextures/blender_gas.py -- <preset> <out_dir>

Env: SIM_RES (base resolution, default per preset), SIM_PREVIEW=1 (quick low-res test run),
SIM_REBAKE=1 (bake again even if <out_dir>/_cache already holds a bake; otherwise only re-render),
SIM_SET="beta=5,lift=8" (override preset values), SIM_FRAMES="8,24,40" (render only these frames).

presets (all rendered on a transparent film, saved as premultiplied linear float frames f_0001.npy ...;
pack_flipbook2.py turns them into a padded, colour-bled 8x8 / 4x4 sheet):
  fireburst  a fuel burst that flares, licks out in tongues and curls, then burns out to thin smoke (own colours)
  fireloop   a steady torch/candle tongue from a small source (frames are crossfaded into a loop by the packer)
  smokeroll  a thick rolling smoke puff, lit from above (greyscale)
  explosion  a violent fireball that rolls upward and turns into dark smoke (own colours)
  frostmist  a cold mist puff that bursts outward, sinks a little and breaks up into wisps (white)
  dust       a ground dust kick that rolls outward along the floor and rises (greyscale)
Better than blender_fire.py: the gas fills a tight domain at high resolution, the flame has a crisp emission
threshold and is pulled up into tongues by a 'lift' wind; frames are saved as float data for pack_flipbook2.py.
"""
import glob
import math
import os
import sys

import bpy
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1 :]
PRESET = argv[0]
OUT = os.path.abspath(argv[1])
PREVIEW = os.environ.get("SIM_PREVIEW") == "1"
os.makedirs(OUT, exist_ok=True)

# ---- presets -----------------------------------------------------------------------------------------------
P = {
    # Lessons from the test runs: the gas must fill most of the domain (a small fire in a big box is only ~16
    # cells wide and looks like fog), the noise upres layer looks hairy (off), an upward 'lift' wind stretches
    # flames into tongues, and a noise texture on the source ('tex') breaks the fuel into separate streaks.
    "fireburst": dict(
        frames=76, res=160, noise=0, kind="fire", time_scale=0.9, vort=0.8, alpha=-0.05, beta=6, lift=6,
        burn=0.2, flame_smoke=0.3, flame_vort=3, dissolve=16, inflow_stop=8, src_r=0.4, src_z=0.5, tex=0.8,
        vel_n=1.2, vel_z=1.2, turb=8, turb_size=0.5, fuel=2.5, temp=2.4, dens=0.4,
        domain=(1.1, 1.1, 2.0), dom_z=1.75, render=448, thr=0.12, epow=2, emit=6,
    ),
    "fireloop": dict(
        frames=136, res=140, noise=0, kind="fire", time_scale=0.8, vort=0.5, alpha=-0.02, beta=5, lift=5,
        burn=0.3, flame_smoke=0.1, flame_vort=2.0, dissolve=8, inflow_stop=0, src_r=0.15, src_z=0.25, tex=0.4,
        vel_n=0.3, vel_z=1.4, turb=3, turb_size=0.25, fuel=2.0, temp=2.0, dens=0.1,
        domain=(0.55, 0.55, 1.15), dom_z=1.0, render=448, thr=0.1, epow=2, emit=8,
    ),
    "smokeroll": dict(
        # no lift wind or source texture here: both draw vertical streaks; billows come from vorticity
        frames=72, res=150, noise=0, kind="smoke", time_scale=0.8, vort=1.2, alpha=0.3, beta=1.2,
        dissolve=40, inflow_stop=10, src_r=0.3, src_z=0.4, vel_n=1.0, vel_z=2.0, turb=5, turb_size=0.25,
        dens=1.2, temp=1.2, domain=(1.1, 1.1, 1.6), dom_z=1.35, render=448,
        albedo=0.92, vdens=22.0, key=14.0, fill=0.4, amb=0.04,
    ),
    "explosion": dict(
        # fast fuel throw that burns quickly and leaves a lot of dark billowing smoke (like smokeroll: no lift)
        frames=80, res=160, noise=0, kind="fire", time_scale=0.85, vort=1.2, alpha=0.25, beta=3, flame_smoke=3.0,
        burn=0.5, flame_vort=2.5, dissolve=50, inflow_stop=3, src_r=0.38, src_z=0.7,
        vel_n=4.0, vel_z=1.0, turb=5, turb_size=0.25, fuel=3.0, temp=3.0, dens=2.5,
        domain=(1.4, 1.4, 1.8), dom_z=1.5, render=448, thr=0.1, epow=2, emit=22,
        albedo=0.18, vdens=9.0, key=10.0, fill=0.5, amb=0.1,
    ),
    "frostmist": dict(
        # cold, heavy (sinks a little), soft white light from all round; breaks up into wisps as it dissolves
        frames=72, res=150, noise=0, kind="smoke", time_scale=0.8, vort=1.2, alpha=0.5, beta=-0.2,
        dissolve=30, inflow_stop=4, src_r=0.3, src_z=1.0, vel_n=1.8, vel_z=0.0, turb=4, turb_size=0.25,
        dens=1.5, temp=0.5, domain=(1.2, 1.2, 1.0), dom_z=1.0, render=448,
        albedo=0.97, vdens=14.0, key=4.0, fill=1.5, amb=0.8,
    ),
    "dust": dict(
        # a half-buried ball of dust thrown out and up; heavy (alpha) so it rolls along the floor, then settles
        frames=72, res=150, noise=0, kind="smoke", time_scale=0.8, vort=1.2, alpha=0.6, beta=0.2,
        dissolve=40, inflow_stop=4, src_r=0.35, src_z=0.0, vel_n=3.5, vel_z=0.8, turb=5, turb_size=0.25,
        dens=2.0, temp=1.0, domain=(1.6, 1.6, 0.9), dom_z=0.0, render=448,
        albedo=0.85, vdens=8.0, key=5.0, fill=0.8, amb=0.35, ground=True,
    ),
}[PRESET]
if os.environ.get("SIM_SET"):  # quick experiments: SIM_SET="beta=4,turb=9"
    for kv in os.environ["SIM_SET"].split(","):
        k, v = kv.split("=")
        P[k.strip()] = float(v)
FRAMES = int(P["frames"])
RES = int(float(os.environ.get("SIM_RES", P["res"])))
if PREVIEW:
    RES = 40
FIRE = P["kind"] == "fire"

scene = bpy.context.scene
for o in list(scene.objects):
    bpy.data.objects.remove(o, do_unlink=True)
scene.frame_start = 1
scene.frame_end = FRAMES
scene.render.fps = 30

# ---- domain ----------------------------------------------------------------------------------------------
dx, dy, dz = (P.get(k, P["domain"][i]) for i, k in enumerate(("dx", "dy", "dz")))  # half sizes
bpy.ops.mesh.primitive_cube_add(size=2, location=(0, 0, P["dom_z"]))
domain = bpy.context.active_object
domain.name = "Domain"
domain.scale = (dx, dy, dz)
if P.get("ground"):
    domain.location.z = dz - 0.02  # floor of the domain sits just under z=0
bpy.ops.object.transform_apply(scale=True)
mod = domain.modifiers.new("Fluid", "FLUID")
mod.fluid_type = "DOMAIN"
ds = mod.domain_settings
ds.domain_type = "GAS"
ds.resolution_max = int(RES)
ds.cache_type = "ALL"
# Reusing a finished bake: Blender deletes a domain's cache whenever its settings change, so the domain gets a
# throwaway folder and the frames are read straight from the real one.
SUB = "noise" if (P["noise"] > 1 and not PREVIEW) else "data"
REUSE = os.environ.get("SIM_REBAKE") != "1" and len(glob.glob(os.path.join(OUT, "_cache", SUB, "*.vdb"))) >= FRAMES
ds.cache_directory = os.path.join(OUT, "_cache_unused" if REUSE else "_cache")
ds.cache_frame_start = 1
ds.cache_frame_end = FRAMES
ds.use_adaptive_domain = False
ds.time_scale = P["time_scale"]
ds.vorticity = P["vort"]
ds.alpha = P["alpha"]
ds.beta = P["beta"]
ds.use_dissolve_smoke = True
ds.use_dissolve_smoke_log = True
ds.dissolve_speed = int(P["dissolve"])
if FIRE:
    ds.burning_rate = P["burn"]
    ds.flame_smoke = P["flame_smoke"]
    ds.flame_vorticity = P["flame_vort"]
    ds.flame_max_temp = 3
    ds.flame_ignition = 1.3
NOISE = P["noise"] > 1 and not PREVIEW
ds.use_noise = NOISE
if NOISE:
    ds.noise_scale = int(P["noise"])
    ds.noise_strength = P.get("nstr", 1.0)
    ds.noise_pos_scale = 2.0
if P.get("ground"):
    # closed floor so the dust rolls along it
    ds.use_collision_border_bottom = True

# ---- source ----------------------------------------------------------------------------------------------
bpy.ops.mesh.primitive_ico_sphere_add(radius=P["src_r"], subdivisions=3, location=(0, 0, P["src_z"]))
flow = bpy.context.active_object
flow.name = "Flow"
fm = flow.modifiers.new("Fluid", "FLUID")
fm.fluid_type = "FLOW"
fs = fm.flow_settings
fs.flow_type = "BOTH" if FIRE else "SMOKE"
fs.flow_behavior = "INFLOW"
fs.flow_source = "MESH"
fs.surface_distance = 0.5
if FIRE:
    fs.fuel_amount = P["fuel"]
fs.density = P["dens"]
fs.temperature = P["temp"]
fs.use_initial_velocity = True
fs.velocity_normal = P["vel_n"]
fs.velocity_coord = (0, 0, P["vel_z"])
fs.subframes = 2
if P.get("tex"):
    # a cloud noise texture on the source: fuel comes out in streaks, which grow into separate tongues
    tex = bpy.data.textures.new("FlowNoise", "CLOUDS")
    tex.noise_scale = 0.25
    tex.noise_depth = 2
    tex.contrast = 2.2
    fs.use_texture = True
    fs.noise_texture = tex
    fs.texture_map_type = "AUTO"
    fs.texture_size = P["tex"]
    fs.texture_offset = 0.0
    fs.keyframe_insert("texture_offset", frame=1)
    fs.texture_offset = 2.0
    fs.keyframe_insert("texture_offset", frame=FRAMES)
stop = P["inflow_stop"]
if stop:
    for f, on in ((1, True), (stop, True), (stop + 1, False)):
        fs.use_inflow = on
        fs.keyframe_insert("use_inflow", frame=f)
    for f, s in ((1, 1.0), (stop, 1.5), (stop + 1, 0.01)):
        flow.scale = (s, s, s)
        flow.keyframe_insert("scale", frame=f)
flow.hide_render = True

# lift: an upward wind under the fire that stretches the flame into rising tongues
if P.get("lift"):
    bpy.ops.object.effector_add(type="WIND", location=(0, 0, -0.5), rotation=(0, 0, 0))
    wi = bpy.context.active_object
    wi.field.strength = P["lift"]
    wi.field.noise = 0.6

bpy.ops.object.effector_add(type="TURBULENCE", location=(0, 0, P["dom_z"]))
turb = bpy.context.active_object
turb.field.strength = P["turb"]
turb.field.size = P["turb_size"]
turb.field.flow = 0.5
turb.field.noise = 0.25

# ---- material ----------------------------------------------------------------------------------------------
mat = bpy.data.materials.new("Gas")
mat.use_nodes = True
nt = mat.node_tree
for n in list(nt.nodes):
    nt.nodes.remove(n)
outp = nt.nodes.new("ShaderNodeOutputMaterial")
vol = nt.nodes.new("ShaderNodeVolumePrincipled")
nt.links.new(vol.outputs[0], outp.inputs["Volume"])
SUFFIX = "_noise" if NOISE else ""
vol.inputs["Density Attribute"].default_value = "density" + SUFFIX
vol.inputs["Blackbody Intensity"].default_value = 0.0
if FIRE:
    alb = P.get("albedo", 0.05)
    vol.inputs["Density"].default_value = P.get("vdens", 1.4)
    vol.inputs["Color"].default_value = (alb, alb * 0.95, alb * 0.9, 1)
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = "flame" + SUFFIX
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    els = ramp.color_ramp.elements
    els[0].position = 0.0
    els[0].color = (0, 0, 0, 1)
    els[1].position = 1.0
    els[1].color = (1.0, 0.5, 0.12, 1)
    # linear colours (they look lighter on screen): deep red rim, red-orange, orange, yellow-orange, white-hot
    for pos, col in ((0.05, (0.2, 0.006, 0.0, 1)), (0.2, (0.7, 0.03, 0.002, 1)), (0.45, (1.0, 0.1, 0.006, 1)),
                     (0.75, (1.0, 0.22, 0.015, 1))):
        e = els.new(pos)
        e.color = col
    # thin flame below 'thr' gives no light: crisp flame edges instead of a glowing fog
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = P.get("thr", 0.0)
    mr.inputs["From Max"].default_value = P.get("fmax", 1.0)
    mr.clamp = True
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = P.get("epow", 1.5)
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = P.get("emit", 9.0)
    nt.links.new(attr.outputs["Fac"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], ramp.inputs["Fac"])
    nt.links.new(mr.outputs["Result"], pw.inputs[0])
    nt.links.new(pw.outputs[0], mul.inputs[0])
    nt.links.new(ramp.outputs["Color"], vol.inputs["Emission Color"])
    nt.links.new(mul.outputs[0], vol.inputs["Emission Strength"])
else:
    alb = P["albedo"]
    vol.inputs["Density"].default_value = P["vdens"]
    vol.inputs["Color"].default_value = (alb, alb, alb, 1)

# ---- camera & light ----------------------------------------------------------------------------------------
# the camera sees the whole domain from the side; pack_flipbook2.py crops to the gas afterwards
# transform_apply moved the domain into world space (origin at 0), so take its centre from the mesh
cz = (min(v[2] for v in domain.bound_box) + max(v[2] for v in domain.bound_box)) / 2
bpy.ops.object.camera_add(location=(0, -8, cz), rotation=(math.radians(90), 0, 0))
cam = bpy.context.active_object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2 * max(dx, dz) * 1.02
scene.camera = cam
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(20), math.radians(-10), 0))  # from above, a bit front
bpy.context.active_object.data.energy = P.get("key", 4.0)
bpy.context.active_object.data.angle = math.radians(8)
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(110), 0, math.radians(160)))
bpy.context.active_object.data.energy = P.get("fill", 0.8)
world = bpy.data.worlds.new("W")
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = (1, 1, 1, 1)
bg.inputs[1].default_value = P.get("amb", 0.0 if FIRE else 0.15)  # white ambient light greys out flame colour
scene.world = world

r = scene.render
r.engine = "CYCLES"
scene.cycles.samples = 16 if PREVIEW else 64
scene.cycles.use_denoising = True
scene.cycles.volume_bounces = 0 if FIRE else 2
scene.cycles.volume_step_rate = 0.5 if not PREVIEW else 2.0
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
except Exception as e:  # CPU fallback
    print("[gas] gpu setup failed", e)
r.resolution_x = r.resolution_y = 160 if PREVIEW else int(P["render"])
r.film_transparent = True
r.image_settings.file_format = "OPEN_EXR"
r.image_settings.color_depth = "16"
scene.view_settings.view_transform = "Standard"

# ---- bake ---------------------------------------------------------------------------------------------------
bpy.context.view_layer.objects.active = domain
domain.select_set(True)
sub = SUB
if not REUSE:
    with bpy.context.temp_override(active_object=domain, object=domain):
        bpy.ops.fluid.bake_all()
    print("[gas] baked", PRESET, "res", RES, "device", scene.cycles.device)
else:
    print("[gas] reusing the baked cache (SIM_REBAKE=1 to bake again)")

# load the baked grids back as a plain volume sequence (headless renders don't show the domain's bake)
vdbs = sorted(glob.glob(os.path.join(OUT, "_cache", sub, "*.vdb")))
print("[gas] vdb frames", len(vdbs), sub)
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
domain.hide_render = True
# switch the domain off: otherwise every frame change re-simulates instead of only reading the files
domain.modifiers["Fluid"].show_viewport = False
domain.modifiers["Fluid"].show_render = False
mn = [min(v[i] for v in domain.bound_box) for i in range(3)]
vol_obj.location = (mn[0], mn[1], mn[2])
scene.frame_set(FRAMES // 2)
vol_obj.data.grids.load()
print("[gas] grids", [g.name for g in vol_obj.data.grids])
bpy.context.view_layer.update()
wb = [vol_obj.matrix_world @ __import__("mathutils").Vector(c) for c in vol_obj.bound_box]
print("[gas] volume z", round(min(v.z for v in wb), 2), round(max(v.z for v in wb), 2), "domain z",
      round(min(v[2] for v in domain.bound_box), 2), round(max(v[2] for v in domain.bound_box), 2))
if os.environ.get("SIM_INFO"):
    sys.exit(0)

# ---- render every frame to EXR, then dump premultiplied linear RGBA as .npy for the packer --------------------
only = os.environ.get("SIM_FRAMES")  # e.g. "8,24,40": render just these (quick look tests)
for f in [int(x) for x in only.split(",")] if only else range(1, FRAMES + 1):
    scene.frame_set(f)
    exr = os.path.join(OUT, "f_%04d.exr" % f)
    r.filepath = exr
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(exr)
    img.alpha_mode = "CHANNEL_PACKED"
    img.colorspace_settings.name = "Non-Color"
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    np.save(os.path.join(OUT, "f_%04d.npy" % f), px.reshape(h, w, 4)[::-1].astype(np.float16))
    bpy.data.images.remove(img)
    os.remove(exr)
print("[gas] rendered", FRAMES, "frames ->", OUT)
