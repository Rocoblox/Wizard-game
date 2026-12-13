# The look kit (`src/client/Fx/Kit.luau`): how a spell meets the look rules

The kit is the set of shared building blocks for the "portfolio reel" look ([VFX_OVERHAUL_PLAN.md](VFX_OVERHAUL_PLAN.md),
section 1). A spell module still uses `Common`, `Mesh`, `Ground` and `ElementFx` for its own shapes. The kit adds
the parts every spell needs: the hard flash, thin slashes, streak sparks, flipbooks, floor light, hit overlay,
world dim, removing pieces in order, conjured weapons and ground marks.

Limits and defaults live in `src/shared/Config/Look.luau` (`Look.Kit`). Lighting profiles for the Showcase, hub
and arena are in the same file (`Look.Profiles`). `src/client/LookLighting.luau` applies them, but it isn't
wired into `init.client.luau` yet.

```lua
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local el = Common.element(data.spell) -- Core (white-hot), Primary / Secondary (rim), Dark (neighbour), Light
```

## New in Phase C (added 2026-12-10; nothing old was renamed or removed)

Each entry lands here as soon as it is in `Kit.luau`.

- **Flipbook rotation fix.** `Kit.flip` / `Kit.flipBurst` no longer give a random Rotation / RotSpeed to
  stretched flipbooks (any Squash) or VelocityParallel / VelocityPerpendicular ones. Camera-facing ones keep it.
  If you pass `Rotation` / `RotSpeed` yourself, yours still wins.
- **`Kit.findGround(pos, normal?, reach?, ignore?) -> { position, normal, color, material }?`** Like
  `Ground.find`, but it skips every character and dummy, everything in the SpellFx folder, and invisible,
  ForceField or non-collidable parts. `Kit.floorLight` and `Kit.groundMark` now use it, so a mark can't land on a
  head or a crystal any more.
- **`Kit.every(fn(dt, t) -> keepGoing)`** and **`Kit.afterFrames(n, fn)`**: one shared per-frame loop for all
  effects. Use them instead of your own `RunService.Heartbeat:Connect` per effect (fades, thinning, flicker).
  An error stops only that one updater.

```lua
Kit.every(function(dt, t)
	ring.Size = ring.Size:Lerp(target, math.min(t / 0.3, 1))
	return t < 0.3 and ring.Parent ~= nil
end)
```

- **`Kit.crystalGlow(parts, opts?) -> handle`**: the white-hot → element colour → dark cooling from FrostNova's
  crystals. `parts` is a BasePart, a Model or a list. Parts with a SurfaceAppearance glow through its emissive
  (masked by their own colour map, so bright facet edges glow most); parts without one get their `Color`
  animated (make those Neon yourself). opts: `el` / `core` / `color` / `dark`, `hot` (EmissiveStrength at the
  flash, 7), `hold` (after cooling to the colour, 1.6), `flash` (s fully white, 0.05), `toColor` (s, 0.22),
  `coolTime` (s on to dark; leave out to stay at the colour), `endStrength` (0), `mask = false`.
  `handle:heat(time?)` ramps back to white-hot (the beat just before a crystal pops), `handle:cool(time?)` cools
  to dark now, `handle:stop()` freezes it.

```lua
local glow = Kit.crystalGlow(shards, { el = el })           -- white-hot, then the element colour
task.delay(1.6, function() glow:heat(0.15) end)            -- glows white again...
task.delay(1.75, function() Kit.removeInOrder(shards, 0.03, "ice", { el = el }) end) -- ...then pops
Kit.crystalGlow(cracksPart, { el = el, coolTime = 1.8, dark = EMBER }) -- cracks: white -> gold -> ember
```

- **`Kit.impact(at, opts?) -> budget`**: one call for a good hit, built from the approved Fireball /
  ThunderSlam hits. Frame 1: star flash, painted glow mass, flipbook burst, floor light, hit overlay, ground
  mark. +35 ms streak sparks, +60 ms thin shock ring, +150 ms embers, +200 ms dark smoke (lod >= 0.5). Returns the
  budget so you can add your own layers from what is left. opts:
  `el` (or `color` / `core` / `dark`), `normal` (default up), `size` (1 = a Fireball hit; scales everything),
  `lift` (studs off the surface, 1.3 × size), `flip` (flipbook name; default by element: Fire FireBurstHD,
  Frost FrostMist, Lightning ElectricSplash, Earth DustBurst, others none; `false` = none), `flipCount`,
  `flipProps`, `glow = false`, `sparks` (count, 40; 0 = none), `sparkOpts`, `ring = false`, `embers` (16),
  `smoke = false`, `light = false`, `lightRange` / `lightBrightness` / `lightTime`, `mark` (a groundMark kind),
  `markSize`, `markOpts`, `dir`, `victim` (gets the hit overlay), `overlayColor`, `sound` (a Config.Sounds name),
  `shake` (strength), `budget` / `mine`, `pop = false`.
  It doesn't play a sound or shake unless you ask. Your spell's own signature layer (a mesh, a crown of shards)
  goes on top of it.

```lua
local budget = Kit.impact(data.point, {
	el = el, normal = data.normal, size = 0.8, victim = data.victim, mine = Kit.isMine(data.caster, data.victim),
	mark = "magma", markOpts = { coolTime = 2 }, sound = "OrbImpact", shake = 0.3,
})
```

- **`Kit.emitMany(props, jobs, opts?) -> frames`**: emit one preset at many places spread over frames, `lanes`
  emitters at a time (default 3), so a big hit doesn't spike one frame. `jobs = { { at = Vector3 | CFrame, n =
  count }, ... }`. With `opts.budget` it pays `lanes` emitters plus each job's particles.
- **`Kit.spread(fns, perFrame?)`**: run a list of functions a few per frame (default 2; the first batch right
  away). For a big impact's many Kit calls.

```lua
local jobs = {}
for i, tip in ipairs(crystalTips) do jobs[i] = { at = tip, n = 4 } end
Kit.emitMany(Kit.flip("FrostMist", { Color = ColorSequence.new(el.Core) }), jobs, { lanes = 3, budget = budget })

local calls = {}
for i, p in ipairs(points) do calls[i] = function() Kit.sparks(p, 8, { el = el, budget = budget }) end end
Kit.spread(calls, 3)
```

- **`Kit.fade(what, time, opts?)`**: fade by thinning on the shared loop, then destroy. Parts get thinner along
  `opts.thin` (`"X"`, `"Y"`, `"Z"`, `"XZ"`) and more transparent, Beams shrink their widths to nothing, Decals and
  ImageLabels fade, lights dim to 0, emitters and trails stop and are removed once their particles are gone.
  `what` = one instance or a list. opts: `thin`, `delay`, `destroy = false`, `ease` (`"out"` default, `"in"`,
  `"linear"`).
- **Floor light grow mode**: `Kit.floorLight(pos, color, range, brightness, time, { grow = seconds, growTo = 0.45 })`
  ramps the light up to `growTo` × brightness during a charge, then pops to full brightness and range on the
  release frame and fades over `time`. It pops by itself when `grow` ends; **`Kit.popLight(light, cancel?)`**
  pops it earlier (with `cancel = true` it just fades out fast, for a cancelled cast). It is still the cast's
  one light, so make it in the charge and don't make a second one on release.

```lua
local light = Kit.floorLight(root.Position, el.Light, 12, 2.4, 0.5, { budget = budget, grow = windUp })
Common.afterCharge(data.caster, windUp, function() Kit.popLight(light) end)
```

- **`Kit.beam(a0, a1, opts?) -> { Beam }`**: a glowing line between two Attachments with a soft edge, core first.
  `soft = "layers"` (default): white core + rim colour twice as wide + a faint halo `halo` (4) times as wide, no
  texture needed. `soft = "glow"`: the **GlowSoft** texture stretched along the beam (soft at the edges and at
  both ends: for short glows, lens streaks, glints; not for long lines). `soft = "none"`: core + rim only.
  Other opts: `el` / `color` / `core`, `width` (core, 0.2), `halo`, `alpha`, `transparency` (NumberSequence along
  the length), `faceCamera` (true), `segments`, `curve0` / `curve1`, `taper`, `brightness`, `parent`.
  Thin it out with `Kit.fade(beams, 0.2)`.
- **Rune fallback with Beams**: when the RuneCircle texture is missing, `Kit.groundMark("rune", ...)` now draws
  hair-thin Beam lines (outer + inner circle, ticks, two crossed triangles) that stay crisp at any size and thin
  out on `:stop()`, instead of scaled ThinRing meshes.
- **Cracks that cool to dark (`coolTime`)**: `groundMark` "gouge" (when the Gouge meshes are missing) and "magma"
  cracks now glow white → colour (first quarter) → dark (`opts.dark`, default `el.Dark`) over `coolTime` seconds,
  then the glow fades and the dark cracks stay. Before, they only faded. "frost" keeps its fade unless you pass
  `coolDark = true`. Defaults: gouge 1.5 s, magma 1.6 s, frost 1.2 s.
- **Cooling never ends on a vivid colour (playtest fix)**: every kit cooling (groundMark gouge-mesh cracks,
  gouge/magma/frost-coolDark crack glow, `crystalGlow` with `coolTime` or `:cool()`) now runs white → element colour
  (first 15 %) → a dim, low-saturation ember (by 50 %) → near-black, while the cracks get thinner (mesh cracks sink
  flat and turn more transparent, the glow picture fades toward the dark cracks under it and dims). The end is
  always near-black: `dark` / `el.Dark` (or an ember colour you pass) only gives it a faint hue. Your own
  `Mesh.play(..., { colorTo = ... })` cracks are not covered: don't end those on a saturated colour either.
- **Self-lit dust and smoke by default**: `Kit.flip` now gives DustBurst LightInfluence 0 (was 0.8), SmokeRoll 0.2
  (was 0.5) and FrostMist 0.15 (was 0.4), so they read in a dark arena and under the world dim. The colour you
  give is what you see: use a mid grey for dust, not a dark one. Your own `LightInfluence` still wins.
- **Flipbooks off check**: `Kit.setFlipbooks(false)` (or `Look.Kit.Flipbooks = false`) makes `Kit.flip` use
  single-picture textures (fire → explosion core, smoke / dust / mist → smoke, electric → Starburst, embers →
  Specs) and `Kit.hasFlip` return false. Use it to check your spell still reads without flipbooks;
  `Kit.flipbooksOn()` tells you the current state.
- **LOD really reduces now**: low graphics quality also counts when graphics are on Automatic (a frame rate under
  `Look.Kit.LowFps` = 40 halves counts); your own casts are no longer exempt from the low-quality halving (they
  still skip the distance reduction); and a budget at reduced / minimal detail gets 3 emitters instead of 6
  (`Look.Kit.LodMinEmitters`). So ask for your most important layers first.
- **World-only dim for `Kit.stage`**: `Kit.stage({ worldOnly = true, ... })` darkens the world through the Lighting
  service (Brightness, Ambient, OutdoorAmbient, environment light scales), which only changes *lit* surfaces:
  ground, walls, bodies. Neon, unlit particles and Beams keep their full strength, so the effect no longer dims
  with the world. The tint goes onto the world's ambient light. `world = 0..1` sets how much (default
  `Look.Kit.Stage.WorldDim` = 0.45), and you can also add `world` to a normal stage. What can't be world-only:
  **desaturate and contrast** (Roblox has no world-only control for them, so they stay in the ColorCorrection and
  touch the effect a little), and **the sky** (it's unlit, so it doesn't darken). The default stage is unchanged.
  Everything is put back exactly afterwards; if LookLighting or the hub changes a Lighting value meanwhile, that
  new value is what gets put back.

```lua
local stage = Kit.stage({ manual = true, from = casterPos, worldOnly = true, tint = el.Light, desaturate = 0.2 })
```

## 0. Budget first (performance)

Make one budget per cast and pass it to every kit call. Your own casts, and casts that hit you, get full
detail. Other players' casts get less the further they are from the camera.

```lua
local mine = Kit.isMine(data.caster, data.victim)
local budget = Kit.budget.new(data.point, mine) -- 250 particles, 6 emitters, 1 light (scaled by distance)
Kit.sparks(att, 30, { el = el, budget = budget })
Kit.floorLight(data.point, el.Light, 14, 2.5, 0.4, { budget = budget })
-- for your own emitters:
local n = budget:take("particles", 20)
if budget.lod < 1 then --[[ skip the smoke flipbook, extra rings ]] end
```

## Rule 1: value structure (white core, coloured rim, dark neighbour)

- `Kit.slash` and `Kit.starFlash` already draw a white core plus a coloured rim, and the slash adds a dark copy.
- Every glowing layer of your own needs one of these dark neighbours: `Common.flipSmoke` / `Kit.flip("SmokeRoll")`
  with `el.Dark`, `Mesh.play(..., { dark = el.Dark })`, or dark specks (`Common.specks`).
- The world is darker than the effect. Use `LookLighting.apply("Showcase")` when you judge a spell.
- Greyscale check: a screenshot of the spell still has to read in black and white.

```lua
Common.burst(att, 4, Kit.flip("SmokeRoll", { Color = ColorSequence.new(el.Dark), Size = Common.nseq({ { 0, 3 }, { 1, 7 } }) }))
```

## Rule 2: timing (full size on frame one, 2-3 frame star, long tail)

- **Every spawn and release frame gets a star flash.** It shows for 2-3 frames and then cuts, with no fade.

  ```lua
  Kit.starFlash(tipAttachment, el.Primary, 8)      -- 3 frames
  Kit.starFlash(hitPos, el.Secondary, 5, 2)        -- 2 frames, smaller
  ```
- Nothing important fades *in*. Create meshes at full size (`Mesh.play` without a grow-in), and use Neon for
  the frame-one pop.
- The tail lasts 0.5-2 s and is quiet: embers (`Kit.flip("EmberSpecks")`), smoke, ground marks, shards.

## Rule 3: thin and sharp shapes

```lua
-- a crescent lying flat in cf's XZ plane, bulging forward (cf.LookVector); fades by getting thinner while it sweeps
Kit.slash(CFrame.lookAt(hand, hand + aim) * CFrame.Angles(0, 0, math.rad(30)), {
	el = el, size = 8, time = 0.2, sweep = 0.8,
})
-- streak sparks along the hit direction
Kit.sparks(hitPos, 24, { el = el, dir = -aim, spread = 50, budget = budget })
```

For rings, use `Mesh.play("ThinRing", ...)`, never a fat ring band.

## Rule 4: hand-off between layers (slash 35 ms, then star 50 ms, then splash 80 ms, then sparks 150 ms)

```lua
Kit.slash(cf, { el = el, time = 0.12 })
task.delay(0.035, function()
	Kit.starFlash(hitPos, el.Primary, 6)
	Kit.flipBurst(hitPos, "ElectricSplash", 2, { Color = ColorSequence.new(el.Secondary), Size = NumberSequence.new(5), Lifetime = NumberRange.new(0.1) }, { budget = budget })
end)
task.delay(0.085, function()
	Kit.sparks(hitPos, 20, { el = el, gravity = 40, budget = budget })
end)
```

## Rule 5: physical leftovers

```lua
Kit.groundMark("gouge", data.point, data.normal, 6, { el = el, dir = aim }) -- dark gouge + cracks cooling white to colour to dark
Mesh.throwRocks(look.position, look.normal, 4, look, 6)                     -- real rocks (Mesh)
Common.burst(att, 10, Kit.flip("DustBurst", { Color = ColorSequence.new(Color3.fromRGB(150, 140, 125)) }))
```

## Rule 6: light the floor under every big effect

There is one light per cast. It is shadowless, small and short, and its range and brightness are capped by
`Look.Kit`.

```lua
Kit.floorLight(data.point, el.Light, 14, 2.5, 0.45, { budget = budget })
```

## Rule 7: solid crystals that pop in and out, removed in order

```lua
local shards = {}
for i = 1, 16 do
	shards[i] = Mesh.clone("IceShard", { CFrame = cf_i, Size = size_i, Material = Enum.Material.SmoothPlastic, Color = el.Primary })
end
Kit.starFlash(center, el.Core, 10)              -- covers the pop-in
Kit.flipBurst(center, "FrostMist", 6, { Color = ColorSequence.new(el.Core) }, { budget = budget })
task.delay(1.8, function()
	Kit.removeInOrder(shards, 0.03, "ice", { el = el, budget = budget }) -- each goes white for 2 frames, then a puff
end)
```

Conjured weapons and crystals:

```lua
local spear = Kit.conjure("ArcaneLance", handCf, {
	el = el, scale = 1.5,
	follow = function() return hand and hand.Parent and hand.CFrame * CFrame.new(0, -1, 0) or nil end,
})
-- ... later
Kit.unconjure(spear, { style = "ember" })  -- or "ice", "stone", "energy"
```

## Rule 8: hit overlay

The struck body flashes the attacker's colour for 0.3-0.5 s:

```lua
Kit.hitOverlay(victim, el.Secondary)       -- default Look.Kit.HitOverlayTime
```

## Rule 9: stage the big ones

```lua
-- finisher with a 1 s charge: dim while charging, release kicks FOV + blur, then a 0.5 s recovery
local stage = Kit.stage({ manual = true, from = casterPos, tint = el.Light })
Common.afterCharge(data.caster, 1.0, function()
	stage:pulse()       -- FOV kick + short blur on the release frame
	task.delay(0.15, function() stage:release() end)
end)
-- if the cast is cancelled, call stage:release() too (it also ends by itself after Look.Kit.Stage.MaxTime)
```

A one-shot big hit uses `Kit.stage({ from = point, hold = 0.2 })`, which dims, kicks and comes back by itself.
Several stages at once combine (the strongest wins). When the last one ends, the colour correction, blur and
FOV go back exactly to what they were. The world dim also darkens the effect a little. That's intended: it
works like the exposure dip in the reels.

## Rule 10: mark area attacks on the ground first

```lua
local rune = Kit.groundMark("rune", target, Vector3.yAxis, radius * 2, { el = el, life = data.windUp + 0.2 })
-- on impact:
if rune then rune:stop() end
Kit.groundMark("frost", target, Vector3.yAxis, radius * 2, { el = el })  -- or "magma", "gouge"
```

## Flipbooks

`Kit.flip(name, props)` returns an emitter property table, and `Kit.flipBurst(at, name, count, props, opts)` emits
it once. The names are FireBurstHD, FireLoop, SmokeRoll, ExplosionHD, ElectricSplash, FrostMist, DustBurst and
EmberSpecks.

- **Layout:** the kit keeps a layout table (8x8 or 4x4). A `Config.Vfx.TextureLayouts[name]` entry overrides it.
- **Fallback:** until an id is in `Config.Vfx.Textures`, the kit uses FireSim, SmokeSim, SmokeFlip, Starburst or
  Specs. Use `Kit.hasFlip(name)` to check which one you'll get.
- **Old phones:** they may switch flipbooks off, so the spell must still read without them.

## Done checklist for a spell

- [ ] There's a star flash on every spawn and release (`Kit.starFlash`).
- [ ] Every glowing layer has a white core and a coloured rim, with a dark neighbour.
- [ ] Shapes are thin: slashes, rings and streak sparks, and they fade by thinning.
- [ ] Layers hand off to each other; something new happens every 30-150 ms.
- [ ] The impact peaks in 1-2 frames, and a 0.5-2 s tail of leftovers follows.
- [ ] There's one floor light, kept modest. Bodies must not wash out.
- [ ] Struck bodies get the hit overlay.
- [ ] Crystals and weapons pop in and out under a flash and mist. Pieces are removed in order.
- [ ] Finishers and Legendaries are staged.
- [ ] Area attacks are telegraphed.
- [ ] The spell uses a per-cast budget and looks fine at `lod` 0.25.
- [ ] Judged under `LookLighting.apply("Showcase")`.
