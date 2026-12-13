# Spawn Alley (hub) – Blender build → Roblox

Plan, layout and style rules: `SPAWN_ALLEY_PLAN.md` (project root).

## Blender windows

| Command | What it does |
|---|---|
| `powershell -File Tools\Blender\Start-Blender.ps1 -Port 9880` | Opens a Blender window whose MCP bridge listens on that port. Use 9880–9883; 9876/9877 belong to Normandy. |
| `python Tools/Blender/bl.py <port> <script.py> [args]` | Runs a script in that window and prints its `result`. |

## Scripts (all re-runnable)

| Script | Window | Output |
|---|---|---|
| `kit.py` | – | shared palette (`PALETTE`: Blender colour + Roblox material), helpers, dusk preview lighting, render |
| `ground.py` | 9880 | `Ground.blend`: paving, gutters, steps, spawn pad with rune circle, portal plaza, flat collision boxes |
| `buildings.py` | 9881 | `Buildings.blend`: machiya modules (`build_machiya`), kura, gate, corner, roji, backdrop roofs, pagoda |
| `props.py` | 9882 | `Props.blend`: lanterns, stone lanterns, barrels, trees, bamboo, torii, well… (`lantern_string`) |
| `shops.py` | 9883 | `Shops.blend`: Spell Shop, Wand Shop, Forge with vendor/prompt markers |
| `assemble.py` | 9880 | `SpawnAlley.blend`: the full alley for review renders + `Layout.json` + `Decor` kit |
| `export.py` | background | `blender -b <Kit>.blend --python export.py -- <Kit>` → `Assets/Export/SpawnAlley/<Kit>.fbx` + `.json` |
| `make_studio.py` | – | `out/studio_<Kit>.luau` (templates) and `out/studio_place.luau` (places the alley) |

## Rules every module follows

- 1 unit = 1 stud.
- A module is built at the origin with its front at y = 0 facing −Y. Ground is z = 0.
- One material per mesh. Material names are `PALETTE` keys, and in Roblox each becomes a MeshPart with that Roblox Material + Color.
- Empties with a `kind` property become Roblox objects:

| `kind` | Becomes |
|---|---|
| `collision` | invisible collision box (cylinder if `shape`) |
| `light` | PointLight |
| `spawn` | SpawnLocation tagged `HubSpawn` |
| `prompt` | vendor spot tagged `HubVendor` with `ShopId` |
| `prop` | that prop cloned there |
| others | invisible markers kept for later (vendor NPC spot, smoke, portal spots) |

- Axes: Roblox = (−x, z, y) of Blender, so the front faces Roblox −Z.

## Roblox look fixes (from the playtest)

- Neon brightens and saturates colours far more than the Blender preview. `studio_templates.luau` `NEON_COLOR`
  tones down `WindowGlow` and `LanternGlow`, and `NOT_NEON` turns `PaperShoji` into plain light plastic.
- The game camera only stops at visible, collidable, raycastable parts. Wall materials of buildings and shops
  (`CAMERA_BLOCK`) are made CanCollide + CanQuery so the camera does not fly into buildings.

## Light budget

Roblox gets about 24 real PointLights (25 now); every other lamp is glowing Neon only. One rule, in both
`assemble.py` and `make_studio.py` (`NEON_ONLY`): building window glows (`BLD_*_Glow*`), the forge
`ChimneyGlow` and `FurnaceInner` get no PointLight. Hook lanterns have no PointLight except
`REAL_HOOK_LANTERNS` (6), picked by `assemble.py` to fill the darkest gaps. In `Layout.json` those
instances have `"lights": false`, and `studio_place.luau` removes their PointLights. The preview renders
use the same rule, so they show what Roblox gets.

The `Decor` kit (the lantern-string ropes) is written by `assemble.py` and exported like any other kit.

## Into Roblox

1. Export each kit (see `export.py`).
2. Upload each FBX with Open Cloud (creator user 25776148) and put the model ids in `out/asset_ids.json`. `Assets/Export` must be an approved upload folder in Studio's Assistant Settings → MCP Permissions.
3. `python Tools/SpawnAlley/make_studio.py`. Ids of the first upload (9 Dec 2026) are in `out/asset_ids.json`.
   FIX_YAW is 0: the importer keeps our axes (it only scales the meshes ×18.79, which the Size from the JSON undoes).
4. In Studio (Edit mode, Wizard Test), run each `out/studio_<Kit>.luau`, then `out/studio_place.luau`, then save.
   The scripts are large (up to 52 KB). The easy way: copy each into `src/shared/_SpawnAlleyBuild/<name>.luau`
   wrapped in `return function() … end`, let Rojo sync it, `require(...)()` it from the command bar, and delete
   the folder afterwards.
   `studio_place` also places the vendors (`ReplicatedStorage.Assets.HubVendors.<Spell|Wand|Forge>`, feet on each
   shop's `_Vendor` marker, tagged `HubVendorNPC`) and the invisible boundary walls (`BOUNDS` in `assemble.py`).
5. Game code:
   - `src/server/HubService.luau`: vendor prompts and the spawn switch
   - `src/client/ShopWindow.luau`: the shared shop window
   - `src/client/HubLighting.luau`: dusk lighting inside the hub
   - `src/shared/Config/Hub.luau`: all hub numbers
