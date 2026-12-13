# Epic tier pilot (2026-12-10): helper brief

The owner chose to start the 432 Epic spells with a **pilot batch of 20**, built to the highest bar and reviewed by
the owner before the rest. You are one of 4 helpers, 5 spells each (your list is in your prompt).

## Read first
- `Docs/VfxReference/RARE_WAVE2_BRIEF.md` (reading list, look bar, lessons, shared-file rules, hard rules, checks,
  report format): **all of it applies**.
- `Docs/VfxReference/OWNER_FIXES_BRIEF.md` (the owner's latest review: what he disliked and why).
- Vault: `Wizard DECISIONS.md` (W-046 / W-047 are the newest rules), `Wizard Spell Progression.md` ("Epic:
  3-piece spells ... New behaviour **and** 2 effects"; the Epic tables) and `Wizard Combo Spells.md` §6:
  - **Reaction + Form**: the Form's shape with the Reaction's look and effects (e.g. Plasma Bolt = a Bolt made of
    Plasma: Burn + Shock).
  - **Element + Technique**: the Technique in that Element, adding the Element's effect.
  - The spell's id, pieces and one-line description are in `src/server/Data/SpellBook.luau` (generated: don't
    edit it). Use that id as the Config key.

## What an Epic must be
- **Mechanics**: start from the existing server Form / Technique (Bolt, Slam, Beam, Orb, Wall, Rain, Hook, Dash,
  Lob, Turret, Cluster, Cage, Vortex, Dome, Lance, Bulldozer (Wall advance)...) and its Config options, adding the
  two effects (Effect + ExtraEffects) and the "new behaviour" the design implies (for a Reaction + Form: the
  Reaction's own behaviour carried into the Form's shape, e.g. Chain Shock Beam chains, Storm Rain strikes from a
  cloud, Sandstorm Dash leaves a blinding sand trail). Keep it small and readable for kids. Anything the design
  doesn't spell out is **your proposal**: mark the numbers PLACEHOLDER and list every invented behaviour under
  "Open questions" in your report so the owner can approve or change it. Never change an existing spell's
  behaviour to fit yours.
- **Fight rules (W-046)** already hold for every spell through HitService / RagdollService / StatusService: never
  the caster, no hits on downed or domed bodies, sliding walls crash the instant they stop, wind spells carry with
  `Forms/WindCarry.luau`. Use those systems; don't bypass them.
- **Look: a clear step above the Rares.** More layers, more detail, bigger moments, Blender meshes where a real
  object helps (Phase C workflow; upload, insert into `ReplicatedStorage.Assets.VfxMeshes`, record the id). It must
  read as the Reaction/Element (reuse that Reaction's palette and look pieces, e.g. `Fx/Plasma.luau`,
  `Fx/FireReactions.luau`, `Fx/Root.luau`, `Fx/TechniqueFx.luau`) but look like ITSELF (W-038): its own charge,
  travel, impact and end, never just a recoloured Rare. Realistic, awe-inspiring, no pink, not cartoonish, no
  wands, nothing gun-like; effects on bodies must look realistic (owner on Lava).
- Each spell: Config entry (id from SpellBook, Tier/look fields like the Rares, PLACEHOLDER numbers), server
  behaviour (new small file in `src/server/Forms/` if a new shape is needed, registered in `SpellService.luau`),
  look module `src/client/Fx/<SpellId>.luau` routed through the Form's Own table / `"SpellStep"`, CastPose block,
  Charge.luau OWN entry, sounds from `Config/Sounds.luau` (names now hold several variants; add new variants only
  if a clip you verify loads, per the OWNER_FIXES_BRIEF sound rule).
- Add your Config entries in one block `-- ===== Epic pilot: <group> =====` near the end of the List.

## Hard rules (repeat)
Edit mode only; never start/stop a playtest, never save, no desktop screenshots, never require the server `Remotes`
module from execute_luau, clean up test objects, no git commits. The main session playtests, records and reviews.
