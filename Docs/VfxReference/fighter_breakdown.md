# VFX breakdown: "fighter" reference (Unreal portfolio piece)

Source: 631 frames, 60 fps, ~10.5 s, 640x360. A bare-handed martial-arts fighter vs. training dummies on a dark
blue checker floor. Timings below are in ms from the start of the clip (frame N = (N-1) x 16.7 ms).
Contact sheets (zoomed, full frame rate) sit next to this file.

## Weapon / hand effect

**No weapon at all: bare fists wrapped in energy.** After the power-up both forearms/fists carry a large
wispy flame (white when fresh, cooling to cyan-blue within ~300 ms, then a steady blue). Every strike's slash
trail comes off a limb (fist, forearm, kick). The "weapon" is the body plus energy, which maps well to a
wand-less wizard: the hands are the casting focus, and the hand flames are the persistent "I am powered up"
read. Two-tone palette everywhere: **gold/amber = physical force and impacts, cyan-blue/white = the character's
own energy.** Hit enemies turn **solid gold** (fresnel overlay) for 0.3-0.5 s.

Global look: dark, desaturated environment (value ~20-30 %), all effects additive HDR white cores with
saturated rims, heavy bloom. Plenty of empty dark space so the effects own the frame.

---

## 1. Power-up burst (f72-f110, 1183-1820 ms)  - see `fighter_powerup.jpg`

**Timeline.** No visible anticipation (the pose is held still ~200 ms before, which *is* the anticipation).
Impact on a single frame (f72). Peak 1183-1250 ms; sustain 1250-1500 ms; hand flames persist for the
rest of the combo.

| Layer | Look | Life / motion |
|---|---|---|
| Ground flash disc | Filled peach-white ellipse, radius ~1.5x character height, soft edge | Full on f72, gone by f76 (~65 ms) |
| Ground shock ring | Ring with a *jagged white electric rim* and a thin **dark brown/black outer edge** | Expands f74-f82 (~130 ms) to ~1.7x char height, thins and fades |
| Streak sparks | Long velocity-stretched gold streaks fired up/out in a fan | f72-f78; stretch shortens as they slow |
| Ember dots | Short gold dots, slow drift, slight gravity | f76-f100+, fade by ~1.7 s |
| Body glow | Two huge soft white bloom blobs at the hands, washing over the body | f77-f93, then shrink into the hand flames |
| Hand flames | Wispy flame flipbooks on fists, white -> cyan-blue | From f93, persistent |
| Floor light | Warm light pool under the character | Tracks the flash, fades with it |

**Probably made with:** a flat disc mesh with radial gradient (1-frame flash), a ring mesh with panning noise
eroding the rim, GPU sprites with velocity-aligned stretch, a flame flipbook attached to hand sockets, a point
light.

**Secret sauce:** the frame-one flash is the biggest, brightest thing, then everything *shrinks back* toward the
hands. The dark outline on the shock ring gives contrast against the bright floor glow.

## 2. Dash strike (f117-f136, 1933-2250 ms)  - see `fighter_punch.jpg` and the overview

- **Crescent shell:** a half-dome of swept streaks in front of the fighter (~1.3x char height), white core,
  orange-gold rim. Pops in on one frame (f117), holds ~3 frames, then smears/streaks backward and erodes
  by f130 (~200 ms).
- **Afterimage:** the fighter's silhouette is drawn as white-blue line streaks (ghost trail) along the path.
- **Speed lines:** thin straight white lines behind the dash, ~100 ms.
- **Hit reaction:** enemy goes solid gold (fresnel overlay) from f124, ~400 ms.
- **Ground dust:** grey-beige billowing smoke spreading along the ground from f125, lives ~1.5 s, slow expand
  and alpha fade. Neutral colour, so the gold and blue read on top of it.

## 3. Single punch hit (f138-f155, 2283-2570 ms)  - see `fighter_punch.jpg`

1. **Wind-up slash** f138-f139 (~35 ms): a tapered golden blade-shaped swoosh along the arm.
2. **Impact star** f140-f142 (~50 ms): white core, warm radial spikes, about the size of the enemy's torso.
3. **Electric splash** f143-f147 (~80 ms): blue-white jagged arcs spraying out of the impact.
4. **Spark spray** f147-f155 (~150 ms): small gold dots flung upward, gravity.
5. **Lightning tether** f148-f155: a thin jittering arc connecting fist and enemy.
6. Enemy gold overlay fades over ~250 ms.

**Secret sauce:** strict hand-off in time. Each layer lives 2-5 frames and the next takes over, so the hit
reads as one quick sequence: slash, flash, crackle, sparks.

## 4. Vortex gather + light pillar (f161-f232, 2670-3850 ms)  - see `fighter_vortex_pillar.jpg`

**Gather (f161-f189, ~470 ms).** Two comet heads (one blue, one gold) leave the fighter, curve outward and
wrap into a **horizontal ring of swirling ribbons** around fighter and enemy (radius ~1.5x char height).
White core, gold/blue rims, warm glow decal on the floor under the ring. At f175-f181 a **4-point orange star
glint** flashes at the fist: the "about to release" cue. Ring fades f183-f189 while the floor glow remains.

**Release (f191, 3167 ms).** A vertical **pillar of light** (white core, blue edges, ~3-4x char height) slams
down onto the enemy for ~4 frames, with a white ground burst.

**Aftermath (f193-f232, ~650 ms).**
- Upward crescent slash ribbons (blue and gold), scattered, rising and curling, ~250 ms.
- Sparks shooting up (blue-white streaks).
- **Dark rock chunks** (mesh debris) thrown up and out, with gravity.
- Blue/gold glowing crack decal on the ground.
- Wide ground smoke ring, ~1 s.

## 5. Flurry combo (f244-f360, 4050-6000 ms)  - see the overview and `v1_work/c2_flurry.png`

Repeated impacts every ~4-8 frames (70-130 ms):
- **Starburst** per hit: white core, violet/blue and gold spikes, ~0.8x char height, 4-6 frames each, a new
  random rotation each time.
- **Thin gold arc trails** sweeping around the pair (the arm/leg paths), ~150 ms each.
- **Dark ink-like swipe arcs** now and then (smoky black trails): negative-value accents.
- A **persistent warm floor light** under the brawl for the whole flurry.
- Blue/white dot sparks everywhere.

**Secret sauce:** rhythm and variety. No two bursts share a rotation, scale or colour mix, but the palette
never changes. The floor light gives one stable "ground" for the noisy bursts.

## 6. Finisher: orb charge -> spiral -> ring cage (f391-f449, 6500-7470 ms)  - see `fighter_orb.jpg`, `fighter_cage_rush.jpg`

**Scene dim (f391).** On one frame the whole environment drops ~40-50 % in brightness (exposure /
post-process darken, vignette). Background goes near black. Held until the rush ends.

**Orb (f392-f397, ~100 ms).** A sun-like sphere, radius ~1x char height, centred on the chest: white-yellow
core, big orange halo, a **jagged electric rim**, a 4-point star twinkle, and 2-3 crescent arcs orbiting.
Floor lit strongly (orange pool with a cross-shaped specular glint).

**Spiral unravel (f398-f409, ~200 ms).** The orb breaks into **curling flame tendrils** that spin like a
pinwheel/galaxy (gold wisps with smoke-like curl), crescent ribbons rotating, star at centre. Sparks fly
outward (stretched, gold and blue).

**Ring cage (f410-f433, ~400 ms).** Tendrils reorganise into a **sphere of crossed rings** (gyroscope)
with flame-eroded edges (gold), blue-white crackle inside, shrinking from ~1.5x char height to body size.
A lavender translucent ribbon sweeps around the feet.

**Compressed (f433-f449, ~270 ms).** Energy hugs the body: blue-white crackle on the arms, gold glow on the
body, the floor light still on. Tension before the release.

## 7. Rush + ground tear (f450-f610, 7480-10170 ms)  - see `fighter_cage_rush.jpg`, `fighter_ground_tear.jpg`

**Rush (f450-f457, ~120 ms).** Camera cuts in close; heavy motion blur and radial speed streaks; a huge white
spark spray; a big **gold arc shockwave** behind; a brief chromatic/blue edge on the smear. The fighter
crosses ~6-8 character lengths almost instantly.

**Coil tunnel (f458-f478, ~350 ms).** Along the whole path: **dozens of arching ribbon loops** (like a stretched
spring/slinky), white core, gold rim, some blue, plus a straight blue-white lance streak on the ground along the
path. The loops fade from the top/start first.

**Dust + debris (f458-f510).** Big grey-beige smoke clouds billowing either side of the path (~800 ms); dark
rock chunks and gold flakes thrown up, gravity, tumbling.

**Ground tear decal (f470-f570, ~1.7 s).** A dark scorched gouge along the path with **molten gold crack veins**
(lava-like, bright). It dissolves **front-to-back along the path** (erosion moving away from the fighter),
cracks dim from gold to orange to off.

**Enemy disintegration (f520-f605, ~1.4 s).** The gold-overlaid enemy breaks into gold embers/flakes that
drift up slightly and fade one by one; last embers gone at ~10.1 s.

**Secret sauce:** the longest-lived layer is the *quietest* (embers and cracks), so the eye gets a slow
"cool-down" after the loudest moment. Dark debris + dark gouge give the gold veins something to glow against.

---

## How it was probably made (Unreal / Niagara)

- **Meshes with panning/eroding textures:** shock rings, crescent shells, the ring cage, coil loops (a
  helix/arch mesh with a UV-panned gradient and a noise erosion mask driving alpha: `alpha = step(noise, life)`).
- **Ribbons:** limb slash trails, vortex ring, comet heads, the lance streak. Texture with a hot core line and a
  soft rim, UV-scrolled.
- **GPU sprites:** sparks with velocity-aligned stretch, ember dots, starbursts (flipbook or a single spike
  texture with random rotation and fast scale-up).
- **Flipbooks:** hand flames, smoke (lit smoke flipbook, probably 8x8), electric arcs.
- **Fresnel material overlay** on the enemy (gold hit flash), and a dissolve to embers (mesh-sampled particles).
- **Deferred decals:** ground flash, crack veins with emissive mask, scorched gouge, all with erosion fade.
- **Emissive HDR (values >> 1) + strong bloom;** dynamic point lights for the floor pools.
- **Post-process / camera:** exposure drop and vignette for the finisher, camera cut, motion blur, light shake.

## The secret sauce overall

1. **Value structure.** Environment dark and neutral; effects are white-hot at the centre and only saturated at
   the edges. Smoke is neutral grey-beige, debris is black. Nothing competes with the white.
2. **Two-colour language.** Gold = force/impact, blue = the fighter's energy. Every effect uses both, in that
   role, so it all reads as one character.
3. **Timing contrast.** Impacts are 1-3 frames of peak, then long soft tails (smoke, embers, decals 1-2 s).
   Fast in, slow out.
4. **Layer hand-off.** Slash -> flash -> crackle -> sparks -> dust, each 2-5 frames, staggered.
5. **Floor lighting.** Every big effect lights the floor; it grounds the effect and makes it feel physical.
6. **Dark accents.** Black outline on shock rings, black ink swipes, dark rocks and scorch: contrast for the gold.
7. **Big moment staging.** The finisher dims the world, gives a long readable charge (~1 s), then releases in
   ~120 ms, then cools down for ~2.5 s.

---

## Rebuilding it in Roblox

### What Roblox cannot do, and the workaround

| Missing | Workaround |
|---|---|
| Custom shaders (erosion/dissolve, fresnel, UV panning on meshes) | Bake erosion into **flipbook textures** (ParticleEmitter FlipbookLayout 4x4 / 8x8); for meshes, swap Decals/Textures each frame, or tween `Transparency` + `Size`; Beams *can* scroll (`TextureSpeed`) |
| HDR emission > 1 | `LightEmission = 1` plus `Brightness` (Beam/Particle up to ~10) and stacking 2-3 additive layers; Neon material for solid cores |
| Real distortion / heat haze | A faint additive ring + a quick `FieldOfView` punch; or a ParticleEmitter with a refraction-look texture (subtle). Do not rely on it |
| Strong bloom | `Lighting.Bloom` is limited: Intensity ~0.6-1, Size ~24-40, Threshold ~0.9-1.2 (tune so only effects bloom). Paint soft glow halos *into the textures* instead |
| Deferred decals with emissive cracks | Flat MeshPart (or Part with Decal/Texture) slightly above the ground, Neon or a transparent emissive texture; fade with Transparency tweens; swap textures for a 3-4 step "erosion" |
| Motion blur | `BlurEffect` Size 6-12 for 80-120 ms, plus streak particles and a camera FOV kick |
| Per-pixel fresnel on enemies | **Highlight** (FillColor gold, FillTransparency ~0.3, OutlineColor white), tween off over 0.3-0.5 s |
| Mesh-sampled disintegration | Emit gold ember particles from the character's parts (one emitter per limb, Shape = Box) while fading the body |

### Recipes per effect

**Power-up burst**
- Ground flash: flat cylinder MeshPart, Neon, peach `#FFD9B0`, Size 0.1 x 6 x 6 studs (char ~5 studs); tween
  Transparency 0 -> 1 in 0.07 s. A PointLight (Range 16, Brightness 5, warm) fading over 0.3 s.
- Shock ring: a ring mesh (Blender torus flattened, or an annulus plane) with a texture that has a white jagged
  inner rim and a dark outer edge; tween Size x1 -> x2 and Transparency 0.2 -> 1 in 0.13-0.2 s. Make 3 texture
  variants for randomness.
- Streak sparks: ParticleEmitter, `Orientation = VelocityParallel`, `Squash` from 2-3 down to 0 over life (long
  -> round), Speed 30-50, Lifetime 0.15-0.3, `LightEmission 1`, colour white -> gold, `:Emit(40)`.
- Embers: second emitter, small, Speed 5-10, Acceleration (0,-10,0), Lifetime 0.6-1.2.
- Hand flames: Attachment on each hand with a flame **flipbook** ParticleEmitter (8x8, LockedToPart = true,
  ZOffset 1), ColorSequence white -> `#7FD0FF`, Rate 30-40; plus a small PointLight (blue, Range 6).

**Strike slash / punch hit**
- Limb slash: a **Trail** between two Attachments on the forearm (or a pre-shaped crescent MeshPart tweened
  along the swing). Texture: hot white core line, gold soft rim, transparent tail. Lifetime 0.1-0.15.
  LightEmission 1, FaceCamera false for a blade look.
- Impact star: ParticleEmitter with a spike-star texture, `:Emit(1-2)`, Lifetime 0.07-0.1, Size 0 -> 4 studs
  (fast), random Rotation, LightEmission 1. Second emitter of tiny white flash under it.
- Electric splash: flipbook of 4-8 arc frames, Lifetime 0.1, blue `#9FD8FF`.
- Tether: a **Beam** between fist and target Attachments, `Segments` 10, lightning texture, `TextureSpeed` high,
  randomise `CurveSize0/1` each frame for jitter, 0.15 s.
- Enemy: Highlight gold, 0.3 s fade. Camera shake 0.1 s small.

**Vortex ring**
- 2-3 **Beams** arranged as arcs (CurveSize0/1 make each one a quarter-circle) or a pre-made spiral/torus mesh
  rotated with a Heartbeat loop (60-120 deg/s), texture with white core and gold/blue rims. Fade by tweening
  Beam `Transparency` sequence or swapping texture.
- Floor glow: flat Part with a radial-gradient Decal (additive look via a light-coloured texture on black =>
  use a ParticleEmitter with `Orientation = VelocityPerpendicular` pointing up instead, since particles support
  LightEmission and Decals don't).
- Star glint: one 4-point star particle, Lifetime 0.2, Size pulse.

**Light pillar**
- Tall Neon cylinder (white core) inside a larger, more transparent ForceField-material cylinder (blue edge);
  tween XZ scale 0 -> 1 -> 0 over 0.07 / 0.15 s. Or two FaceCamera Beams from sky to ground with a soft vertical
  gradient texture. Add a ground burst particle and a bright PointLight.
- Debris: 6-10 small dark rock MeshParts (Blender low-poly), unanchored, given random upward
  AssemblyLinearVelocity, Debris:AddItem after 1.2 s, fade by Transparency.

**Finisher orb / spiral / cage**
- Scene dim: tween `ColorCorrectionEffect.Brightness` to -0.25 and `Contrast` +0.2, `Saturation` -0.2 over
  0.05 s, restore after the rush over 0.5 s. Optional `Lighting.ExposureCompensation` -1. This is the biggest
  single win and is cheap.
- Orb: Neon sphere (white-yellow, small) + 2 larger particle glow sprites (orange halo, LightEmission 1) + a
  jagged ring sprite billboard. PointLight Range 20, Brightness 8, orange.
- Spiral: a **swirl flipbook** particle (painted in Blender/Krita as 16 frames of curling tendrils) at 1-2
  instances rotating opposite ways, plus crescent Beams orbiting.
- Ring cage: 3-4 ring MeshParts (torus with flame-edged texture via SurfaceAppearance ColorMap with alpha,
  or Decal on a flat annulus) at different tilts, each spinning on its own axis, Size tweening 1.5x -> 0.3x
  over 0.4 s with Quad easing in.

**Rush + ground tear**
- Rush: teleport/tween the character, camera FOV 70 -> 90 -> 70 over 0.15 s, `BlurEffect` Size 10 for 0.1 s,
  a burst of VelocityParallel streak particles with big Squash, a gold crescent shockwave mesh.
- Coil tunnel: pre-place 12-20 **arch Beams** along the path (each Beam = one arch, `CurveSize` positive to bow
  upward), or one helix MeshPart made in Blender. Spawn them staggered 10-15 ms apart along the path. Fade start
  to end with Transparency tweens.
- Dust: 2 smoke flipbook emitters along the path, `LightEmission 0`, grey-beige, Lifetime 1-1.5, Size 4 -> 10,
  Transparency 0.4 -> 1.
- Ground tear: 4-6 flat MeshParts tiled along the path, each with a dark scorch Decal and a second slightly
  raised layer with a **gold crack texture** (use a SurfaceGui with an ImageLabel, `LightInfluence = 0`,
  `Brightness` 2-3 for a glow that ignores lighting). Fade segment by segment from the fighter end outward, then
  dim the cracks gold -> orange -> off by changing ImageColor3 and ImageTransparency.
- Enemy disintegration: Highlight gold, then emit gold ember particles from each body part while tweening
  part Transparency to 1 over 1 s.

### Textures and meshes to make in Blender
- Spike starburst (white core, soft gold spikes), 4 variants.
- Jagged electric ring (white rim, dark outer edge), 3 variants.
- Slash/trail strip: white core line, gold soft rim, tapered.
- Electric arc flipbook 4x4; hand flame flipbook 8x8; smoke flipbook 8x8; tendril swirl flipbook 4x4.
- Gold crack-vein decal (transparent PNG) and dark scorch decal.
- Meshes: thin crescent shell, flat annulus, torus ring, helix coil, 5 low-poly rocks.

## Top lessons for our game
1. Dark, low-saturation arenas make energy effects look premium; keep the environment value low.
2. One-frame peak, long soft tail. Never fade in an impact.
3. Use a two-colour language per element (core colour + rim colour), white at the very centre.
4. Light the floor under every big effect (PointLight + ground glow).
5. Stage finishers: dim the world, long readable charge, ~100 ms release, ~2 s cool-down.
