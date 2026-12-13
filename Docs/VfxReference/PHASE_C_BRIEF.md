# Phase C brief: rolling the reel look out to every spell (2026-12-10)

The owner approved the Phase B trial (Fireball, Frost Nova, Thunder Slam: "Yes, roll it out").
Every other spell now gets the same bar. Several helpers work at once, one per element group.

## Read first
1. `Docs/VfxReference/VFX_OVERHAUL_PLAN.md`: the look rules (section 1) and no wands (section 3).
2. `Docs/VfxReference/KIT.md`: the shared look kit `src/client/Fx/Kit.luau`.
3. The three approved trial modules, which are **the quality bar and the style to copy**:
   `src/client/Fx/Fireball.luau`, `FrostNova.luau`, `ThunderSlam.luau`, and their poses in `src/client/CastPose.luau`.
   Strips of how they look: `Tools/FrameStrip/strips/{Fireball,FrostNova,ThunderSlam}_v3.jpg`, `Trial_vs_reels.jpg`.
4. The reel breakdowns in this folder (`fighter_breakdown.md`, `frost_breakdown.md`, `unity_portfolio_breakdown.md`)
   and their key-moment JPGs.
5. `src/shared/Config/Spells.luau`: each spell's Form, Source (where it comes from: RightHand, BothHands,
   RightFist, Chest, Ground, Feet) and element colours (`Spells.Elements`).

## What each spell gets
- Its look rebuilt to the look rules: white-hot core, coloured rim, dark neighbour; full size on frame one; a 2–3
  frame star flash on spawns and hits; thin sharp shapes that fade by thinning; layers handing off; physical
  leftovers (shards, rocks, gouges, scorch, frost, puddles); a short shadowless floor light; the hit overlay
  (`Kit.hitOverlay`) on struck bodies in the element colour; a ground mark before area attacks land.
- Visibly coming from its Source (no wand anywhere): energy forms in the palm / both hands / on the fist, the
  ground erupts for Ground spells, the feet for dashes. Use `Common.castPoint(char, spellId)`.
- A cast pose that sells the Source (`src/client/CastPose.luau`, its pose block + BY_SPELL entry).
- Its own charge look where it helps (`Fx/Charge.luau` calls a spell module's `charge()` if it has one: see Fireball).
- The better (rarer, stronger) the spell, the more detail and drama. Big ones may use `Kit.stage` (world dim).
- Detail built in Blender where a real object helps (crystals, rocks, water crowns, lances, chains...).

## Hard rules
- **Look only.** Never change hits, damage, timing, ranges or anything the server decides. Never change
  Config/Spells values. Never invent new mechanics or spells.
- Colours from `Spells.Elements`. No pink, nothing cartoonish. Realistic.
- Lights modest and shadowless: strong lights wash bodies out (it happened in the Lightning batch).
- Respect `Kit.budget` (about 250 particles, 6 emitters, 1 light per cast) and make sure every effect still reads
  with flipbooks off (`Kit` falls back automatically).
- Sounds: only existing ids in `src/shared/Config/Sounds.luau`.
- Remember the known traps: ForceField-material parts hide particles behind them; Highlights draw over particles;
  don't give stretched/velocity-parallel flipbooks a random Rotation.

## Files: who owns what
- **Yours:** the `Fx/<Spell>.luau` module of each of your spells (create it if the spell has none yet) and the
  element files named for your element (e.g. `Flame.luau`, `Freeze.luau`, `Earth.luau`, `Water.luau`, `Gust.luau`,
  `Shock.luau`, `Shadow.luau`, `Light.luau`), plus your own Blender scripts.
- **Shared, tiny edits only** (re-read the file right before each edit, change only your lines, never reformat
  someone else's block): `CastPose.luau`; the `Own` registration tables in `Fx/Bolt.luau`, `Slam.luau`,
  `Wall.luau`, `Beam.luau`, `Dash.luau` (OWN_NAMES) and any other generic Form file; `Config/Vfx.luau`
  (`Textures` and `Flipbooks` entries for new textures). Never change the generic drawing in those Form files:
  other spells still use it.
- **Not yours:** `Kit.luau`, `Config/Look.luau`, `Common.luau`, `ElementFx.luau`, `init.luau` (ask in your report
  for what you need; the Kit helper is improving Kit at the same time and only adds, never breaks).
- Rojo crashes if many files change in the same instant: write files one at a time, no mass rewrites.

## Blender and assets
- Mesh workflow: `Tools/VfxMeshes/README.md` (Blender CLI build → FBX → Open Cloud upload → insert in
  `ReplicatedStorage.Assets.VfxMeshes` in Edit mode, sizes ÷100). Name your script `vfxkit_c_<element>.py`.
  Record ids in `asset_ids.json` and the README (tiny edits, re-read first).
- Texture/flipbook workflow: `Tools/VfxTextures/README.md`. Add ids to `Config/Vfx.luau`.
- Upload rule (owner's words): "Do not copy or move the file to work around this."

## Studio
- Roblox Studio id `c8872d54-fade-4488-988e-3d4202ddd59d`. You may use Edit mode to insert assets and to inspect.
- **Never start or stop a playtest, never save the place, never take desktop screenshots.** Eight helpers share one
  Studio. The main session records every spell in a playtest after you finish and sends you fixes.
- Run `stylua src && selene src` at the end (baseline 0 errors, 10 warnings).

## Your report (plain language)
Per spell: what it looks like phase by phase, its source and pose, files changed, meshes/textures added (ids),
Own registrations added, anything unchecked, and any Kit additions you'd want.
