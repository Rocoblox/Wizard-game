# NEXT SESSION – start here

**Newest (2026-12-12, evening):** 3-Element crafting is live for the 136 built Epics (W-056: buyable 3rd Craft slot,
icons in `Config/AbilityIcons.luau`). The other 296 Epics are **paused**: the owner is doing the **map / battleground
and spawn rework** next, then Epics again (start of next week). Everything needed to resume the Epics cheaply is in
**`Docs/EPIC_BUILD_GUIDE.md`** (list in `Docs/EPIC_TODO.json`).

**Newest (2026-12-12): the Elements / crafting / Coins rework. Read `REWORK_PLAN.md` first** (status at its top;
vault decisions W-049 – W-055). The Epic waves below are STOPPED: Epics are shelved (W-051).

---


Read this first, then `CLAUDE.md`. Older history is in `HANDOFF.md` (long; its last section "VFX overhaul: Phase C"
is the most recent before this file). Design truth: the vault folder
`C:\Users\kenji\Desktop\OBSIDIAN VAULTS\Roblox Development Knowledge Base\Wizard Game\` (`Wizard DECISIONS.md` wins).

---

## 1. What the owner asked for (still the active request)

Owner, 2026-12-10, verbatim:
> "General animations look great, goahead and keep making them according to the spell list we have with common,
> uncommon rares, etc. Do not make any Legendary or mythic ones yet. those are going to be made 1 by 1 to make sure
> everything is the way i want. At the same time, i know before i said that i wanted players to figure out how to get
> certain spells, i actually think it might be good to create a clear and consise family tree to see exactly what you
> need for certain abilities."

So: (a) keep building every spell tier by tier (Common → Uncommon → Rare → Epic) at the approved Phase B/C look,
**never Legendary (tier 5) or Mythic (tier 6)**; (b) an in-game family tree showing recipes (done, see 3).

Standing owner rules (from earlier): realistic, awe-inspiring VFX like the owner's 3 Unreal/Unity reels ("the better
the abilities the more cool and detailed"); **build detail in Blender**; no wands (spells come from fists, hands or
conjured weapons, W-042); no pink, not cartoonish; only existing sound ids; use multiple helper agents; explain in
plain language; do the Studio steps yourself; don't commit game code unless asked. Upload rule (owner's words):
"Do not copy or move the file to work around this." Privacy: **never take desktop screenshots**, only Studio capture
tools. Helpers must never start/stop a playtest, save the place, or take desktop screenshots.

## 2. Decisions recorded this session (vault, committed + pushed, commit 5f7a719)

- **W-044**: recipes are shown, not hidden; players get a clear in-game spell family tree. Supersedes W-014.
- **W-045**: build order: Common, Uncommon, Rare, Epic with the Phase B/C look; Legendary/Mythic not built yet,
  made one at a time with the owner.
- **Q-W46** (open): should the 3 secret Mythic recipes stay secret in the tree? Shown for now.
- Updated: `Wizard Spell List.md`, `Wizard UNRESOLVED QUESTIONS.md` (Q-W08 note), `Wizard Spell Family Tree.md`.
- The vault has other people's uncommitted edits (Master Index, 03 - UX..., etc.): commit only your own files.

## 3. DONE this session

### Spell Tree tab (W-044) – built and seen working in Studio
- `src/client/SpellTree.luau` (new): left list (search + tier filter All/C/U/R/E/L/M, ✓ = known), right side for the
  picked spell: card (tier, recipe, unlock stage, desc, how to get it / "Missing: X" / "Coming later" for tier ≥5),
  **YOU NEED** (piece tiles, owned ticked), **BUILT FROM** (one piece fewer), **ADD ONE MORE PIECE TO MAKE**
  (all spells one piece bigger). Click any spell to jump to it.
- `src/client/ShopWindow.luau`: third tab "Spell Tree" (accent green); tabs also show when opened with **B**
  away from the shop (Pieces tab only at the shop); B toggles Book/Tree closed.
- Server: `Remotes.GetSpellTree` (RemoteFunction, `src/server/Remotes.luau`); `src/server/PlayerSpells.luau` builds
  the list from `Data/SpellBook.luau` once and returns it. Header comments in SpellBook.luau and
  `Tools/SpellData/make_spellbook.py` updated (no longer "hidden").
- Checked in a playtest: Fire Tornado and Fireball trees render correctly. Not yet checked: phone size.

### 22 Uncommon spells – built by 3 helpers, all load in Studio, NOT yet seen in play
Brief: `Docs/VfxReference/PHASE_E_BRIEF.md` (also has the "Wave 2: Rare tier" section).
- **Rain column** (template ArcaneRain, server `Forms/Rain.luau` unchanged): MeteorShower, Hailstorm,
  LightningStrikes, Downdraft (flatten = Config Knockback Up -45, Ragdoll 1.5), Rockfall, Downpour.
  Shared client helper `Fx/SkyRain.luau`. Meshes asset **88196319201199** (MeteorRock, MeteorCore, Hailstone,
  Overhang, OverhangCore, AirColumn, RainCurtain). Open: Rockfall adds Launch (Earth rule) – may read oddly.
- **Shadow row** + **Blind** effect: ShadowBolt, ShadowBurst, VoidBeam, DarkOrb, ShadowVeil, Nightfall,
  ShadowGrab, ShadowStep (new server `Step` option in `server/Forms/Dash.luau`: teleport 28 studs, invisible 1.5 s).
  Helper `Fx/Void.luau`; `client/ShadowVision.luau` rewritten (Blind darkens the screen 0.8 for 1.5 s, attribute
  `BlindUntil`). Meshes **71309316111466** (VoidShard, ShadowHand, VeilDrape, VoidRift).
  Open questions: can an invisible Shadow Step caster be hit (yes now)? Shadow Veil re-blinds every second; Blind
  doesn't stack; all 8 use the 🌑 icon.
- **Light row** + **Heal** effect: LightArrow, RadiantSlam, Sunray, StarOrb, LightBarrier (Config `Shelter`, heals
  caster 2 HP/s behind it via `Wall.shelter`), Starfall, LightTether, Blink. Helpers `Fx/Radiance.luau`, `Fx/Heal.luau`.
  Heal = `Effects.Heal { Share = 0.3, Max = 4 }`, `StatusService.heal`, HitService passes damage. Meshes
  **70477090513221** (LightBow, SunSigil, StarCorona, LightCurtain, HaloRing). Open: heal glow shows at full HP;
  Blink hiding may clash with first-person transparency.
- All numbers PLACEHOLDER. Place saved as **v123** with these meshes. Recording/review of these 22 = still to do.

## 3b. FIXED (2026-12-10, next session): the broken playtest

- **Cause:** the place had 2 old "Remotes" folders saved in ReplicatedStorage (left over from requiring
  `Remotes.luau` in Edit). Players found an old one first, so `GetSpellData` waited forever (empty hotbar, Cast did
  nothing). Not the Rare code. Deleted them; `Remotes.luau` now destroys any leftover "Remotes" folder before
  making its own. **Never require server `Remotes` from execute_luau** (in Edit it leaves a folder; in Server it
  would now replace the live one).
- Also: `stylua src` run; selene error fixed (`BomberRun.luau` uses `Vector3.new(0, 1, 0):Cross`); selene = 0 errors,
  11 warnings. No circular requires among server modules (checked with a script).
- Checked in a playtest: GetSpellData answers in 0.05 s, hotbar filled, Showcase Fireball casts, hits and burns,
  no new errors. Place saved **v128**. Section 4's list of half-done Rare work is still true.

## 3c. DONE (2026-12-10): the 22 Uncommons recorded and reviewed

- All 22 recorded in the showcase, no script errors. Strips: `Tools/FrameStrip/strips/phaseE/<Spell>.jpg` and
  `_batch1..6.jpg` (overviews); after fixes `phaseE/fix/_fix1.jpg`.
- **Fine as is:** Meteor Shower, Hailstorm, Lightning Strikes, Downdraft, Rockfall, Downpour; Light Arrow, Radiant
  Slam, Sunray, Star Orb, Light Barrier, Starfall, Light Tether, Blink; Shadow Burst, Nightfall, Shadow Grab, Shadow Step.
- **Fixed:** every Shadow hit painted bodies near-white (`Void.OVERLAY` was the pale cold rim at 85% fill) -> now
  violet (`Shadow.Primary` lerp `Secondary` 0.4); Shadow Veil re-flashed bodies every 0.25 s (stayed lit) -> once a
  second; Void Beam was hard to see -> violet glow wider (4.2) and stronger (0.45/0.75); Dark Orb's blast had a pale
  glass-looking shell -> faint violet edge. Re-recorded: all four read better.
- **Small, left for the owner's eye:** Hailstorm's hailstones are thin streaks from the showcase camera; Meteor
  Shower leaves a few dark smoke puffs hanging in the sky; Nightfall's falling columns are faint; Star Orb's 0.24 s
  white-gold sphere flash (kept, reads as a supernova).
- **Recording tip:** Studio deletes older recordings after a few new ones, so copy each recording folder out
  (e.g. to the scratchpad) right after `video_capture` stops. After ~5 recordings in one playtest the client drops
  to ~10-15 fps (the recordings, not the game: each spell alone leaves 60 fps); restart the playtest every 3 videos.

## 3d. IN PROGRESS (2026-12-10): Rare tier in two waves of 4 helpers

Owner: "Yes, start Rares". Groups (same split as the stopped helpers):
1 Fire reactions (Steam..SolarFlare) · 2 Frost reactions (CrystalShock..Prism) · 3 Lightning/Wind reactions
(Storm, Magnet, ChainShock, BlackThunder, Laser, Sandstorm, Hurricane, Smoke, Aurora) · 4 Earth/Water/Shadow/Light
reactions (Mud..Eclipse) · 5 Techniques 1-7 (Mortar..Comet) · 6 Techniques 8-14 (Fissure..LaserOrb) ·
7 Techniques 15-21 (LaserGate..Vortex) · 8 Techniques 22-28 (RollingOrb..Grapple).
**Wave 1 DONE (groups 1, 2, 4, 6 = 26 spells):** all built, all cast + hit in a playtest with no script errors,
recorded (strips `Tools/FrameStrip/strips/phaseE/rare/_rare1b.._rare6b.jpg`, plus `<Spell>.jpg`). New meshes:
VfxKitREarthWater 77096067587205, VfxKitRTech2 132739102393583, RFire/RFrost meshes now inserted. Place saved v135.
Fixes after review: Burn no longer stacks (ElementFx Burn uses `FireReactions.lasting`; Steam re-burned every s),
Fortress mortar glow shorter/dimmer (was a pale slab filling the camera + neon brick grid), Firestorm ribbons more
see-through (0.3 -> 0.6). **For the owner's eye:** Firestorm still shows its twisting-ribbon pattern (mesh shape);
Solar Flare's Blind darkens the screen like Shadow (a sun spell might want a white "dazzle" blind instead, design
call); Mud's splash is subtle; Eclipse dims the world ~1.6 s; Fortress traps anyone inside the ring.
Helper reports' open questions (all PLACEHOLDER numbers; Healing Spring can heal up to 15 HP per cast, still "small"?
W-034; Dark Flame uses Fire's cone shape; Freeze is crystals not a block per W-041) are in their sections of the
transcript — summarise to the owner.
**Wave 2 DONE (groups 3, 5, 7, 8 = 30 spells)** with `Docs/VfxReference/RARE_WAVE2_BRIEF.md`. All 30 cast in a
playtest with no script errors, recorded and reviewed (strips `_rarew2a.._rarew2h.jpg`). New: shared Pull
(`Fx/Pull.luau`, StatusService), Speed (`Aurora.status`), chaining Shock (`Forms/Chain.luau` `Chain.jump`,
`Fx/ChainShock.luau`). New mesh VfxKitRTech4 78103063310572; RTech1/RTech3 meshes inserted. Place saved v141+.
Fixes after review: Smoke was near-black and blacked out the screen -> lit charcoal/violet-grey; Laser beam was too
thin/short to see -> wider, held 0.12 s. **ALL 56 RARES BUILT.**
For the owner's eye: the short (0.15 s) world-dim beat on big impacts (Mortar, Comet, Sky Beam, Giant Drop, Black
Thunder, Sky Lift) shows as one near-black frame; Cage bars and Dome ribs are fairly bright cyan; Bomber Run's
smoke puffs are dark blobs; Turret's tower is small. Open design questions from the wave-2 reports: Magnet damage
(notes give none, 8 guessed); Smoke/Aurora do 0 damage; can a caster hidden in Smoke still be hit?; Cage traps
for 3 s; Sky Lift grabs everyone in 5 studs; Sky Beam caster can walk while steering; Laser Gate's slide doesn't
hurt by itself (W-040?); Turret can't be walked into or broken; Harpoon drags ~100 studs in 0.7 s; Soaked's "next
Lightning hit chains" is not built yet (Chain.jump is ready). SpellShowcase doesn't know the Lob/Turret Forms'
lengths. Every number PLACEHOLDER.
**Owner review round (2026-12-10, vault W-046/W-047), DONE and playtested:** own spells never hurt you (checked
all Forms); ragdolled = no damage/effects/throws (RagdollService.isProtected; burns skip ticks); 1 s no-knockdown
after standing up (Combat.Ragdoll.ImmuneAfterGetUp = 1, owner confirmed 2026-12-10); Dome blocks
everything from any side; sliding walls crash the instant they stop (Forms/Wall `life`, cooldown matches);
Cage lid + floor (server parts + drawn lid); Tractor Beam holds the victim at StopAt 6 in front; new
`Forms/WindCarry.luau` lifts/whirls ragdolled bodies (Blizzard, Sandstorm landing, Hurricane), and
`Ragdoll.steer` now drives limp bodies with a short-lived LinearVelocity (setting root velocity only moved the
torso); storm ticks skip downed bodies; Ground marks skip dummies (Ball Lightning's black was its burn standing on
a dummy). Helpers: Flash Dazzle (white-out centre, ShadowVision + Fx/Dazzle, 1.5 s), Ball Lightning dark bits
vanish with it, Lava body status rebuilt, Laser red plasma blade, Rapid Fire from alternating palms (Source
BothHands), Ink + Mud rebuilt (new meshes VfxKitRInkMud 124371607842863), Waterfall rebuilt as a solid textured
curtain (textures 140587530182142, 102070778387106), sounds: lists of variants per name + pitch jitter
(Config/Sounds.luau, ProSoundEffects clips; Tesla Coil zap gone). Strips `_rareo1.._rareo3.jpg`.
Open for the owner: (Ink: owner keeps the splash ability, 2026-12-10);
listen to the new sounds; Flash dazzle needs a 2-player test to see the screen; walls now stand only while sliding (defensive walls block for ~1.2 s).
**Epic tier: owner chose a PILOT BATCH FIRST (2026-12-10).** 20 Epics, built to the top bar, reviewed by the owner
before the other 412 (brief `Docs/VfxReference/EPIC_PILOT_BRIEF.md`). Started 4 helpers:
- Reaction bolts/orbs: PlasmaBolt, SteamOrb, GlacierSlam, ChainShockBeam, MudHook
- Reaction areas/moves: LavaWall, StormRain, SandstormDash, EclipseBolt, CrystalSlam
- Element techniques 1: FireMortar, FrostHarpoon, LightningClusterBomb, WaterTurret, ShadowRapidFire
- Element techniques 2: EarthBulldozer, WindVortex, LightDome, FireLance, FrostCage
ALL 20 BUILT (helper reports summarised in the owner message; every new behaviour is a proposal, numbers
PLACEHOLDER). Lint clean. Fixed: HitService passes `sameHit` to StatusService.apply so a knockdown hit's own
effects still land; EarthBulldozer removed from Fx/init EPIC_TECH_2 (it has no .hit). Place saved v154 (helpers'
meshes included). NOT YET REVIEWED: Studio's 3D view went pure white (even in Edit; lighting normal), so the 5
recordings (rec/e1..e5) are blank. Owner to restart Studio, then re-record the 20 (batches of 4, gap 5).
RE-RECORDED after a Studio restart (strips `_raree1.._raree5.jpg`): 18 of 20 seen working. The 3D view went
white AGAIN between the end of LightDome and the start of FireLance (white even in Edit after). Suspects: LightDome
teardown (kill / crown.destroy / Beam arcs) or FireLance charge (EpicFlameLance head). Next: after a restart, cast
each alone and screen_capture after it to find which. First look notes: GlacierSlam and FireMortar dims black out
the whole sky (too strong); FireMortar's fireball fills the screen; EarthBulldozer's rampart reads as a glowing
white block, not rock; SteamOrb's lingering cloud is huge and hides the caster; MudHook and FrostHarpoon read
small from the showcase camera.
White-screen hunt (3rd Studio): FireLance alone and LightDome alone are both fine, game graphics memory is small
(textures 80 MB). Most likely Studio's own renderer failing after long heavy sessions + video capture; restart
Studio when the view goes white. FireLance + FrostCage recorded (`_raree6.jpg`): Fire Lance good; Frost Cage
drops next to the Showcase Wizard and throws a dummy OUT instead of trapping it (target/landing to check).
ALL 20 REVIEWED. Waiting on the owner: approve/change the invented behaviours, then fix the look notes above.
OWNER APPROVED ALL 20 pilot behaviours (vault W-048, 2026-12-10). Fixes done and re-recorded (`_raref1/_raref2`):
GlacierSlam/FireMortar dims world-only 0.22 (sky no longer black); FireMortar impact size 1.9->1.25 (fireball
still fairly big); SteamOrb Linger Radius 7 / Height 8, thinner cloud (caster visible); EarthBulldozer own dark
rock rampart with thin amber seams (helper); MudHook bigger hand/rope + mud slap (still reads modest from 25
studs); FrostHarpoon bigger head/line/ice burst. FrostCage was fine: measured walls centred on the front dummy
(0,-234); my earlier read was the camera angle. Place saved v160. NEXT: plan the remaining ~412 Epics
with the owner (waves of ~30 with helpers, same brief + W-048 pattern).
**EPIC WAVES (owner: "Yes, start waves", 2026-12-10).** 412 left (206 Reaction+Form over 28 Reactions, 206
Element+Technique over 27 Techniques); list in scratchpad epic_todo.json (regenerate: SpellBook Tier 4 minus ids
already in Config.Spells). One helper per family, ~30 spells per wave, brief `Docs/VfxReference/EPIC_WAVES_BRIEF.md`.
Wave 1 started: Steam (7), Plasma (7), Firestorm (7), Lava (6). Next waves follow the design's Reaction table order
(Geyser, Dark Flame, Solar Flare, Crystal Shock / Blizzard, Glacier, Freeze, Frostbite / ...), then Techniques.
Wave 1 BUILT (27) and recorded (`_rarew1a.._rarew1g.jpg`): all cast with no errors, behaviours fire. Review fixes
sent to 2 helpers: Firestorm family lattice "basket" whirls -> real fire tornado look (FirestormKit); SteamWall /
SteamHook (+ SteamKit) far too much opaque cloud; PlasmaWall reads as a solid orange box; LavaSlam pool honeycomb
pattern. (The "black sky" in strips is the showcase's dark back wall; dims are fine.) Rojo dropped once mid-wave
(WebSocket closed) -> reconnect in the plugin and compare Source lengths. Owner open choices for wave 1: Lava family
all leave molten ground (alternatives: Bolt Splatter, Slam RingSpeed); Steam zones give Burn only (Blind via fog look).
Wave 1 fixes DONE and re-recorded (`_rarew1x/_rarew1y/_rarew1z`): Firestorm whirls are real flame tornadoes now
(FirestormKit.spinFire), Steam is see-through (SteamKit OPACITY 0.5), PlasmaWall box gone, LavaSlam pool is crust
plates (MoltenKit pool `plates = true`). WAVE 1 COMPLETE (27 + 20 pilot = 47 of 432 Epics). Saved (see version in
the last report). Rare Fx/Firestorm.luau still uses the lattice FireVortex mesh (could get the same fix).
WAVE 2 STARTED (owner yes, 2026-12-10; Lava/Steam questions still unanswered): Geyser, Dark Flame, Solar Flare,
Crystal Shock (8 each = 32).
WAVE 2 COMPLETE (Geyser, Dark Flame, Solar Flare, Crystal Shock = 32; total 79 of 432 Epics). Strips
`_rarew2a.._rarew2h` + fixes `_rarew2x/_rarew2y/_rarew2z`. Review fixes done: GeyserKit striped SmokeSim spray ->
thin jets + soft water body; DarkFlameKit red shards -> FireFlip black flame + violet edge (no pink); Solar Flare neon
arches -> SolarKit.prominence fire arcs; CrystalShockWall white cloud removed, CrystalShockHook bigger. New server
bits: AfterBurst.Follow (DarkFlameBolt), Beam AfterBurst (GeyserBeam), Forms/ShockCrystals.luau (Crystals option).
Owner questions from wave 2: every family's new behaviours need OK; Crystal Shock crystals solid or not; Hook
crystals re-shock the caught player?; SolarFlareHook flare hits the spot not the victim (alt Splatter).
Lesson for helpers: SmokeSim is a 4x4 flipbook (never use it raw); FireLoop/FireBurstHD have baked colour (use
greyscale FireFlip for tinted fire). Saved v174.
WAVE 3 STARTED (owner yes, 2026-12-10): Blizzard 7, Glacier 7 (GlacierSlam = pilot), Freeze 7, Frostbite 8 = 29.
WAVE 3 COMPLETE (Blizzard 7, Glacier 7, Freeze 7, Frostbite 8 = 29; total 108 of 432 Epics). Strips
`_rarew3a.._rarew3h` + fixes `_rarew3x/_rarew3y`. Fixes done: BlizzardSlam white mass (BlizzardKit gusts lighter);
Frostbite mist made readable (lit navy, ice-blue edge band, ground frost); GlacierSlam (pilot) uses GlacierKit spikes
(still a bit brighter cyan than the family). Freeze follows W-041: NO ice block, the body look is Fx/Freeze.luau
crystals (Freeze.shatter added). New server bits: Forms/Whiteout, Bolt Suck, Beam Drift (Blizzard);
Forms/GlacierSpikes (Beam/Dash Spikes); Forms/IceDrag (FreezeHook); Forms/FrostbiteMist (Mist shapes, Ramp,
Reel.Bite). Owner questions: all new behaviours; Strong Slow draws mud legs even for snow (shared ElementFx);
Orb Suck strength. Saved v182.
WAVE 4 STARTED (owner yes, 2026-12-10): Prism 8, Storm 7, Magnet 7, Chain Shock 6 = 28. Later: Black Thunder, Laser (W-047 red plasma look!), Sandstorm, Hurricane, Smoke, Aurora, Mud (W-047 new mud look), Sinkhole...
If this session stops: check each spell (Config entry with that SpellBook id, Fx/<id>.luau, CastPose) and restart
unfinished groups with the brief. Then playtest, record, review, and show the owner before planning the rest.
Recording tips: restart the playtest every 3 videos; copy each recording out at once; if pts.json is shorter than
the frames, rebuild it evenly (scratchpad `strip.sh` did this); a blank white capture = Studio window minimized.

## 4. HALF-DONE right now (the playtest hang is fixed, see 3b)

**The 56 Rare spells were started by 8 helpers and all 8 were STOPPED mid-work** (usage limit). Their work is
partial and unreviewed. State found at the end:
- `Config/Spells.luau` has entries for: Steam Plasma Firestorm Lava Geyser DarkFlame SolarFlare CrystalShock
  Blizzard Glacier Freeze Frostbite Prism Mud Sinkhole Crystal Ink HealingSpring Eclipse Fissure BounceBomb Fortress
  LeapSlam Crush Ram LaserOrb. **Missing entries**: Storm Magnet ChainShock BlackThunder Laser Sandstorm Hurricane
  Smoke Aurora Mortar RapidFire ClusterBomb Turret Volley Harpoon Comet LaserGate SkyBeam TractorBeam Lance Dome
  GiantDrop Vortex RollingOrb Cage Pin Bulldozer SkyLift BomberRun Grapple (some have server Forms already).
- **No Rare client look modules exist yet** (`src/client/Fx/<Rare>.luau` none; `Fx/Freeze.luau` is the OLD
  freeze-status look, not the reaction).
- New server files (all partial, unreviewed) in `src/server/Forms/`: Aura, BomberRun, BounceBomb, Cage, Chain, Cluster,
  Comet, Crush, Dome, Fissure, Fortress, GiantDrop, Grapple, IceField, Lance, Laser, LaserGate, LaserOrb, LeapSlam,
  Lob, Magnet, Mark, Pin, Pool, RareHit, Screen, Shot, SkyBeam, SkyLift, Storm, Swirl, TechniqueKit, TractorBeam,
  Turret, Vortex. `SpellService.luau` already requires many of them. Also touched by Rare helpers: `Remotes.luau`
  (new `SteerAim` event), `DeflectService.luau`, `HitService.luau`, `StatusService.luau`, `Forms/Bolt|Slam|Wall|
  Dash|Cloud|Flash|Pillar.luau`, `client/SpellInput.luau` (busyTime), `CastPose.luau`, `Fx/init.luau`,
  `Fx/Earth.luau` and Own tables. A helper's last note said "change Pool.luau to send via SpellStep" (a remote that
  does not exist) – check.
- Blender scripts started: `Tools/VfxMeshes/vfxkit_r_{fire,frost,earthwater,tech1,tech3,tech4}.py`, Studio add scripts
  `studio_add_r_{fire,frost,tech1,tech3}.luau`; one upload id seen: **92386229588304** (tech3). Check
  `asset_ids.json`/README for half entries; meshes may or may not be inserted in Studio (unsaved).
- **Playtest is broken:** in the last two playtests the server never finished starting (hotbar empty, Showcase
  "Cast" does nothing even for Fireball, `GetSpellData` InvokeServer timed out, no errors in the log). Every server
  module requires fine on its own in the Server datamodel, so suspect an infinite yield / blocking loop at start
  (look at what `SpellService.start`, `PlayerSpells.start`, the new Forms and `DeflectService` do at require/start
  time; `init.server.luau` runs Remotes → CharacterService → PlayerSpells → SpellService → SpellLab → WandGallery →
  SpellShowcase → HubService). Before the Rare helpers started, playtests worked.
- Lint: `selene src` = **1 error** (`server/Forms/BomberRun.luau:31` `Vector3.yAxis:Cross` – selene std-lib false
  positive or rewrite as `Vector3.new(0,1,0):Cross(dir)`), 11 warnings (baseline 10). `stylua --check src` fails
  (run `stylua src`).

**Recommended fix path:** (1) run `stylua src`, fix the selene error; (2) find the server start hang (temporarily
comment Rare Forms out of SpellService's table if needed); (3) confirm a playtest casts Fireball; (4) then either
finish the Rares group by group (helpers, one wave at a time, with the brief) or roll the half-done Rare code back
out of shared files. Nothing is in git (see 7), so there is no "git revert".

## 5. Next steps after the fix

1. ~~Record and review the 22 Uncommons~~ done (see 3c); owner to look at the strips and the 4 small notes.
2. Finish the Rare tier (56): Reactions 1-28, Techniques 1-28 (vault `Wizard Combo Spells.md` §4-5). Effect owners in
   the brief: Long/Strong Burn (Fire), Pull + Speed + chaining Shock (Lightning+Wind), Root (Earth/Water/Shadow).
   `Freeze` reaction id clashes with the Freeze status: look module must have another name (e.g. FreezeBlock).
   Techniques are Arcane-element.
3. Then the Epic tier: **448** auto-named 3-piece spells (Reaction + Form, Element + Technique). Too many for one
   custom look each in one go: **ask the owner how to approach Epics before starting** (e.g. built from the Rare's
   look + the Form's shape, with hand-made ones for the most-used).
4. Update `HANDOFF.md` and `SPELL_PLAN.md` (SPELL_PLAN rows: 2j+ done, Rare in progress), save the place.
5. Other open items: Fire Whip ~15 emitters (over the 6 guide); phones/low graphics unchecked; "Wands" button still
   in the test bar; IceShell mesh not wired into Freeze; Wand Shop → cosmetics shop (W-043); LookLighting wiring;
   rbxassetid 203785492 "Asset type does not match" warning (pre-existing).

## 6. How-to (Studio, Rojo, recording)

- Studio "Wizard Test": studio_id **c8872d54-fade-4488-988e-3d4202ddd59d**, Team Create, placeId 133124718427358.
  Last save **v123**.
- **Rojo**: port 34875, `default.project.json`. Was run as a background auto-restart loop
  (`while true; do rojo serve default.project.json ...; sleep 1; done`) – a new chat must start it again.
  It crashes when many files change at once (NotFound); after a restart the Studio plugin must reconnect:
  `list_plugin_guis` → `edit_user_RojoManagedPlugin.rbxm_Rojo 7.7.1`, `user_mouse_input` with that plugin_gui_id:
  click Okay (168,235), wait 1.5 s, click Connect (153,179). (capture_plugin_gui may say "minimized"; clicks still work.)
  If capture shows plain white, Studio's window is minimized – ask the owner to restore it.
- **Sync check**: compare byte sizes of `src/client/Fx/*.luau` with `#m.Source` in Studio (Fx folder under
  StarterPlayer.StarterPlayerScripts) and `pcall(require, clone)` each in Edit mode.
- **Recording** (Client datamodel, after start_stop_play): set `game.Lighting.ClockTime = 14` (scene was night),
  camera hold `_G.cf = CFrame.lookAt(Vector3.new(-16,60,-212), Vector3.new(0,55,-233))` via a RenderStepped
  connection, preload `Config.Vfx.Textures`, define `_G.batch(list)` (Reset → Go "Showcase" → wait 2.2 → note time →
  Cast → wait 3.6, returns "Name=t,..."); Showcase remote = `game.ReplicatedStorage:FindFirstChild("Showcase",true)`.
  `video_capture` stops at **30 s**: max 4 casts per video.
- Strips: `sh Tools/FrameStrip/cut_many.sh <rec dir> "<Name=t,...>" <out>` (must run first: extracts frames), then
  `python Tools/FrameStrip/element_sheet.py <rec dir> "<list>" <out.jpg> --title ... --times 0.2,0.5,0.8,1.1,1.4,1.8,2.3,3.0
  --tile 200 --crop 0.05,0.05,0.95,0.9`. Recordings live in `C:/Users/kenji/AppData/Local/Roblox/tmp-capture-storage/mcp/<GUID>`.
  Phase E strips go in `Tools/FrameStrip/strips/phaseE/` (current files there are from the broken recordings: redo).
- Lint: `stylua src && selene src` (baseline 0 errors, 10 warnings).
- `execute_luau` has its own module cache: requiring a client module there gives a separate copy (call `.start()`
  on the copy, e.g. SpellData + ShopWindow, to test UI).

## 7. Git

- Game repo `WIZARD GAME FOLDER`: branch `main` has **no commits at all**; everything is untracked. Commit only when
  the owner asks.
- Vault repo: commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`; push and verify.
