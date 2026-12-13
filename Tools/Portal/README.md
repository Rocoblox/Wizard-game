# Battleground portal (W-018)

Stone ring + living violet vortex on the torii platform of the Spawn Alley, just behind the torii
(hub position `(0, 99, 2.53)` Blender axes). Players walk up the lane, through the torii, into the portal.
Status 12 Dec 2026: **in the game** (Wizard Test, `Workspace.Model.SpawnAlley`), model asset 126678602145588.

| File | What |
|---|---|
| `make_textures.py` | draws `Assets/VfxTextures/Portal/` (swirl, wisps, tunnel) in code; re-runnable |
| `portal.py` | `python Tools/Blender/bl.py <port> Tools/Portal/portal.py [render]` → `Assets/Blender/Portal/Portal.blend` |
| `Assets/Blender/Portal/Renders/` | `portal_front/angle.png`, `alley_lane/plaza/close.png`, `portal_spin.gif` (3 s loop) |

`Tools/SpawnAlley/assemble.py` loads `PRP_Portal` (stone, palette materials, ~5.3k tris) and `PortalFX`
(spinning layers) from `Portal.blend` (`EXTRA_KITS`) and places both in the `LAYOUT`.

## How it spins (Blender preview = what Roblox gets)

The stone never moves. Inside it sit **round** layers that rotate around the portal axis:

| Layer | Look | Spin (deg/s, − = counter-clockwise from the front) |
|---|---|---|
| `PortalFX_Tunnel` | recessed funnel with real depth, opaque `portal_tunnel.png` | −30 |
| `PortalFX_Counter` | faint mirrored swirl turning the other way (the churn = "alive") | +40 |
| `PortalFX_Swirl` | 3 broad glowing arms, additive | −80 |
| `PortalFX_Wisps` | thin fast streaks, additive | −144 |
| `PortalFX_Core` | bright centre that breathes (size pulse) | 0 |

- Round layers turn without ever showing an edge. They are bigger than the oval opening; the excess sits
  between the ring's front and back faces, inside solid stone, so it is hidden from every angle.
- Counter-clockwise turning makes the spiral arms crawl inward: it looks like it pulls you in.
- Each object stores `spin_deg_per_s`. In Roblox a client script rotates the layers each frame (cheap: 5 parts).

## In Roblox (12 Dec 2026)

- Exported with the SpawnAlley kits (`export.py -- Portal`, kit name `Portal`), uploaded, id in
  `Tools/SpawnAlley/out/asset_ids.json`; `make_studio.py` writes `out/studio_Portal.luau`.
- Textures uploaded: swirl `107990559520347`, wisps `121804229874678`, tunnel `100040138392233`.
  The template script gives each layer a **SurfaceAppearance** (colour map + emissive mask = the texture, tint,
  glow strength; alpha see-through except the opaque tunnel). Table `PORTAL_LAYERS` in
  `Tools/SpawnAlley/studio_templates.luau`. SurfaceAppearance can only be set in Studio, not by game scripts.
- The discs' faces must point to the front (-Y in Blender): Roblox hides back faces. `portal.py` reverses them;
  `export.py` flips normals of mirrored objects (the Counter layer).
- Game code: `src/client/PortalClient.luau` (spin, core pulse, inward motes, mist, rim lightning, light pulse,
  hum + drone + crackle, violet flash on entry), `src/server/PortalService.luau` (touch the trigger → arena
  arrival shrine, per-player cooldown). Numbers and sound ids: `Config.Hub.Portal`.
- Sounds are PLACEHOLDER picks (existing library ids, owner to listen): hum 9114330786, drone 1843958655,
  crackle 9119583983, entry whoosh 9116414181.
