# Spell build plan – step by step

Owner brief (2026-12-09): get every spell working, one small step at a time, fixing issues as they show up,
never one mega project. Start with the **basic spells only** (no mixes). First make the hub's **Spell Shop** and
**Forge** work with a real UI, plus a small **test area** to watch each spell's animation and VFX clearly.
Build **one** spell, get it approved, then pump out the rest of the batch.

Source of truth: the vault (`Wizard DECISIONS.md` wins). Tiers and unlock stages: `Wizard Spell Progression.md`.

## Batches (smallest first)

| Batch | What | Count | Status |
|---|---|---|---|
| 0 | Systems: Spell Shop, Spellbook/loadout, Forge, Spell Showcase test area | – | done |
| 1a | **Sample spell: Flame Burst** (Fire alone). The template every other spell copies | 1 | approved 2026-12-09 |
| 1b | Rest of the Commons, Early stage first: Ice Shards, Rock Pillar, Splash, Arcane Orb, Arcane Wall, Arcane Hook | 6 | approved 2026-12-09 |
| 1c | Commons, Mid stage: Zap, Arcane Beam, Arcane Dash | 3 | approved 2026-12-09 ("they all look decent") |
| 1d | Commons, Late stage: Shadow Cloud, Flash, Arcane Rain | 3 | **built, waiting for review** |
| 2a | **Combo engine** (status effects + Element dressing on any Form) and the first 4 Uncommons: Air Blast, Cyclone Slam (Start stage), Fireball, Ice Spear | 4 | **built, waiting for review** |
| 2b | Stone Bullet, Water Bullet, Flame Ring, Frost Nova (Earth and Water dressing added) | 4 | **built, waiting for review** |
| 2c | Blaze Orb, Frost Orb, Fire Wall, Ice Wall (Wall gets the ElementFx hook; walls burn/slow on touch) | 4 | **built, waiting for review** |
| 2d | Fire Whip, Ice Chain, Gale Lasso, Stone Fist (Hook chain shows its Element) | 4 | **built, waiting for review** |
| 2e | Wind Orb, Wind Wall, Bubble, Waterfall (each with its own twist: carry, bend, trap, douse) | 4 | **built, waiting for review** |
| 2f | Earthquake, Wave Slam, Water Whip, Stone Wall | 4 | **built, waiting for review** |
| 2g | Boulder Roll (rolls on the ground, Q-W43), Flame Beam, Freeze Ray, Jet Stream, Water Jet, Spike Line: own looks, poses and Blender meshes from the start | 6 | **built, waiting for review** (strips `*_own.jpg`) |
| 2h | Dashes: Blaze Dash (fire line), Ice Slide (slippery ice trail, client/IceTrail.luau), Gale Dash, Wave Ride, Burrow (underground, pops up under the aim, unhittable meanwhile): own looks, poses, Blender meshes | 5 | **built**, hits and looks checked in Studio; waiting for review |
| 2i | Lightning: Thunderbolt, Thunder Slam, Lightning Beam, Ball Lightning (zaps people it passes), Electric Fence, Shock Whip, Lightning Dash + the Shock effect: own looks, poses, Blender meshes | 7 | **built**, hits, Shock and looks checked in Studio; waiting for review |
| 2j+ | Rest of the Element + Form spells | 22 | next: the Late ones (Rain row incl. Lightning Strikes, Shadow, Light) |
| 3+ | Rare / Epic / Legendary / Mythic | | later; rollout order still open (Q-W28) |

Already done before this plan: Arcane Bolt, Wind Gust, Force Slam, Block (Milestone 1).

## How each spell is built (the recipe for "pumping them out")

1. **Config entry** in `src/shared/Config/Spells.luau`: name, icon, element, behaviour, cooldown, damage and
   reaction (all numbers `PLACEHOLDER` until tuned, W-015).
2. **Server behaviour** in `src/server/Forms/` (what it hits). Reuse one if the shape already exists.
3. **Look** in `src/client/Fx/` (the VFX) and a **cast pose** in `src/client/CastPose.luau` (the animation).
4. **Watch it** in the Spell Showcase (side / front / top camera, loop), then try it yourself on the dummies.
5. Owner reviews → fix → next spell.

A spell only shows up as equippable once it has a Config entry. Every other recipe still forges (and is
"discovered"), but shows *Coming soon* in the Spellbook.

## How a combo is built (batch 2)

A combo = a Config entry with a **Form** (the shape's code, reused), an **Element** (colours) and an **Effect**:
- **Effects** (`Config.Spells.Effects`, server `StatusService.luau`): Burn (damage over time), Slow (walk
  speed), Soaked (a timed mark for later reactions), Knockback (hit pushes harder), Launch (hit throws up).
- **Element dressing** (`client/Fx/ElementFx.luau`): what the Element adds to any shape (flames and soot on a
  Fireball, frost mist on an Ice Spear, swirling air on an Air Blast), its burst on impact, and the status
  look on a victim (burning, frosted, dripping). Bolt and Slam call it; other Forms get the hook when their
  first combo is built. Fire, Frost, Wind, Earth and Water are done; Lightning, Shadow, Light come with
  their first combos.
- Combos marked with a special twist in Wizard Combo Spells (Wind Orb, Bubble, Waterfall...) get their own
  behaviour when their turn comes.

## Systems (batch 0)

- **Spell Shop** (cyan vendor, spawn square west): buy pieces (8 Elements + 8 Forms). Buying a piece gives its
  Common spell (Progression §4). Shows stage, price, owned.
- **Spellbook** (Spell Shop tab, or key **B** anywhere): every spell you know; click one, then click a slot 1–4
  to equip it. Block stays on F (defence slot, W-008).
- **Forge** (orange vendor, in the lane): put up to 3 owned pieces on the anvil, press Forge. A matching recipe
  is revealed and learned (recipes stay hidden, W-014); anything else fizzles. Pieces are kept (Q-W07).
- **Spell Showcase** (test places only): a stage next to the Spell Lab where a wizard casts the chosen spell at
  dummies, with camera angles and loop, so the animation and VFX can be judged from outside.
- **Test mode** (`Config.Shop.TestMode`): prices are 0 and there's a "Give me everything" button. Off later.

## Still open (placeholders used, owner to decide)

- Currency name and how it's earned (Q-W06). Placeholder name "Coins", prices from the stage.
- Saving progress between sessions (Q-W11). Not saved yet; everything resets when you leave.
- Levels (W-022, Q-W22). Not built; the 3rd Forge slot is open in test mode.
- Forge fees (Progression §4). Placeholder numbers, free in test mode.

## Own look per spell (W-038, W-039) - rollout plan, 2026-12-09

The owner saw that many combos look alike: they were the Arcane Form (rings, spike bursts, energy shells,
the shared pose) with the Element's particles added on top. From now on every spell gets **its own cast
animation and its own VFX**, built for it. Order: Walls (with W-039 advance) -> Slams -> Bolts -> Hooks ->
Orbs -> the rest. Each row is the target; a spell is done when the owner approves its strip.

**Status 2026-12-09: Walls done** (all 6 have their own module, pose and the advance; strips `Tools/FrameStrip/strips/*Wall_own.jpg`, `Waterfall_own.jpg`). **Slams done** the same day (5 combo slams with own modules and poses; Force Slam keeps the Arcane look; strips `*_own.jpg`). **Bolts done** the same day (Fireball, Air Blast, Stone Bullet, Water Bullet, Bubble, Ice Spear: own modules and poses; Arcane Bolt keeps its look). **Hooks done** the same day (Fire Whip, Ice Chain, Gale Lasso, Stone Fist, Water Whip: own modules and poses, new Blender meshes ChainLink/StoneFist/LassoLoop; Arcane Hook keeps its look). **Orbs done** the same day (Blaze Orb and Frost Orb: own modules and poses, new Blender mesh MagmaShell; Wind Orb keeps its Tornado look and gets its own pose; Bubble was done with the bolts; Arcane Orb keeps its look). **The rest done** the same day: Shadow Cloud, Flash and Arcane Rain (the Late-stage Commons) got their own poses and, at the owner's request ("realistic, the better the ability the more detailed"), much more detailed looks with new Blender meshes ShadowTendril, LightRays and ArcaneLance. Every spell now has its own pose and look; waiting for the owner's approval of the strips. **W-040 (same day)**: walls hurt and end with a rearing crash (Ice Wall explodes and freezes), Waterfall reworked, Shadow Cloud tentacles attack, Wind Orb spins carried bodies (HANDOFF).

| Spell | Own cast animation | Own VFX (what makes it *this* spell) |
|---|---|---|
| Arcane Wall | both arms thrown up (current "Wall") | energy panel, hex lattice, white edges, shatters into glowing shards (kept) |
| Fire Wall | wand sweeps low left-to-right along the ground | a fuse of fire runs along the ground from the middle out, flames erupt along it; leaves burning scorch patches as it advances; dies down to smoke and embers |
| Ice Wall | crouch, both palms on the ground, rise lifting them | ice crystals grow out of the ground in a wave across, freezing into a clear slab; scrapes a frost trail; cracks and crumbles into falling ice chunks and mist |
| Stone Wall | stomp, then both fists heave up | ground splits, slab erupts with a jolt; plows a rubble furrow as it advances; sinks back into the ground in dust |
| Wind Wall | arms cross then fling apart, palms out | air spirals in and stands up as a curtain of streaks; dust driven ahead of it; ends in a gust flung outward |
| Waterfall | both arms raised, hands pulled down | water starts pouring from a line in the air, top first; foam and a spreading puddle; a wave at its foot as it advances; last water falls and the puddle fades |
| Force Slam | jump and fist down (current) | arcane shockwave rings, glowing cracks (kept) |
| Cyclone Slam | spin jump, lands in a crouch | a tornado wraps the caster and blows outward as a ring of wind; no cracks |
| Flame Ring | wand circles overhead, then plants down | a ring of fire races out along the ground and keeps burning a moment |
| Frost Nova | hugs itself crouched, then bursts arms out | ice spikes erupt in an expanding ring; frost floor |
| Earthquake | knee lifted high, double stomp | cracks radiate, slabs heave, rolling dust, strong shake; no energy rings |
| Wave Slam | both arms up, crash down | a wave rises round the caster and crashes outward with foam |
| Arcane Bolt | fast throw (current) | (kept) |
| Fireball | ball formed between palms, overhand pitch | roiling fire ball with smoke trail; explosion with fire, black smoke and scorch |
| Ice Spear | javelin throw with a step | long ice spear with frost trail; sticks and shatters into shards |
| Stone Bullet | hand pulls a rock up from the ground, then shoves | a tumbling rock with a dust trail; breaks into chunks |
| Water Bullet | quick two-finger flick | wobbling water ball with drips; splash crown |
| Air Blast | two-palm thrust | a near-clear ring of compressed air with dust; burst of wind |
| Fire Whip / Ice Chain / Gale Lasso / Stone Fist / Water Whip | overhead whip crack / sideways chain throw / lasso spun overhead / straight punch / sidearm lash | flaming whip rope / chain of ice links and a clamp / spinning air loop / a rock fist on a rock arm / a water tendril |
| Blaze Orb / Frost Orb / Bubble | orb grows overhead, heaved / cupped hands push from the chest / gentle blow from the palm | a small sun with flame tongues, mushroom blast / crystal sphere with orbiting ice, spikes burst out / a real soap-film bubble drifting |
| Shadow Cloud / Flash / Arcane Rain | hunched gather and lob / arms crossed over the face, flung open / wand circled at the sky, brought down to point | erupting, layered smoke cloud with violet lights and shadow tendrils / a real flash: sun-flare rays, lens streak, light washing the ground, dust blown out, lit motes / a sigil drawn on the ground under a turning storm cloud, crystal lances falling, sticking and shattering |

**Boulder Roll (2026-12-09)**: own look (`Fx/BoulderRoll.luau`, Blender Boulder + BoulderChunk1-3) and pose; rolls on the ground (Q-W43).

**Flame Beam, Freeze Ray (2026-12-09)**: own looks (`Fx/FlameBeam.luau`, `Fx/FreezeRay.luau`, Blender FlameJet / FrostSpiral / FrostImpact) and poses; Beam.luau got an `Own` table for element beams.


## VFX overhaul (W-042/W-043)

| Phase | What | State |
|---|---|---|
| A | Look kit, textures, meshes, no wands | **built** |
| B | Trial: Fireball, Frost Nova, Thunder Slam | **approved by owner (2026-12-10)** |
| C | Rework the rest by element (56 spells + Shock/Freeze/Bubble looks) | **built, recorded, 3 fix rounds; waiting for owner review** |
| D | Legendary spells with conjured weapons | later |
