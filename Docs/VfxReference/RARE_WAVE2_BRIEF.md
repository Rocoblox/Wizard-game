# Rare tier, wave 2: helper brief (2026-12-10)

You are a helper finishing one group of Rare spells for this Roblox wizard battlegrounds game. The owner has limited
scripting experience: your final report must be in plain language.

## Read first (all of it applies)
- `CLAUDE.md` (project rules).
- `Docs/VfxReference/PHASE_E_BRIEF.md`, especially "Wave 2: the Rare tier" (Rares get MORE drama/detail than
  Uncommons; `Kit.stage` allowed on big ones; Techniques are Arcane but each looks like itself, W-038; new server
  shapes go in their own small file in `src/server/Forms/`).
- `Docs/VfxReference/PHASE_C_BRIEF.md` (look rules, quality bar, Blender/asset workflow) and `Docs/VfxReference/KIT.md`.
- `NEXT_SESSION.md` sections 1, 3b, 3c, 3d, 4.
- The vault design: `C:\Users\kenji\Desktop\OBSIDIAN VAULTS\Roblox Development Knowledge Base\Wizard Game\`
  (`Wizard DECISIONS.md` wins; `Wizard Combo Spells.md` says what each spell does). Never invent a mechanic; mark
  open numbers PLACEHOLDER.
- Finished wave-1 Rares to copy the level of finish from: `src/client/Fx/Crystal.luau`, `Eclipse.luau`,
  `Glacier.luau`, `Lava.luau`, `LeapSlam.luau`, `LaserOrb.luau`, and the shared helpers `TechniqueFx.luau`
  (Arcane techniques), `FireReactions.luau` (`FR.lasting`: a lingering body look that refreshes instead of
  stacking), `Root.luau` (`Root.apply`).

## State you inherit
An earlier helper for your group was STOPPED mid-work (usage limit). Its partial, unreviewed work is listed in your
prompt. First review what's there and fix what's broken or half-written (wave 1 found: Own tables already routing to
look modules that didn't exist = an error on every screen; server Forms not registered in `SpellService.luau`;
messages sent on channels nobody listens to). Then finish every spell: Config entry (id from
`src/server/Data/SpellBook.luau`), server behaviour, look module `src/client/Fx/<Spell>.luau`, CastPose block, Own /
Charge.luau OWN registration. Client step messages use the existing `"SpellStep"` SpellFx kind (routed in
`src/client/Fx/init.luau`).

## Look bar and lessons from reviewing wave 1 + the Uncommons
Realistic, awe-inspiring VFX like AAA reels, "the better the abilities the more cool and detailed"; no pink, not
cartoonish; spells come from hands/fists/conjured objects, no wands (W-042); only existing sound ids. And:
- Struck bodies flash the element's saturated colour (Kit.hitOverlay), never near-white; lingering effects flash a
  body at most once a second.
- No big pale translucent Ball parts as shells (read as glass bubbles).
- **Solid Neon meshes read as neon toys / lattices** (Firestorm's ribbons, Fortress's bright mortar grid). Use Neon
  as thin accents or keep big Neon meshes see-through (Transparency >= 0.6) and let particles carry the body.
- **Nothing huge and bright near the caster**: a wall or panel that rises next to the caster fills the camera (the
  showcase camera and the player camera are both close). Keep the white-hot flash beat short (~0.1 s).
- Beams must be visible on the dark showcase floor (white core, coloured rim, wide soft halo).
- Kit.stage (world dim): short (hold <= 0.2 s), never stacked for long.
- Fortress-style "steady glow" should breathe toward the element's Dark colour, not stay bright.

## Studio and shared files
- Studio "Wizard Test", studio_id 4c8a07c6-3ac8-44c1-a2c6-6a0c52e85f07 (Roblox_Studio MCP tools; load with
  ToolSearch). Rojo already serves port 34875 and syncs `src/` into Studio: edit files, never scripts in Studio.
- Four helpers work at once. Shared files (Config/Spells.luau, Config/Vfx.luau, CastPose.luau, StatusService.luau,
  Fx/ElementFx.luau, Fx/init.luau, Form Own tables, Charge.luau OWN, server/Forms/*.luau, SpellService.luau,
  Tools/VfxMeshes/asset_ids.json + README) get tiny edits: re-read right before every edit, only your lines, add your
  Config block in one go (`-- ===== Rare: <group> =====` near the end of the List), never reformat others' code.
  Keep LF line endings (wave 1 had a helper's Python edits turn files into CRLF).
- Not yours: Kit.luau, Look.luau, Common.luau, SpellBook.luau, UI files.

## Hard rules
- Edit mode only. NEVER start or stop a playtest, NEVER save the place, NEVER take desktop screenshots (only Studio
  capture tools).
- NEVER require the server `Remotes` module (or anything that requires it) from execute_luau: it leaves or replaces
  a live "Remotes" folder (that broke the game today).
- Clean up after Edit-mode tests: no stray "SpellFx" folders in Workspace, no temp objects in ServerStorage.
- Asset uploads: follow the Phase C brief's workflow; if an upload is refused, report it — do not copy or move files
  to work around it. Inserted meshes go in `ReplicatedStorage.Assets.VfxMeshes` (the main session saves).
- Don't commit to git.

## Check before reporting
- `stylua src && selene src` from the project folder: 0 errors, no new warnings (baseline 10).
- In Edit mode, require a clone of each new/changed client module with pcall; confirm Config.Spells still loads.

## Report (plain language, concise)
Per spell: what it does (server) and how it looks phase by phase, Source and pose; files changed; meshes + ids (and
whether inserted in Studio); every PLACEHOLDER and open question; anything unchecked. The main session playtests and
records every spell afterwards.
