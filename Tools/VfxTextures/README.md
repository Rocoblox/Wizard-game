# VfxTextures: our own spell textures and flipbooks

Every texture here is made by our own scripts (no third-party art). Source PNGs are in `Assets/VfxTextures/`,
the uploaded ids in `src/shared/Config/Vfx.luau` → `Textures`. Textures are white/grey with alpha so the game
tints them with `Color`, except the fire and explosion sheets, which keep their own fire colours.

Roblox rules every sheet follows (`Docs/VfxReference/roblox_vfx_research.md`):
- at most 1024 px; flipbooks are square grids (2x2, 4x4 or 8x8);
- every frame is padded inside its cell, so mipmaps don't bleed between frames;
- colour is bled into the transparent pixels, because Roblox has no premultiplied alpha
  (without it, soft edges turn dark).

## Scripts

| Script | What it makes |
|---|---|
| `make_textures.py` | First set (procedural): cracks, scorch, rings, crescent, shard, starburst, spark, swoosh, specs, simple smoke/fire flipbooks, rocks. |
| `blender_fire.py` | Mantaflow fire/smoke burst (FireSim, SmokeSim). Packed with `pack_flipbook.py`. |
| `blender_spray.py` | Particle water spray (SprayBurst). Packed with `pack_flipbook.py`. |
| `blender_gas.py` | HD gas flipbooks: `fireburst`, `fireloop`, `smokeroll`, `explosion`, `frostmist`, `dust`. Saves float frames (`f_0001.npy` …). |
| `pack_flipbook2.py` | Packs `blender_gas.py` frames into an 8x8 / 4x4 sheet: tone map (white-hot cores), crop, pad, bleed, optional loop crossfade. |
| `make_textures2.py` | Second set (procedural): ElectricSplash, StarFlash4, SlashGradient, RuneCircle, GlowSoft, EmberSpecks. Previews in `Assets/VfxTextures/_preview/`. |
| `make_waterfall.py` | Waterfall curtain (2026-12-10): WaterfallSheet (`waterfall_sheet.png`, 512x1024, tiles top-bottom, solid falling water with foam streaks, feathered ragged sides: use one tile across a panel) and WaterfallStreaks (`waterfall_streaks.png`, 256x1024, tiles both ways, sparse white foam ropes). Uploaded: 140587530182142, 102070778387106. |

Rebuilding a gas sheet (Blender 5.2, headless; a bake takes 10-20 min on this PC, 3 can run side by side):

    blender -b --factory-startup --python Tools/VfxTextures/blender_gas.py -- fireburst <scratch>/fire
    python Tools/VfxTextures/pack_flipbook2.py <scratch>/fire Assets/VfxTextures/fire_burst_hd_8x8.png fire --start 3 --exposure 1.6 --fadeout 8 --track --crop-alpha 0.15 --preview p.png

The exact pack command for each sheet is in the table below. Re-running `blender_gas.py` on the same folder
only re-renders (it reuses the bake) unless `SIM_REBAKE=1`. `SIM_SET="beta=5,lift=8"` overrides preset values
for experiments.

Uploading: serve `Assets/VfxTextures` with `python -m http.server` and use the Studio MCP `upload_image`.
New uploads can take a minute in moderation before they show. Changing a texture = regenerate, re-upload,
put the new id in `Config/Vfx.luau`.

## Portfolio-reel set (2026-12-10)

All 14 are uploaded; ids in `Config/Vfx.luau` → `Textures`. Previews over a checker are in
`Assets/VfxTextures/_preview/`. Fire/explosion sheets keep their own colours (particle `Color` white,
`LightEmission` about 1); everything else is white/grey for tinting.

| Name (Config) | File | Layout | Made by / how | What it is |
|---|---|---|---|---|
| FireBurstHD | `fire_burst_hd_8x8.png` | 8x8 OneShot, 128 px | `blender_gas.py fireburst`; pack `fire --start 3 --exposure 1.6 --fadeout 8 --track --crop-alpha 0.15` | Fuel ball flares, then licks upward in tongues and burns out. White-yellow core, orange body, deep red rim. The crop follows the rising fire, so give the particle a little upward speed. |
| FireLoop | `fire_loop_8x8.png` | 8x8 Loop, 128 px | `blender_gas.py fireloop`; pack `fire --start 50 --loop 16 --exposure 1.6 --crop-alpha 0.1` | Steady torch/candle tongue (frames 50-129 of a constant source, last 16 crossfaded into the first, so it loops without a pop). Narrow: fills about a third of the cell width. |
| SmokeRoll | `smoke_roll_8x8.png` | 8x8 OneShot, 128 px | `blender_gas.py smokeroll`; pack `grey --start 9 --normalize --fadeout 10` | Thick cauliflower smoke puff, lit from above (dark underside), expands and thins out. Tint dark for soot, light for steam. |
| ExplosionHD | `explosion_hd_8x8.png` | 8x8 OneShot, 128 px | `blender_gas.py explosion`; pack `fire --start 4 --exposure 2.0 --fadeout 8 --track --crop-alpha 0.1` | Orange fireball, embers glowing inside the smoke, then dark grey billowing smoke. Use LightEmission low (0-0.3) so the smoke stays dark; add a GlowSoft/StarFlash4 layer for the hot flash. |
| FrostMist | `frost_mist_8x8.png` | 8x8 OneShot, 128 px | `blender_gas.py frostmist`; pack `grey --start 6 --normalize --fadeout 10` | White cold puff bursting outward, breaking up into wispy tendrils. |
| DustBurst | `dust_burst_8x8.png` | 8x8 OneShot, 128 px | `blender_gas.py dust`; pack `grey --start 9 --normalize --fadeout 10` | Ground dust dome that billows and spreads; flat bottom sits on the floor (the image is bottom-heavy: place the particle at ground level). |
| ElectricSplash | `electric_splash_4x4.png` | 4x4 OneShot, 256 px | `make_textures2.py electric` | Branching lightning burst: white core flash (frames 1-3), full branches flickering (4-7), then the bolts thin and break into fragments. |
| StarFlash4 | `star_flash4.png` | single 512 | `make_textures2.py star` | Crisp 4-point star: hot opaque core, long needle rays to the edge, faint short diagonal glints. |
| SlashGradient | `slash_gradient.png` | single 1024x256 | `make_textures2.py slash` | U (left→right) = tail → head. Hard bright edge at the right, body thins and frays to a thread on the left, with streak lines. For Beams/Trails/mesh decals (flip U if the head ends up at the back). |
| RuneCircle | `rune_circle.png` | single 1024 | `make_textures2.py rune` | Magic circle / area warning: double outer ring with ticks, a band of abstract marks (diamonds, dots, bars, triangles; no letters of any script), broken arcs, two overlapping squares, inner rings. Faint fill so the area reads. |
| GlowSoft | `glow_soft.png` | single 512 | `make_textures2.py glow` | Soft radial glow with a tight white core, falls to exactly 0 at the edge. For stacked LightEmission glow layers. |
| EmberSpecks | `ember_specks_2x2.png` | 2x2 (FlipbookMode Random), 256 px | `make_textures2.py embers` | Four ember shapes: round hot ember, stretched spark streak, glowing ash flake, small cross glint. |
| WaterSplash | `water_splash_8x8.png` | 8x8 OneShot, 128 px | `make_water.py` (numpy, no sim) | Water splash from below: ~40 ligaments (crown horns, low skirt, central column) thrown up and falling with gravity, breaking into drops; white foam mass at the root, mist. Fallback SprayBurst. |
| WaterDrops | `water_drops_2x2.png` | 2x2 (FlipbookMode Random), 128 px | `make_water.py` | Four drop shapes: round drop, tear, small cluster, splat ring. Fallback Specs. |

Look notes for anyone re-running the gas sims (learned the hard way):
- the gas must fill most of the domain; a small fire in a big box is only ~16 cells wide and looks like fog;
- the noise upres layer looks hairy, so it's off; detail comes from base resolution 150-160;
- an upward `lift` wind makes flame tongues, but on smoke it draws vertical streaks (smoke uses vorticity);
- fire colours are linear in the ramp; blue must stay near 0 or the fire turns peach;
- the first frames show the round source, so the pack commands skip them.
