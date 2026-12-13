# Startup script for an extra Blender window with its MCP bridge on its own port.
# Run with:  blender --python start_bridge.py -- <port>
#
# Why: several Blender windows can be driven at the same time (one per build job).
# Ports 9876 (thumbnail Blender) and 9877 (tank Blender) belong to the Normandy project,
# so the wizard game uses 9880 and up. The add-on's saved preferences are NOT changed.

import sys
import bpy

PORT = 9880
if "--" in sys.argv:
    try:
        PORT = int(sys.argv[sys.argv.index("--") + 1])
    except (IndexError, ValueError):
        pass


def _start_bridge():
    mod = None
    for name in ("bl_ext.user_default.mcp", "mcp"):
        try:
            mod = __import__(name, fromlist=["mcp_to_blender_server", "execute_interactive"])
            break
        except ImportError:
            continue
    if mod is None:
        print("[WizardBlender] Blender MCP add-on not found, bridge not started")
        return None
    server = mod.mcp_to_blender_server
    interactive = mod.execute_interactive
    if server.is_running():
        server.stop()
    server.start("localhost", PORT)
    if not bpy.app.timers.is_registered(interactive.run):
        bpy.app.timers.register(interactive.run, first_interval=server.TIMER_INTERVAL_ACTIVE, persistent=True)
    print("[WizardBlender] MCP bridge started on localhost:%d" % PORT)
    return None


bpy.app.timers.register(_start_bridge, first_interval=0.1)
