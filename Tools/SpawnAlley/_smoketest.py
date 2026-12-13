import importlib, os, sys
import kit
importlib.reload(kit)
import bpy

kit.reset_scene()
c = kit.collection("Test")
kit.use_collection(c)
kit.box("Ground", (20, 20, 0.2), (0, 0, -0.1), "StonePave")
kit.box("Wall", (8, 1, 10), (0, 2, 5), "Plaster")
kit.box("Post", (0.6, 0.6, 10), (-4, 1.4, 5), "WoodDark")
kit.sphere("Lantern", 0.8, (2, -1, 6), "LanternRed", scale=(1, 1, 1.3))
kit.marker("LanternLight", (2, -1, 6), "light", color="#FFB24A", preview_power=80)
kit.setup_dusk()
kit.lamps_from_markers()
p = kit.render(os.path.join(kit.RENDER_DIR, "_smoketest.png"), (6, -14, 5), (0, 1, 4), res=(800, 450), samples=16)
result = {"render": p, "tris": kit.tri_count()}
