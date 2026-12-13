# VFX overhaul plan: the "portfolio reel" look (2026-12-09)

The owner wants our spells to look like three Unreal/Unity VFX portfolio reels: realistic, detailed and awe-inspiring.
The owner also decided to drop the wand: each ability has its own source (fists, hands, or a conjured weapon).

The breakdowns of the reels, with key-moment sheets, are in this folder:
- [fighter_breakdown.md](fighter_breakdown.md): Unreal martial-arts fighter with gold and blue-white energy.
- [frost_breakdown.md](frost_breakdown.md): Unreal frost and ice pack.
- [unity_portfolio_breakdown.md](unity_portfolio_breakdown.md): Unity skills with conjured weapons.
- [roblox_vfx_research.md](roblox_vfx_research.md): what Roblox can do, the pipeline, and performance.

The plan builds on KB `Spell VFX and Hit Reactions` (layers, timing, white-hot core, real meshes for real objects).
The reels confirm all of it, and they push it further than we do now.

## 1. What makes the reels look premium (the new look rules)

All three reels share these rules. Every spell must pass them before it counts as done.

1. **Value structure.**
   - The world is darker and less saturated than the effect, so the effect is the brightest thing on screen.
   - Every element is white-hot at its core with colour only on the rim, and has something dark next to it (a smoke swipe, a dark outline, debris).
   - It must still read in greyscale.
2. **Timing.**
   - A readable wind-up, then a release that is full size on frame one.
   - A 2–3 frame white star flash covers every spawn.
   - The impact peaks in 1–2 frames, then a long tail of 0.5–2 s (shards, embers, cracks, mist).
   - Nothing important fades *in*.
3. **Thin and sharp shapes.**
   - Rings, needles, lances, crescents and stretched sparks.
   - Things fade by getting thinner, not only by turning transparent.
4. **Hand-off between layers.** Each layer takes over from the last (slash 35 ms, then starburst 50 ms, then splash 80 ms, then sparks 150 ms), so there is always a new event.
5. **Physical leftovers.**
   - Crystal shards, rocks, gouges with glowing cracks, frost on the ground, grey wind crescents.
   - These give weight without adding colour.
6. **Light the floor under every big effect** with a short PointLight, no shadows.
7. **Solid crystals and objects.**
   - Ice is a solid mesh with baked bright edges, not stacked glass.
   - It pops in and out in one frame under a white flash and mist, and is removed piece by piece in the order it appeared.
8. **Hit overlay.** A struck body flashes the attacker's energy colour for 0.3–0.5 s (Highlight).
9. **Stage the big ones.** For finishers and Legendaries:
   - dim the world for a moment (ColorCorrection);
   - give about 1 s of readable charge;
   - release in about 100 ms;
   - add a field-of-view kick and a short blur;
   - let it cool down for about 2 s.
10. **Mark area attacks on the ground** before they land (rune circle, frost ring).

What we already do well: layers, real Blender meshes, ground cracks, sparks.
What we're missing:
- the hard flash and long-tail timing;
- thin and sharp shapes;
- flipbook fire and smoke (ours are mostly soft built-in textures);
- floor lighting and world dimming;
- the hit overlay colour;
- removing pieces in order;
- a consistent white-core, coloured-rim, dark-neighbour look.

There is also a recurring problem, which the Lightning batch showed: lights so strong they wash bodies out.

## 2. Pipeline (answer: stay with Blender, skip Unreal)

**Why not Unreal.**
- What makes the reels possible in Unreal (Niagara simulations and custom shaders) can't be brought into Roblox at all.
- The only things that transfer are baked flipbook images, meshes and textures, and Blender makes all of those.
- Unreal would add a heavy second tool for nothing new.
- Details and sources are in roblox_vfx_research.md.

**What we use instead.**
- **Blender** (driven by Claude through the MCP), for:
  - slash crescents, rings, lances, crystals and conjured weapons;
  - gradient and noise textures;
  - rendered **flipbooks**: EEVEE for stylised energy, Mantaflow with Cycles for smoke and fire.
  - We already have `Tools/VfxTextures/` (fire, spray, flipbook packer). It gets extended: frames at most 1024 px, padded, with colour bled into the transparent edges.
- **Studio:** particles, beams, trails, tweens and lights, tuned in the Spell Lab.
- **EmberGen** (about $300, run by a person) only if Blender's fire and smoke aren't good enough. Not now.

Roblox limits we design around:
- no custom shaders and no real distortion;
- weak bloom (we paint glow into the textures and stack layers with LightEmission instead);
- textures at most 1024 px;
- 31 Highlights at once;
- older phones may switch flipbooks off, so every effect must still read without them;
- a per-cast budget of about 250 particles, 6 emitters and 1 light without shadows, and about 1,500 particles on screen on mobile;
- distant players' spells drawn with fewer details.

## 3. No more wands (owner, 2026-12-09)

Each ability has its own source, set per spell in Config (`Source`):
- **Fists:** punches and kicks with energy on the limbs; slash trails come off the limbs.
- **Hands:** a flaming ball held in the palm, an orb cupped at the chest, flames on the fists.
- **Conjured weapon:** a weapon built for that spell appears with a fake dissolve (a Neon copy tweens in, then swaps to the real mesh), is used, and breaks apart into embers or shards. For example a flaming trident, a spear of light, an ice blade, a stone hammer, a lightning lance.

Code to change:
- the wand tip as the source of every spell (charge point, beam origin, bolt muzzle);
- `WandFx`, the wand gallery, the wand shop window and `Config/Wands`.

**This conflicts with agreed decisions** W-001, W-002, W-010, W-015, W-017 (Wand Shop), W-023 and W-037 (the spell grows at the wand tip). Open question Q-W44 asks the owner what replaces wand progression and the Wand Shop. The code won't remove the shop or wand stats until the owner answers.

## 4. Phases

**Phase A: Look kit (shared building blocks), about 1 session.** These are new shared modules that every spell uses.
- A star flash (4-point, 2–3 frames).
- Thin slash crescents and rings that fade by thinning.
- Stretched sparks.
- A flipbook library: fire, smoke, explosion, electric splash, frost mist, dust. All rendered in Blender.
- Ground marks: gouge with glowing cracks, frost, magma, rune circle.
- The hit overlay, a floor light, the world dim and FOV kick, and removing pieces in order.
- A "conjure weapon" helper.
- Bloom and lighting settings for the arena, tested on a phone-sized view.

**Phase B: Vertical slice, 3 spells to the new bar, about 1 session. The owner reviews before anything else changes.**
- **Fireball:** a flaming ball grows in the palm, then is thrown. Fire and smoke flipbooks, an explosion with a gouge and embers.
- **Frost Nova:** a crystal burst around the caster, like the frost reel's star burst. Solid crystals, white flash, mist, shards removed one by one.
- **Thunder Slam:** a fist strike with gold-and-white staging, world dim and a lightning pillar.

Each is recorded side by side with the reel moment it copies.

**Phase C: Rework the rest, about 2–4 sessions.**
- Spells are grouped by element, and several helpers work at once, each on its own files.
- Each spell gets its source (fists, hands or weapon), a pose for it, and the look rules from section 1.
- Each is recorded and checked against the rules.

**Phase D: Add more, the special ones with weapons.**
- These are the Legendary showcase spells and the 3-piece spells already in the approved list, for example Phoenix Dive, Thunderstorm, Magnet Orb and Solar Crush.
- They get conjured weapons and staged finishers.
- No new spells are invented; new ideas go to the owner first.

## 5. Model and effort

This work is long and visual, and it depends on judgement rather than a set recipe. A higher-effort setting helps most when:
- reviewing frames against the reels;
- choosing what to change;
- keeping many helpers consistent.

Recommendation: run Phases A–B at high or extra effort. Use Fable if your plan has it, for the review and look-judgement passes; it's the most capable model. Routine roll-out work in Phase C can go back to normal effort. Higher effort costs more usage per message.
