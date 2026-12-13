# HANDOFF – Wizard Game

**Latest state (2026-12-10): read `NEXT_SESSION.md` first** (Spell Tree, 22 new Uncommons, half-done Rares, broken playtest).

Read `CLAUDE.md` first. The design lives in Obsidian (`Wizard Game/` in the knowledge base vault).

## Status (2026-12-09): Milestone 1 – first playable version

The three starter spells and Block work in the **Spell Lab** in the Wizard Test place (placeId 133124718427358).
They have been tested in Studio and reviewed from recorded frames (`Screenshots/milestone1_spells_v1.jpg`).

| Spell | Key | What works |
|---|---|---|
| Arcane Bolt | 1 | Glowing projectile with a trail, a flash at the wand, an impact burst and ring. The server flies the bolt and checks hits. 12 damage and a small shove |
| Wind Gust | 2 | Air pulled into the hands, then rings, spiralling streaks, dust and leaves. Cone hit check. 5 damage, ragdoll and a big push |
| Force Slam | 3 | Hop with a charge glow, then a flash, a ground ring, a force dome, a pillar of light and flying rocks. Hits everyone in the radius: 15 damage, launched up and ragdolled |
| Block | F | Curved glowing shield in front for 1.5 s. Stops spells from the front (tested: 0 damage while blocking, 12 damage without) |

Also working:
- Ragdoll on R15, with a get-up after the spell's time and 1 s ragdoll immunity afterwards
- Death ragdoll; falling below Y −60 kills
- Placeholder wand built from parts
- Casting poses drawn on every client
- Damage numbers for the attacker
- Spell hotbar with cooldowns (buttons are tappable on phones)
- Your own casts are drawn straight away on your own screen

## v2 restyle (2026-12-09, owner review → W-026…W-029)

- New look (`Screenshots/spells_v2_restyle.jpg`): electric blue and white instead of purple and pink.
  - Hot cores, streak sparks, lightning arcs and dark smoke; no cartoon stars or big soft balls.
  - Slam cracks the ground and throws real ground chunks.
  - Gust has thin wind ribbons, dust and grit; the leaves are gone.
- Arcane Bolt is bigger (hit radius 2) and **knocks the target down** (ragdoll 1.3 s).
- **Knocked-down shield**: while ragdolled, a body sits in a bubble.
  - The server ignores every hit on it (`HitService`, "shielded").
  - The bubble pops the moment it stands up, with no extra immunity after (`Fx/DownShield.luau`).
- Cooldowns: Bolt 5 s, Gust 7 s, Slam 10 s. Block stays 8 s.

## Knockdown time + wind Block (2026-12-09, W-030, W-031)

- A knockdown keeps you **on the ground** for the spell's `Ragdoll` seconds, counted from landing (`RagdollService.waitForLanding`; flight is capped by `MaxAirTime`). Bolt 1.25 s, Gust 1.5 s, Slam 2 s on the ground.
- **Block is a timed deflect (W-032).** Pressing F throws a crescent wave of wind forward. It flies for `Duration` = 0.75 s at `WaveSpeed` 24 (`Fx/Block.luau`).
  - The server (`DeflectService`) checks each bolt against enemy waves every frame. Gust and Slam from the front are also deflected while the wave is out (`BlockUntil`, HitService).
  - A deflect gives a spark spray, wind ribbons back at the attacker, the bolt ricocheting away, a "DEFLECTED!" pop and the Deflect and BlockHit sounds.
  - It does not hold. Pressing too late does nothing (tested: 12 damage and a knockdown).
  - Studio's screenshot and video tools don't draw BillboardGuis, so the pop and the damage numbers only show in real play.

## Spawn Alley hub (2026-12-09, W-016 / W-017 / W-018)

A Japanese-village back alley at dusk, `Workspace.SpawnAlley` at (0, 0, 300) in Wizard Test (saved, place version 24).
Built in Blender (`Tools/SpawnAlley/`, see its README and `SPAWN_ALLEY_PLAN.md`), uploaded as 5 model kits.
- **Layout:** spawn square (rune spawn pad, Spell Shop west, Wand Shop east) → 16-wide lane (Spell Forge) → steps →
  torii plaza (3 reserved portal spots, `portal_reserved` markers). Streets are 16–36 studs wide.
- **Shops:** each has a vendor character behind the counter (AI-generated R15, `ReplicatedStorage.Assets.HubVendors`,
  idle animation) and three E prompts along the counter. All open the same placeholder `ShopWindow` ("opens here soon").
- **Spawn:** players spawn on the pad while `Config.Hub.SpawnInHub` is true (PLACEHOLDER, owner to confirm).
- **Look:** `HubLighting` sets dusk on your own screen while you are inside `Config.Hub.Bounds`.
  25 real PointLights; window and lantern glows are Neon with colours toned down for Roblox.
- **Bounds:** 12 invisible walls on the facade lines. Building walls are solid so the camera stops at them.
- **Rebuilding:** never edit `Workspace.SpawnAlley` by hand. Change the Blender scripts, re-run assemble/export/upload,
  then the Studio scripts (README "Into Roblox"); the place is rebuilt from scratch each time.
- **Not done yet:** the shop contents, the portals, vendor voice/dialogue. Owner to confirm the Japanese theme and the
  vendor-at-the-door idea as W-decisions.
- Spares: two other Spell vendor candidates in `ServerStorage.HubVendorSpares`.

## Battleground portal + Wand Shop becomes a house (2026-12-12, W-018 / W-058)

- **Portal** on the torii plaza (`Tools/Portal`, README there): stone ring with a living violet vortex. Five round
  layers spin at their own speeds (client only), motes drift in, mist at the foot, lightning crackles on the rim,
  the light pulses, it hums. **Walking in sends you to the arena arrival shrine** (`PortalService`).
- **Wand Shop → ordinary townhouse** `BLD_Town_18` (W-058): no vendor or prompt. Hub has 2 vendors (Spell, Forge).
  Where the cosmetics shop goes is Q-W47.
- Decor clearance fixed (props no longer inside walls or bamboo skirts; `Tools/SpawnAlley/audit_overlaps.py`,
  `solve_clearance.py`); unlit paper windows got a darker paper + lattice so they read as windows.
- The alley is rebuilt where the owner keeps it: `Workspace.Model.SpawnAlley` (`studio_place` keeps the parent).

## Spell Shop, Forge, Spellbook, Showcase + Flame Burst (2026-12-09, SPELL_PLAN.md batch 0 + 1a)

Step-by-step plan for all spells: `SPELL_PLAN.md`. Saved as place version 26. Waiting for owner review.
- **Spell Shop** (cyan vendor, E): buy the 16 pieces; each piece also teaches its Common spell. Tab **Spellbook**.
- **Spellbook** (also key **B** anywhere): known spells by tier; click a spell, then slot 1-4. Block stays on F.
- **Forge** (orange vendor, E): click 2-3 owned pieces onto the anvil, press Forge → hidden recipe revealed
  (tier card, "NEW!", equip buttons) or a fizzle (nothing used up). Recipes only live on the server (W-014).
- **Test mode** (`Config.Shop.TestMode`): everything free, "Give me every piece" button, 3rd Forge slot open.
- **Not saved** between sessions yet (Q-W11). Currency "Coins" and all prices are PLACEHOLDER (Q-W06).
- Spell data: `src/server/Data/SpellBook.luau` (587 spells) and `src/shared/Pieces.luau` are **generated** by
  `python Tools/SpellData/make_spellbook.py` from `Design/spell_family_tree.html`. Don't edit them by hand.
  The list has "Laser Orb" twice (Beam + Orb, and Light + Lightning + Orb); the second has id `LaserOrbEpic`
  until the owner renames one.
- A spell can be equipped once it has an entry in `Config/Spells.luau`; other discovered spells show "Coming soon".
- **Spell Showcase** (test places only): dark stage at (0, 50, -240). TEST buttons top-left teleport Hub /
  Spell Lab / Showcase. Panel: pick a spell, Cast / Loop / Reset dummies, cameras Free/Side/Front/Behind/Top/Close.
  The wizard casts through the real `SpellService` path. Kept > 130 studs from the lab's Bolt Dummy (it shoots players).
- **Flame Burst** (Fire alone, batch 1a sample): Form `Stream` (`server/Forms/Stream.luau`, `client/Fx/Flame.luau`,
  pose `Stream` in `CastPose`). 0.22 s wind-up, 0.7 s fire cone (20 studs, 40°), 4 hits × 3 dmg, small shove,
  no knockdown, no Burn (Burn is only added in mixes). Cooldown 6 s. Sound: Pro Sound Effects "Comet Pass By
  Intense Fiery Whoosh" (placeholder). Screens: `Screenshots/flame_burst_v1_*.jpg`.
- Hotbar now has 4 attack slots (empty slots show the key) and rebuilds when the loadout changes.

## VFX detail pass + ground cracks (2026-12-09, owner: reference VFX pack + "ground looks cracked 3-5 s")
- The owner imported a toolbox VFX pack into Wizard Test (Workspace: "vfx pack", "Big", "Anime", "Beams", "Auras",
  "Heads", "Particle Storage", "Part"). **Reference only, never use its assets.** What we took from it is the style:
  many thin layers, a dark unlit twin for every glowing layer, spiky flashes that pop and vanish, hard-edged rings,
  shards, specks, flipbook smoke/fire, rock debris, ground cracks.
- Our own textures: `Tools/VfxTextures/make_textures.py` draws them (numpy/PIL) into `Assets/VfxTextures/`; they
  were uploaded through Studio MCP `upload_image` (serve the folder with `python -m http.server`); ids live in
  `Config/Vfx.luau` and are merged into `Common.Tex` (CrackA/B + Glow, Scorch, RingSharp, Crescent, Shard,
  Starburst, Spark4, Swoosh, Specs, SmokeFlip, FireFlip, Rocks). Changing a texture = regenerate, re-upload, new id.
- New `Common` helpers: `starFlash`, `sharpRing`, `specks`, `shards`, `flipSmoke`, `rocks`.
- New `Fx/Ground.luau` (visual only; CanCollide/CanQuery/CanTouch off, client only): `crack` (decal, optional
  hot glow on a SurfaceGui that cools), `scorch`, `rubble` (slabs of the floor's own material pushed up, sink
  back), `pebbles`, and `impact` (all in one). Times in `Config.Vfx.Ground` (MarkTime 4 s, FadeTime 0.8 s).
- Force Slam: spiky flash, sharp rings, shards, specks, glowing cracks + slabs + grit, rock debris, flipbook dust.
  Its thrown chunks no longer collide (they fade in the air). Arcane Bolt: extra layers; hitting the floor leaves
  a small cracked, scorched dent. Wind Gust: swooshes, crescent wave fronts, specks. Block deflect: star flash,
  sharp ring, shards, glints. Flame Burst: flipbook flame tongues, soot flecks, scorch marks along the cone.
- Showcase viewing spot moved to caster + (21, 3.5, 4): the old spot was inside Force Slam's 18-stud radius,
  so the watching player got flung back to the hub.

## Charge-up, cancel on hit, full-body cast animations (2026-12-09, W-037)

- **Every attack spell charges first** (`WindUp` in `Config/Spells.luau`, now on all 13 attack spells, PLACEHOLDER,
  Q-W35). The spell grows at the wand tip from a speck to full size (white core, two tightening rings, energy
  pulled in, element detail: embers, frost, sparks, droplets, pebbles, air), heavy spells also gather a ring on the
  ground; at the release a 2-frame flash and a ring snap out of the wand (`client/Fx/Charge.luau`).
- **A hit during the charge cancels the cast** (`server/CastCharge.luau`, called from `HitService.hit`): nothing is
  released, every screen shows the charge fizzling (core collapses, sparks drop, smoke), the body drops the pose,
  and the spell is ready again after `Spells.Charge.InterruptCooldown` (2 s, PLACEHOLDER). Blocked hits and hits on
  a knocked-down wizard don't cancel. Block has no charge.
- **Cast animations rebuilt** (`client/CastPose.luau`): whole body (legs, hips, crouch, lunge, neck, wrist), each spell
  its own: charge (anticipation) → release (fast snap, swing lands exactly when the spell leaves the wand) → recover.
- Messages: `CastCharge` (start), `CastCancel` (everyone), `MyCastCancelled` (the caster: short cooldown).
- Test: Showcase remote `"Interrupt", spellId` casts and hits the wizard halfway through the charge.
- Frame-by-frame strips of every spell: `Tools/FrameStrip/strips/` (tool: `Tools/FrameStrip/README.md`).
- **Owner to review**: the strips, the charge times (they make spells slower than before, Bolt now 0.3 s), and the
  2 s cooldown after a cancel. Poses are hand-made keyframes (KB YorusDevs: mocap later would look better).
- Rojo had stopped (port 34875); restarted and reconnected in Studio.

## Wand Shop, hit reactions, VFX mesh kit (2026-12-09)
- **Wand Shop** (ShopWindow, tab "Wand"): every wand from Config.Wands with a 3D preview (ViewportFrame of the
  Blender model), a turning big preview, tier, element, story and an Equip button. All free for now
  (`Config.Shop.WandsFree`, owner 2026-12-09). Server action `EquipWand` (PlayerSpells) → `WandService.equip`
  (sets the player's `WandId`, kept for respawns this session; not saved between sessions, Q-W11).
- **Hit reactions** (`client/HitPose.luau`): every hit body plays a reaction picked by the spell's `Reaction`
  (Flinch, Stagger, Shock, Frozen, Burn, Yank, Soaked), set on Motor6D.Transform on top of the animation, plus a
  coloured body glow (Highlight) and smoke / frost / drips. Knocked-down bodies fly with the spell's
  `Knockback.Tumble` spin (Flip, Blast, Spin, Roll: `RagdollService.spin`). A thrown body slamming into the ground
  makes dust, rocks, a crack (hard landings) and a thud (`BodyLand`).
- **VFX mesh kit** (`Tools/VfxMeshes/`, README there): 30 Blender meshes built by script, uploaded (asset
  88969730446450) and in `ReplicatedStorage.Assets.VfxMeshes`. `client/Fx/Mesh.luau` animates them. Every spell now
  has 3D layers on top of its particles: Slam (thin shockwave rings, air front, crater rim, thrown rocks, dust wall),
  Bolt (spike flash, lattice + helix trail, shockwave), Gust (air crescents, vortex, pressure rings), Flame (3D flame
  tongues), Ice Shards (faceted ice shard, ice clusters growing out of the floor), Rock Pillar (real rock column
  and spikes, crater, rocks), Splash (wave crests, splash crowns), Orb (turning lattice cages, blast sphere), Wall
  (hex lattice, shatters into shards), Block (curved air sheet), Hook (grappling claw), Zap (spike flash, shockwave,
  scorched crater), Beam (core rod + twisting strands, pressure rings), Dash (ground shockwave, sonic-boom rings).
  To review by the owner in the Spell Lab: Splash wave height, Block's air sheet, Hook claw (hits too fast to see).
- Rojo: the Wizard server now runs in its own minimized window (it had died with an old chat session).

## Batch 1c: three Mid-stage Commons (2026-12-09, SPELL_PLAN.md)
- **Zap** (Lightning, new element colours): new Form "Zap" (server/Forms/Zap.luau). After 0.12 s it strikes
  instantly: whoever stands within `SnapRadius` 7 of the aim point (and within `Range` 40, clear line), else the
  ground at the aim. A jolt, no knockdown. Look Fx/Zap.luau: crackle on the wand, jagged re-striking bolt with
  forks, flash, sparks, glowing crack if it hits the floor.
- **Arcane Beam**: new Form "Beam" (server/Forms/Beam.luau). 0.3 s charge, then a straight beam for `BeamTime`
  1.5 s, checked `Ticks` 6 times (first body along it, `Radius` 1.4; walls and deflect waves stop it). The caster
  can't walk while it fires (WalkSpeed 0 on their computer). Look Fx/Beam.luau.
- **Arcane Dash**: new Form "Dash" (server/Forms/Dash.luau). Zip `Distance` 26 studs in `DashTime` 0.28 s; anyone
  within `HitRadius` 4 of the path is hit once and knocked aside and down. Players move their own body
  (SpellInput, like the Slam hop); the server moves dummies and checks the path the body really took. Look
  Fx/Dash.luau: cracked kick-off spot, trail, speed lines, glowing after-images, dust where you stop.
- New poses Zap, Beam (held while firing), Dash. New sounds reuse earlier Pro Sound Effects clips at new pitches
  (PLACEHOLDER). All numbers PLACEHOLDER. No Shock on Zap ("cast alone" rule).
- Verified in a playtest: Zap 10, Beam 15 (5 of 6 ticks, the target got pushed out), Dash hit both dummies in its
  path (10 each) and missed the ones 7 studs to the side; all three cast from the hotbar; no script errors.

## Batch 1b: six Early Commons (2026-12-09, SPELL_PLAN.md)
- **Ice Shards** (Frost): Form Bolt + `Count` 3 / `Spread` 9 deg; each shard has its own number (seq*10+i, same
  on server and client). Look "Shard" (Fx/Shards.luau): glass ice spikes, shatter, crystals stuck in the ground.
- **Rock Pillar** (Earth): new Form "Pillar" (server/Forms/Pillar.luau): aim clamped to Range and dropped on
  the ground, `Warning` 0.45 s of glowing cracks, then everyone within `Radius` is launched. The pillar is drawn
  only (Fx/Earth.luau), not solid; it sinks back after 2.2 s.
- **Splash** (Water): Form Push (like Wind Gust) with Look "Splash" (Fx/Water.luau): crescent water wave, spray,
  droplets, wet darker ground. Small push, no knockdown.
- **Arcane Orb**: Form Bolt + `Explode` (radius 10, weaker at the edge; only walls/ground block the blast, not
  bodies). Look "Orb" (Fx/Orb.luau). Slow (45 studs/s). A deflect wave still deflects it.
- **Arcane Wall**: new Form "Wall" (server/Forms/Wall.luau): a real solid, invisible part in
  `workspace.SpellWalls` for `Duration` 4 s; players can't pass and bolts stop on it. Every computer draws the
  glow (Fx/Wall.luau). Cooldown counts from when it goes away.
- **Arcane Hook**: Form Bolt + `Pull` (`StopAt` 5): the victim is pulled toward the caster at Knockback.Push for
  PushTime, just far enough to stop 5 studs in front. Look "Hook" (Fx/Hook.luau): hook on an energy chain.
- Element "cast alone" spells don't carry their combo effect (no Slow on Ice Shards, no Soaked on Splash), same
  rule as Flame Burst. New elements in Config: Frost, Earth, Water. New poses: Orb, Hook, Pillar, Wall.
  Config fields `Look` and `Pose` pick a drawing/pose for a Form. New sounds (Pro Sound Effects, PLACEHOLDER).
- All numbers PLACEHOLDER. Verified in a playtest: every spell casts from the hotbar and the Showcase, damage and
  reactions land on the dummies (hook pulled 10 -> 4.9 studs), no script errors.

## Wands (2026-12-09, Blender → Roblox, waiting for owner review)

21 original wands from a birch twig (starter) to two Mythic showpieces: `Tools/Wands/WANDS.md` (designs, size
rules, FX presets, pipeline). Review sheets: `Assets/Blender/Wands/Renders/_lineup_1.png`, `_lineup_2.png`.
- Built by script (`Tools/Wands/wandkit.py` + `wands/W01…W21_*.py`) in Blender windows on ports **9884–9887**.
- Uploaded as one model (asset 95636401395859); templates in `ReplicatedStorage.Assets.Wands`.
- Everyone holds `Config.Wands.Default` (Birch Twig). `WandService` gives the wand; `WandFx` draws lights,
  particles, arcs, trails and spinning parts on each screen.
- **Wand Gallery** (TEST button "Wands", at (150, 50, -240)): every wand on a stand by tier, E to hold it.
- Tiers (Common → Mythic, spell tier colours) are a proposal. No stats yet (W-010 / W-015), how wands are earned
  is open (Q-W10). The Wand Shop still shows "opens soon".

## Flame Burst + Splash rework: simulated fire, smoke and spray (2026-12-09, waiting for owner review)

Owner: "splash, and flame burst ... need to look more realistic ... right now its the default roblox fire".
- Fire, smoke and water spray are now **simulated in Blender** and baked to 4x4 OneShot flipbooks
  (KB "Spell VFX" / YorusDevs: bake complex effects, max 30 fps, few large particles):
  `Assets/VfxTextures/fire_sim_4x4.png` (Tex.FireSim), `smoke_sim_4x4.png` (Tex.SmokeSim),
  `spray_burst_4x4.png` (Tex.SprayBurst); ids in `Config/Vfx.luau`. `spray_sheet_4x4.png` is made but unused.
- Tools: `Tools/VfxTextures/blender_fire.py` (gas sim → VDB → Cycles), `blender_spray.py` (particle droplets),
  `pack_flipbook.py` (frames → 1024² sheet). Usage in each file's docstring.
- `Fx/Flame.luau`: no `fire_main.dds`, FireFlip or mesh tongues any more; every flame particle plays FireSim,
  soot is SmokeSim. Fire-element charge (`Fx/Charge.luau`) also uses FireSim.
- `Fx/Water.luau` + `Mesh.water`: no neon glow; clear light glass with white water inside, SprayBurst thrown up
  off each crest, SmokeSim as white mist, falling droplets. Old Crescent arcs removed.
- Strips: `Tools/FrameStrip/strips/FlameBurst.png`, `Splash.png`.
- New uploads take a minute in moderation ("Reviewing"); they don't show until approved, then restart play.

## Batch 1d + 2a: last 3 Commons and the first combos (2026-12-09, waiting for owner review)

Owner: "lets go ahead and start making the next batch ... getting close to being able to combine".
- **Shadow Cloud** (`Forms/Cloud.luau`, `Fx/Shadow.luau`, `client/ShadowVision.luau`): a smoke ball flies
  to the aimed spot and bursts into a thick black cloud (SmokeSim tinted near-black) for 5 s; small hit when
  it bursts; anyone inside gets a dark screen (server stamps `InShadowCloud`).
- **Flash** (`Forms/Flash.luau`, `Fx/Light.luau`): gold-white burst around the caster, small hit + shove,
  caster heals 8 (W-034 small heals); a short screen flash for people near.
- **Arcane Rain** (`Forms/Rain.luau`, `Fx/Rain.luau`): glowing disc + ring on the aimed spot for 0.8 s and a
  swirl above, then 8 bolts fall on server-chosen points; max 3 hits per victim.
- New Elements colours: Shadow (near-black, violet edge, never pink) and Light (white-gold) in Config.
- **Combo engine:** `Config.Spells.Effects` + `server/StatusService.luau` (Burn/Slow/Soaked/Knockback/
  Launch, applied in `HitService.hit` only for real hits) and `client/Fx/ElementFx.luau` (Element dressing
  for Bolt and Slam, impact bursts, status looks; SpellFx "Status").
- **First combos:** Air Blast (Wind+Bolt), Cyclone Slam (Wind+Slam), Fireball (Fire+Bolt), Ice Spear
  (Frost+Bolt, one big Shard, `LookScale`). They are forgeable through the Forge recipes already in
  SpellBook.luau.
- Placeholders: every number; the 3 new Commons share poses with older spells (`CastPose.BY_SPELL`) until
  they get their own (W-037 wants one per spell); Shadow Cloud's burst damage and Flash's shove (Q-W36).
- Strips: `Tools/FrameStrip/strips/` ShadowCloud, Flash, ArcaneRain, Fireball, IceSpear, AirBlast, CycloneSlam.

## Batch 2b: four more combos (2026-12-09, waiting for owner review)

- **Stone Bullet** (Earth+Bolt, Launch), **Water Bullet** (Water+Bolt, Soaked), **Flame Ring** (Fire+Slam, Burn),
  **Frost Nova** (Frost+Slam, Slow). Config entries only, plus Earth (the bolt becomes a rough stone with dust
  and grit) and Water (glassy ball, spray, drops) in `Fx/ElementFx.luau`.
- Known polish for later: the Bolt's muzzle and impact rings are the same glowing rings for every element.
- Strips: `Tools/FrameStrip/strips/` StoneBullet, WaterBullet, FlameRing, FrostNova.

## Batch 2c: Orb and Wall combos (2026-12-09, waiting for owner review)

- **Blaze Orb** (Fire+Orb, Burn), **Frost Orb** (Frost+Orb, Slow), **Fire Wall** (Fire+Wall), **Ice Wall** (Frost+Wall).
- A combo wall gives its Effect to anyone within `TouchRange` of it, at most every `EffectEvery` s
  (server `Forms/Wall.luau`; tested: touching Fire Wall burned 4 HP in 2.5 s, Ice Wall slowed 16 -> 8.8).
- Looks: Arcane keeps its lattice, force-field skin, white edges and crawling lightning; element orbs and
  walls are made of their Element instead (Fire Wall = only real flames, Ice Wall = a clear ice slab,
  `Fx/Wall.luau` + `ElementFx.wall`; `Fx/Orb.luau`).
- Strips: `Tools/FrameStrip/strips/` BlazeOrb, FrostOrb, FireWall, IceWall.

## Batch 2d: Hook combos (2026-12-09, waiting for owner review)

- **Fire Whip** (Burn), **Ice Chain** (Slow), **Gale Lasso** (Knockback), **Stone Fist** (Launch): Hook + Element.
- The chain shows its Element (flames, frost, wind swirls, dust: `ElementFx.puff`); Arcane keeps its crackle.
- A pull with the Knockback effect isn't scaled (it would overshoot into the caster); Gale Lasso yanks
  harder through its own Push 110 instead (placeholder, Q-W38). Hits carry `info.pull` (Forms/Bolt.luau).
- Fix: a hooked target already within StopAt isn't pulled any more (it used to be pulled into the caster).
- Strips: `Tools/FrameStrip/strips/` FireWhip, IceChain, GaleLasso, StoneFist.

## Batch 2e: combos with their own twist (2026-12-09, waiting for owner review)

From `Wizard Combo Spells.md` ("special twists"); every number is a placeholder (Q-W39).
- **Wind Orb** (Wind + Orb): a small tornado drifting flat along the ground (`Fx/Tornado.luau`). It goes
  through bodies, carries everyone it touches along (server `Forms/Bolt.luau` "Carry"), and throws them
  out at the end. Tested: the dummy was carried and thrown.
- **Wind Wall** (Wind + Wall): a walk-through wall of rushing air. Anyone near it is blown away from it
  (`Repel`); an enemy projectile flying through is bent 55 degrees toward the wall's nearer end (`Bend`,
  server `Fields.luau`, client "BoltBend"). Tested: a dummy's Fireball was bent aside; a dummy was blown back.
- **Bubble** (Water + Orb): a big water bubble; whoever it hits floats up in a bubble, can't move for 2 s,
  and is Soaked. Any spell hitting them pops it early (`StatusService.trap/release`). Tested.
- **Waterfall** (Water + Wall): a walk-through curtain of falling water; touching it Soaks and slows you
  (`TouchEffects`), and Fire projectiles flying through it are put out with a puff of steam (`Douse`,
  outcome "doused"). Tested: walk speed 16 -> 8.8 + Soaked; a dummy's Fireball fizzled into steam.
- Only projectiles (Bolt form) are bent or put out so far; cones, beams and streams pass through.
- New Showcase test: `Showcase:FireServer("Against", {"WindWall", "Fireball"})` = the wizard puts up the
  wall and the front dummy shoots back through it.
- Sounds: steam uses `CastFizzle` (placeholder); the bubble pop has no sound yet.
- Strips: `Tools/FrameStrip/strips/` WindOrb, WindWall, Bubble, Waterfall.

## Batch 2f: Earthquake, Wave Slam, Water Whip, Stone Wall (2026-12-09, waiting for owner review)

- **Earthquake** (Earth + Slam, Launch), **Wave Slam** (Water + Slam, Soaked), **Water Whip** (Water + Hook,
  Soaked): plain combos, no new code beyond Config.
- A water slam no longer breaks the ground (no cracks, slabs or rubble), only splash (`Fx/Slam.luau`).
- **Stone Wall** (Earth + Wall): a solid grey rock slab with rock lumps, bursting up in dust and thrown
  rocks; no glow. Anyone standing where it bursts up is thrown into the air (`RiseHit`, Earth's Launch
  effect; Q-W40). Touching it afterwards does nothing.
- Strips: `Tools/FrameStrip/strips/` Earthquake, WaveSlam, WaterWhip, StoneWall.jpg (still picture).

## How it's built

- Code is in `src/`, synced by Rojo on port **34875** (`rojo serve`). In Studio: Rojo panel → port 34875 → Connect → Accept.
- Every number lives in `src/shared/Config`:
  - `Spells.luau`: spells and element colours
  - `Combat.luau`: health, ragdoll and shake
  - `Lab.luau`: the Spell Lab and its lighting
  - `Sounds.luau`: all sound IDs are empty for now
  - `Controls.luau`
  - `Wand.luau`
  - `Shop.luau`: test mode, prices, Forge slots, piece icons
- Server:
  - `SpellService` checks every cast
  - `Forms/Bolt|Push|Slam` run the spells
  - `HitService` handles block, damage and knockback
  - `RagdollService`
  - `CharacterService` sets up health, the wand and fall death
  - `SpellLab` builds the test arena and dummies
- Client:
  - `Fx/*` draws the effects
  - `SpellInput` handles keys and the aim point
  - `Hotbar`
  - `CastPose`
  - `HitReaction` makes your own body react to hits
- A new spell = a Config entry. A new Form needs one server file and one Fx file.

## Walls: own look and advance (W-038, W-039), 2026-12-09

- Every wall now **slides forward** after rising (Config `Advance`, 16 studs/s for 1.2 s, PLACEHOLDER Q-W41) and
  shoves anyone in front of it (server `Forms/Wall.luau` `advance`). Then it stands and blocks as before.
- Each wall has its **own client module** in `src/client/Fx/` (`Wall.luau` dispatches by spell id, keeps the
  Arcane look): `FireWall` (fuse runs out from the middle, scorches and leaves fire behind it),
  `IceWall` (crystals grow, frost strip, shatters into chunks), `StoneWall` (ground splits, slab jolts up,
  plows a furrow, sinks back), `WindWall` (air sucked in, curtain of streaks, dust driven ahead, outward gust),
  `Waterfall` (pours from a line in the air, foam, wet strip, last water falls). `WallMove.luau` moves
  client parts with the server wall. `ElementFx.wall` was removed.
- Own **cast poses** in `CastPose.luau`: FireWall low sweep, IceWall palms on the ground then rise,
  StoneWall stomp then heave, WindWall cross arms then fling, Waterfall reach high then pull down.
- Next per SPELL_PLAN rollout: Slams, then Bolts, Hooks, Orbs.

## Slams: own look and pose (W-038), 2026-12-09

- `Fx/Slam.luau` dispatches by spell id (charge and impact) and keeps the Arcane Force Slam look; the server
  is unchanged (same radial hit). Own modules in `src/client/Fx/`:
  `FlameRing` (flames circle the feet; a thin ring of fire rolls out, scorched ring with small fires left),
  `FrostNova` (crystals grow at the feet; ice sheet, rings of leaning ice spikes that shatter, low cold mist),
  `CycloneSlam` (streaks spiral up the body; twisting air column, air arcs and a dust ring flung outward),
  `Earthquake` (ground trembles; fissures, grey slabs jutting up in a wave and sinking, long rumble),
  `WaveSlam` (water spirals into a ball overhead; spray burst, circular wave and foam, spray rains down).
- `ElementFx.impact` is no longer used by slams. Own poses in `CastPose.luau` (whirl and sweep, kneel and
  punch, wind up and spin, squat and hammer, heave and hurl).
- The IceShard kit mesh is 0.3 x 2 x 0.3 studs: scale X/Z up a lot or it is invisible.
- Next per SPELL_PLAN rollout: Bolts, Hooks, Orbs.

## Bolts: own look and pose (W-038), 2026-12-09

- `Fx/Bolt.luau` has an `Own` table by spell id (same Look interface: muzzle, make, step, stop, impact);
  an own look replaces the Element dressing and `ElementFx.impact` completely. Modules in `src/client/Fx/`:
  `Fireball` (rolling fire, flame trail, fire burst, grey smoke, scorch), `AirBlast` (spinning air funnel,
  ring of air on impact), `StoneBullet` (tumbling rock, dust, shatters into rocks, crack), `WaterBullet`
  (stretched water slug, mist and drips, splash, wet mark on ground hits), `Bubble` (slow wobbling glass
  bubble; wraps the target, pops on walls), `IceSpear` (one long ice spear, sticks in, cracks into shards;
  it no longer uses the Ice Shards look).
- Own poses in `CastPose.luau`: two-handed hip thrust, open-palm shove, low side-arm fling, aim and flick,
  blow and push, javelin throw. New joint `LW` (left wrist).
- Kit sizes: the Rock meshes are about 0.6 studs (scale ~3 for a fist-sized rock).
- `Tools/FrameStrip/strip.sh` takes a 6th argument, the first frame, to skip the idle start of a recording.
- Next per SPELL_PLAN rollout: Hooks, then Orbs.

## Studio settings that must stay

- `StarterPlayer.AvatarJointUpgrade` = **Disabled**. With it on, bodies have no Motor6D joints, and ragdoll and poses break (same as Normandy). It is set and saved (place version 6).

## Testing tips (for Claude)

- Studio input: `user_keyboard_input` on the Client. A fixed aim point for tests: `LocalPlayer:SetAttribute("TestAim", Vector3)`.
- Video: `video_capture`, then extract frames with Blender's sequencer (scratch script `extract.py`; there is no ffmpeg on this PC).
- `screen_capture` works during play and gives clean images.

## Known gaps / next

- **Sounds (2026-12-09):** 8 licensed Pro Sound Effects clips in `Config/Sounds.luau`, each with its own hearing distance, pitch and fade-out length. They are placeholders until the owner has listened. Avoid store uploads ripped from other games (copyright).
- Gust and Bolt colours could be punchier; the owner to judge.
- Roblox's default health regeneration is still on (it slowly heals). Decide whether to switch it off.
- Research suggestions, not decisions (see the vault overview's "Research findings" section):
  - a dash/dodge key (Q)
  - letting a dash cancel a ragdoll
  - a perfect-timing block bonus
- The rest of Milestone 2 onwards: see `Wizard Game Overview.md` §7.

- VFX mesh kit: ChainLink (0.6 x 0.13 x 0.99, long along Z), StoneFist (1.58 x 1.07 x 2.39, knuckles -Z) and LassoLoop (2.23 x 0.23 x 2.20, flat twisted rope) added to `ReplicatedStorage.Assets.VfxMeshes` for the Ice Chain / Stone Fist / Gale Lasso hooks (built in `Tools/VfxMeshes/vfxkit.py`, asset 75293272497224).

## Hooks: own look and pose (W-038), 2026-12-09

Each combo hook has its own module in `src/client/Fx/` and its own cast pose (CastPose `BY_SPELL`), dispatched
from Bolt.luau's `Own` table. Arcane Hook keeps `Hook.luau`. Shared movement (rope shape, chain links, hold on the
victim then whip back) is in `HookRig.luau`; each module draws its own chain and head.
- Fire Whip: a burning cord that waves like a whip, flaring tip, cracks in flame and embers. Pose: arm high behind the head, cracked down.
- Ice Chain: real ice chain links (Blender `ChainLink` mesh) with a barbed icicle head, frost mist and glints. Pose: hip draw, thrust, two-handed yank.
- Gale Lasso: two twisting Swoosh strands and a spinning air loop (Blender `LassoLoop`). Pose: flat circle at the hip, underhand toss.
- Stone Fist: an arm of rough stone blocks and a rock fist (Blender `StoneFist`), crumbles afterwards. Pose: guard, big straight punch.
- Water Whip: a clear water rope in rolling waves with white water, drops and a heavy water blob end, splash on impact. Pose: low wind-up, wide sweep.
Strips: `Tools/FrameStrip/strips/{FireWhip,IceChain,GaleLasso,StoneFist,WaterWhip}_own.jpg`.

- VFX kit: new mesh `MagmaShell` (cracked lava crust round a glowing core, for the Blaze Orb), asset 117189389246175 (`VfxKitOrbs.fbx`), in `ReplicatedStorage.Assets.VfxMeshes`, size 2.16 x 2.13 x 2.17 (2026-12-09).

## Orbs: own look and pose (W-038), 2026-12-09

Dispatched from Bolt.luau's `Own` table; own poses in CastPose `BY_SPELL`. Arcane Orb keeps `Orb.luau`.
- Blaze Orb (`BlazeOrb.luau`): a slow ball of molten rock: dark cracked crust (Blender `MagmaShell`) over a deep orange
  heart glowing through the cracks, flames licking off the top, lava drips burning spots on the ground. Impact: crust
  chunks fly, lava splashes, a column of fire and grey smoke, a lava pool that burns then cools. Pose: heaved overhead, thrown like a boulder.
- Frost Orb (`FrostOrb.luau`): a tumbling "sea urchin" of ice spikes round a frosted core, cold mist sinking, frost
  tracery left on the ground. Impact: big ice spikes burst out over a half-dome, hold, then shatter; frost spreads, mist rolls out.
  Pose: held up by the shoulder, pushed out like a shot put.
- Wind Orb: keeps the Tornado look; new pose (stirring the air low at the hip, underhand sweep).
Strips: `Tools/FrameStrip/strips/{BlazeOrb,FrostOrb,WindOrb}_own.jpg`.

- VFX kit, 2026-12-09: three Late-stage meshes ShadowTendril, ArcaneLance, LightRays added to `ReplicatedStorage.Assets.VfxMeshes` (asset 93711958057759, `VfxKitLate.fbx`; see `Tools/VfxMeshes/README.md`). Kit now 37 meshes.

## Late-stage Commons: own pose and detailed look (W-038), 2026-12-09

Owner: "make things realistic; the better the abilities the more cool and detailed they should be".
- Shadow Cloud (`Fx/Shadow.luau`): a smoke knot flies to the spot and erupts (low roll outward, then billows up);
  held as layered smoke (ground, dense middle that blocks vision, rolling top, lighter rim) in charcoal-violet so the
  billows show shading, dim violet lights wandering inside, Blender `ShadowTendril` curls out of the edge; thins
  from the top down. Pose `ShadowCloud`: hunched gather at the hip, lobbed.
- Flash (`Fx/Light.luau`): light pulled in, then the flash: white core, Blender `LightRays` sun flare facing the
  camera, wide lens streak, a 14-brightness PointLight that lights the area, light washing over the ground, ground
  dust blown out, lit motes left drifting, a halo at the feet for the heal. Pose `Flash`: arms crossed, flung open.
- Arcane Rain (`Fx/Rain.luau`): a sigil (ring traced clockwise, runes, counter-turning rings) under a wide turning
  storm cloud sheet with lightning; Blender `ArcaneLance` lances fall on light trails, stick 0.25 s and shatter,
  glowing cracks, shock ring, dust in the ground colour; the storm collapses at the end. Pose `ArcaneRain`.
Note: if Studio is minimized or hidden it stops drawing and video/screen captures come out white. Keep Studio on
screen while recording (it is not a bug in the spells).
Strips: `Tools/FrameStrip/strips/{ShadowCloud,Flash,ArcaneRain}_own.jpg`.
- VFX kit, 2026-12-09: ShadowTentacle + ShadowClaw added to `ReplicatedStorage.Assets.VfxMeshes` (asset
  133453435605133, `VfxKitShadow2.fbx`). Kit now 39 meshes. `client/Fx/Shadow.luau`: thorned tentacles rise out of
  the cloud and writhe (dark body + violet ForceField rim, dripping shadow wisps, violet glints on the barbs);
  `Shadow.lash` draws SpellFx "CloudLash" (burst out, rear back, whip onto the victim tracking them, claw snaps shut
  on the hit, pulls back in ~0.4 s). Sound name "CloudLash" is called but has no entry in `Config/Sounds` yet.

## Walls hurt and crash, Ice Wall freezes, cloud tentacles, tornado spin (W-040), 2026-12-09

- **Walls** (server `Forms/Wall.luau`): the advancing wall hurts each person it runs into once (`Advance.Damage`), and at the end of its Duration `Wall.crash` fires "WallCrash", waits `Crash.Fall` s and hits everyone in front of its face out to `Crash.Reach` (`Crash.Damage`, own knock). Ice Wall uses `Crash.Burst` instead: it explodes, hitting everyone within Burst studs. `HitService.hit` now takes `info.damage` / `info.knock` overrides.
- **Client**: `WallMove` gives every wall a rearing rise (leans back, crest tips forward, settles) and a topple (rears up, falls forward over its front edge). `Wall.crash` sends it to each look's own `crash` (Arcane shards + shock ring, Fire carpet of flame, Stone slab + rubble + dust, Wind ground gust, Ice explosion of chunks, Waterfall breaking wave). Waterfall reworked (layered water panels, white streaks, rising bubbles, foam lip, wet ground). Note: `Wall.luau` remembers `state or {}`, so an own look must find its own state (Waterfall and IceWall keep their own `live` table).
- **Freeze** (`StatusService`): anchors the root for `Effects.Freeze.Time`, then immune for `Immune` s; Ice Wall's Effect is now Freeze. Client `Fx/Freeze.luau`: ice block, frost, icicles, snowflake badge with a draining bar over the head (BillboardGui: not visible in Studio captures, only in real play).
- **Shadow Cloud** (`Forms/Cloud.luau` `Cloud.lash`): every `Lash.Every` s a tentacle lashes at a random person within `Radius + Lash.Reach` (never the caster), "CloudLash" → `Shadow.lash`, lands after `Lash.Windup`. New kit meshes ShadowTentacle and ShadowClaw (39 meshes). Sound `CloudLash` = the CloudCast whoosh at a higher pitch.
- **Wind Orb**: caught bodies are ragdolled ("Spin") and steered round the funnel (`RagdollService.steer`, client HitReaction "Steer"), `Carry.Orbit/Spin/Rise`.
- Open: Q-W42 (numbers; does Ice Wall keep Freeze, since Freeze was planned as Reactions-only). Showcase dummies respawn behind an advanced wall, so the crash won't hit them there; tested directly (10 damage on every wall).
- Strips: `Tools/FrameStrip/strips/{ArcaneWall,FireWall,StoneWall,WindWall,Waterfall}_crash.jpg`, `IceWall_burst.jpg`, `ShadowCloud_lash.jpg`, `WindOrb_carry.jpg`.

## Freeze looks natural, with variants (W-041), 2026-12-09

- `src/client/Fx/Freeze.luau`: no more block. Ice grows up the body from the feet (each piece springs out with a
  small overshoot, staggered by height, ~0.25 s), following the body part it sits on. Three variants picked at random:
  **Crust** (crystal cuffs on legs, torso, arms, a spike cluster on one shoulder, a spire by the feet), **Spiked**
  (big clusters out of both shoulders and the back, 4 spires leaning out round the feet), **Rime** (every limb glazed
  in thin frosted glass with crack decals, small crystal clusters creeping up the shins and arms). All stand on an
  IceFeetPatch. Crystals have a faint Neon core inside; subtle blue Highlight, a cold light, frost mist and glints.
  At the end each piece flashes white, flies off on its own tumbling arc and fades, with shards, glitter, a frost
  puff and ShardImpact. Badge with snowflake and timer bar unchanged. `Freeze.apply(victim, time, variant?)`:
  the 3rd argument forces a variant (testing only).
- New Blender meshes IceCrust, IceSpikeCluster, IceShardSpire, IceFeetPatch (`Tools/VfxMeshes/vfxkit_freeze.py`,
  `VfxKitFreeze.fbx`, asset 114749144057155; details in that README). Without them it falls back to CornerWedge spikes.

## Boulder Roll: own look and pose (W-038), 2026-12-09

- `src/client/Fx/BoulderRoll.luau` (in Bolt.luau's `Own`): the server point flies flat at wand height (`Roll = true`);
  the client draws the Blender "Boulder" (4.6 studs, Granite) resting on the ground under it (raycast each frame),
  rolling about the axis across its travel (angle = distance / radius), small bumps, heaving up out of the ground
  in the first 0.22 s. Dust trail and grit from an invisible "Foot" part at the contact point, a cracked furrow
  every 1.8 studs, kicked-up clods, a rumble (PillarRise on the boulder) and a light shake nearby.
- Cast: the ground cracks open in front of the caster, rocks and dust burst up. Impact: 7 BoulderChunk meshes
  flung out with the roll's momentum, breaking again where they land; 8 rock spikes burst out in a ring and sink
  back (the Launch); low rolling dust cloud, shock line, cracks, slabs and rubble; strong shake.
- Pose "BoulderRoll" in CastPose: deep crouch hands by the ground, heave up, two-handed shove.
- Meshes: `Tools/VfxMeshes/vfxkit_boulder.py` → `VfxKitBoulder.fbx` (asset 105684038068692).

## Flame Beam and Freeze Ray: own looks and poses (W-038), 2026-12-09

- `Fx/Beam.luau` now has an `Own` table (spellId -> module name, loaded lazily; a missing module falls back to
  the Arcane look). Each own module draws the whole beam from the BeamCast data (`Module.cast(data)`).
- `Fx/FlameBeam.luau`: dragon breath. Flames gather and lick round the wand, then a stream of FireSim flames rushes
  along the beam (lifetime = length / 75 studs/s, so they reach the end), hot white-yellow core near the wand,
  FlameJet sheath (2 see-through copies spinning), smoke and embers off the top, heat shimmer, fire splashing off
  the hit surface, scorch marks and up to 4 small fires left burning, flickering lights.
- `Fx/FreezeRay.luau`: thin bright ice-blue ray that shoots out (160 studs/s), white core rod, FrostSpiral segments
  (glass + glow, up to 10) turning round it, frost rings sliding along it, cold mist sinking off it, glitter,
  FrostImpact ice clusters growing where it hits (up to 4), frost tracery creeping on the ground under it; at the
  end the clusters burst into shards and glitter.
- Poses `FlameBeam` (braced two-handed lunge) and `FreezeRay` (side-on, arm locked, other hand on the wrist).
- New meshes FrostSpiral, FrostImpact, FlameJet (`Tools/VfxMeshes/vfxkit_beams1.py`, asset 91938559428164).

## Jet Stream, Water Jet, Spike Line: own looks and poses (W-038, W-041), 2026-12-09

- Client modules `Fx/JetStream.luau`, `Fx/WaterJet.luau`, `Fx/SpikeLine.luau`, listed in `Fx/Beam.luau`'s `Own` table.
  They share `Fx/BeamRig.luau` (charge for WindUp, the beam measured from the wand tip each frame like the server, the
  stop when time is up or the caster is hit/downed; callbacks charge/start/step/stop).
- Jet Stream: vortex rings off the wand, spinning WindCoil ribbons laid end to end along the beam (inner and outer
  turning opposite ways), a refracting Glass haze core, white streaks, grit and leaves dragged through it, dust
  whipped off the ground under it, air curls peeling off, dust cloud and rings where it hits.
- Water Jet: water drawn up from the ground into a glassy ball on the wand, a kick of spray, then a Glass core with a
  white inner core in three streaked skins, spray and mist peeling off, drops falling, SplashCrown bursts, foam rings
  and blue-grey wet marks (Scorch decal tinted) where it hits and under it; it collapses into falling drops.
- Spike Line: the ground trembles and cracks at the feet; a crack races along the ground under the beam (0.32 s) and
  StoneSpikeA/B/C erupt behind it in the ground's colour/material, leaning forward and side to side, each with rubble
  and dust; the biggest spike plus Ground.impact at the end; spikes jolt on each pulse, then sink and crumble.
- Poses JetStream, WaterJet, SpikeLine in `CastPose.luau` (BY_SPELL). New kit meshes: see `Tools/VfxMeshes/README.md`
  (VfxKitBeams2, asset 128224464331533). Not yet recorded in Studio.

## Natural freeze variants (W-041) and batch 2g, 2026-12-09

- Freeze is no longer a box: `Fx/Freeze.luau` picks Crust / Spiked / Rime at random (3rd arg forces one), growing Blender ice (IceCrust, IceSpikeCluster, IceShardSpire, IceFeetPatch) from the feet, shattering at the end. Rime's dark crack decals were removed (read as veins); it's a frosted Ice glaze now. Strip `Tools/FrameStrip/strips/Freeze_variants.jpg`.
- Batch 2g built with own looks from the start: Boulder Roll (`Roll = true` = flat travel, Fx/BoulderRoll.luau), Flame Beam, Freeze Ray, Jet Stream, Water Jet, Spike Line (`Fx/Beam.luau` now has an `Own` table; `Fx/BeamRig.luau` shared timing). New kit meshes: Boulder, BoulderChunk1-3, FlameJet, FrostSpiral, FrostImpact, StoneSpikeA/B/C, WindCoil (kit = 54).
- Showcase dummies stand ~6 studs from the caster: to see Boulder Roll roll, move them back (done by hand for the strip).
- Helpers must never start a playtest; one did and blocked the others' mesh inserts until stopped.
- Burrow look (2026-12-09): `client/Fx/Burrow.luau` (`cast`, `burrowDown`, `burrowUp`, loaded by Fx/Dash's Own table).
  Down: ground bursts open, caster hidden client-side (LocalTransparencyModifier, restored at BurrowUp or after
  time + 1 s), a DirtMound ridge races underground to the exit with dust, grit, cracks, clods and a rumble/shake.
  Up: ring of stone spikes (StoneSpikeA/B/C, RockSpike) thrusts up round the radius, dirt/rock fountain, dust ring
  rolling out to the radius, flung clods, crater + rubble, strong shake. New mesh DirtMound (`vfxkit_dash3.py`,
  `VfxKitDash3.fbx`, asset 137245241072245; kit now 55). CastPose "Burrow": crouch, then head-first dive, wand at the ground.

- Gale Dash / Wave Ride looks (2026-12-09): `src/client/Fx/GaleDash.luau` and `src/client/Fx/WaveRide.luau`
  (`cast(data)`, picked up by Dash's OWN_NAMES). Gale Dash: GustRing vortex rings + dust blast at the kick-off,
  WindCoil ribbons wrapping the body, rings rippling ahead, Swoosh streaks, grit and leaves in the wake, ground
  dust along the path, a flat gust burst at the stop. Wave Ride: water bursts up, SurfWave (x2) carries the
  caster, foam off the lip, droplet rain, side spray, wet trail decals, WaveCrest + SplashCrown crash at the stop.
  New Blender meshes SurfWave + GustRing (`Tools/VfxMeshes/vfxkit_dash2.py`, asset 78929472892020). Poses
  GaleDash (forward dive) and WaveRide (side-on surfer) in `CastPose.luau`. Not yet seen in a playtest.

- Blaze Dash / Ice Slide looks (2026-12-09): `src/client/Fx/BlazeDash.luau` and `src/client/Fx/IceSlide.luau`
  (`cast(data)` + `trail(data)`). Blaze Dash: flame burst and glowing crack at the kick-off, body wreathed in fire
  with a comet tail of flame, embers and smoke, burning footprints every 0.06 s, fire thrown forward at the stop;
  trail = scorched strip with glowing crack decals, EmberCrack fissures (Neon, flickering), a box of flames and
  taller tongues, embers, smoke and flickering lights, dying to smoulder over the last 30% of Time. Ice Slide:
  frost crack, IceFeetPatch and chips at the kick-off, low trail at the feet, ice spray/chips/mist/glitter off the
  heel, frost cracks and small crystals popping up beside the path, a skid spray and crystal ring at the stop;
  trail = IceSheet glass+frost pieces freezing in one after another, low mist and glints, cracks race across
  0.6 s before the end, then it frosts white and melts with a mist puff. New meshes IceSheet + EmberCrack
  (`vfxkit_dash1.py`, `VfxKitDash1.fbx`, asset 115605810499657). Poses BlazeDash (comet lunge, wand arm trailing)
  and IceSlide (low skating slide, arms out) in `CastPose.luau`. Not yet seen in a playtest.

## Dashes (batch 2h), 2026-12-09

- Server `Forms/Dash.luau`: `spell.Trail` (Blaze Dash Fire: burns anyone in the line, Every s; Ice Slide Ice: invisible "IceTrail" markers in workspace.SpellTrails, `client/IceTrail.luau` makes the local player slide with `Grip`), `spell.Burrow` (anchored + `Burrowed` attribute = unhittable in HitService, pops up under the aim within Range, launches within Radius). Events "DashTrail", "BurrowDown", "BurrowUp" → `Fx/Dash.luau` Own modules (BlazeDash, IceSlide, GaleDash, WaveRide, Burrow).
- Tested: all five hit (10/10/9/10/12) with no errors. Looks recorded: Tools/FrameStrip/strips/<Spell>_own.jpg.

## Lightning looks, part A (2026-12-09)

- `Fx/Shock.luau` `Shock.apply(victim, time)`: the Shock status (arcs limb to limb, flickering cold-white/storm-yellow
  light, spark spits, a smoke wisp at the end). Needs hooking into `ElementFx.status` ("Shock").
- `Fx/Thunderbolt.luau` (Bolt Own interface: muzzle/make/step/stop/impact; needs adding to `Fx/Bolt.luau` Own) and
  `Fx/LightningDash.luau` (`cast`, in Dash.luau OWN_NAMES). Poses "Thunderbolt" and "LightningDash" in CastPose.
- Meshes LightningForkA/B/C + ScorchStar (`Tools/VfxMeshes/vfxkit_lightning1.py`, asset 103247331263246).
- Not seen in a playtest yet.

## Thunder Slam and Electric Fence looks (Lightning batch, 2026-12-09)

- `Fx/ThunderSlam.luau` (charge/impact) and `Fx/ElectricFence.luau` (up/crash): not registered yet in Slam.luau /
  Wall.luau `Own`. Poses "ThunderSlam" and "ElectricFence" in CastPose (BY_SPELL).
- Meshes FencePost, FulguriteCrack, ThunderChannel, ArcWebA/B: `vfxkit_lightning2.py`, asset 93902971556421.
- Not yet seen in a playtest.

### Lightning looks, part C (2026-12-09)

- `Fx/LightningBeam.luau` (`cast`, on BeamRig; registered in Beam.luau Own), `Fx/BallLightning.luau` (`muzzle/make/step/stop/impact`
  + `zap(data)` for the server "OrbZap" event), `Fx/ShockWhip.luau` (`muzzle/make/step/stop/late/impact`, on HookRig).
  Bolt.luau's Own table and Fx/init's "OrbZap" handler are registered by the main session.
- Poses LightningBeam, BallLightning, ShockWhip in CastPose.luau (+ BY_SPELL).
- Meshes PlasmaShell, ArcTendril, WhipLash (`vfxkit_lightning3.py`, asset 131040960802554), inserted in Edit mode; place not saved.
- Not seen in a playtest yet.

## Lightning (batch 2i), 2026-12-09

- Shock (`StatusService.shock`, Config `Effects.Shock = {Time=0.5, Immune=1.5}` PLACEHOLDER): WalkSpeed and JumpHeight 0 for Time (not anchored, so the hit's push still lands; also applies to a body the same hit knocked down), then immune for Immune s (no stun-lock). Attributes ShockedUntil / ShockImmuneUntil. Slow and Shock respect each other when restoring speed. Client look: `Fx/Shock.luau` via ElementFx.status.
- Ball Lightning: `spell.Zap` in `Forms/Bolt.luau` (nearest body within Reach every Every s, each body at most every Again s) → "OrbZap" → `Fx/BallLightning.zap`.
- Looks registered: Bolt Own (Thunderbolt, BallLightning, ShockWhip), Slam Own (ThunderSlam), Wall Own (ElectricFence), Beam Own (LightningBeam), Dash OWN_NAMES (LightningDash). Meshes: VfxKitLightning1/2/3 (asset ids in Tools/VfxMeshes/asset_ids.json).
- Tested (server log): Thunderbolt 10, Thunder Slam 11 ×3, Beam 3 ×6 (one Shock), Ball Lightning zap 4 then blast 12 ×4, Fence advance 6, Shock Whip 6, Lightning Dash 10 ×2; Shock each time it is allowed. Looks recorded: Tools/FrameStrip/strips/<Spell>_own.jpg. Fixed after the first recording: the glowing FulguriteCrack (Thunder Slam, Electric Fence) was a big flat white tree held ~2 s (read as paint) - now smaller, storm-yellow, cools in ~1 s; Lightning Beam's wide untextured glow Beams read as a flat box and its lights washed bodies yellow-white - thinner glow, lights about halved; Shock's body light dimmed. Thunderbolt, Ball Lightning, Electric Fence and Lightning Dash strips are from before the light fixes.
- Not built: Lightning Strikes (Rain, Late stage). Soaked → "next Lightning hit chains" is a reaction for later.

## VFX overhaul: Phase A (look kit) + Phase B trial, 2026-12-10

Owner: "make it look like the reels", no wands (W-042), Wand Shop becomes a cosmetics shop (W-043).
Plan: `Docs/VfxReference/VFX_OVERHAUL_PLAN.md`; kit usage: `Docs/VfxReference/KIT.md`.

- **No wands.** `src/shared/Modules/CastPoint.luau` (server + client origin per spell). Every spell has a
  `Source` in Config/Spells (`RightHand`, `BothHands`, `RightFist`, `Chest`, `Ground`, `Feet`, `Weapon` reserved),
  offsets in `Spells.SourceOffsets` (PLACEHOLDER). `Common.wandTip` is a deprecated alias of `Common.castPoint`.
  CharacterService makes no wand; WandService `Enabled = false`. Wand shop/gallery/config have W-043 TODO headers.
  Spike Line stays RightHand until its hit check follows the floor.
- **Look kit** `src/client/Fx/Kit.luau`: starFlash, slash, sparks, flip/flipBurst, hitOverlay, floorLight, stage,
  removeInOrder, conjure/unconjure, groundMark, budget. Limits in `Config/Look.luau` (PLACEHOLDER).
  `LookLighting.luau` exists but is NOT wired into init.client (owner to decide).
- **Textures** (Tools/VfxTextures/README.md): FireBurstHD, FireLoop, SmokeRoll, ExplosionHD, ElectricSplash,
  FrostMist, DustBurst (8x8), EmberSpecks (2x2 Random), StarFlash4, SlashGradient, RuneCircle, GlowSoft.
  ExplosionHD is weak (turns to grey smoke after a third of its frames): Fireball uses FireBurstHD for the blast.
- **Meshes** (Tools/VfxMeshes/README.md, model 108915496805522): SlashThinA/B/C, RingThin, RingBand, Lance,
  LanceShaft, StarSpike, SpikeCone, Gouge, GougeCracks, CrystalArm/SpireB/ShardC (+ `*_Look` SurfaceAppearance,
  texture 95880762032759), EmberChunk. Importer turns meshes 180° about Y; resize pivots with `PivotFrac`.
- **Trial spells rebuilt**: Fireball (ball forms in the palm, thrown, fire-burst blast + chunks + gouge),
  Frost Nova (rune + wind ribbons, white flash, solid crystal star cooling to cyan, popped one by one),
  Thunder Slam (world dim, fist charge, lightning pillar, ground arcs, cooling fulgurite cracks).
  Strips: `Tools/FrameStrip/strips/{Fireball,FrostNova,ThunderSlam}_v3.jpg`, `Trial_vs_reels.jpg`.
- **Fixes found in testing**: Look.Kit.Stage.Dim 0.22 -> 0.1 (world went black); the knocked-down bubble
  (DownShield, ForceField) hid explosions behind it, so it now shows 0.5 s after the knock-down (visual only).
- **Rojo** crashes on fast file changes (`change_processor.rs:172`); it is run in an auto-restart loop, and the
  Studio plugin must be reconnected after a restart (click Connect in the Rojo widget).
- Not checked yet: Fireball pose from the player's own view, phones / low graphics, Charge.luau's generic charge
  on Ground-source spells, Kit fixes the helpers suggested (no random Rotation for stretched flipbooks, Beam-drawn
  rune fallback, spread multi-position emits across frames, crystal glow helper, ground rays ignoring characters).
- Place saved v107. Nothing committed.

## VFX overhaul: Phase C (every other spell), 2026-12-10

Owner approved the trial ("Yes, roll it out"). Brief for the helpers: `Docs/VfxReference/PHASE_C_BRIEF.md`.
- **Per element**, each spell has its own Fx module, a charge at its Source, star flashes, white core / coloured
  rim / dark neighbour, leftovers, hit overlay, one shadowless floor light. Shared element toolkits:
  `Fx/Flame.luau`, `Frost.luau`, `Earth.luau`, `Shock.luau` (lightning, incl. `Shock.channel`), `Water.luau`,
  `Wind.luau`, `Arcane.luau`. New modules: IceShards, RockPillar, Splash, WindOrb, ArcaneBolt/Orb/Hook/Beam/Dash/
  Wall/Rain, ForceSlam. Rain.luau got a tiny Own lookup. All registered in Charge.luau OWN and the Form Own tables.
- **Kit additions** (KIT.md "New in Phase C"): impact, crystalGlow, emitMany/spread, every/afterFrames/fade, beam,
  findGround, floorLight grow + popLight, groundMark coolTime, stage worldOnly, setFlipbooks, LOD by FPS.
  Cooling always ends near-black (no red "laser" cracks). Config/Vfx.luau has a `Flipbooks` table for new sheets.
- **Meshes** (asset_ids.json): VfxKitCLightning 107823024516627, VfxKitFireC 127945412964852, VfxKitWindC
  75100473477913, VfxKitWaterC 105489712696244, VfxKitEarthC 94775265740590, VfxKitFrostC 126750460924248,
  VfxKitArcaneC v2 71689268136928 (RuneSigil without stars). Water textures WaterSplash / WaterDrops.
- **Routing (mine):** init BodyHit passes `data` (victim) to Gust/Water/Shadow/Light/Flame hit; IceShards no
  longer calls Shards.hitBody; ElementFx.status sends Bubble/BubblePop to `Fx/Bubble.trap`.
- **Look.Kit.Stage.Contrast 0.15 -> 0.05** (dark showcase wall went pitch black). ThunderSlam fulgurite ends near-black.
- **Recorded** every spell in playtests (no script errors). Strips: `Tools/FrameStrip/strips/phaseC/` (first pass,
  `_groupNN.jpg` overviews), `phaseC2/` (after fixes, `_fixNN.jpg`), `phaseC3/` (lightning + waterfall round 3,
  player-camera check). New tools: `Tools/FrameStrip/cut_many.sh` (one long recording -> a strip per cast) and
  `element_sheet.py` (row per spell). Studio video capture stops at 30 s: record at most 4 casts per video.
- **Known / unchecked:** the Fire Whip uses ~15 emitters (over the 6 guide); phones and low graphics not
  checked; Ice Shards / Stone Bullet / hooks are small from the far showcase camera but read from the player
  camera; the "Wands" button is still in the test bar; Slow status still drawn by ElementFx (unchanged).
- Place saved (v116+). Nothing committed.
