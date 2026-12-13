# Phase E brief: building the remaining spells (2026-12-10)

Owner (2026-12-10): "General animations look great, go ahead and keep making them according to the spell list
we have with common, uncommon, rares, etc. Do not make any Legendary or mythic ones yet. Those are going to be
made 1 by 1." So: build every spell on the approved list up to and including its tier, **never Legendary or
Mythic** (those are built one at a time with the owner).

Unlike Phase C (look only), these spells **don't exist in the game yet**: each helper builds the whole spell:
Config entry, server behaviour, look, pose. Everything below plus the Phase C brief applies.

## Read first
1. `Docs/VfxReference/PHASE_C_BRIEF.md`: look rules, the quality bar, file ownership, Blender/asset workflow,
   Studio rules. **All of it still applies** except "look only".
2. The vault design (wins over everything): `C:\Users\kenji\Desktop\OBSIDIAN VAULTS\Roblox Development Knowledge Base\Wizard Game\`
   `Wizard DECISIONS.md`, `Wizard Combo Spells.md` (what each spell does; the 4 rules and the effect table),
   `Wizard Spell List.md`, `Wizard Spell Progression.md`. Never invent a mechanic: if the notes say only "Fire + Rain",
   the spell is the Form's shape in the Element's look plus the Element's effect (Combo rule 1). Anything the notes
   leave open you mark `PLACEHOLDER` and list in your report.
3. `SPELL_PLAN.md` ("How each spell is built" and "How a combo is built") and a finished spell of the same Form as
   your template (e.g. Fireball for Bolt, FlameRing for Slam, FlameBeam for Beam, BlazeOrb for Orb, FireWall for
   Wall, ArcaneRain for Rain, FireWhip for Hook, BlazeDash for Dash): its Config entry, its server Form in
   `src/server/Forms/`, its `Fx/<Spell>.luau`, its CastPose block and its Own registrations.
4. `src/server/Data/SpellBook.luau` (generated): each spell's id, name, pieces, tier and stage. **Use the id it
   gives** for your Config key (e.g. `MeteorShower`), so the Shop, Forge and Spellbook find it.

## What each spell gets
- **Config entry** in `src/shared/Config/Spells.luau`, next to its Form's siblings, same fields as the template.
  Every number is `PLACEHOLDER` (W-015) unless the notes give it; cooldowns 5-10 s (W-029).
- **Server behaviour**: reuse the Form in `src/server/Forms/` (it reads the Config entry). A twist named in the
  notes (e.g. Downdraft flattens, Shadow Step turns you invisible, Light Barrier heals behind it) is a small,
  clearly marked option on that Form, or its own small server file if the Form can't hold it. The server decides
  hits and damage; the client only draws (rule).
- **Effects**: Burn, Slow, Soaked, Knockback, Launch, Shock, Freeze exist in `src/server/StatusService.luau` and
  `Spells.Effects`. **Blind** (Shadow) and **Heal** (Light) are new in this phase: the Shadow helper adds Blind,
  the Light helper adds Heal (Combo Spells effect table; W-034: small heals only). Shadow Cloud's existing
  darkness (`src/client/ShadowVision.luau`) is the look to reuse for Blind.
- **Look** (`Fx/<Spell>.luau`) and **pose** (CastPose), to the Phase C bar: its own animation and VFX (W-038), its
  own Source (no wands, W-042), Blender detail where a real object helps (name scripts `vfxkit_e_<group>.py`).
- Registration: the Form's Own tables (Bolt/Slam/Beam/Wall/Dash/Rain `Own`, Charge.luau `OWN`), `ElementFx`
  status look for your new effect (tiny edit; ElementFx is shared this time, re-read before each edit).

## Shared files (tiny re-read edits, only your lines)
`Config/Spells.luau`, `Config/Vfx.luau`, `CastPose.luau`, `StatusService.luau`, `Fx/ElementFx.luau`, `Fx/init.luau`
(only if a remote message must reach your module), the Own tables, Charge.luau OWN, `server/Forms/*.luau` (add an
option, never change what existing spells do), `Tools/VfxMeshes/asset_ids.json` + README.
**Not yours:** `Kit.luau`, `Look.luau`, `Common.luau`, `SpellBook.luau` (generated), the UI files (the main session is
building the in-game Spell Tree in the shop UI at the same time).

## Check your own work (Edit mode only)
- `stylua src && selene src`: 0 errors, no new warnings.
- In Edit mode, require a clone of each new module with pcall (the Rojo sync check), and confirm `Config.Spells`
  still loads.
- **Never start or stop a playtest, never save the place, never take desktop screenshots.** The main session
  playtests, records every spell and sends you fixes.

## Report (plain language)
Per spell: what it does (server) and how it looks phase by phase, Source and pose, files changed, meshes and ids,
every PLACEHOLDER and open question, anything unchecked.

## Wave 2: the Rare tier (56 spells)

Rare = **Reactions** (Element + Element, Combo Spells section 4) and **Techniques** (Form + Form, cast in Arcane,
section 5). Each is cast alone with its own signature spell, as the table says. Rares are stronger and rarer than
Uncommons, so they get **more detail and drama** (W-045 + the owner's "the better the abilities the more cool and
detailed"). `Kit.stage` (world dim) is allowed on the big ones.

- **New effects** named in the table are owned by one helper each (others reuse them once they exist):
  Long Burn / Strong Burn (Fire reactions helper: Burn variants via Config, not a new system), Pull (Lightning+Wind
  helper, for Magnet; the Techniques that pull use Hook's pull or this), Speed (Lightning+Wind helper, Aurora),
  Root (Earth/Water/Shadow helper, Sinkhole), chaining Shock (Lightning+Wind helper, Chain Shock). Soaked's planned
  reactions (next Frost hit Freezes, next Lightning hit chains) are not built unless your spell needs them: list
  them in your report.
- **Id clash:** the reaction `Freeze` (Frost + Water) shares its name with the Freeze status (`Fx/Freeze.luau`,
  `StatusService` freeze). Keep the Config key `Freeze` (SpellBook id) but give its look module another name
  (e.g. `Fx/FreezeBlock.luau`) and route it in the Form's Own table; reuse the status's freeze-on-body look.
- **New server shapes** (a turret, a follower cloud, a chain, a moving gate...) go in their own small file in
  `src/server/Forms/` with a clear header, reusing HitService and StatusService. Server decides every hit.
- **Techniques are Arcane** (Element `Arcane`): copy the look family of Arcane Bolt / Orb / Wall / Hook
  (`Fx/Arcane.luau`, `Arcane.sigil`), but each technique still looks like itself (W-038).
- 8 helpers work at once; Config/Spells.luau and CastPose get many tiny edits: re-read right before every edit,
  add your block in one go (a `-- ===== Rare: <group> =====` section near the end of the List), never reformat.
