# Spawn Alley – plan and style guide (hub, W-016 / W-017 / W-018)

> **Status (9 Dec 2026):** built and in Wizard Test (`Workspace.SpawnAlley`, place version 24). See HANDOFF.md "Spawn Alley hub".

Owner brief (2026-12-09):
- A fantasy back alley styled as a **Japanese village** at dusk, built in Blender and brought into Studio.
- Players spawn here and buy things here. Three working shops:
  - **Spell Shop**
  - **Wand Shop**
  - **Blacksmith/Forge**, which merges spells
- Each shop is a front only, with a **vendor at the door** who opens one shared UI.
- Portals to the battleground come later; their spot is reserved.
- It must look professional, with clean colours and everything fitting.
- References: `MAP REFERENCES/SPAWN AREA/`.
  - Moody alley with lantern strings, shop windows and planters.
  - Stone lane at evening.
  - Sunny alley with signs and balconies.

Research behind the numbers: Edo machiya anatomy, street props, a dusk palette and hub layout. The sources are listed in the research report from the build session (summarised here). Values marked *(own)* are Claude's judgement.

## 1. Scale rules

- 1 Blender unit = 1 stud. R15 avatar ≈ 5 studs. Ground (lane paving top) is z = 0.
- Facade masses use roughly true scale (0.3 m/stud). Touch points use **character scale**:

| Touch point | Studs |
|---|---|
| Door opening | 8 high × 5 wide |
| Shop opening | 10–12 wide × 8 high |
| Counter top | 3.2 |
| Step rise / tread | 0.5 / 1.25 (Roblox walks up these) |
| Noren bottom edge | 6 |
| Window sill (ground floor) | 3.2 |
| Railing | 3.4 |
| Bench seat | 2 |

## 2. Layout (top view, Blender axes: +Y = north, toward the portal)

```
 y=108 ┌──────────── backdrop: temple wall + gate, pagoda silhouette behind ─────────────┐
       │                       PORTAL PLAZA  x -18..18, y 75..103, z = +2                │
 y=95  │                  [ big vermilion torii on a stone platform ]                   │
       │   (reserved spots for portals; no portal built yet)                            │
 y=75  └──────┐            steps y 70..75 (4 × 0.5 rise)               ┌──────────────┘
              │ LANE x -8..8 (16 between facades: 13 paving + 1.5 gutter│
              │ each side), y 32..70, lantern strings across at z 13   │
              │                                  [FORGE] east side,    │
              │                                  facade x=8, y 50..68, │
              │                                  kanban hangs into lane│
 y=32  ┌──────┘                                                        └──────────────┐
       │  SPAWN SQUARE x -18..18, y 0..32                                                │
       │ [SPELL SHOP] west facade x=-18,          [WAND SHOP] east facade x=18,          │
       │  y 8..26, faces +X        ( spawn pad )   y 8..26, faces -X                     │
       │                            centre (0,10), octagon r 5, 2 steps (z 1.0)          │
 y=0   └──── backdrop: two machiya with a closed wooden gate (dead end) ────────────────┘
```

- Walk from spawn to the torii is about 85 studs (≈ 5.5 s).
- From the spawn pad, facing north, you can see:
  - the Spell Shop (left)
  - the Wand Shop (right)
  - the Forge's sign and furnace glow (lane, right)
  - the torii at the end
- Every target gets its own colour accent:

| Target | Colour |
|---|---|
| Spell | cyan `#57C7FF` |
| Wand | jade `#8FE3B0` |
| Forge | orange `#FF7A2A` |
| Torii | vermilion with a violet-blue portal later |
| Lane | amber lanterns |

- Keep a **12-stud clear walkway** through the middle. Props sit ≥ 1 stud from the walkway inside the facade line.
- Keep an **apron** (12 wide × 8 deep) free in front of each shop counter.
- Lane width *(own)*: the owner suggested ~10. 13 studs of paving plus gutters gives room for 20 players and the third-person camera, and still reads as an alley because of the overhangs and props.
- Closed on all sides with buildings. Corner buildings overlap so there are no see-through gaps. Invisible walls go in Studio.

## 3. Building style (all builders use these exact numbers)

| Item | Value |
|---|---|
| Module frontage widths | 12, 15, 18, 24 (ken-like rhythm) |
| Depth (shell) | 14 (back and sides plain, never seen up close) |
| Stone plinth | 0.8 high, sticks out 0.3 in front of the wall |
| Ground floor | wall from z 0.8; **hisashi** (pent roof) underside at the facade z = 11.0, projects 2.5, 18–20° slope, small tile roof with ridge cap |
| 2nd floor | plaster wall with dark timber frame; mushiko-mado or lattice windows; wall top z = 18.5 |
| 3rd floor (some) | + 7 → wall top 25.5 |
| Main roof | kawara tiles, ridge parallel to the street (hira-iri), pitch 24°, eave overhang 3 in front and back, 1.5 at the gables. Round sleeve tiles as real ridged geometry; ridge cap with onigawara end tiles. Facade corners show dark timber posts (0.7 square). |
| Ground floor front (pick per variant) | koshi lattice (bengara red-brown), sliding doors, shuttered amado (dark), open shop front with counter |
| Inuyarai bamboo skirts | 2 high, curving out 1.2 (only on residential fronts, never in a shop apron) |
| Walls | ≥ 1 stud thick (third-person camera) |

## 4. Materials

- Only `kit.PALETTE` names may be used; one material per mesh.
- At the end of each module, everything is merged per material.
- In Roblox each material becomes a MeshPart: Roblox Material + Color from PALETTE.

## 5. Budgets (mobile first)

| Item | Budget |
|---|---|
| Normal building module | ≤ 6,000 triangles |
| Hero shop | ≤ 14,000 triangles |
| Prop | ≤ 600 triangles (lantern ≤ 200) |
| Whole hub | ≤ ~250k triangles |

- Repeated props are uploaded once and cloned in Studio from marker positions, not baked into the big meshes.
- Real PointLights: ≤ ~24. Most lanterns are Neon only.

## 6. Files

| Path | What |
|---|---|
| `Tools/Blender/` | `Start-Blender.ps1 -Port N` (extra Blender windows, ports 9880+), `bl.py <port> <script>` (run a script in that window) |
| `Tools/SpawnAlley/kit.py` | shared palette, helpers, preview lighting/render |
| `Tools/SpawnAlley/buildings.py` | machiya kit (port 9881) |
| `Tools/SpawnAlley/props.py` | props: lanterns, stone lanterns, barrels, plants, torii (port 9882) |
| `Tools/SpawnAlley/shops.py` | Spell Shop, Wand Shop, Forge (port 9883) |
| `Tools/SpawnAlley/ground.py` + `assemble.py` | paving, steps, spawn pad, full layout (port 9880) |
| `Assets/Blender/SpawnAlley/*.blend` | one .blend per script + `SpawnAlley.blend` (assembled) |
| `Assets/Blender/SpawnAlley/Renders/` | review renders |
| `Assets/Export/SpawnAlley/` | FBX + layout JSON for Studio |
