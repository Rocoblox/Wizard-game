# Arena generator

Plan and layout: `ARENA_PLAN.md` (repo root). Decision: vault W-057.

The generator lives in `src/server/ArenaBuild/` so Rojo syncs it into Studio (`ServerScriptService.Server.ArenaBuild`).
The game never runs it by itself (`init.server.luau` doesn't require it); it only builds the map when called.

## Rebuild the arena

Studio, Edit mode, command bar:

```lua
local t = game.ServerScriptService.Server.ArenaBuild:Clone(); print(require(t.Build)()); t:Destroy()
```

It deletes `Workspace.Arena` and builds it again (same seed = same map). Cloning makes Studio use the newest code.
Save the place afterwards.

## Modules

| Module | What it makes |
|---|---|
| `Lib` | Origin (0, 40, -800; must equal `Config.Arena.Origin`), palette, part helpers. Local coords: x east, n north, y up |
| `Layout` | Island shape, level of each 6-stud cell, stairs/ramps, fight floor, walking routes (invisible, keep props off them), "keep clear" checks |
| `Ground` | Floor caps (grass/dirt patches), rock columns, stone-block cliff faces with grass lips, underside, rim spires, tufts, pebbles (no paths, no dirt patches) |
| `Plaza` | The fight floor: carved stone seal (rings, glowing grooves, mitsudomoe, six-point star, glyph band, cracks), curb, eight pillars |
| `Stairs` | 1-stud stone steps (hollow under, `Toughness` 1) with stepped cheek walls; 7 staircases, no ramps |
| `Props` | Torii (great, arrival), sacred rock, taiko, trees, bamboo, bushes, boulders, pond, bridge, zen garden, ruin wall, hokora |

Props are Models with `Breakable = true` and `Toughness` 1–3 for the Phase 2 breaking system. Ground is never breakable.

After changing the layout or moving props, play-test that every route still walks up without jumping.
