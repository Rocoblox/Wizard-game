# Epic tier waves (2026-12-10 on): helper brief

The owner approved the 20-spell Epic pilot and **all of its new behaviours** (vault `Wizard DECISIONS.md` W-048).
The remaining ~412 Epics are built in waves of about 30. Each helper builds **one whole family** (one Reaction
across the Forms, or one Technique across the Elements), so the family looks consistent.

## Read first
- `Docs/VfxReference/EPIC_PILOT_BRIEF.md` (what an Epic is, look bar, file layout): **all of it applies**, and
  through it `RARE_WAVE2_BRIEF.md` and `OWNER_FIXES_BRIEF.md`.
- Vault W-046 (fight rules), W-047 (owner's look requests), W-048 (the approved pattern).
- Study the pilot spell of your family if there is one (e.g. Steam -> `SteamOrb`, Plasma -> `PlasmaBolt`,
  Lava -> `LavaWall`, Glacier -> `GlacierSlam`; techniques: `FireMortar`, `FrostHarpoon`, `LightningClusterBomb`,
  `WaterTurret`, `ShadowRapidFire`, `EarthBulldozer`, `WindVortex`, `LightDome`, `FireLance`, `FrostCage`) and
  match its palette and quality.

## The Epic pattern (W-048)
An Epic = the Form / Technique's shape + the Reaction / Element's effects (Effect + ExtraEffects as SpellBook's
Desc lists them) + **one new behaviour** that comes from the Reaction / Element. Prefer the server options the
pilot already built before writing new ones: Bolt `Linger` (lingering zone), `Splatter`, `Explode`, `AfterBurst`,
`Reel`, `Burst.Finisher`; Beam `Chain`; Cluster `Chain`; Lob `Crater`; Rain `Seek`; Wall `Crash.Spill`; Dash
`Carry` + trail with any effect; Lance `Trail`; Vortex `Carry`; Dome `StopHeal`; Cage `Chill`; Turret `Collapse`;
Slam `RingSpeed`; `Forms/WindCarry.luau`. New behaviours you invent are still proposals: list them in your report.
All numbers PLACEHOLDER.

## Lessons from the pilot review (owner + main session)
- **Never black out the sky.** World dims: `Kit.stage({ worldOnly = true, world <= 0.25, hold <= 0.15 })`. No
  full-screen dims.
- **Readable from the showcase camera (~25 studs, slightly above).** Hooks, harpoons and thin projectiles must be
  big and bright enough to see on the dark floor.
- **Don't swamp the screen.** Impacts `Kit.impact size` about 1.0-1.4; lingering clouds see-through and no wider
  than the gameplay radius; never hide the caster.
- **Rock reads as rock**: no Neon hull over a mesh's face; glow only in thin seams.
- Every module in an `Fx/init.luau` BodyHit routing set **must export `.hit`** (EarthBulldozer crashed it).
- **Keep Studio light**: Studio's 3D view went white twice after long heavy sessions. In Edit mode test a few
  placements, clean up as you go, don't loop effects for minutes.

## Shared files
Several helpers edit `Config/Spells.luau`, `CastPose.luau`, `Fx/Charge.luau`, `Fx/init.luau`, the Form's Fx and
server files at the same time: re-read before each edit, change only your own lines, never reformat or reorder
others' blocks. Put your Config entries in one block `-- ===== Epic wave <n>: <family> =====` at the end of the List.

## Hard rules (repeat)
Edit mode only; never start/stop a playtest, never save, no desktop screenshots, never require the server
`Remotes` module from execute_luau, clean up test objects, no git commits. Checks: `stylua src && selene src`
(0 errors), require clones of your modules in Edit mode. The main session playtests, records and reviews.

## Report (short)
Per spell: id, source/pose, effects, the new behaviour (option used or new), mesh ids if any. Then files changed,
open questions (new behaviours you invented), and what's unverified.

## Wave 1-2 lessons (added 2026-12-10)
- Steam/spray/mist stays see-through (half opacity or less); never a white mass over players.
- No lattice/net/cage meshes for whirls or columns: build them from real particles that spin, plus thin soft trails.
- `SmokeSim` is a 4x4 flipbook: never use it raw on big particles (shows as striped static).
- `FireLoop` / `FireBurstHD` carry baked orange colour: tinting them violet gives pink. For tinted fire use greyscale `FireFlip` and keep flames upright (rotation within about ±12°).
- No neon arches/loops (cartoon look): arcs are soft fire/glow trails that fade at both ends.
- Avoid regular honeycomb/hex patterns on ground pools; use irregular crust plates.
- Keep each family's new behaviours varied (not the same leftover ground effect on every spell).
