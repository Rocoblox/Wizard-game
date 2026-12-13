# Unity game-effect portfolio – VFX breakdown

Source: a Unity "Game Effect Portfolio" reel (640x360, 30 fps, 1822 frames, about 61 s). It has 10 skills on
stand-in characters on a grey checker floor, then an "Enchant" weapon showcase and the credits. All times below are
from the start of the video (frame N = N x 33.3 ms). Durations are measured frame by frame.

Key-moment sheets (each tile is labelled with its frame and ms):

| Sheet | What it shows |
|---|---|
| ![](unity_crimson_cross_impact.jpg) `unity_crimson_cross_impact.jpg` | Crimson Cross: the X-shaped ground slash, f107-130 one frame per tile |
| ![](unity_arcane_orb_lightning.jpg) `unity_arcane_orb_lightning.jpg` | Arcane Orb: star flash, then the orb and vortex, then the lightning strike, f191-226 |
| ![](unity_meteor_explosion.jpg) `unity_meteor_explosion.jpg` | Meteor Rain: cast circle, falling meteors, explosion and magma decal, f605-640 |
| ![](unity_violet_spear_finisher.jpg) `unity_violet_spear_finisher.jpg` | Violet Spear: spin finisher, flat ring slash and grey wind crescents, f829-864 |
| ![](unity_solar_lance_thrust.jpg) `unity_solar_lance_thrust.jpg` | Solar Lance: charge ball, star flash, white-hot lance with spiral rings, f959-1000 |
| ![](unity_ice_spire_eruption.jpg) `unity_ice_spire_eruption.jpg` | Ice Spire: crystal falls, ice cluster erupts, holds, shatters, f1101-1136 |

---

## Global observations (true for almost every skill)

- **The palette is two colours plus white.** Every element has a white or near-white core and one saturated hue
  only at the rim and in the glow halo (red, blue, green, orange, purple, gold). The core is never the saturated
  colour. That is what makes the effects read as "hot" instead of "plastic".
- **A star flash on the release frame.** Blue Orb, Arcane Overhead, Green Arrow, Solar Lance and Ice Spire all open
  with a 4-point lens-flare star (a long horizontal streak plus a short vertical one). It covers up to the whole
  screen width and lasts **2-3 frames (66-100 ms)**. It hides the moment the effect "spawns".
- **Contrast through darkness.** Most skills add something dark: black smoke wisps (Crimson Cross), a black scorch
  decal (Arcane Orb), black-cored beams (Blood Orb), dark radial debris (Hammer), dark smoke (Meteor). Ice and Blood
  Orb also dim the whole scene/ambient light while they play. Glow only looks bright next to dark.
- **Hit-stop and camera work.** Big impacts change the camera (cut or dolly-in), and the frame right after impact is
  held or dimmed. Timing is front-loaded: the peak is reached in 1-2 frames, then the effect decays for 500-1500 ms.
- **Long, quiet tails.** Every skill leaves something behind after the flash: shards, a decal, embers, a fading
  shell, a frost patch. The tail is 2-4x longer than the impact.
- **Desaturated "wind" layers.** Grey or beige semi-transparent crescent wisps (Green finisher, Violet finisher,
  Solar Lance) sit under the glowing layers. They add volume and motion without adding more colour.
- **Fades go thin before they go transparent.** Slash arcs and rings erode from the tail and get thinner (alpha
  clip / dissolve) instead of only fading in opacity.

---

## 1. Crimson Cross (red sword combo into an X ground slash) – f56-176

**Character/weapon:** a sword user. The blade itself glows red-white (an emissive blade the whole time, not
conjured). Black smoke/cloth wisps billow from the character on the wind-up (f61-62).

**Timeline**
| Phase | Frames | ms | Notes |
|---|---|---|---|
| Anticipation | f56-62 | 1867-2067 (~200) | glowing blade raised, black smoke puffs |
| Combo slashes | f63-80 | 2067-2633 | 4 slashes about every 130-170 ms, each arc lives ~200-270 ms |
| Reposition + 5th slash | f81-106 | 2700-3533 | dash, vertical slash f98-104 |
| **Impact (X)** | f112 | **3700** | camera dolly-in, screen dims |
| Sustain | f112-135 | 3700-4500 | two crescent waves travel outward along the X |
| Dissipation | f135-165 | 4500-5500 | red shards and cracks fade, last shard ~5.8 s |

**Layers**
- **Slash arcs:** crescent ribbons about 1.5-2x character height. White-hot leading edge, pink-red glow, soft red
  halo. They taper to a point at both ends, and the head is brighter than the tail. They erode from tail to head
  within ~8 frames.
- **Spark streaks:** thin stretched red lines (velocity-aligned, ~10:1 aspect) shoot out along the slash tangent, 30-
  50 per slash, ~250 ms life.
- **Pixel embers:** faint square red motes hang in the air in a cloud (low alpha, slow).
- **X impact:** two big ground-hugging crescent waves (white core, red rim) race diagonally away along two lines.
  Behind them they leave **red faceted crystal shards** (low-poly mesh debris, unlit dark red with a bright rim),
  **dark cracks** on the floor, and **glowing red streak lines** along each arm of the X. The shards stay ~1 s after the glow
  is gone.
- **Screen:** global darkening (vignette or exposure dip) of ~30 % during f112-140. The light comes from the effect only.

**How made:** mesh arcs with panning gradient + alpha-erosion (dissolve) texture; stretched-billboard sparks; mesh
debris particles with gravity; a decal for the cracks; a post-process exposure dip.

**Secret sauce:** the white core on every red element; slash heads brighter than tails; leftover physical crystal
debris after the glow ("energy turns into matter"); darkness between the cross arms.

---

## 2. Arcane Orb (blue orb with lightning) – f190-262, second angle f291-345

**Character/weapon:** a mage with a long staff (the staff tip glows white-blue). Nothing is conjured; the orb is the
"weapon".

**Timeline (first angle)**
| Phase | Frames | ms |
|---|---|---|
| Anticipation | f191-195 | 6333-6467 (~170): staff raised, small glints |
| **Star flash** | f196-198 | 6500-6567 (100): screen-wide 4-point star, white |
| Orb sustain | f199-217 | 6600-7200 (~600) |
| **Lightning strike** | f219 | **7267** |
| Burst | f219-225 | 7267-7467 (~200) |
| Dissipation | f226-262 | 7500-8700 (~1.2 s): shards fall, sparks, scorch fades |

The second angle (f291-345, star flash f300 = 9967 ms, strike f324 = 10767 ms) shows the orb hovering above the
caster's head and a **ground rune circle** (icy white-blue disc with runes) that stays ~700 ms after the strike.

**Layers**
- **Orb core:** a white sphere with a hot centre plus a thin concentric ring (a camera-facing ring billboard) at
  ~1.3x the core radius. It is about 1x character height.
- **Vortex:** 3-4 deep-blue swirling ribbons (mesh swirl with a panning noise texture) spin around the orb at 1-2x
  its radius. Saturated blue rim, darker translucent inner part.
- **Lightning:** thin white jagged arcs crawl over the orb surface (flipbook or random-segment beams). They
  re-randomise every 2-3 frames.
- **Crescent blades:** single blue crescent slashes orbit outward from the orb (f208-214).
- **Ground:** the floor under the orb is tinted blue (light plus decal), with a jagged dark ring decal.
- **Strike:** a thick white-blue lightning bolt from the sky with lens streaks, an expanding translucent blue
  **dome shockwave** (f222-225), grey stone shards (mesh debris), and a white-blue spark spray.
- **Aftermath:** a black scorch decal, scattered blue motes, small residual arcs.

**How made:** an additive sphere plus ring billboards; mesh swirl with UV-panned noise; lightning via a flipbook or
a line renderer with noise; a fresnel dome mesh scaling up; mesh debris; decals.

**Secret sauce:** the star flash that covers the spawn; a rotating multi-layer vortex (each layer at a different
speed); the dome shockwave makes the strike feel volumetric.

---

## 3. Verdant Arrow (green arrows from a blade-bow) – f404-506

**Weapon:** a dark blue jagged **bow with blade limbs** (scythe-like). It is always on the character, not conjured.
The target is a dummy far away.

**Timeline**
| Phase | Frames | ms |
|---|---|---|
| Draw | f404-409 | 13433-13600 |
| Shot 1 release (star) | f410-413 | 13633-13733 |
| Projectile travel | f411-417 | ~230 ms |
| Hit 1 | f417 | 13867, lingers ~300 ms |
| Shots 2/3 | f440-452 | same pattern |
| **Charged final shot** | f469 | **15600** |
| Final travel | f470-476 | 15633-15833 |
| Final hit | f476 | 15833 |
| Dissipation | f476-500 | 15833-16667 |

**Layers**
- **Muzzle:** a white-green star flash plus a green ring (circle billboard) at the bow, and 2-3 small crescents.
- **Arrow:** a short white-yellow-green core with a long tapered trail (Trail or stretched billboard). It is fast:
  crosses ~15 character widths in ~7 frames.
- **Hit:** a spiky green starburst (a radial "spike" texture, 1 frame white), a green translucent **sphere shell**
  around the target that fades over ~500 ms, and gold-yellow motes drifting outward and down.
- **Final shot:** the camera moves close behind the archer. Large **grey semi-transparent wind swooshes** (smoke-like
  crescents) blow backwards from the bow, and 2-3 big green crescent blades fly with the arrow. A trail of gold
  sparks lines the path.

**Secret sauce:** neutral grey wind under the green makes the shot feel strong without more colour; the gold motes
are a secondary colour that makes the green look richer; the sphere shell "captures" the target.

---

## 4. Meteor Rain (fire channel, then meteors) – f513-700

**Character:** a robed caster. The hands are conjured fire: a **fireball in each hand** during the channel. Nothing
else is conjured.

**Timeline**
| Phase | Frames | ms |
|---|---|---|
| Cast start | f520 | 17300: red sphere pulse (one 100 ms translucent red dome, ~2x char height) |
| Channel | f520-592 | 17300-19733 (~2.4 s): rune circle on the floor, hand flames, small embers |
| Release | f595 | 19800: orange star flash above the head |
| Second circle | f605-617 | 20133-20533: thin red ring decal around the caster |
| Meteors appear | f618 | 20567 |
| **First impact** | f623 | **20733** |
| Repeat impacts | f623-645 | about every 200-250 ms (3-4 meteors) |
| Dissipation | f651-690 | 21667-23000: magma decal cools, smoke darkens and fades |

**Layers**
- **Rune circle:** an orange-red glowing ring decal with runes, about 2x character radius, with a bright inner edge.
- **Meteor:** a molten **sphere about 1.5x character height** with a dark red cracked surface and bright orange
  cracks (a mesh sphere with a panning lava texture). It has a long fire trail, comes in diagonally, and has
  **red-orange streak particles falling alongside it like rain** (stretched billboards).
- **Explosion:** a yellow-white **spiky fire crown** (radial spike mesh/billboard) plus a flipbook fire mass
  (bright yellow core, orange, red rim), a big spray of ember streaks, then **dark smoke** that rises and darkens.
- **Ground:** a large molten decal with bright cracks and a dark rim, about 4-5 character radii. It cools from
  yellow to dark red over ~1.3 s. Small glowing debris sits on it.
- **Light:** a strong orange point light at impact lights the floor and the target.

**Secret sauce:** several hits instead of one; each meteor lands into the smoke of the last; the cooling magma decal
keeps the effect alive for a second after the last hit.

---

## 5. Violet Spear (purple spear combo, spin, lance barrage) – f766-896

**Weapon:** a long **spear/glaive** (pale, metallic). It is held throughout. The finisher **conjures a barrage of
light lances**.

**Timeline**
| Phase | Frames | ms |
|---|---|---|
| Idle | f731-768 | |
| Hit 1 | f770-772 | 25633 |
| Hits 2-5 | f783, f785, f791, f797 | 26067-26533 (~150 ms apart) |
| Air spin / reposition | f800-831 | |
| **Spin finisher** | f832-836 | **27700** |
| Linger | f836-855 | ~600 ms (grey wind rings) |
| **Lance barrage** | f879-887 | **29267-29533** (~270 ms) |
| Tail | f887-896 | motes fade |

**Layers**
- **Ring slashes:** very thin elliptical rings (tilted discs) around the character, 1.5-2.5x character width. Each
  has a bright white head and a lilac tail. They spin 360° in ~6 frames and erode. Several sit at different tilts.
- **Thrust streak:** a long thin white-purple line along the spear on each stab, ~3 frames.
- **Hit spark:** a white star burst plus **blue-violet glass shards** (small triangles) plus a spray of purple lines.
  The burst is ~1 character high and lasts 2-3 frames.
- **Finisher:** a big flat ground ring slash (white core, purple rim) plus forward speed lines plus a huge white
  burst. Then **vertical grey/beige crescent wisps** (semi-transparent smoke ribbons, like spinning cloth) stand
  around the character in a dome shape and fade over ~600 ms. A brown dust ring sits on the floor.
- **Lance barrage:** 15-25 long thin glowing **purple light lances** (white core, magenta halo, ~3x character
  height) stab diagonally into the ground in a fan, each living ~4-6 frames, plus sharp star glints.

**Secret sauce:** thin, sharp shapes (rings, lines) instead of fat glow; dark-blue shards add a second shade; the
grey wind dome gives the finisher a body after the purple is gone.

---

## 6. Solar Lance (orange spear charge thrust) – f929-1031

**Weapon:** a **conjured flaming spear / trident**. It appears in the hand as an orange-white glowing energy spear
with flame-like texture (f929-945) and stays during the skill.

**Timeline**
| Phase | Frames | ms |
|---|---|---|
| Spear spin | f929-956 | 30933-31833 |
| Charge | f959-973 | 31933-32400 (~470): orange fire swirl ball around the body |
| **Star flash** | f974-976 | **32433** (100 ms) |
| Wind-up | f977-983 | |
| **Thrust peak** | f985-989 | **32800-32933** |
| Rings + projectiles | f990-1000 | |
| Embers | f1000-1015 | |

**Layers**
- **Charge ball:** a swirling orange flame sphere (~1.5x character) with a white core around the caster, and fire
  wisps spiralling in.
- **Lance:** a huge **white-hot elongated cone** (~4x character length) along the thrust, with a soft orange
  rim. It is a mesh with a gradient. On it are **3-5 orange spiral rings** (thin torus rings wrapped around the lance
  axis), plus grey wind wisps.
- **Follow-up:** 5-8 orange **streak projectiles** (like flaming needles) shoot forward along the lance line, and
  embers fall.

**Secret sauce:** a big lance mesh that flashes white for 2 frames then reveals the coloured spiral rings around it;
the charge-flash-pause-thrust rhythm.

---

## 7. Ice Spire (frost field and ice eruption) – f1057-1166

**Weapon:** a mage with a **trident-staff** (its head glows white-blue). A single big ice crystal is conjured in the
sky.

**Timeline**
| Phase | Frames | ms |
|---|---|---|
| Scene dims; frost decal and light shaft at the caster | f1057 | 35200 |
| Crystal forms in the air with ribbons | f1061-1082 | 35333-36033 |
| **Star flash on crystal** | f1085 | 36133 |
| Crystal hangs, then drops | f1088-1103 | 36233-36733 |
| **Eruption** | f1104-1105 | **36767**: 2 frames of white bloom |
| Hold | f1106-1125 | ~650 ms |
| **Shatter** | f1126-1131 | 37500-37667 (~170): shards fly up and vanish |
| Frost fade | f1131-1166 | ~1.2 s |

**Layers**
- **Frost decal:** a large white-blue frosty ellipse (cracked-ice texture), about 4x character radius, visible from
  the start. It marks the target area.
- **Floating crystal:** a small white crystal with **two crossed white ribbon loops** circling it (mesh swirls with a
  panning gradient), plus a vertical light line under it.
- **Ice cluster:** 15-25 **mesh ice spikes** of different sizes radiating from the centre, tallest ~3x character
  height. White-blue with bright edges (fresnel), translucent. They grow in 1-2 frames with a white bloom.
- **Detail:** white snow motes and small ice chips, low ground mist.
- **Shatter:** the spikes break into flat shards that fly up and shrink in ~6 frames.

**Secret sauce:** the frost decal telegraphs the area before the hit; the dimmed scene makes the white ice glow;
the long, still hold before the fast shatter.

---

## 8. Golden Hammer Slam – f1205-1286

**Weapon:** a big **two-handed hammer** (physical, dark). It **ignites with golden flame** only at the top of the
jump, for ~100 ms before the slam.

**Timeline**
| Phase | Frames | ms |
|---|---|---|
| Lift + jump | f1205-1232 | 40167-41033 (~870) |
| Ignite | f1233-1236 | 41067-41167 (~100) |
| **Slam** | f1237 | **41200** |
| Pillar | f1240-1243 | ~130 ms |
| Sustain | f1243-1262 | to ~42033 |
| Dissipation | f1262-1283 | to ~42733 |

**Layers**
- **Hammer flame:** a gold-white flame plume on the hammer head (flipbook fire, ~1 character high).
- **Crown burst:** a golden **spiky dome** (radial spike mesh with a gradient) about 3x character width, white core.
- **Light pillar:** a vertical white-gold beam, ~4x character height, 3-4 frames.
- **Radial ground blast:** dark/gold **motion-blurred streak debris** radiating outward along the floor (a mesh ring
  of stretched streaks, or a radial-blur texture on a flat ring) about 6x character radius.
- **Cracks:** a decal of **glowing gold vein cracks**, with gold rock chunks thrown up.
- **Dust:** beige-brown smoke rising and darkening over ~1 s.

**Secret sauce:** a long, slow wind-up with no effects, then everything at once; the radial streak ring gives a
fake motion blur that Roblox can copy with a texture.

---

## 9. Blood Orb (crimson palm orb, then dark beam) – f1327-1400

**Weapon:** bare hands. A **hand-held orb** is conjured.

**Timeline**
| Phase | Frames | ms |
|---|---|---|
| Red streaks converge on the hand | f1327-1332 | 44200-44367 |
| Orb charge | f1333-1348 | 44400-44900 (~500) |
| **White flash 1** (screen-filling sphere) | f1349-1351 | 44933-45000 |
| Recoil pause | f1352-1357 | ~200 ms |
| **White flash 2** + release | f1358 | **45233** |
| Beam sustain | f1359-1385 | 45267-46133 (~870) |
| Collapse | f1386-1395 | black tendrils pop, embers |

**Layers**
- **Converging streaks:** red lines and a red ring arc swoop into the palm.
- **Orb:** an **inverted orb** – a black core with a red glowing rim and red orbiting arcs (~1x character height).
- **Flash:** a huge white sphere that fills ~40 % of the screen for one frame, then shrinks.
- **Release:** a spiky red crown burst (like a red flame flower) plus red spark rain.
- **Beam:** a **dark beam** – black-red core, saturated red glowing edges, with a red ring/orb at the origin and a
  black spiky burst at the far end. Grey wind behind the caster.
- **End:** black thorn/tendril shapes flick out and vanish.

**Secret sauce:** black-core-red-rim (the opposite of every other skill) reads as "blood/dark"; the double flash
with a pause is a strong rhythm.

---

## 10. Enchant showcase (weapon designs) – f1421-1625

Not a skill, but the clearest weapon-styling reference. Each sword floats and loops; sets crossfade (dissolve) into
each other.

- **Nature sword:** a pale green-stone ornate blade, green glow from inside the engravings, green smoke wisps, white
  motes.
- **Ice sword:** a pale cyan curved blade, white-blue edge glow, blue mist from the blade, a striped red-blue
  handle.
- **Fire sword:** a dark blade with orange cracks, a fire flipbook along the blade, dark smoke, embers.
- **Holy sword:** a dark-gold blade with a gold glowing outline, **gold feather wings** as the crossguard, a
  **rainbow iridescent halo ring** behind the guard, gold dust drifting down.
- **Blood sword:** a red crystal blade (translucent, bright inner red, white edge), **chains orbiting the hilt in
  two rings** (a gyroscope of chains).

How: a base mesh with an emissive mask (only the edges/engravings glow) plus 2-3 particle systems (smoke, motes,
flame) parented to the blade. The weapon looks premium because **only the edges and patterns glow**; the main
surface stays darker.

---

## Weapons summary

| Skill | Weapon | Conjured? | Appears / disappears | Style |
|---|---|---|---|---|
| Crimson Cross | sword | no, blade always glows | – | white-red emissive edge |
| Arcane Orb | staff (+ orb) | the orb | star flash covers the spawn; bolt ends it | white core, blue vortex |
| Verdant Arrow | blade-bow | no | – | dark blue, jagged |
| Meteor Rain | hand flames | yes, a fireball in each hand | grow during channel | orange fire |
| Violet Spear | spear/glaive | the lance barrage | lances flash in for 4-6 frames | thin white-lilac lines |
| Solar Lance | flaming trident | **yes** | glows into the hand, stays | orange energy + flame texture |
| Ice Spire | trident-staff + sky crystal | the crystal | forms from ribbons, falls, shatters | white-blue crystal |
| Golden Hammer | hammer | flame only | ignites 100 ms before slam | gold flame |
| Blood Orb | fists + orb | **hand-held orb** | streaks gather it, flash releases it | black core, red rim |
| Enchant | 5 swords | – | dissolve crossfade | edge glow + orbiting props (wings, halo, chains) |

---

## How to rebuild in Roblox

### Building blocks

| Unity element | Roblox approximation |
|---|---|
| Mesh slash arc with panning gradient + dissolve | Our own Blender **crescent MeshPart** (UVs along the arc). Use a **Beam** with a texture scrolling along it if a curve is enough (2 Attachments + CurveSize0/1). For a mesh: `Material = Neon` for the core, plus a second slightly bigger copy using **ForceField** or a decal with additive look for the glow. Fade by tweening `Transparency` and scaling **thinner** (scale the thickness axis down to 0 while it fades). |
| Thin ring slash | A flat torus/ring MeshPart (Blender), Neon, tweened `Orientation` (spin 360° in 0.2 s) and Transparency. Or a camera-independent **Beam loop**: 4-8 attachments on a circle, each beam with CurveSize so the segments join. |
| 4-point star flash | ParticleEmitter, one burst of 1 particle, star texture (horizontal streak), Size about 20-40 studs, `LightEmission = 1`, Lifetime 0.1, Transparency NumberSequence 0 → 1. Add a second one with Squash for the long horizontal line. Camera-facing by default, which is what we want. |
| Stretched sparks | ParticleEmitter with `Orientation = VelocityParallel`, a thin streak texture, **Squash** (NumberSequence, e.g. −1 at start → 0) or a tall texture, `Drag`, LightEmission 1, Lifetime 0.2-0.35. |
| Flipbook fire / explosion | ParticleEmitter `FlipbookLayout` (Grid4x4 / Grid8x8), `FlipbookMode = OneShot`, our own flipbook PNG (1024², the Roblox max). Use `ZOffset` to put it in front of smoke. |
| Spiky crown burst | Blender spike-cone mesh (MeshPart) with Neon, scaled from 0.2 → 1 in 0.08 s (Quint Out), then Transparency to 1 in 0.25 s. Or a ParticleEmitter with a spike starburst texture. |
| Orb with ring and vortex | Neon sphere core (small, white) + a bigger ForceField sphere with a tinted colour (ForceField has its own animated pattern) + 2-3 swirl MeshParts (Blender) spinning at different speeds via a Heartbeat rotation + a camera-facing ring (ParticleEmitter, 1 particle, Lifetime long, `Rate` 0, emit once, `LockedToPart = true`). |
| Lightning | **Beams** between random points, refreshed every 2-3 frames (0.05 s): 6-10 Attachments with a jagged offset, a Beam texture with a white core, `LightEmission = 1`, `Width0/Width1` small. Or a lightning flipbook on a ParticleEmitter. |
| Dome shockwave | A sphere MeshPart, **ForceField** material (gives a fresnel-like edge glow for free) or Glass, tweened Size 0 → big and Transparency 0.3 → 1 in 0.25 s. |
| Mesh debris / shards | Small Blender shard MeshParts (unanchored, CanCollide false, random velocity) or ParticleEmitter with a shard texture and `Acceleration` (gravity) + `RotSpeed`. Real parts cost more: use ≤ 15. |
| Ground decals (cracks, magma, frost, rune circle) | A flat Part (0.05 stud thick, CanCollide false) with a **Decal** on top, or a SurfaceGui-free **Texture**. Fade with Decal `Transparency`. For glowing cracks: two decals (dark cracks + bright crack texture with `Color3` > 1 is not possible, so use a Neon flat mesh cut in Blender for the glowing lines). Roblox has no projected decals: on uneven terrain raycast and place several small decals, or keep effects on flat ground. |
| Light | **PointLight** (Range 12-30, Brightness 2-8) tweened up in 1 frame and down in 0.3-0.6 s. Use **SpotLight** facing down for coloured floor tint (Arcane Orb's blue floor). |
| Screen flash / dim | **ColorCorrectionEffect** (client): Brightness +0.3 for 1 frame for a flash; Brightness −0.15 / Saturation −0.2 for the "scene dims" moments (Crimson impact, Ice Spire). **Bloom** stronger for 0.2 s on impact. Tween back. |
| Camera | Client camera shake (small random offset, decaying over 0.2-0.4 s) and FOV punch (−4 → back). |
| Hit-stop | Freeze the attacker's animation (`AnimationTrack:AdjustSpeed(0)`) for 0.05-0.08 s on impact, client side. |
| Conjured weapon | A weapon MeshPart (+ SurfaceAppearance for the dark base) welded to the hand. Appear: start Transparency 1 + a Neon copy, tween Neon copy in (0.1 s), then swap to the real mesh while the Neon copy fades (fake dissolve). Add a **Highlight** (OutlineColor = element colour, FillTransparency 1, DepthMode Occluded) for the edge glow on the Enchant-style swords. Disappear: reverse plus a burst of particles. |
| Edge-only glow (Enchant swords) | **SurfaceAppearance** with a dark ColorMap + a separate **Neon MeshPart** containing only the edge/engraving geometry (made in Blender as a second mesh). Roblox has no emissive map, so the glowing parts must be separate Neon geometry. |
| Wind / grey wisps | Beam or crescent MeshPart with a soft grey smoke texture, Transparency 0.6-0.8, LightEmission 0 (so it does not glow). |
| Dark / black core | ParticleEmitters with `LightEmission = 0` and a black texture (normal blending darkens). Put them behind the glow with `ZOffset`. Black Neon is not possible; use SmoothPlastic black parts or black particles. |

### What Roblox cannot do (and the workaround)

- **No custom shaders** (no UV panning on MeshParts, no alpha-erosion dissolve, no fresnel on Neon). Workarounds:
  UV scrolling exists on **Beam** (`TextureSpeed`) and on **Texture** (`OffsetStudsU/V` tweened), so put a panning
  look on Beams or Textures. Fake dissolve with flipbook particles, or tween the mesh's scale on its thickness
  axis to 0. ForceField material gives free animated fresnel-like glow.
- **No screen distortion / heat haze.** Workaround: use a Glass sphere briefly (Glass refracts what is behind it in
  higher graphics settings), or skip it and add more radial streaks plus a camera FOV punch.
- **No emissive brightness > 1 / no HDR per object.** Neon + Bloom is the only real glow. Keep the cores white
  Neon and the rims coloured particles with LightEmission 1.
- **No projected decals on uneven ground.** Use flat parts on flat arenas, or raycast and align a Part to the surface
  normal.
- **No real lens flare / star on spawn.** Use a big star texture ParticleEmitter (it works well).
- **Texture size max 1024.** Flipbooks of 8x8 at 128 px per frame are the limit; prefer 4x4 at 256 px.
- **Mobile performance.** Cap emitters per skill, keep ParticleEmitter counts and part counts low, and remove
  effects with Debris after use.

---

## Top lessons for our game

1. **White core, coloured rim, dark accent.** Every element (slash, orb, beam, spike) has a white Neon core and its
   element colour only on the edge/glow, with something dark nearby for contrast.
2. **A 2-3 frame star flash hides every spawn.** Put a big camera-facing 4-point star burst on the release frame of
   every spell.
3. **Front-load the impact, back-load the tail.** Peak in 1-2 frames (≤ 66 ms); then a 0.5-1.5 s tail of shards,
   decals, embers or a fading shell. Use slow wind-ups (Hammer: 870 ms with no effects) to make the hit land harder.
4. **Thin and sharp beats fat and blurry.** Thin rings, needle streaks, lances, and stretched sparks
   (VelocityParallel) look premium; big soft blobs look cheap. Fade by thinning, not only by transparency.
5. **Layer energy with matter and neutral wind.** Add physical leftovers (crystal shards, rocks, cracks, frost decal)
   and desaturated grey wind crescents under the glow. They give weight and volume without more colour.

Also: telegraph area attacks with a ground decal before the hit (Ice Spire), and use a short scene dim or
ColorCorrection dip for ultimates.
