# Roblox VFX research: features, artist techniques, pipeline, performance

Researched 9 Dec 2026 using web search of the Roblox Creator Docs, the DevForum, Epic docs and vendor pages.
Labels used: **[Doc]** is official Roblox/Epic documentation or a staff announcement. **[Forum]** is a community
report on the DevForum, which is anecdotal. **[Own analysis]** is general knowledge or a recommendation that is not
sourced. Recheck anything marked beta before relying on it.

---

## 1. Roblox VFX features and their limits (2025-2026)

### ParticleEmitter
| Item | Fact | Source |
|---|---|---|
| Emission rate | Up to **400 particles/s per emitter, 100/s on mobile** | [Doc] Particle emitters guide |
| Lifetime | Max **20 s** (higher values are capped) | [Doc] Particle emitters guide |
| Flipbook framerate | Max **30 fps** | [Doc] Particle emitters guide |
| Total on-screen particles | Draw cap reported as **~16,000 on PC/console, ~3,600 on mobile**. Particles past the cap simply don't render. It also drops with graphics quality. | [Forum], not in the docs |
| FlipbookLayout | None, Grid2x2 (4 frames), Grid4x4 (16), Grid8x8 (64), **Custom** | [Doc] |
| Custom layout | `FlipbookSizeX/Y` take 1-64 each and allow **rectangular, non-power-of-two sheets**. Client Beta, announced 13 Oct 2025. I found no full-release post, so check that it is live. | [Doc] DevForum announcement |
| Flipbook texture size | Grid layouts need a **square, power-of-two texture of 8 to 1024 px**. In practice the in-experience cap is 1024 (see Images below). | [Doc] Flipbook release post |
| Other flipbook properties | FlipbookMode (Loop / OneShot / PingPong / Random), FlipbookFramerate (a range), FlipbookStartRandom, FlipbookBlendFrames | [Doc] class reference |
| Flipbook memory | Clients **may disable flipbooks on low-memory devices** (old phones), so every effect needs to read without them | [Doc] |
| Orientation | FacingCamera, FacingCameraWorldUp, VelocityParallel, VelocityPerpendicular. VelocityParallel combined with Squash gives streaks and sparks. | [Doc] |
| Squash | A NumberSequence over the particle's life. A positive value stretches the particle into a streak, a negative value flattens it. | [Doc] |
| LightEmission | 0 = normal alpha blend, 1 = **additive**. Overlapping additive particles brighten. | [Doc] |
| LightInfluence / Brightness | Set LightInfluence 0 so world light doesn't affect the particle. Brightness scales emitted light when LightInfluence is 0. Brightness above 1 pushes pixels into the HDR range and makes them bloom. No maximum is documented. | [Doc] / [Forum] |
| ZOffset | Moves the render position toward or away from the camera in studs without changing size. Use it to sort layers. | [Doc] |
| Shapes | Box, Sphere, Cylinder, Disc with ShapeInOut / ShapePartial / ShapeStyle. Sphere and Cylinder shapes don't display correctly when the emitter is on an Attachment. | [Doc] |
| Alpha fringes | Dark edges come from bilinear filtering. Roblox has **no premultiplied alpha**: bleed RGB into the transparent pixels and pad between frames so mipmaps don't bleed across. | [Doc] staff reply + [Forum] |

### Beam and Trail
- **Beam** [Doc]: runs between two Attachments. It has CurveSize0/1, which bend it into a Bezier curve (cheap arcs and whips), Segments (curve resolution, 10 by default), Width0/1, TextureMode (Stretch / Wrap / Static), TextureLength, **TextureSpeed (scrolling texture)**, FaceCamera, LightEmission, LightInfluence, Brightness, ZOffset, Color and Transparency sequences, and `SetTextureOffset()`. The docs give no Segments maximum.
- **Trail** [Doc / Own analysis]: a ribbon between two Attachments that follows motion, with the same blend controls (LightEmission, Brightness, texture modes, Lifetime, MinLength, WidthScale). Used for wand-tip and projectile streaks.

### Materials and surfaces useful for VFX
- **Neon** [Own analysis, widely known]: unlit and bloom-emissive. It is the classic glowing core of a mesh VFX. Its colour washes out if Bloom is strong.
- **ForceField** [Own analysis]: an animated, see-through, additive-looking shimmer that uses the mesh's texture. Common for shields and auras, and cheap.
- **Glass** [Forum]: the only built-in refraction, which makes it the usual "distortion" trick. Its refraction **only works at graphics quality ~7-8 and above**. Particles and decals behind Glass may not render. You can't blur, and the sun's specular highlights show on it. There is no native heat haze, and developers keep requesting one.
- **SurfaceAppearance emissive masks** [Doc]: live in published experiences on all clients (announced 12 Feb 2026). They add `EmissiveMaskContent` (a grayscale mask; only the R channel of an RGB image is used), `EmissiveStrength` and `EmissiveTint`. Both can be changed by script at runtime, for example to pulse a wand gem or glowing runes. The result blooms like Neon but casts no light, and pushing it too high clips to white. Decals don't support it yet. Note: a "On Hold: Emissives" header was seen on the beta thread at one point, so check the current state.
- **SurfaceAppearance AlphaMode** [Own analysis, from the docs as I recall them]: Overlay, Transparency and TintMask. Transparency mode allows cut-out alpha on meshes.
- **Highlight** [Doc]: only **31 active Highlights per client**. Extras are silently ignored, and disabled ones still use a slot. In live games, forum users report seeing as few as 20-25. Use them for hit-flash and selection only, and Destroy them when done (don't just disable them).

### Lighting
- **Unified Lighting** [Doc]: fully live since 23 Jul 2025. `Lighting.Technology` was replaced by **LightingStyle** (Realistic / Soft) plus **PrioritizeLightingQuality**. Old Future maps to Realistic with quality prioritized.
- **Bloom, ColorCorrection, Atmosphere** [Doc / Forum]: Bloom is a single setting for the whole Lighting service. You can't attach it to one object. It catches only pixels brighter than its Threshold. **To get bloom without washing out the scene** [Own analysis + Forum]: keep a high Threshold (~1.5-2+), moderate Intensity and a small Size. Make only the VFX cores exceed the threshold (Neon, Brightness > 1, LightEmission 1, emissive masks), and keep scene materials and UI below it. ColorCorrection can give a short "flash" on big hits (a brief Contrast or TintColor spike, tweened back).
- **PointLight cost** [Doc + Forum]: shadow-casting lights are the expensive part. Shadows lower as graphics quality drops and are **disabled entirely below quality level 4**. Forum bug reports show bad FPS drops at about 16 or more shadowed PointLights. **VFX lights should have Shadows off, a small Range and a short life.** Use one light per spell impact, not one per particle.

### EditableImage / EditableMesh
- They work in **published games for all players**. The **13+ ID verification applies only to the experience owner or group owner**, who must also opt in. Players don't need it, and using the APIs doesn't make the game 13+. [Doc] (staff reply on the release thread)
- EditableImage max size is **1024x1024** (clamped). Clients have **strict device-dependent memory budgets**: forum users hit the budget after only about 5-6 large images. They don't replicate (create them on the client). [Doc + Forum]
- Usefulness for VFX [Own analysis]: technically you *can* animate a texture by writing pixels each frame or deform a mesh per frame. But this is CPU-heavy, limited by the memory budget, and a bad fit for many simultaneous effects on mobile. Owner ID verification is also a hurdle. **Don't build core spell VFX on Editable\*.** Flipbooks, scrolling Beam textures and tweened meshes do the same job more cheaply. Roblox listed memory budgets, replication, permissions and ID verification as "under investigation" (Jul 2025) with no timeline.

### Image upload resolution
- In-experience textures are still **downscaled to 1024 px on the longest side** [Forum, consistent with the docs]. In June 2024 Roblox began *storing* images up to 8K, but only Creator Store previews use them. Staff said there is "no timeline" for high-res images in-experience. The custom-flipbook post shows a 4096x4096 example sheet and calls larger textures "a future goal", but the runtime cap stays 1024. **Plan every flipbook sheet at 1024 max. 8x8 at 1024 gives 128 px frames, 4x4 gives 256 px frames.**
- Texture memory follows pixel count, not file size. 1024² uses 4x the memory of 512². Roblox advises **512 or less** unless the image fills a large part of the screen. [Doc] Performance docs

### New tooling
- I found **no official Roblox "VFX editor"** announced for 2025-2026. Community plugins fill the gap: "VFX Editor" (curve and sequence editors, flipbook texture storage; $4.99 or free on GitHub), "Effect Designer Suite" and "VFX Suite" (Bezier graph editor). [Forum]
- The newest official particle feature is Custom flipbook layouts (Oct 2025 beta). There is also a 2D ParticleEmitter for UI.

---

## 2. How top Roblox "anime/AAA" VFX are built

Sources are DevForum tutorials and packs. The specific teams (TSB, Jujutsu Shenanigans, Type Soul, Deepwoken) haven't published their pipelines, so this section is the community-standard method as **[Forum + Own analysis]**.

1. **Mesh-based slashes and shockwaves.** Make a crescent or ring mesh in Blender (Simple Deform bends a plane or flattened sphere) and UV it so a **gradient or noise texture** runs along the arc. In Studio the effect is cloned and **tweened**: Size and CFrame (spin and grow) plus Transparency, often over two or three stacked copies (core Neon, outer additive, dark outline). Textures are made in Blender shaders (gradient + voronoi) and baked to PNG.
2. **Mesh flipbooks.** Animated meshes are faked by swapping several pre-built mesh frames, or by animating a Texture or Decal offset (`OffsetStudsU/V`) across a sprite strip. An open-source "Mesh Flipbook Pack" exists on the DevForum.
3. **Particle flipbooks** for fire, smoke, explosions and electricity: rendered sprite sheets (EmberGen, Blender, Houdini) in 4x4 or 8x8 at 1024. Add `LightEmission` 1 for energy, 0 to 0.3 for smoke, `FlipbookMode` OneShot for impacts.
4. **Layering recipe** (from the typical breakdown): anticipation (charge particles converge, a Beam spiral), a bright core flash (a Neon sphere tweened big then small, plus one PointLight), the shape element (mesh slash or ring), secondary sparks (VelocityParallel + Squash), smoke or debris (flipbook, normal blend, lit), and lingering embers. Add camera shake and a short ColorCorrection flash on the attacker's and victim's clients.
5. **Distortion** is faked with **Glass meshes** (high graphics settings only) or by scaling a ForceField or semi-transparent ring "shock" mesh quickly. Many games skip true distortion and use a white-then-dark shockwave ring instead.
6. **Bloom without washout**: a high Bloom Threshold. Only the cores exceed it (Neon, Brightness > 1). Environments stay mid-value, and outer layers use darker or saturated colours with alpha, so additive stacking doesn't blow out to white. Use coloured additive layers on top of a **normal-blended darker silhouette** layer for contrast. This is the "anime" outline look.
7. **VFX packs** are sold on BuiltByBit and similar sites as `.rbxm` files (about $4-$10). They are useful as reference. Check the licence and any scripts inside before use.
8. **Performance habits**: pre-build effects in ReplicatedStorage and clone or pool them. Use `:Emit(n)` bursts instead of long-running `Enabled` emitters. Run all VFX **on the clients** (the server only sends "spell X cast at Y"), which already matches the project rule that clients draw effects. Scale particle counts by `UserGameSettings().SavedQualityLevel`.

---

## 3. Pipeline: Unreal (Niagara) vs Blender vs EmberGen

### What transfers to Roblox
| Thing | Transfers? |
|---|---|
| Niagara systems, Unreal materials and shaders, Cascade | **No.** Roblox has no import path and no custom shaders. |
| Niagara output **baked to a flipbook PNG** (Niagara Flipbook Baker) | **Yes**, as a ParticleEmitter texture (keep it ≤1024, grid or custom layout). |
| Static meshes (FBX) | **Yes**, from either tool. |
| Textures (gradients, noise, masks) | **Yes**, as PNG ≤1024. |
| Skeletal or vertex animation, morph targets | Skinned FBX animation works through Roblox's importer. Vertex animation textures (VAT) don't work. |

**Verdict [Own analysis]:** Unreal's strength (Niagara simulation and material graphs) is the part that **doesn't transfer**. You'd use Unreal only as an expensive flipbook renderer. Blender does the same job (meshes, Mantaflow fire and smoke, Geometry Nodes, EEVEE/Cycles renders to a sprite sheet). It is already installed with a working MCP bridge in this setup, and `bpy` is fully scriptable. EmberGen (JangaFX, indie ~$300 perpetual or $19.99/mo, under $1M revenue) produces the best real-time fire, smoke and explosion flipbooks fastest. It exports flipbooks directly as PNG/TGA/EXR, but it is a GUI tool with limited automation.

**Unreal automation options** exist: the editor Python API, the "Enable Remote Execution" setting, commandlets for headless runs, the Remote Control API, and community MCP servers (`runreal/unreal-mcp`, `uemcp`, `unreal-engine-mcp` on PyPI; all unofficial). An AI agent *could* drive Unreal. It would add a large install, a second toolchain and fragile automation, for output Blender can also produce.

### Recommendation for this team (AI agent does most of the work)
1. **Blender (through the MCP) for meshes**: slash crescents, rings, spirals, crystal ice shards, conjured weapons and runes. Also for **baked gradient and noise textures**, and for **rendered flipbooks** (EEVEE for stylised energy, Mantaflow + Cycles for smoke and fire). Script the pipeline: render a frame sequence, pack it into a grid at ≤1024 with padding, bleed the alpha, export PNG.
2. **Roblox Studio (through the MCP and Rojo) for assembly**: particles, Beams, Trails, tweens, lights and Bloom tuning in the Spell Lab. Each spell is data in Config, and the clients play the effect.
3. **EmberGen: optional purchase later**, if the Blender smoke and fire flipbooks aren't good enough. It's a person-operated GUI tool for a small library of hero sheets (fire, smoke, explosion, poof).
4. **Skip Unreal.** Reconsider only if a specific Niagara-baked look can't be matched, and even then use it purely as a flipbook renderer.
5. **Bought packs and free textures** (e.g. CC0 sprite sheets) as a starting library, re-tinted per element.

---

## 4. Performance budget: 10 players, mobile

Roblox publishes no official VFX budget. The numbers below are **[Own analysis]** built on the documented caps.

Hard facts to design around: 100 particles/s per emitter on mobile, a reported ~3,600-particle mobile draw cap, 31 Highlights, flipbooks that can be turned off on low-memory phones, no shadows below graphics quality 4, ≤1024 textures, and **overdraw (large overlapping transparent particles) as the main GPU cost** [Doc].

Suggested starting budget (tune it on a low-end phone, as Roblox advises picking a baseline low-end mobile device):
- **Per spell cast**: ≤150-250 live particles at peak, ≤6 emitters, ≤3 Beams or Trails, ≤4 tweened meshes, **≤1 PointLight (Shadows off, Range ≤ 16, life < 0.5 s)**.
- **Whole scene on mobile**: keep live particles under ~1,500 (well under the ~3,600 cap) with 10 players casting at once. Allow at most ~4-6 dynamic VFX lights at a time and pool the rest.
- **Overdraw**: avoid large full-screen-sized particles near the camera. Use fewer, smaller and shorter-lived particles, and kill or fade effects close to the camera.
- **Textures**: share a small atlas of flipbooks across spells and recolour per element with Color. Keep 1024 only for hero sheets and 256-512 for the rest. Stay under ~20-30 unique 1024 sheets in memory.
- **LOD by distance and quality**: other players' effects at a distance play a reduced version (no smoke flipbook, half the particles, no light). Your own effects and the ones hitting you play in full. Scale by the saved quality level.
- **Network**: the server sends one small event per cast or hit, and every client spawns the visuals locally. Never replicate VFX instances from the server.
- **Profile** with the MicroProfiler (Ctrl+F6) and Render Stats (Shift+F2) for draw calls. Watch `ShadowMapSystem` and the particle and transparent passes.

---

## Sources
- Particle emitters guide (rate 400/100, lifetime, flipbook framerate, orientation, performance): https://create.roblox.com/docs/effects/particle-emitters
- ParticleEmitter class reference: https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter
- Custom flipbook layouts (Client Beta, 13 Oct 2025): https://devforum.roblox.com/t/client-beta-optimize-your-particle-animations-with-custom-flipbook-layouts/4005128
- Particles' Flipbook Release (8-1024 power-of-two sizes, Grid enum renames): https://devforum.roblox.com/t/particles%E2%80%99-flipbook-release/2029388
- Particle draw limits (forum): https://devforum.roblox.com/t/why-do-they-partially-start-disappearing-when-i-use-a-lot-of-particle-emitter/1585054 ; https://devforum.roblox.com/t/particle-emitter-limit-on-low-graphics-is-impacting-my-game/2159584
- Black outlines and colour bleeding (staff): https://devforum.roblox.com/t/particles-have-black-outlines/2685170
- Beam class: https://create.roblox.com/docs/reference/engine/classes/Beam
- Highlight 31 limit: https://create.roblox.com/docs/effects/highlighting ; https://devforum.roblox.com/t/workarounds-for-highlight-limit-of-31/2944970
- Emissive masks live (Feb 2026): https://devforum.roblox.com/t/emissive-masks-are-now-live-for-published-experiences/4357705 ; beta: https://devforum.roblox.com/t/studio-beta-emissive-masks/4034414
- Unified Lighting live (Jul 2025): https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512 ; https://create.roblox.com/docs/environment/lighting
- Future lighting and shadow cost: https://devforum.roblox.com/t/severe-fps-drops-due-to-aggressive-shadow-recalculations-during-object-movementappearance/3875739 ; https://devforum.roblox.com/t/future-is-bright-on-android-is-fully-rolled-out-client-beta/3235808
- Performance (overdraw, shadows <QL4, texture memory, ≤512 advice): https://create.roblox.com/docs/performance-optimization/improve ; https://create.roblox.com/docs/performance-optimization/design
- Editable APIs in published experiences and the ID rule: https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293 ; improvements (Jul 2025): https://devforum.roblox.com/t/editablemesh-and-editableimage-improvements/3818624 ; EditableImage reference: https://create.roblox.com/docs/reference/engine/classes/EditableImage ; budget errors: https://devforum.roblox.com/t/failed-to-create-empty-editableimage-that-was-requested-due-to-reaching-memory-budget-limits-error/3490799
- Image resolution: https://devforum.roblox.com/t/retaining-high-fidelity-images/3042460 ; https://devforum.roblox.com/t/why-is-the-max-image-resolution-1024x1024/1679078
- Distortion with Glass: https://devforum.roblox.com/t/distortion-effect-module/2716197 ; https://devforum.roblox.com/t/add-support-for-basic-refractiondistortion-effects-without-glass/3652654 ; https://devforum.roblox.com/t/how-to-achieve-a-heat-haze-or-mirage-effect/390555
- Bloom behaviour: https://devforum.roblox.com/t/add-bloom-object-to-specific-objects-that-give-off-light/495575
- Slash techniques: https://devforum.roblox.com/t/how-to-make-animated-slash-effects-with-only-blender/1794034 ; https://devforum.roblox.com/t/crecent-sword-slash-effect/1113871 ; https://devforum.roblox.com/t/open-source-mesh-flipbook-pack/3635032
- VFX packs: https://builtbybit.com/resources/roblox/animations-vfx/
- Community VFX plugins: https://devforum.roblox.com/t/vfx-editor-all-your-vfx-needs-in-one/3103467 ; https://devforum.roblox.com/t/effect-designer-suite-%E2%80%94-vfx-tooling-assets-and-more/4754553
- Particle overdraw (forum): https://devforum.roblox.com/t/insane-gpu-utulization-issue-when-camera-is-inside-or-player-is-near-particle-effects/3051577 ; https://devforum.roblox.com/t/improve-the-performance-of-particleemitters/3547121
- Niagara Flipbook Baker: https://dev.epicgames.com/documentation/en-us/unreal-engine/niagara-flipbook-baker-quick-start-guide-in-unreal-engine
- Unreal Python scripting and remote execution: https://dev.epicgames.com/documentation/unreal-engine/scripting-the-unreal-editor-using-python
- Unreal MCP projects: https://github.com/runreal/unreal-mcp ; https://pypi.org/project/uemcp/ ; https://pypi.org/project/unreal-engine-mcp/
- EmberGen: https://jangafx.com/software/embergen ; pricing: https://jangafx.com/software/pricing
- Flipbook authoring basics: https://vfxdoc.readthedocs.io/en/latest/textures/flipbooks/

## Gaps and suggested follow-up research
- Whether Custom flipbook layouts have left beta, and the current state of emissive masks (check the DevForum announcements).
- An official Roblox particle Brightness maximum and the mobile particle draw cap (the forum numbers are undated).
- Real breakdowns from TSB, JJS or Type Soul VFX artists (YouTube or X breakdown videos). These would make a good KB source note.
- Measure our own budget on a low-end Android phone in the Spell Lab.
