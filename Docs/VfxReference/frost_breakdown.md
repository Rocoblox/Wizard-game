# VFX breakdown: "Advanced Frost / Ice VFX" (Unreal pack preview)

Source: 3488 frames, 30 fps, ~116 s, 320x180 (low res, so fine detail is inferred). Timings are in ms from the
start of the video (frame N = (N-1) x 33.3 ms). Effect durations are given as **relative ms** (0 = first visible
frame of the effect). Zoomed contact sheets of the key moments sit next to this file:

| Sheet | Shows |
|---|---|
| `frost_star_burst.jpg` | Crystal star burst: charge, the 2-frame formation, the white flash cooling to cyan, the hold with rising wisps |
| `frost_ice_wave.jpg` | Travelling ice-spike wave, including the tail-chasing retraction |
| `frost_nova_encase.jpg` | Frost nova: wind-ribbon charge, white ground flash, spiky crystal cluster encasing the caster |
| `frost_orb_impact.jpg` | Frost orb hit: the orb turns into crystal chunks, a white ground shock ring, scattering debris |
| `frost_ice_rain.jpg` | Ice rain circle: telegraph ring, falling icicles, frost building up, fade |
| `frost_comet_impact.jpg` | Ice comet: fall, white dome flash with ray spikes, frost smoke, ground crack decal |

Video structure: 0-13 s asset gallery (all crystal types at once, then stills), 13.4-41.7 s a character casts
spells, 42-80 s ground effects without a character, 81-86 s freeze + shatter on a target, 86-116 s low-angle
and close-up gallery (ground swirl, ice walls, crystal "lotus" clusters).

---

## The global look (applies to every effect)

- **Value structure: navy world, cyan body, white edges.** Floor and sky are dark desaturated navy (~#0A1628,
  value 10-15 %, faint hex-grid). Crystal bodies are mid cyan (~#3FA9D0 to #6CC8E6), facet edges, tips and the
  base are near white (~#DFF8FF), the inside of facets darker teal (~#1D6E8F). Frost mist is pure white where
  it is dense. **No dark outlines and no black inside the effects**: everything is in the 40-100 % value range,
  against a 10 % background.
- **One accent hue: lavender/pink (~#D8B8F0)**, only on fast-moving things: the tips of spikes while they shoot
  up, the head of the ice wave, the speed streaks of the freeze. It reads as "chromatic speed" and is a big part of
  why it does not look like flat blue.
- **Every big moment flashes overexposed white first and then "cools" to cyan in 150-250 ms.** Same rule as
  the fighter reference: hot white on frame 1, colour after.
- **The camera exposure drops when a big effect appears**: the background goes from blue-grey to near black on
  the formation frame (Unreal eye adaptation). The effect seems even brighter because everything else gets darker.
- **The crystals are mostly opaque.** There is little real refraction or see-through. They read as a solid,
  slightly emissive cyan material with bright facet edges and a frosty white base. Good news for Roblox, because
  it means we do not need glass.
- **Fast in, slow hold, fast out:** formation 70-130 ms, hold 1.5-2 s, disappearance 170-400 ms.
  Nothing fades out slowly with a linear alpha fade.

---

## 1. Crystal Star Burst ("frost cross")  - f421-f532 (14.0-17.7 s), repeated f580-f700

Giant 4-armed crystal star bursting out of the ground around the caster. See `frost_star_burst.jpg`.

**Timeline (rel. ms, 0 = 14 400 ms)**

| Phase | Rel. ms | What happens |
|---|---|---|
| Charge | 0-730 | Caster crouches. Tiny sparkle motes pop at ~1 character height around the caster, 2-4 thin white curved ribbon arcs whip around and over the caster; a small frost puff at the feet at ~600 |
| Formation | 800-870 | Arms appear in **2-3 frames** at ~70 % length on frame 1 (motion-blurred, lavender tips), full length on frame 2 |
| Flash | 870-1000 | Whole star overexposed white with a large bloom halo; the background drops to black |
| Cool-down | 1000-1070 | White -> cyan, facet structure becomes visible |
| Hold | 1070-2630 | Static crystals. Thin white streak-ribbons rise vertically from the centre (1 100-2 400), small ice chips get thrown sideways off the arms and drift |
| Dissolve | 2630-2830 | Crystals ramp up to white (emissive ramp ~170 ms), then **all crystal meshes vanish on one frame** |
| Mist erode | 2830-3100 | Frost mist in the shape of the arms stays and erodes with noise into wisps |
| Residue | 3100-3300 | Faint dark-blue ground stain fades |

**Layers**

| Layer | Look | Size / motion | Exit |
|---|---|---|---|
| Crystal arms (4) | Each arm = a fan of 6-10 long blade shards, overlapping like feathers, angled outward/up | Each arm ~3-3.5 character heights long, total span ~7 char. Grows from the centre out | Emissive to white, then hidden |
| Frost fringe | White wispy mist sprites lining both edges of every arm | Static, slight boil | Stays after the crystals, noise-erodes |
| Rising wisps | 6-12 thin white curved streak ribbons rising from the centre | Up to ~3 char heights, rise and curl over ~1.3 s | Thin out and fade |
| Ice chips | Small cyan flakes | Thrown sideways from the arms, slow, slight gravity | Shrink |
| Charge arcs | Thin bright curved ribbons + sparkle dots | Orbit the caster, ~1 char radius | Absorbed at formation |
| Ground flash | Soft white glow under the centre | Formation frames only | Fast fade |

**Probably made with:** static crystal meshes with the pivot at the base, scale tween from 0 (or a world-position
offset/vertex animation that pushes them out of the ground), an emissive parameter driven by a curve, a
dissolve mask for the mist, ribbon emitters for the wisps, sprite smoke for the fringe.

---

## 2. Ice Wave (travelling spike line)  - f762-f832 (25.4-27.7 s), repeated f857-f930

A wave runs along the ground away from the caster and leaves a line of forward-leaning spikes behind. See
`frost_ice_wave.jpg`.

**Timeline (rel. ms, 0 = 25 430 ms)**

| Phase | Rel. ms | What happens |
|---|---|---|
| Cast | 0-70 | Frost puff at the caster's hand |
| Run | 70-730 | Bright white-lavender "head" (mist ball + flash) travels ~5-6 char heights; spikes erupt right behind it |
| Full line | 730-1070 | Whole line standing; white curved ribbon arcs whip over it (wind slashes) |
| Retract | 1070-1870 | Spikes disappear **in the same order they appeared** (tail chases the head), at about the same speed as the head |
| Last spike | 1870-2200 | The biggest end spike stays alone for ~300 ms, shrinks into a small shard, pops |

**Layers**

| Layer | Look | Notes |
|---|---|---|
| Spikes | Tall thin shards, leaning ~40-50° in the travel direction, 0.5-0.8 char heights, **bigger towards the end** | 2-4 per row, slight random yaw |
| Head | White mist blob + flash with a lavender tint | Moves at constant speed, ~8 char heights/s |
| Base mist | White frost along the whole line | Erodes away with the spikes |
| Wind arcs | 3-5 thin white curved ribbons over the line | Short life (~200 ms each) |
| Shard tip smears | Lavender, velocity-stretched streak on each spike tip as it shoots up | 1-2 frames |

**Probably made with:** a spline or a moving spawner that spawns mesh particles (spike meshes) with a short
scale-up, each spike with the same life so they die in spawn order (FIFO). That is why the retraction looks like
the tail chasing the head.

---

## 3. Frost Nova / Ice Encase  - f969-f1095 (32.3-36.5 s)

The caster charges with a wind spiral and then bursts into a spiky crystal cluster that encases them. See
`frost_nova_encase.jpg`.

**Timeline (rel. ms, 0 = 32 270 ms)**

| Phase | Rel. ms | What happens |
|---|---|---|
| Charge 1 | 0-400 | A 4-point star glint appears ~1 char height above the head; a ground swirl decal starts rotating around the feet |
| Charge 2 | 400-1430 | A light orb grows above the head (~0.5 char), sparkle motes converge, bright wind ribbons loop around the caster in a vertical tornado/sphere |
| Collapse | 1430 | Ribbons and orb gone, small white puff at the feet |
| Ground flash | 1500 | Flat overexposed white **disc on the ground**, radius ~1 char height |
| Formation | 1570-1630 | Spiky sunburst crystal cluster, overexposed white, big halo, diameter ~2.5 char heights |
| Cool-down | 1630-1830 | White -> cyan; teal frost mist spills outward along the ground |
| Hold | 1830-3600 | Static cluster, a few chips drift out |
| Shatter | 3600-3930 | Shards **pop one by one** (one or two per frame): each goes white for 1-2 frames, then disappears. The last tall shard lingers as a white spear |
| Residue | 3930-4230 | Small bright ground glow, then a dim stain |

**Layers:** star glint sprite, rotating ground swirl decal, wind ribbons (2-4, curved, white), gathering
orb (additive sprite + sparkle motes moving inward), ground flash disc, crystal cluster (~15-20 shards in a radial
burst, tips outward, longer upward), frost mist base, chips.

**Secret detail:** the charge is **blue-on-blue and low-contrast** (white ribbons, but thin and sparse), so that
the white disc flash is the first big bright shape. The charge takes 1.4 s, the payoff 130 ms.

---

## 4. Frost Orb + shatter impact  - f1148-f1255 (38.2-41.8 s)

A big, slow sphere is thrown. On impact it turns into crystal chunks and a ground shock ring. See `frost_orb_impact.jpg`.

**Timeline (rel. ms, 0 = 38 270 ms)**

| Phase | Rel. ms | What happens |
|---|---|---|
| Spawn | 0-70 | Small orb at the hand |
| Flight | 70-1830 | Slow (~3-4 char heights/s), orb grows from ~0.5 to ~1.8 char heights diameter |
| Impact | 1870 | Orb replaced on one frame by a clump of rounded crystal chunks + mist |
| Shock ring | 1970-2330 | White filled disc on the ground -> ring expanding to ~2.5 orb diameters, turning teal and fading |
| Scatter | 2000-3000 | Chunks fly radially outward with slight gravity, tumbling, getting smaller |
| End | 3000-3430 | Last chips shrink away |

**Orb layers:** sphere with a **bright white fresnel rim and a darker blue interior with swirling noise**
(panning/distorted texture), a long smoky mist trail (~3 orb diameters, white-blue), a bright **crescent wind
slash** curving under/in front of the orb, a few sparkles. Near impact the interior shows big dark-blue swirl bands
(the noise is very visible when it is close to the camera).

---

## 5. Ground crystal paths (line, S-curve, fan)  - f1270-f1800 (42.3-60 s)

Same building block as the ice wave, without a caster: crystals erupt along a path, hold, and retract in spawn
order.

| Variant | Growth | Hold | Retract | Shape |
|---|---|---|---|---|
| Straight line (42.3 s) | ~400 ms | ~600 ms | ~600 ms | Dense band of angled spikes, white mist base |
| S-curve (48.5 s) | ~770 ms over ~6 char heights | ~200 ms | ~1 100 ms, start end first; last spike lingers ~200 ms | Spikes tilt with the path tangent |
| Fan / wedge (54.6 s) | ~600 ms spreading outward from the origin | ~400 ms | ~1 000 ms front to back; chips thrown as spikes sink | Big cone-shaped spikes, tips smeared lavender while growing |

Retraction looks like **each spike sinking/shrinking with a white flash on the tip** plus small chips, never a
fade. Between the effects a soft white "ground glow" spot sits on the floor (probably a scene light, not part of the effect).

---

## 6. Ice Rain circle  - f1825-f2015 (60.8-67.1 s, two casts)

See `frost_ice_rain.jpg`.

**Timeline (rel. ms, 0 = 64 730 ms, second cast)**

| Phase | Rel. ms | What happens |
|---|---|---|
| Telegraph | 0-130 | Ring fades in: thin double-line circle with small dash/tick marks on the rim, faint inner glow |
| Rain | 70-1330 | ~20-30 icicles fall from above, long teal teardrops each with a thin white streak trail |
| Build-up | 330-1000 | Each hit leaves the icicle **stuck upright in the ground** + a white frost patch; the patches merge into a white frost carpet |
| Hold | 1330-2000 | Carpet + spikes + ring, chips scattered at the rim |
| Fade | 2000-2330 | Ring thins into a dashed outline, everything desaturates and fades together |

**Layers:** ring decal (radius ~2.5-3 char heights), icicle meshes (velocity-aligned, ~0.6 char heights long),
streak trails, impact mist puffs, frost carpet (noise-masked white decal growing), stuck spikes, chips.

---

## 7. Ice Comet impact  - f2040-f2160 (single), f2177-f2295 (double), f2315-f2420 (triple)

See `frost_comet_impact.jpg`.

**Timeline (rel. ms, 0 = 68 000 ms)**

| Phase | Rel. ms | What happens |
|---|---|---|
| Fall | 0-400 | Rounded white-cyan ice head at ~45°, flame-like icy wisp trail (a "blue fireball"), sparkle bits |
| Impact flash | 430-630 | Overexposed white **squashed dome** on the ground + ~10 thin cyan light rays sticking out of the dome rim, upward/outward |
| Frost smoke | 630-1300 | Billowing white cauliflower smoke expands ~1.3x, then darkens to grey-blue and erodes |
| Crack decal | 1000-3800 | Revealed under the smoke: bright cyan **cracked-ice vein web** with small crystal bits, ~1.5 dome radii |
| Exit | 3800-3900 | Decal shrinks/pops out |

The double/triple variants are the same effect offset by ~100 ms each. The overlap is what makes them look big.

---

## 8. Freeze target + shatter  - f2494-f2580 (83.1-86.0 s)

A target (grey cylinder) gets encased in ice; a frost orb then hits the block and it shatters.

| Phase | Rel. ms (0 = 83 130) | What happens |
|---|---|---|
| Converge | 0-70 | Lavender-white **speed streaks converge** on the target from all around, small chips |
| Encase | 70-170 | ~8 chunky rounded ice cubes appear around the target, overexposed white |
| Cool | 170-400 | -> pale cyan, semi-opaque; white frost webbing + mist at the back/base |
| Hold | 400-1330 | Static ice block (~2x target size) |
| Orb hit | 1330-1600 | Orb collapses into a bright **crescent shock ring** at the contact side + chips |
| Shatter | 1930-2670 | Blocks flash white and pop **one at a time** (~70 ms apart); the base mist fades last |

---

## 9. Ground frost vortex (gallery, f3100-f3210, ~104-107 s)

A flat galaxy-like spiral of curved white-cyan streak ribbons on the ground, ~4 char heights wide, slowly
rotating (~60-90°/s), with twinkling sparkle dots. Used as an aura/zone marker (and smaller as the nova's charge
swirl). Gallery also shows: crenellated low ice walls, "lotus" crystal clusters (radial ring of 10-14 blades
around a white mist core), single shard clusters, frost puffs, ice cubes.

---

## How the ice material probably works (Unreal)

From the gallery close-ups (f2886-f2889, "lotus" cluster and shard cluster):
- **Base colour/emissive:** mid cyan, unlit or nearly unlit (the shading does not follow the scene light much).
- **Facet edges and silhouette: bright fresnel rim** (near white). Also a bright line along the central ridge of
  each blade: probably a **baked edge/curvature mask** or a vertex-colour edge, not only fresnel.
- **Gradient along the length:** brighter at base and tip, darker teal in the middle of a facet. Probably a UV-V
  gradient multiplied in.
- **Frosted noise:** soft cloudy breakup on the inside of faces (panning or static noise texture, low contrast).
- **Depth fade at the base** where crystals meet the ground and the white mist, so no hard intersection line.
- **Emissive multiplier parameter** driven over lifetime: x5-x10 at birth (white flash), x1 during hold,
  up again just before death.
- Real refraction is barely visible. The "premium ice" look comes from the edge masks plus the white mist, not
  from glass.
- Growth: scale from the base pivot (mesh particles with a size-over-life curve with overshoot), or WPO.
  Death: emissive ramp + instant kill, with the soft mist sprites carrying the transition.

---

## The secret sauce

1. **Overexposed white birth frame, then cooling.** Every crystal is white for 1-3 frames, then cyan. With a
   darker scene exposure it looks like a lot of energy.
2. **The mist does the transitions.** Crystals pop in and pop out hard (no fading of solid meshes); soft white
   mist sprites at the base hide the pop and stay ~300 ms longer than the crystals.
3. **Bright edges, mid-value bodies, dark world.** Three clear value steps, no black inside the effect, no
   saturated dark blue on the crystals themselves.
4. **Lavender speed accent** on growing tips and fast heads. One extra hue = depth.
5. **Ordered (FIFO) disappearance.** Lines retract in spawn order, clusters pop one shard at a time. Nothing
   just fades out, which keeps the ending readable and "physical".
6. **Thin white ribbons** (charge arcs, wind slashes, rising wisps) give motion and air around otherwise static
   crystals.
7. **Shape design:** long tapered blades with a strong silhouette (feather fans, sunbursts, lotus rings),
   tips always pointing outward/forward along the motion.
8. **Long readable charge, tiny payoff time.** Charges take 0.7-1.4 s, formations take 70-130 ms.

---

## Rebuilding it in Roblox

### What Roblox cannot do, and the workaround

| Unreal feature | Roblox limit | Workaround |
|---|---|---|
| Custom shaders (fresnel, edge masks, panning noise on meshes) | No custom shaders | **Bake** the facet gradient + edge highlight + frosty noise into a SurfaceAppearance ColorMap in Blender (bake a "fake lit" look). Use the emissive mask (`EmissiveMaskContent`/`EmissiveStrength`/`EmissiveTint`, if available in your Studio build) to make the edges glow. Add a `Highlight` for a real silhouette rim |
| Emissive parameter over life (white flash -> cyan) | Can't animate a material parameter, except emissive strength (if available) | Tween a `Highlight` (FillColor white, FillTransparency 0 -> 1, ~150 ms) on the crystal model: instant white flash then cool down. Alternative: a second **Neon white copy** of the mesh, slightly larger, Transparency 0 -> 1 |
| Refraction | Glass only refracts lightly and **hides transparent things/particles behind it** | Don't use Glass. The reference is mostly opaque anyway: opaque SmoothPlastic + SurfaceAppearance |
| Strong HDR bloom | `Lighting.Bloom` is global and soft | Bloom Threshold ~0.9-1.2 so only Neon/LightEmission glows; add a soft **glow billboard particle** (LightEmission 1) behind every cluster; Neon inner core meshes |
| Eye-adaptation darkening | None | Client `ColorCorrectionEffect`: tween Brightness -0.1, Contrast +0.15 for ~300 ms on big formations (only for the local player near the effect) |
| Mesh particles (spikes, chunks) | ParticleEmitter only emits sprites | Spawn MeshParts from a client pool and tween them (CFrame/Size). For many small chips use sprite flipbooks of shard pictures |
| Transparent mesh sorting | Overlapping transparent meshes flicker | Keep crystals at Transparency 0. Use transparency only on particles/decals/beams |
| Dissolve masks | No per-pixel dissolve on meshes | Hide the crystal on one frame behind a burst of mist + white flash (that is what the reference does too) |
| Ground decals with depth fade | Decals on flat parts, no soft intersection | A flat MeshPart plane (or 0.05-stud part) with a `Decal`/`Texture`, CanCollide/CanQuery off, 0.05 studs above the ground, Transparency tween. Or particles with `Orientation = VelocityPerpendicular` and Speed 0 pointing up to lay sprites flat |

### Building blocks (make once, reuse in every ice spell)

1. **Spike meshes (Blender):** 6-8 variants of faceted, tapered blades (4-6 sided, slightly bent), **pivot at the
   base**, low poly (<150 tris). Plus 3 "rounded cube" chunks and 3 flat flakes. Bake per mesh: vertical
   gradient (bright base and tip), white edge/ridge lines from a curvature/bevel bake, faint cloudy noise ->
   ColorMap (cyan) + emissive mask (edges). One 512 px atlas for all.
2. **Spawn-grow function (client):** `growSpike(cf, height, delay)` -> clone from pool, Size Y = 0.05, tween
   to full in 0.08-0.12 s with `Enum.EasingStyle.Back` (overshoot), keep the base in place (set CFrame each step or
   tween a CFrame offset of height/2). At the same moment: a white Highlight flash (150 ms) and a lavender streak
   particle on the tip (`Orientation = VelocityParallel`, Squash, Lifetime 0.08-0.12, colour white->#D8B8F0).
3. **Kill function:** Highlight/emissive to white over 120 ms, hide on one frame, emit 6-10 mist puffs + 3-5
   chips at that spot. Never fade the mesh slowly.
4. **Frost mist emitter:** smoke flipbook 8x8 (from Blender/EmberGen or a hand-painted 4x4), white -> pale
   cyan, `LightEmission` 0.3-0.5, `LightInfluence` 0, Size 2-6, Transparency 0.2 -> 1, Rotation random,
   RotSpeed +-20, Drag 3, Lifetime 0.6-1.2. Emitted with `:Emit(n)` at birth and death.
5. **Ribbon arcs:** `Beam` with a thin streak texture (white core, transparent edges), `CurveSize0/1` animated,
   LightEmission 1, Width 0.2 -> 0. Or `Trail` on an attachment that you spin with a tween (good for charge arcs
   and rising wisps).
6. **Ring/disc decals:** flat plane MeshPart textures: soft white disc, thin ring with dash ticks, cracked-ice
   vein web, spiral streak swirl. Tween Size for expansion, Transparency for fade.
7. **Light:** a cyan `PointLight` (Brightness 3-6, Range 12-20) at the centre, tweened with the flash.

### Recipes per effect

| Effect | Roblox recipe |
|---|---|
| **Star burst** | Charge: 2-3 Trails on spinning attachments + sparkle particles (0.7 s). Formation: 4 arms x 6-10 spikes, all spawned within 2 frames with growth 0.08 s, rotated outward like a feather fan; ColorCorrection dip + PointLight flash + Highlight white -> cyan in 0.2 s. Hold: rising wisp Trails/Beams. Death: white flash 0.15 s, hide all, mist emitters along each arm `Emit(30)`, decal stain fades 0.5 s |
| **Ice wave** | Server sends start, direction and length; client moves a "head" attachment (white mist + light) at ~8 char/s and calls `growSpike` every 0.05 s behind it, leaning 45° forward, bigger towards the end. Every spike has the same life (~1.1 s), so they die in spawn order. A few Beam wind arcs over it |
| **Frost nova** | Ground swirl decal rotating (tween Orientation), glint sprite above the head, Trails spinning on 3 attachments around the caster (1.4 s). Then the white ground disc (1 frame, Size tween), 15-20 radial spikes in 1-2 frames, mist spill (VelocityPerpendicular sprites). Death: spikes killed one by one with 20-30 ms between them |
| **Frost orb** | Projectile: Neon inner sphere (dark-ish cyan) + outer ForceField sphere (gives a moving fresnel-like shimmer) + `Highlight` OutlineColor white for the rim; Trail/particle mist tail; a crescent Beam or flipbook slash under it. Impact: hide the orb, spawn 8-12 chunk MeshParts tweened outward + down (client-side, not physics), ring decal expanding 0.35 s, mist puff, light flash |
| **Ground paths** | Same as the ice wave along a set of points (Bezier for S-curves, wedge for the fan) |
| **Ice rain** | Ring decal (tick marks) fades in 0.13 s; every 40-60 ms an icicle MeshPart falls (tween 0.15 s from ~20 studs up, Trail on it), on landing it stays as a spike + mist puff + frost patch decal (random rotation, grows). End: everything white-flashes and dies within 0.3 s |
| **Ice comet** | Falling head: Neon chunk + flame-like flipbook particles in a trail. Impact: half-sphere MeshPart Neon white, Size tween squash (wide and flat) + ~10 ray Beams/streak particles (VelocityParallel, upward) for 0.2 s; smoke flipbook (cauliflower) 0.7 s; crack decal 2.5-3 s then shrink 0.1 s |
| **Freeze / encase** | Converging lavender streak particles (spawn on a sphere shell, negative speed or `Acceleration` towards the centre) for 0.1 s, then 6-10 rounded-cube MeshParts around the target with a Highlight white -> cyan. Shatter: kill cubes one at a time 70 ms apart, chunk sprites + mist |
| **Ground vortex** | 2-3 stacked plane MeshParts with spiral-streak textures rotating at different speeds (one counter-rotating), additive look with LightEmission-style bright texture, sparkle particles |

### Performance notes (10-player servers)

- Do all visuals on the **clients** (server only says "spell X at CFrame Y, time T"; the server still decides hits).
- Pool MeshParts (spikes, chunks) instead of cloning each cast. Rough budget per big spell: 40 MeshParts,
  ~200 live particles, 6 beams/trails, 1 light, 1 Highlight (Roblox renders max 31 Highlights at a time).
- Particles: use `:Emit(n)` bursts rather than high Rate emitters.

---

## Top lessons for our game

1. **Flash white, then cool to colour in 150-250 ms.** Use a Highlight or a Neon overlay for this. It is the
   cheapest "premium" trick.
2. **Opaque crystals with baked edge highlights beat glass.** Bake the facet gradient and the white edges in
   Blender, avoid Glass and stacked transparent meshes.
3. **Pop meshes in and out hard and let mist cover the transitions.** Never slowly fade a solid crystal.
4. **Die in spawn order (FIFO) or one by one.** Lines retract from the caster side, clusters lose a shard per frame.
5. **Three values only: dark world, mid-cyan body, white edges and mist. Plus one accent hue (lavender) on speed.**
   Keep the arena dark enough for the effects to work, and give the camera a short exposure dip on big hits.
