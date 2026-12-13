# VFX mesh kit – Blender → Roblox

The 3D shapes spell effects are built from. Owner request (2026-12-09): effects need far more detail and realism;
"some developers actually make 3D parts for the effects in Blender… don't cheap out here".

## Why meshes (research, 2026-12-09)

- KB `Spell VFX and Hit Reactions` / `Technical Best Practices`: "real objects are real meshes; sprites only add
  dust, sparks and glow on top" (SyphoDev, YorusDevs, web craft bundle; confidence medium). Layers that end at
  different times, flash cut after 1–4 frames, white core + coloured edge + dark under-copy.
- Community workflow (DevForum VFX tutorial, EasyVFX plugin, Claude-skill references): model the slash / ring /
  swirl / dome / ground-wave in Blender, export, and at runtime **clone, scale, spin and fade** it. UVs along the
  sweep (U) and across it (V) so a gradient texture can fade a slash from tip to tail.
- Roblox limits found:
  - MeshPart textures can't scroll (Texture objects ignore mesh UVs; UV scrolling needs EditableMesh, slow).
    So motion comes from **moving, scaling and spinning the mesh**, not from scrolling textures.
  - The **ForceField** material on a textured mesh animates the texture by itself (red channel = pattern) –
    usable for energy shells and domes, but its speed can't be controlled.
  - `SpecialMesh` Scale / Offset / VertexColor can be tweened (VertexColor tints its texture).
  - Glow: Neon material (bloom) for hot cores; a darker, slightly bigger unlit copy behind for contrast.
- Particles vs meshes: an older DevForum view says pure particles are cheaper; 2026 creators say meshes are the
  biggest quality gain. Plan: a few low-poly meshes per effect for shape, particles for detail, check on a phone.

## The kit (`vfxkit.py`, 39 meshes; 42 with vfxkit_beams1.py, ~48k triangles in total)

ThinRing (thin shockwave line, stays crisp at any size), ShockFront (short upright air wall), Slash, WindArc, ShockRing, ShockWall, Swirl, Funnel, SpikeBurst, Crater, Rock1–4, Slab, RockPillar, RockSpike,
IceShard, IceCluster, FlameTongue, Blob, WaveCrest, SplashCrown, OrbShell, HexDome, HexPanel, HelixStrands,
HookHead, Needle, BeamCore, ChainLink, StoneFist, LassoLoop, MagmaShell, ShadowTendril, ArcaneLance, LightRays, ShadowTentacle, ShadowClaw. Preview: `Assets/Blender/VfxMeshes/Renders/kit_sheet.png`.

Every mesh: closed with some thickness (MeshParts are one-sided), UVs along the sweep, vertex colour "Col" for
shading, centred on its bounding box, ~2 studs across (the game sets the real size), low-poly.

## Build and upload

1. `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/VfxMeshes/vfxkit.py`
   → `Assets/Export/VfxMeshes/VfxKit.fbx` + `VfxKit.json` (sizes), `Assets/Blender/VfxMeshes/VfxKit.blend`.
2. Upload `VfxKit.fbx` with Open Cloud (Model asset, creator user 25776148); `Assets/Export/VfxMeshes` is an
   approved upload folder (owner, 2026-12-09). Current asset id in `asset_ids.json` (v2: 88969730446450).
3. Insert it in Studio, divide every MeshPart's Size by 100 (the importer makes them 100x too big), reset CFrame,
   and put them in `ReplicatedStorage.Assets.VfxMeshes.<Name>` (replacing the old folder).

The three hook meshes (ChainLink, StoneFist, LassoLoop, added 2026-12-09) are also exported alone as
`VfxKitHooks.fbx` (asset 75293272497224) and were added to the folder without replacing the rest.
MagmaShell (Blaze Orb: a cracked lava crust, 27 plates with open cracks for a glowing core inside, 1,180 tris,
added 2026-12-09) is exported alone as `VfxKitOrbs.fbx` (asset 117189389246175), added the same way.
Preview: `Assets/Blender/VfxMeshes/Renders/magma_shell.png`.
The Late-stage meshes (added 2026-12-09) are exported alone as `VfxKitLate.fbx` (asset 93711958057759), added the
same way. Preview: `Assets/Blender/VfxMeshes/Renders/late_meshes.png`. Roblox sizes (X x Y x Z):
- ShadowTendril (Shadow Cloud): a billowy smoke tentacle rising along +Y, bending over into a curled tip, base
  ~0.5 thick tapering to a point; 2.22 x 4.07 x 1.53, 1,464 tris. Origin = bounding-box centre (the base is at
  -Y/2, so offset it by half its height to stand it on a point).
- ArcaneLance (Arcane Rain): a faceted hexagonal crystal lance, point at -Y, small crystal splinters and three
  thin flared fins round its back half; 0.86 x 4.00 x 0.84 (core ~0.5 wide), 180 tris, flat shaded.
- LightRays (Flash): ~24 thin tapered blades in a flat starburst in the XZ plane (Y up), radius 1, lengths
  0.6-1; 2.00 x 0.03 x 2.00, 240 tris.

Shadow Cloud's evil tentacles (added 2026-12-09, owner: "more detailed, more evil", and they attack) are exported
alone as `VfxKitShadow2.fbx` (asset 133453435605133), added the same way. Preview:
`Assets/Blender/VfxMeshes/Renders/shadow_tentacles.png`. Roblox sizes (X x Y x Z):
- ShadowTentacle: a ridged, segmented tentacle rising along +Y in a slight S-curve, tapering to a hook that curls
  over toward +X at the tip, with two staggered rows of thorny barbs along its +X side swept back toward the base;
  1.15 x 5.32 x 0.92, 1,716 tris. Base = -Y/2 (2.66 below the centre).
- ShadowClaw: three ridged talons out of a knotted base, bowing out and curling in at the tips, one thorn on each;
  1.82 x 2.58 x 1.89, 1,328 tris. Knot at -Y; squash X/Z to close the talons.

Boulder Roll's meshes (added 2026-12-09) are built by their own script `vfxkit_boulder.py` (reuses vfxkit.py's
helpers; run it like vfxkit.py) and exported alone as `VfxKitBoulder.fbx` (asset 105684038068692). Preview:
`Assets/Blender/VfxMeshes/Renders/boulder.png`. Sizes (Blender units = studs after the /100):
- Boulder: a lumpy granite boulder with 9 flat chipped facets, three wobbling cracks (grooves, darker vertex
  colour) and three smaller stones half sunk into it; 1.98 x 1.85 x 2.00, 1,520 tris. Flat shaded.
- BoulderChunk1-3: broken pieces, each with one big fresh break face, a smaller one and chips; ~1.5-2.5 across,
  320 tris each.

Flame Beam / Freeze Ray meshes (added 2026-12-09) are built by their own script `vfxkit_beams1.py` (uses the
vfxkit.py helpers) and exported alone as `VfxKitBeams1.fbx` (asset 91938559428164), added the same way. Preview:
`Assets/Blender/VfxMeshes/Renders/beams1_meshes.png`. Roblox sizes (X x Y x Z):
- FrostSpiral: 48 faceted frost crystals (with small side branches) on a thin ribbon making 2 turns round the Y
  axis, radius 0.75; 2.68 x 6.26 x 2.71, 2,400 tris. Stretched/tiled along the Freeze Ray and spun.
- FrostImpact: a low jagged ice mound with 17 crystals bursting out of it, 5 big ones mostly upward; 2.50 x 2.24
  x 2.03, 440 tris. Base = -Y/2 (1.12 below the centre); stand it with Mesh.up(point, normal).
- FlameJet: a flaring cone torn into 5 twisting flame tongues, narrow at -Y, ragged at +Y; 2.21 x 6.03 x 2.25,
  1,820 tris. Used see-through along the Flame Beam (particles carry the fire).

The Mid-stage beam meshes (Jet Stream, Spike Line; added 2026-12-09) are built by their own script
`vfxkit_beams2.py` (reuses the helpers in `vfxkit.py`), exported alone as `VfxKitBeams2.fbx` (asset 128224464331533)
and added the same way. Preview: `Assets/Blender/VfxMeshes/Renders/beams2_meshes.png`. Roblox sizes (X x Y x Z):
- StoneSpikeA / B / C: jagged 7-sided rock spikes with chipped facets and strata bands, point up (+Y). A tall and
  slightly bent 1.26 x 2.87 x 1.35; B squat, leaning, with a broken notch 1.61 x 2.24 x 1.75; C a main point with
  a side spur 1.51 x 2.54 x 1.34. 210/210/420 tris. Base = -Y/2 (1.43 / 1.12 / 1.27 below the centre).
- WindCoil: three thin spiral ribbons of air (1.6 turns) wound round the Y axis, open ends; 1.94 x 2.16 x 2.01,
  2,184 tris. Stretch Y to lay pieces end to end along a beam and spin them.

## Using them (`src/client/Fx/Mesh.luau`)

- `Mesh.play(name, o)`: one mesh with a life: size (`scale`, `grow` – a Vector3 grows each axis apart, so rings
  widen without getting tall), motion (`vel`, `gravity`, `drag`, `spin`), `follow` (stuck to a projectile; ends when
  it returns nil), colour (`color`/`colorTo`), fade (`alpha`, `hold`) or `cut` (flash: gone after 1–4 frames).
- Looks: `Mesh.energy` (white core + coloured glow + dark copy), `Mesh.ice` (glass + glow inside), `Mesh.water`
  (glass + light glow + shine), `Mesh.rock` (the ground's own colour/material).
- Helpers: `Mesh.up(pos, normal)` (lie on a surface), `Mesh.along(pos, dir)`, `Mesh.throwRocks(...)` (real tumbling
  rocks), `Mesh.clone(name, props)` (a plain copy to tween yourself, e.g. the Rock Pillar column).
- Sizes: kit meshes are ~2 studs across, so `scale = diameter / 2`. Rings must end at the spell's real radius.

## What we learned testing (2026-12-09)

- Neon meshes glow and read in the dark; Glass/plastic go dark without light (ice/water get a glowing copy inside).
- A wide ring band scaled up fills the whole circle (looked like a white puddle) → ThinRing for shockwaves.
- Solid flame meshes look like plastic lumps → flames stay mostly see-through (alpha ≥ 0.45), particles carry fire.
- Air (gust, block) must stay pale and see-through; white-hot solid shapes look wrong for wind.

## Which spell uses what (all built 2026-12-09)
 Slam (Crater, ShockRing, ShockWall, Rocks, Slabs), Bolt (SpikeBurst,
  ShockRing), Gust (WindArc, Swirl), Flame (FlameTongue, Blob), Ice Shards (IceShard, IceCluster), Rock Pillar
  (RockPillar, RockSpike, Rocks, Crater), Splash (WaveCrest, SplashCrown), Orb (OrbShell, Blob, SpikeBurst),
  Wall (HexPanel), Block (HexDome), Hook (HookHead, HelixStrands), Zap (SpikeBurst, Needle), Beam (BeamCore,
  HelixStrands), Dash (WindArc, Slash).

## Freeze ice (W-041, 2026-12-09)

Owner: the freeze on a player must look natural, not like a block, with variants. Built by their own script
`vfxkit_freeze.py` (reuses vfxkit.py's helpers), exported alone as `VfxKitFreeze.fbx` (asset 114749144057155),
added to `ReplicatedStorage.Assets.VfxMeshes` the same way. Preview `Assets/Blender/VfxMeshes/Renders/freeze_meshes.png`.
Sizes (Roblox X x Y x Z), tris, and where the base sits below the centre:
- IceCrust: a jagged faceted band (open middle, axis Y) with 15 crystals pointing out/up/down; 3.01 x 1.15 x 3.21, 472 tris, centred.
- IceSpikeCluster: 8 long crystals fanning up from a knot plus chips; 2.24 x 2.39 x 1.61, 332 tris, base 0.96 below centre.
- IceShardSpire: a tall bent two-part crystal with 7 small ones at its foot; 2.12 x 4.07 x 1.10, 216 tris, base 1.86 below.
- IceFeetPatch: an irregular frozen-ground slab with 17 crystals round/near its rim; 4.65 x 1.03 x 4.88, 488 tris, slab bottom 0.44 below.
Used by `src/client/Fx/Freeze.luau`.

## Burrow (Earth Dash, 2026-12-09)

`vfxkit_dash3.py` (reuses vfxkit.py / vfxkit_boulder.py helpers) → `VfxKitDash3.fbx` (asset 137245241072245), added to
`ReplicatedStorage.Assets.VfxMeshes` the same way. Preview `Assets/Blender/VfxMeshes/Renders/dash3_meshes.png`.
- DirtMound: a lumpy ridge of churned soil, long along Z (its travel direction), flat bottom, a few dark cracks,
  7 clods/stones half sunk in its top; 2.11 x 0.70 x 3.06, 1,840 tris, flat bottom at -Y/2. Used by `src/client/Fx/Burrow.luau`.

## Dash meshes, part 1 (2026-12-09)

Built by `vfxkit_dash1.py` (reuses vfxkit.py's helpers), exported alone as `VfxKitDash1.fbx` (asset 115605810499657),
added to `ReplicatedStorage.Assets.VfxMeshes` the same way. Preview `Assets/Blender/VfxMeshes/Renders/dash1_meshes.png`.
- IceSheet (Ice Slide's trail): an irregular, gently bumpy clear-ice slab with chipped jagged long sides, 18 small
  crystals along both rims and 4 rime lumps; ends near full width so pieces lie end to end; length along Z;
  4.50 x 0.72 x 6.00, 916 tris.
- EmberCrack (Blaze Dash's fire line): a strip of branching raised fissure lines, drawn Neon over the scorch;
  3.09 x 0.08 x 6.10, 972 tris.
Used by `src/client/Fx/IceSlide.luau` and `src/client/Fx/BlazeDash.luau`.

The Wave Ride / Gale Dash meshes (`vfxkit_dash2.py`, added 2026-12-09) are exported alone as `VfxKitDash2.fbx`
(asset 78929472892020), added the same way. Preview: `Assets/Blender/VfxMeshes/Renders/dash2_meshes.png`.
Roblox sizes (X x Y x Z):
- SurfWave (Wave Ride): a curling breaking wave, low at the back, the lip curling over the front with ragged foam
  teeth, ends lower and trailing; open at the back for a rider. 3.00 x 1.33 x 2.02, 2,240 tris. Its curl points
  along -LookVector: turn it 180 degrees about Y (`WaveRide.luau` does) to face the way it travels.
- GustRing (Gale Dash): a vortex ring of air, three thin ribbons wound round a torus, lying flat (hole along Y).
  2.47 x 0.53 x 2.47, 2,160 tris.

## Lightning meshes, part 1 (2026-12-09)

`vfxkit_lightning1.py` (reuses vfxkit.py's tube/Builder helpers) → `VfxKitLightning1.fbx` (asset 103247331263246), added to
`ReplicatedStorage.Assets.VfxMeshes` the same way. Preview `Assets/Blender/VfxMeshes/Renders/lightning1_meshes.png`.
Roblox sizes (X x Y x Z):
- LightningForkA / B / C: a real lightning channel along Y, end to end exactly ~4.02 studs (so `Mesh.along(midpoint,
  dir)` with a Y scale of distance/4 stretches it between two points), sharp zig-zag kinks, thick in the middle and
  thin at the ends, 2-4 thinner side branches that split again. Three seeds, swapped every few frames to flicker.
  1.50 x 4.02 x 1.04 (1,278 tris), 1.18 x 4.02 x 0.84 (1,022), 1.00 x 4.02 x 1.37 (1,102).
- ScorchStar: a Lichtenberg figure (the fern-like branching burn lightning leaves on the ground), flat, burnt centre
  and ~9 branching streaks; 2.61 x 0.04 x 2.48, 2,070 tris.
Used by `src/client/Fx/Thunderbolt.luau` and `src/client/Fx/LightningDash.luau`.

## Lightning meshes, part 2 (Thunder Slam, Electric Fence, 2026-12-09)

Built by `vfxkit_lightning2.py` (reuses vfxkit.py's helpers), exported alone as `VfxKitLightning2.fbx` (asset
93902971556421), added to `ReplicatedStorage.Assets.VfxMeshes` the same way. Preview
`Assets/Blender/VfxMeshes/Renders/lightning2_meshes.png`. Roblox sizes (X x Y x Z):
- FencePost: an iron rod with a bolted foot flange, three ribbed insulator bells near the top, a spiked cap and a
  wire ring; 0.60 x 4.20 x 0.57, 1,340 tris, centred (foot at -Y/2). Drawn dark Metal.
- FulguriteCrack: a flat lightning tree of raised fissures branching out from a fused glassy blister, glass beads
  along it; 3.62 x 0.36 x 3.28, 2,076 tris. Drawn Neon (glowing, cooling) and again as dark Glass.
- ThunderChannel: a tall jagged lightning channel along Y with 10 forks (some with twigs), thicker at +Y;
  2.23 x 8.15 x 1.57, 1,688 tris.
- ArcWebA / ArcWebB: flat webs of 3-4 jagged strands spanning X with small forks (thin axis Z);
  2.04 x 1.78 x 0.15 / 2.02 x 1.97 x 0.14, ~1,500 tris each. Swapped and flipped every few frames between fence posts.
Used by `src/client/Fx/ThunderSlam.luau` and `src/client/Fx/ElectricFence.luau`.

## Lightning meshes, part 3 (2026-12-09)

`vfxkit_lightning3.py` (reuses vfxkit.py's helpers) → `VfxKitLightning3.fbx` (asset 131040960802554), added to
`ReplicatedStorage.Assets.VfxMeshes` the same way. Preview `Assets/Blender/VfxMeshes/Renders/lightning3_meshes.png`.
Roblox sizes (X x Y x Z):
- PlasmaShell (Ball Lightning): a web of 16 forking jagged filaments of current wrapped round a sphere (no surface);
  2.00 x 1.99 x 2.04, 2,144 tris. Drawn Neon round the orb's core and spun so the veins crawl; also the burst.
- ArcTendril (Ball Lightning, Lightning Beam): a forking zig-zag lightning channel along +Y with 4 side forks;
  1.89 x 4.26 x 1.46, 440 tris. Stretch Y to the strike length (scale Y = length / 4.26).
- WhipLash (Shock Whip's crack): a jagged strike curling round into a hook, lying flat (thin along Y);
  2.80 x 0.49 x 2.64, 390 tris.
Used by `src/client/Fx/BallLightning.luau`, `LightningBeam.luau`, `ShockWhip.luau`.

## Overhaul look kit, part 1 (2026-12-09, Docs/VfxReference/VFX_OVERHAUL_PLAN.md phase A)

`vfxkit_overhaul1.py` (reuses vfxkit.py's helpers) → `VfxKitOverhaul1.fbx` (asset 108915496805522), added to
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_overhaul1.luau` (Edit mode). Preview
`Assets/Blender/VfxMeshes/Renders/overhaul1_meshes.png`. The reels' "thin and sharp" shapes, solid crystals and
physical leftovers. Sizes are Roblox X x Y x Z.

**Axes, checked in Studio (EditableMesh read):** the FBX importer turns our meshes 180 degrees about Y, so Roblox
X = -Blender x and Roblox Z = +Blender y (Y = Blender Z, as before). This explains SurfWave's "turn it 180".

**Pivots:** where a point other than the box centre is useful, the template has `PivotOffset` set and an attribute
`PivotFrac` (= pivot / Size). PivotOffset does not scale when Size changes, so after a resize use
`CFrame.new(part.Size * part:GetAttribute("PivotFrac"))`.

- SlashThinA / B / C: thin sickle crescents lying flat (XZ plane), arc 90 / 160 / 270 degrees, outer radius 1,
  lens cross-section with razor edges, needle tips, widest at about a third, slight twist. Pivot = arc centre (spin
  there). 0.29 x 0.03 x 1.41 (544 tris), 0.83 x 0.03 x 1.97 (864), 1.71 x 0.03 x 2.00 (1,344).
- RingThin: razor-thin flat ring, radius 1, band ~0.07, irregular jagged outer edge; 1.97 x 0.014 x 2.01, 1,536 tris.
- RingBand: upright thin band ring (vortex / cage rings), radius 1, height 0.3, wall 0.02 with razor rims;
  2.02 x 0.30 x 2.02, 1,440 tris.
- Lance: spear of light along Y, tip at +Y: needle tail, ridged 8-sided shaft, flat leaf-shaped faceted head (wings
  along X); 0.44 x 4.00 x 0.18, 272 tris.
- LanceShaft: plain 6-sided rod along Y, flat ends, for stretching; 0.10 x 4.00 x 0.09, 24 tris.
- StarSpike: 4-point glint, concave spikes in the XY plane (vertical 1, horizontal 0.82), 4 short diagonals, 2 short
  depth spikes; 1.64 x 2.00 x 0.68, 444 tris.
- SpikeCone: 12 thin cone spikes out of a small core in all directions; 1.79 x 1.37 x 1.51, 560 tris.
- Gouge: ground trench along Z (deepest and widest toward +Z, a heap of chunks at the +Z end), torn raised lips,
  tilted broken ground plates, rock chunks; flat outer border = ground level, closed underneath. Pivot = ground
  level at the centre (0.147 above the box centre). 2.90 x 0.81 x 6.00, 2,108 tris. Lift it ~0.01 off the floor
  (the flat border is exactly at ground level and would z-fight) or colour it like the floor (`Mesh.rock`).
- GougeCracks: crack lattice (spine along the trench floor, branches over the lips, cross links) draped on the
  Gouge's surface; same pivot as the Gouge, so `PivotTo` the same CFrame and scale both the same. Draw Neon.
  2.38 x 0.61 x 5.22, 2,248 tris.
- CrystalArm: long crystal blade cluster (spine blade, two fan blades, 7 feather blades, base chips), pivot at
  the base; 1.30 x 4.05 x 0.56, 408 tris. Built for the frost reel's 4-armed star burst.
- CrystalSpireB: tall 7-sided spire with 6 side shards and base chips, pivot at the base; 1.67 x 4.08 x 1.68, 342 tris.
- CrystalShardC: one sharp 5-sided shard, pivot at the base; 0.26 x 2.25 x 0.36, 30 tris.
- EmberChunk: small irregular faceted chunk (gold / molten leftovers); 0.66 x 0.39 x 0.57, 26 tris.

**Crystal look:** the three crystals carry UVs for `Assets/Blender/VfxMeshes/Textures/CrystalLook.png` (1024,
image asset 95880762032759, drawn by the script): every side facet spans U 0..1 with a white edge at both sides and
a slightly darker band inside it, V runs frost-white base → mid cyan → light cyan shoulder; tip facets map to a
triangle tile with white edges. Templates `CrystalArm_Look`, `CrystalSpireB_Look`, `CrystalShardC_Look`
(SurfaceAppearance, ColorMapContent set) sit next to the meshes: clone one into the crystal MeshPart.

## Lightning meshes, Phase C (2026-12-10)

`vfxkit_c_lightning.py` → `Assets/Export/VfxMeshes/VfxKitCLightning.fbx` (asset 107823024516627), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_c_lightning.luau` (size /100). Draw all four Neon. Used by
`src/client/Fx/Shock.luau` (Lightning's shared look) and the Lightning spell modules.
- ArcBurst: 3D forked electric starburst (jagged rays with forks), centre pivot; 1.63 x 1.74 x 1.62, 976 tris.
  Shown for 2-3 frames at a spawn or hit (`Shock.spark`).
- JaggedRing: flat zig-zag electric ring, radius about 1, lies in XZ; 2.29 x 0.10 x 2.43, 968 tris (`Shock.ring`).
- CoilTunnel: jittered helix of 6 loops along Z, centre pivot; 2.19 x 2.16 x 6.06, 696 tris. Stretch Z along a
  path (Lightning Dash's coil tunnel).
- ArcCage: three crossed jagged rings (a gyroscope cage of current); 2.14 x 2.12 x 2.11, 984 tris (Ball Lightning).

## Fire meshes, Phase C (2026-12-10)

`vfxkit_c_fire.py` → `Assets/Export/VfxMeshes/VfxKitFireC.fbx` (asset 127945412964852), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_fire_c.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/fire_c_meshes.png`. Drawn Neon and see-through over the fire particles (solid flame
meshes look like plastic). Used by `src/client/Fx/Flame.luau` (`Flame.blade`) and the Fire spell modules.
- FlameBlade: one thin sharp flame tongue standing up (+Y), wide root, S-bend, needle tip, two small side licks; flat
  (thin along Z); 0.97 x 2.00 x 0.05, 1,620 tris, base at -Y/2. Fades by thinning (`Flame.blade` grows X to 0.12).
- FlameCrown: 14 thin blades round a circle of radius ~1, leaning out, uneven heights, on a thin band (hole along Y);
  2.53 x 1.41 x 2.80, 4,008 tris. Flame Ring / Blaze Orb / Blaze Dash burst crowns.
- FireLash: a smooth whip cord curling into a hook with flame licks off the outside, lying flat (thin along Y);
  3.87 x 0.24 x 3.04, 2,758 tris. Fire Whip's charge coil and crack.
- CrustPlate: a curved lava-crust fragment (sphere patch, convex toward +Y), broken outline, thick edge;
  1.43 x 0.49 x 1.27, 480 tris. Blaze Orb's crust breaking off (dark Basalt copy over a cooling Neon skin).

## Water meshes, Phase C (2026-12-10)

`vfxkit_c_water.py` → `Assets/Export/VfxMeshes/VfxKitWater.fbx` (asset 105489712696244), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_water.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/water_meshes.png`. Drawn by `Water.body` (`src/client/Fx/Water.luau`) as three
layers: a deep-blue Glass rim, a clear glossy Glass body and a faint white Neon foam core inside.
- WaterCrown: a splash crown (thin wall, jagged rim with horns, droplet beads on the tips); 2.39 x 2.15 x 2.52, 8,944 tris.
- WaterCrest: a breaking wave crest, lip curling toward -Z (the LookVector; `Water.CREST_TURN` if a test shows it
  backwards); 3.00 x 1.55 x 1.90, 6,112 tris.
- WaveRing: a circular wave, crest curling outward; radius ~1.08 at scale 1; 2.16 x 0.58 x 2.15, 7,040 tris.
- WaterRope: a twisted water rope along Y (Water Whip, Water Jet); 0.62 x 4.00 x 0.63, 2,592 tris.
- FoamRing: a broken, lumpy flat foam ring; 2.12 x 0.07 x 1.98, 4,320 tris.
- Puddle: a flat irregular puddle with a soft raised edge; 1.94 x 0.05 x 2.38, 2,784 tris.
- Droplet: a teardrop, tip +Y, round bottom -Y; 1.00 x 2.00 x 0.97, 756 tris.
- WaterFan: a fan of water jets thrown along +Y; 1.82 x 1.67 x 2.37, 5,760 tris.

## Wind meshes, Phase C (2026-12-10)

`vfxkit_c_wind.py` → `Assets/Export/VfxMeshes/VfxKitWindC.fbx` (asset 75100473477913), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_windC.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/windC_meshes.png`. Drawn pale and see-through (SmoothPlastic, a white Neon copy only
for the peak), and they fade by thinning. Used through `src/client/Fx/Wind.luau` and the Wind spell modules.
- WindWisp: one frayed grey wind crescent (180°, bulging toward -Z, thin along Y), pivot at the arc centre;
  2.00 x 0.13 x 1.00, 2,832 tris. `Wind.crescent` (the reels' grey wind crescents).
- WindBlades: three nested crescent blades (layered slash), 1.94 x 0.19 x 0.77, 3,552 tris. `Wind.blades`.
- TwisterFunnel: three spiral ribbons winding up a cone (wide at the top) plus two top wisps; 2.33 x 3.83 x 2.20,
  4,456 tris. Wind Orb's twister, Cyclone Slam's column.
- AirRope: three twisted tube strands along Y (4 turns); 0.39 x 4.05 x 0.40, 3,492 tris. Gale Lasso's rope.
- PressureCone: an open fluted shock cone, tip +Y; 2.13 x 1.69 x 2.08, 2,016 tris. `Wind.cone`, Air Blast's nose,
  Gale Dash's nose.
- Leaf: a small curled leaf; 0.31 x 0.17 x 0.71, 472 tris. `Wind.leaves`.

## Earth meshes, Phase C (2026-12-10)

`vfxkit_c_earth.py` → `Assets/Export/VfxMeshes/VfxKitEarthC.fbx` (asset 94775265740590), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_earth_c.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/earth_c_meshes.png`. Rocks take the ground's colour and material (`Earth.rockLook`).
Each "...Core" mesh has exactly the same bounding box as its rock: give both the same CFrame and Size, draw the core
Neon at 94 % of the rock's size (a full-size core showed as a white box), and the molten glow shows only through
the seams between the rock's blocks (`Earth.rockWithCore`, cooling white -> gold -> amber -> dim ember -> dark with
`Earth.cool`; it stops being Neon past 60 % and hides once cold). Used through `src/client/Fx/Earth.luau` and the Earth spell modules.
- StrataPillar / StrataCore: a pillar of stacked, tilted rock layers, base at -Y/2; 2.08 x 6.92 x 2.10, 820 / 256 tris.
  Rock Pillar.
- FracturedSlab / SlabCore: a slab broken into plates; 1.98 x 1.37 x 0.38, 516 / 28 tris. Earthquake's slab wave,
  Stone Wall.
- SpikeCluster: a cluster of leaning stone spikes along +Y, base at -Y/2; 2.06 x 2.71 x 2.17, 332 tris. Rock Pillar,
  Spike Line's end, Boulder Roll, Burrow.
- CarvedFist / FistCore: a fist of carved blocks (palm, fingers, thumb, wrist), knuckles toward -Z (the LookVector,
  checked in Studio); 1.35 x 1.08 x 2.43, 1,280 / 116 tris. Stone Fist.

## Frost meshes, Phase C (2026-12-10)

`vfxkit_c_frost.py` → `Assets/Export/VfxMeshes/VfxKitFrostC.fbx` (asset 126750460924248), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_c_frost.luau` (size /100). Solid ice with the CrystalLook
UVs (same as CrystalArm / SpireB / ShardC): every mesh has a `<Name>_Look` SurfaceAppearance template
(ColorMapContent = CrystalLook 95880762032759) and is drawn SmoothPlastic with the emissive trick
(`Fx/Frost.luau`). Base pivots are set as PivotOffset + attribute PivotFrac. Roblox sizes (X x Y x Z):
- IceLance (Ice Spear): a lance pointing +Y (base = pivot at -Y/2): core prism grown through with two thinner
  crystals (their facets cross the surface like inner refraction planes), a broad flat leaf head, two back-swept
  barbs, a collar of small shards round the tail, a tail point; 0.87 x 4.35 x 0.57, 378 tris.
- IceChainLink (Ice Chain): one faceted hexagonal ice loop lying flat (XZ), long along Z, small frost crystals on
  its outside; 0.87 x 0.15 x 1.27, 546 tris, centre pivot. Same orientation as ChainLink.
- IceChunk (Frost Orb / Ice Wall debris): four stubby crystals from one base; 1.16 x 1.09 x 1.00, 126 tris, base
  pivot.
- IceShell: a hollow ring of tall crystals (radius ~1) leaning in, gap fillers and splayed foot shards, for
  encasing a body; 3.22 x 4.72 x 3.49, 966 tris, base pivot. Not used by the code yet (Frost.luau falls back
  IceShell → CrystalArm).

## Arcane meshes, Phase C (2026-12-10)

`vfxkit_c_arcane.py` → `Assets/Export/VfxMeshes/VfxKitArcaneC.fbx` (asset 71689268136928; v1 91144132317881 had a
hexagram in the sigil, replaced for the kids' game), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_c_arcane.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/arcaneC_meshes.png`. Drawn in Neon (white core copy inside a cyan copy) except the
panel, which is see-through SmoothPlastic so its flat-shaded facets read as crystal. Used through
`src/client/Fx/Arcane.luau` (`Arcane.sigil`, `Arcane.shatter`); every use falls back to the old look without the mesh.
- RuneSigil: a flat magic circle, radius 1 (double outer ring, 24 ticks, 8 simple glyphs, inner ring, 12 small
  diamonds, a middle ring, 6 ticked spokes, centre ring; NO stars/pentagrams/hexagrams/crosses), thin lines;
  2.00 x 0.04 x 2.00, 3,976 tris. `Arcane.sigil`: the ground rune telegraph of
  Force Slam, Arcane Rain, Arcane Dash and Shadow Cloud (cold copy) instead of the Kit "rune" decal.
- CrystalPanel: a thin faceted crystal slab with a jagged crystal top and crystals at its foot, base at -Y/2;
  2.00 x 2.20 x 0.64 (slab ~0.25 thick), 1,036 tris. Arcane Wall's body (stretched to the wall, height x1.1).
- LanceShardA / B / C: broken pieces of the ArcaneLance crystal (hex prism, slanted chipped breaks; A keeps the
  point, B has a splinter, C a short chunk), long along Y; 0.48 x 1.60 x 0.49, 0.65 x 1.46 x 0.50, 0.44 x 0.69 x
  0.44, 24-44 tris. `Arcane.shatter`: Arcane Wall's crash, Arcane Rain's lances breaking, Force Slam's splinters.

## Shadow meshes, Phase E (2026-12-10)

`vfxkit_e_shadow.py` → `Assets/Export/VfxMeshes/VfxKitShadowE.fbx` (asset 71309316111466), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_e_shadow.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/shadowE_meshes.png`. Shadow's look: deep navy/violet, see-through, a thin cold rim;
never an opaque black blob, no occult symbols. Used through `src/client/Fx/Void.luau` and the Shadow row modules.
Roblox sizes (X x Y x Z):
- VoidShard: a crooked faceted sliver of solid void (split obsidian), point at +Y, broken base with two splinters;
  0.96 x 3.17 x 0.42, 82 tris, flat shaded. Nightfall's falling shards, Shadow Bolt / Dark Orb debris.
- ShadowHand: a clawed hand of shadow reaching toward -Z (the LookVector): palm, four jointed fingers curling in at
  the tips, a thumb, the wrist fraying into three smoke wisps toward +Z; 1.09 x 0.89 x 2.77, 1,760 tris. Shadow Grab.
- VeilDrape: a hanging curtain of shadow cloth in XY (thin along Z): soft folds, wavy top, tattered strips at the
  bottom; 2.02 x 2.04 x 0.33, 5,456 tris. Shadow Veil (layered see-through copies).
- VoidRift: a flat torn-hole outline in XZ: a jagged ring with splinters pointing inward; 2.02 x 0.04 x 2.05,
  576 tris. Shadow Step's entry / exit, Shadow Burst's centre, Void Beam's end.

## Light meshes, Phase E (2026-12-10)

`vfxkit_e_light.py` → `Assets/Export/VfxMeshes/VfxKitLightE.fbx` (asset 70477090513221), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_e_light.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/lightE_meshes.png`. Drawn Neon (a white core copy inside a gold rim copy) through
`src/client/Fx/Light.luau` (`Light.neon`) and the Light spell modules; every use falls back without the mesh.
- LightBow: a slim recurve bow standing upright (height along Y), belly bulging toward -Z, tips curling back,
  a small arrow rest at the grip; 0.12 x 2.01 x 0.66, 1,308 tris. Light Arrow's conjured bow.
- SunSigil: a flat sun etching (inner ring, outer ring, 32 tapered rays of three lengths, small dots), radius 1,
  lies in XZ; 2.00 x 0.02 x 2.00, 1,728 tris. Radiant Slam's burnt-in mark, Starfall's telegraph. No stars/crosses.
- StarCorona: 46 needle rays (crossed blades) of mixed length out of a small faceted core, radius ~1;
  1.51 x 1.95 x 1.67, 1,124 tris. Star Orb's star, Starfall's falling stars.
- LightCurtain: a row of 13 vertical tapered god-ray blades on a thin foot line, base at -Y/2;
  2.04 x 2.00 x 0.07, 168 tris. Light Barrier's body.
- HaloRing: a thin flat ring (radius 1) with 24 short spokes pointing out, lies in XZ; 2.44 x 0.02 x 2.44
  (ring radius 1 = 0.82 of half the X size), 1,312 tris. Light Tether's loop, the Heal halo, Blink.

## Rain-column meshes, Phase E (2026-12-10)

`vfxkit_e_rain.py` → `Assets/Export/VfxMeshes/VfxKitERain.fbx` (asset 88196319201199), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_e_rain.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/e_rain_meshes.png`. Used by `src/client/Fx/MeteorShower.luau`, `Hailstorm.luau`,
`Downdraft.luau`, `Rockfall.luau`, `Downpour.luau` (through `Fx/SkyRain.luau`). Roblox sizes (X x Y x Z):
- MeteorRock / MeteorCore: a lumpy egg-shaped meteor of 18 crust plates with open cracks, blunt nose at -Y, tail at
  +Y; the core has the same box (draw it Neon at 94 % inside the dark rock). 2.22 x 3.14 x 2.14, 1,064 / 96 tris.
- Hailstone: a lumpy hailstone with 9 knobs; 2.58 x 1.89 x 2.19, 1,280 tris.
- Overhang / OverhangCore: a broken rock shelf (16 flat carved blocks with seams, 13 teeth hanging under it), flat
  side up; the core is a molten sheet with the same box. 5.54 x 2.34 x 5.36, 1,540 / 96 tris.
- AirColumn: 10 thin air ribbons twisting down a tube (top +Y) that flares and curls out at the foot (-Y);
  3.98 x 3.33 x 4.02, 3,200 tris. Drawn pale and see-through.
- RainCurtain: ~150 thin rain streaks on a cylinder (radius ~1); 2.04 x 4.24 x 2.04, 1,800 tris.

## Fire Reaction meshes, Rare (2026-12-10)

`vfxkit_r_fire.py` → `Assets/Export/VfxMeshes/VfxKitRFire.fbx` (asset 84151023781556), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_r_fire.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/r_fire_meshes.png`. Used by `Fx/Plasma.luau`, `Firestorm.luau`, `Lava.luau`,
`Geyser.luau`, `SolarFlare.luau`; every use falls back without the mesh. Roblox sizes (X x Y x Z):
- PlasmaFilaments: 12 thin jagged filaments (some forking) from a small hub out to radius ~1, like a plasma globe;
  1.64 x 1.84 x 1.49, 4,688 tris. Drawn Neon inside the Plasma ball and spun.
- FireVortex: 8 thin flame ribbons twisting up round Y, radius 0.55 at the foot flaring to 1 at the top into
  ragged tips, base at -Y/2; 1.95 x 2.82 x 1.96, 4,288 tris. Firestorm's spinning wall (see-through Neon copies).
- LavaPool: ~22 flat crust plates with open seams and a rough raised rim, flat in XZ (radius ~1.1);
  2.28 x 0.27 x 2.27, 1,952 tris. Lava's pool (dark Basalt over a Neon disc part).
- GeyserColumn: a bulging, twisting water trunk (radius ~0.35) flaring at the top into a ragged crown lip, three
  streams peeling off and falling back, base at -Y/2; 2.18 x 4.47 x 2.21, 3,724 tris. Geyser's eruption.
- SolarLoop: a prominence loop of three twisting strands arching up from two feet in the XY plane, feet at -Y/2;
  2.36 x 1.53 x 0.29, 1,764 tris. Solar Flare's fire arcs.

## Technique meshes 1-7, Rare (2026-12-10)

`vfxkit_r_tech1.py` → `Assets/Export/VfxMeshes/VfxKitRTech1.fbx` (asset 83425672816242), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_r_tech1.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/rtech1_meshes.png`. Used by `Fx/Harpoon.luau`, `Mortar.luau`, `Turret.luau`,
`Comet.luau`; every use falls back without the mesh. Roblox sizes (X x Y x Z):
- HarpoonHead: a four-edged crystal blade pointing FORWARD (-Z, the LookVector), two pairs of back-swept barbs,
  a hexagonal collar and a short socket; 1.10 x 0.84 x 2.90, 116 tris.
- MortarShell: a 12-sided faceted crystal bomb, nose FORWARD (-Z), a raised band and four tail fins;
  1.28 x 1.28 x 2.55, 344 tris.
- TurretSpire: a stepped hex plinth, a tapering crystal column with three buttresses and four claw prongs on top
  (the eye is a ball part held between them, ~3.9 above the base); 2.30 x 4.35 x 1.99, 632 tris. Base = -Y/2.
- CometNose: a thin hollow nose cone, nose FORWARD (-Z), open at the back and torn into six long swirling
  tongues; 2.04 x 2.02 x 4.13, 5,184 tris. Drawn see-through round the flying caster.

## Earth / Water / Shadow / Light Reaction meshes, Rare (2026-12-10)

`vfxkit_r_earthwater.py` → `Assets/Export/VfxMeshes/VfxKitREarthWater.fbx` (asset 77096067587205), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_r_earthwater.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/rEarthWater_meshes.png`. Used by `Fx/Mud.luau`, `Sinkhole.luau`, `Crystal.luau`,
`Ink.luau`, `Eclipse.luau`; every use falls back without the mesh. Roblox sizes (X x Y x Z):
- QuartzCluster: 12 faceted hexagonal quartz crystals out of one foot, leaning out; base at -Y/2; 1.62 x 2.21 x 1.13.
- QuartzSpire: one tall hexagonal crystal with three small ones at its foot; base at -Y/2; 0.85 x 3.06 x 0.78.
- SinkRim: a ring of 18 broken ground plates tipped down into the middle (radius ~1), lies in XZ; 2.15 x 0.57 x 2.23.
- SinkFunnel: a deep lumpy funnel, top at +Y/2; 1.80 x 0.93 x 1.81.
- MudSplat: a flat splat with 13 fingers and loose drops, lies in XZ; 2.00 x 0.13 x 1.97.
- MudBlob: a lumpy glob with three smaller lumps; 2.21 x 1.87 x 2.13.
- EclipseCorona: a thin flat ring (radius 1) with 44 wavy streamers, lies in XZ; 3.35 x 0.02 x 3.35.

## Technique meshes 8-14, Rare (2026-12-10)

`vfxkit_r_tech2.py` → `Assets/Export/VfxMeshes/VfxKitRTech2.fbx` (asset 132739102393583), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_r_tech2.luau` (size /100). Preview
`Assets/Blender/VfxMeshes/Renders/rtech2_meshes.png`. Used by `Fx/Fortress.luau`, `Fissure.luau`, `LaserOrb.luau`;
every use falls back without the mesh. Roblox sizes (X x Y x Z):
- RampartPanel: one Fortress wall segment: hand-cut ashlar blocks in a running bond (4 rows, chamfered faces,
  real gaps for a Neon core part to glow through), a coping course and three merlons; 1.97 x 2.17 x 0.41, 616 tris.
- FissureLip: a 4-stud stretch of split ground: two rows of broken slabs tilted up away from an open central gap
  (long along Z), smaller flatter pieces further out; base at -Y/2; 3.01 x 0.66 x 4.07, 420 tris. Tiles end to end.
- PrismCore: Laser Orb's emitter: a twisted eight-sided crystal bipyramid, eight small emitter prongs round the
  equator and two thin collar rings; 1.96 x 1.56 x 1.96, 800 tris.


## Technique meshes 15-21, Rare (2026-12-10)

`vfxkit_r_tech3.py` → `Assets/Export/VfxMeshes/VfxKitRTech3.fbx` (asset 92386229588304), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_r_tech3.luau` (size /100; inserted 2026-12-10, place not saved by
the helper). Preview `Assets/Blender/VfxMeshes/Renders/rtech3_meshes.png`. Used by `Fx/LaserGate.luau`,
`Lance.luau`, `Dome.luau`, `GiantDrop.luau`, `Vortex.luau`; every use is skipped without the mesh. Roblox sizes:
- TechPylon: a Laser Gate post: a tall six-sided crystal pillar with three floating collar rings and three emitter
  prongs near the top; 1.20 x 4.08 x 1.26, 972 tris.
- TechLanceHead: the Lance's spear head pointing +Y, two swept-back side blades and a collar; 1.24 x 3.10 x 0.61.
- TechDomeRibs: the Dome's frame: a hemisphere (radius 1, open at the bottom, dome up +Y) of thin ribs, 12 meridians
  and 3 latitude rings with small diamonds at the crossings; 2.10 x 1.09 x 2.10, 3,464 tris.
- TechOrbBands: Giant Drop's cage: three thick notched rune bands on great circles of a radius-1 sphere;
  2.07 x 2.06 x 2.07, 1,728 tris.
- TechVortexArms: Vortex's swirl: four thin tapering spiral arms in a flat disc (lies in XZ, radius 1);
  2.00 x 0.06 x 2.00, 1,296 tris.

## Frost Reaction meshes, Rare (2026-12-10)

`vfxkit_r_frost.py` -> `Assets/Export/VfxMeshes/VfxKitRFrost.fbx` (asset 136451992071702), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_r_frost.luau` (size /100; inserted 2026-12-10, place not saved by
the helper). Solid ice with the CrystalLook UVs: each mesh has a `<Name>_Look` SurfaceAppearance template and is drawn
through `Frost.crystal` (emissive trick, white-hot birth, cooling to ice). Base pivots as PivotOffset + PivotFrac.
Roblox sizes (X x Y x Z):
- GlacierSpike: one massive 8-sided spike grown through with a slimmer one, three buttress crystals and a skirt of
  shelf chips round the foot, base pivot; 2.64 x 4.53 x 2.36, 582 tris. Glacier (the main spike and the ring).
- ShockCrystal: a quartz cluster, seven hexagonal prisms with short points fanning from one base, seed crystals at the
  foot, base pivot; 1.66 x 2.67 x 1.66, 504 tris. Crystal Shock (palm charge and the standing crystals).
- PrismCrystal: a double-terminated hexagonal crystal with two small twins at its waist, centre pivot (no PivotFrac:
  `Frost.crystal` scales it from its lower point); 1.58 x 3.40 x 0.69, 144 tris. Prism (palm charge, the hanging
  crystal).

## Technique meshes 22-28, Rare (2026-12-10)

`vfxkit_r_tech4.py` → `Assets/Export/VfxMeshes/VfxKitRTech4.fbx` (asset 78103063310572), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_r_tech4.luau` (size /100; inserted 2026-12-10, place not saved by
the helper). Preview `Assets/Blender/VfxMeshes/Renders/r_tech4_meshes.png`. Used by `Fx/RollingOrb.luau`, `Cage.luau`,
`Bulldozer.luau`, `Grapple.luau`, `SkyLift.luau`; every use falls back without the mesh. Roblox sizes (X x Y x Z):
- RollerShell: a lattice globe (radius ~1) of thin rods round the roll axis (X) with a studded equator band; 2.03 x 2.24 x 2.24.
- CageBars: one cage side: 7 hex bars with pointed feet (-Y), top and bottom cross bars; 2.00 x 2.05 x 0.10.
- PlowBlade: a curved plough blade, concave toward -Z (forward), ribs at the back, toothed bottom edge; 2.00 x 1.28 x 0.47.
- GrappleClaw: a grappling hook, ring eye at +Y, four barbed prongs curling back from the -Y end; 0.86 x 1.80 x 0.86.
- LiftTalon: a three-talon crane claw hanging from a knuckle ring at +Y, talons curling in under it; 2.05 x 2.14 x 2.37.
- Bomblet: a stubby faceted crystal bomb, nose -Y, four fins at +Y; 1.10 x 1.95 x 1.10 (built, not used: Bomber
  Run's bolts read better as falling streaks than as cartoon bombs).

## Ink and Mud meshes, owner fixes (2026-12-10)

Owner: Ink and Mud looked alike (both used MudBlob / MudSplat). `vfxkit_r_inkmud.py` →
`Assets/Export/VfxMeshes/VfxKitRInkMud.fbx` (asset 124371607842863), inserted into `ReplicatedStorage.Assets.VfxMeshes`
by `studio_add_r_inkmud.luau` (size /100). Preview `Assets/Blender/VfxMeshes/Renders/r_inkmud_meshes.png`. Ink =
thin, sharp, glossy (drawn near-black violet SmoothPlastic, Reflectance ~0.4); Mud = thick, round, heavy (drawn with
the Mud material, warm brown). Used by `Fx/Ink.luau` and `Fx/Mud.luau`; every use falls back without the mesh.
Roblox sizes (X x Y x Z):
- InkGlob: a viscous glob, round head FORWARD (-Z), body necking into a thin tail (+Z), three strings with beads
  hanging under it; head centre ~0.28 of the length ahead of the mesh centre; 1.46 x 1.97 x 3.11.
- InkTendril: a thin curling tendril, base at -Y/2; 1.87 x 3.33 x 1.09.
- InkSplatter: a flat needle splatter (small pool, ~26 needle rays with beads, tear drops, long streaks), lies in XZ;
  2.40 x 0.09 x 2.45.
- InkCrown: a splash crown, a low wall rising into 16 needle horns (most with a bead), base at -Y/2; 2.84 x 2.04 x 2.89.
- InkRun: a drip running down a surface (top +Y, fat bead at the bottom), flat in XY; 0.31 x 1.97 x 0.11.
- MudPuddle: a thick pancake with 6 fat round lobes, a raised rounded rim and 6 round blobs round it, lies in XZ;
  2.69 x 0.26 x 1.98.
- MudClumpA / MudClumpB: heavy lumpy clods with folds and 3-4 stones half sunk in them; 2.43 x 1.56 x 1.96 /
  2.37 x 1.42 x 1.87.
- MudSheet: a thick tongue of mud sagging toward its lip (-Z), four fat drips under the lip; 2.17 x 1.68 x 2.31.
- MudCake: a lumpy open sleeve of mud (axis Y, opening ~0.66 of its width), drips under its lower edge;
  2.44 x 2.68 x 2.30.
- MudDrip: one heavy falling teardrop, point up; 1.09 x 2.00 x 1.10.

Epic pilot, group 1 (Mud Hook, 2026-12-10): built by `vfxkit_e_pilot1.py`, exported alone as
`Assets/Export/VfxMeshes/VfxKitEPilot1.fbx` (asset 76875178107347), inserted into `ReplicatedStorage.Assets.VfxMeshes`
by `studio_add_e_pilot1.luau` (size /100). Preview `Assets/Blender/VfxMeshes/Renders/e_pilot1_meshes.png`. Drawn with
the Mud material, warm brown, like the Rare Mud. Used by `Fx/MudHook.luau` (falls back without them).
- MudClaw: a grasping hand of mud, four thick fingers + thumb reaching FORWARD (-Z) and curling down, stones in the
  back of the hand, three drips under the palm, the wrist at the back (+Z); 1.98 x 1.51 x 2.75.
- MudRope: a lumpy rope of three twisted strands of mud with clods stuck on it, along Y; 0.90 x 4.28 x 0.90.

## Epic pilot: Element techniques 2 (2026-12-10)

`vfxkit_epic_tech2.py` → `Assets/Export/VfxMeshes/VfxKitEpicTech2.fbx` (asset 76368594525749), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_epic_tech2.luau` (size /100; inserted 2026-12-10, place not saved
by the helper). Preview `Assets/Blender/VfxMeshes/Renders/epic_tech2_meshes.png`. Every use falls back without the mesh.
- EpicRampart / EpicRampartCore: a heaped rampart of broken rock blocks raked forward like a plough prow, and its
  molten-seam core (same bounding box) for `Earth.rockWithCore`; 2.10 x 1.68 x 1.55, 348 / 86 tris. Earth Bulldozer.
- EpicWindGlobe: a ball of thin wound wind ribbons (radius ~1); 2.01 x 1.99 x 2.01, 4760 tris. Wind Vortex.
- EpicSunCrown: a ring of thin light blades standing up, base at -Y/2; 2.06 x 0.99 x 2.06, 4136 tris. Light Dome.
- EpicFlameLance: a lance head of twisted flame tongues, tip at +Y; 1.32 x 3.78 x 1.10, 2944 tris. Fire Lance.
- EpicIceBars: one cage side of jagged ice bars, base at -Y/2; 2.07 x 2.20 x 0.63, 528 tris. Frost Cage.


## Epic pilot: Reaction areas / moves (2026-12-10)

`vfxkit_epic_areas.py` → `Assets/Export/VfxMeshes/VfxKitEpicAreas.fbx` (asset 129729000015753), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_epic_areas.luau` (size /100; inserted 2026-12-10, place not saved
by the helper). Preview `Assets/Blender/VfxMeshes/Renders/epic_areas_meshes.png`. Every use falls back without the mesh.
- LavaWallCrust: about 40 cracked basalt crust plates in the wall plane, seams between them for the molten core to
  glow through; 2.02 x 1.43 x 0.32, 2880 tris. Lava Wall.
- LavaWallLip: the molten lip rolling along the wall's top with 8 thick drips down its front (-Z); 2.10 x 0.74 x 0.25,
  3168 tris. Lava Wall.

## Epic pilot: Element techniques 1 (2026-12-10)

`vfxkit_epic_tech1.py` → `Assets/Export/VfxMeshes/VfxKitEpicTech1.fbx` (asset 125516510848766), inserted into
`ReplicatedStorage.Assets.VfxMeshes` by `studio_add_epic_tech1.luau` (size /100; inserted 2026-12-10, place not saved
by the helper). Preview `Assets/Blender/VfxMeshes/Renders/epic_tech1_meshes.png`. Every use falls back without the mesh.
- WaterSpire: a fluted twisting water column with a splash skirt at its foot, three ribbons spiralling up it and a
  crown of eight curling horns round the top, base at -Y/2; 3.45 x 7.55 x 3.46, 5536 tris. Water Turret.
- IceHarpoon: a jagged icicle blade with two side icicles, seven swept-back crystal barbs, an ice collar and socket,
  pointing forward (-Z); 1.55 x 1.27 x 3.52, 284 tris. Frost Harpoon.

Seraph's Verdict (Legendary A1) meshes (added 2026-12-13, owner: Legendaries look like the 3 reels, built in Blender,
"10x better and grander") are built by `vfxkit_legend_seraph.py` and exported alone as `VfxKitSeraph.fbx` (asset
129256788519487), added the same way. Previews: `Renders/seraph_meshes.png`, `seraph_sword.png`, `seraph_wings.png`,
`seraph_ground.png`. Multi-part pieces (sword, wings, slab + seam) keep their offsets from the group origin in
`VfxKitSeraph.json` → `groups` (Roblox axes). Meshes: SeraphBlade, SeraphBladeEdge, SeraphGuard (sword, origin = the
crossguard), SeraphWingL/R, SeraphHalo, SeraphSigil, SeraphCracks, SeraphSlab1-3 + SeraphSeam1-3, SeraphCrown,
SeraphFeather.

Reaper's Harvest (Legendary D1, W-068) meshes (added 2026-12-13) are built by `vfxkit_legend_reaper.py` and exported
alone as `VfxKitReaper.fbx` (asset 119148543183240), inserted by `studio_add_reaper.luau` (size /100). Previews:
`Renders/reaper_meshes.png`, `reaper_scythe.png`, `reaper_body.png`, `reaper_ground.png`. Multi-part pieces keep their
offsets in `VfxKitReaper.json` → `groups`. Meshes: ReaperShaft, ReaperBlade, ReaperEdge, ReaperVeins (the scythe,
origin = the right hand's grip, shaft up +Y, blade toward -Z), ReaperHorns (origin = the head's centre),
ReaperWingL/R (tattered membrane wings), ReaperSigil (warning ring, teeth pointing inward, no stars/crosses/
pentagrams), ReaperSpiral (ash spiral leftover), ReaperThorn (one hooked black thorn for the reap's burst).

## Legendary batch 1 (W-069): Heaven's Lance, Cleaver of Ruin, Throne Hammer, Infernal Frenzy

- Script: `vfxkit_legend_batch1.py` (Blender) writes `Assets/Export/VfxMeshes/VfxKitLance|Cleaver|Hammer|Frenzy.fbx`
  and `.json` (the group offsets the client code uses), plus preview renders and `VfxKitBatch1.blend`.
- Uploaded (ids in `asset_ids.json`): VfxKitLance 117867616264600, VfxKitCleaver 128659921145950,
  VfxKitHammer 127025113146041, VfxKitFrenzy 121928494997598.
- Inserted into `ReplicatedStorage.Assets.VfxMeshes` (25 parts) with `studio_add_batch1.luau` in Edit mode.
- Weapons: origin at the right-hand grip, long axis +Y, blade / head toward -Z. Client code: `src/client/Fx/LegendKit.luau`
  (shared helpers), `Fx/HeavensLance|CleaverOfRuin|ThroneHammer|InfernalFrenzy.luau`, clips in `LegendClips.luau`.

## Legendary batch 2 (W-070): Chains of the Abyss, Dawnbreaker, Brimstone Trident, Choir of Blades

- Script: `vfxkit_legend_batch2.py` (Blender) writes `Assets/Export/VfxMeshes/VfxKitChains|Dawn|Trident|Choir.fbx`
  and `.json` (group offsets), plus preview renders and `VfxKitBatch2.blend`.
- Uploaded (ids in `asset_ids.json`): VfxKitChains 139652918351535, VfxKitDawn 71453638722524,
  VfxKitTrident 122907296599645, VfxKitChoir 94550258710855.
- Inserted into `ReplicatedStorage.Assets.VfxMeshes` (21 parts) with `studio_add_batch2.luau` in Edit mode.
- Meshes: ChainsSigil/Horns/Shackle/Barb (chains themselves reuse ChainLink); DawnBow/Edge (left hand, string points
  ±3.45 Y), DawnArrow, DawnSun, DawnWingL/R, DawnSigil; TridentHaft/Head/Edge, TridentCrown, TridentVent/VentGlow,
  TridentSigil; ChoirBlade/Edge (grip at origin, blade up +Y), ChoirMark.
- Client code: `Fx/ChainsOfTheAbyss|Dawnbreaker|BrimstoneTrident|ChoirOfBlades.luau`, clips in `LegendClips.luau`.
- `Fx/Mesh.luau` now preloads every VfxMesh at game start (a first use otherwise appeared ~0.5 s late).

## Legendary batch 3 (W-071): Halo of Judgement, Hellfire Lash, Mercy's Radiance, Pact of Embers

- Script: `vfxkit_legend_batch3.py` (Blender) writes `Assets/Export/VfxMeshes/VfxKitHalo|Lash|Mercy|Pact.fbx`
  and `.json` (group offsets), plus preview renders and `VfxKitBatch3.blend`.
- Uploaded (ids in `asset_ids.json`): VfxKitHalo 115665953771315, VfxKitLash 106911281866617,
  VfxKitMercy 98911121283590, VfxKitPact 119794367760627.
- Inserted into `ReplicatedStorage.Assets.VfxMeshes` (20 parts) with `studio_add_batch3.luau` in Edit mode.
- Meshes: HaloRing/HaloFire (flat, radius ~1); LashHandle, LashTip, LashWingL/R + LashWingGlowL/R (the whip itself is
  drawn from parts); MercySceptre/Head, MercyWingL/R, MercyFan (an 80 degree fan pointing -Z, its point 0.51 behind its
  centre), MercyPetal; PactDagger/Edge (grip at origin, blade up +Y), PactHorn, PactMask/MaskCracks, PactBrand.
- Client code: `Fx/HaloOfJudgement|HellfireLash|MercysRadiance|PactOfEmbers.luau`, clips in `LegendClips.luau`.

## Legendary batch 4 (W-072): Aegis Sanctum, Warlord's Flail

- Script: `vfxkit_legend_batch4.py` (Blender) writes `Assets/Export/VfxMeshes/VfxKitAegis|Flail.fbx` and `.json`,
  plus preview renders and `VfxKitBatch4.blend`.
- Uploaded (ids in `asset_ids.json`): VfxKitAegis 111316008774759, VfxKitFlail 77532152013806.
- Inserted into `ReplicatedStorage.Assets.VfxMeshes` (13 parts) with `studio_add_batch4.luau` in Edit mode.
- Meshes: AegisShield/ShieldTrim (centre origin, face -Z), AegisSword/SwordEdge (grip at origin, blade +Y),
  AegisDome/DomeFrame (hexagon half sphere, radius 1, foot at y 0), AegisShard, AegisWingL/R (wrapped forward like a
  cloak; group origin = the torso's middle); FlailHandle (grip at origin, chain ring 2.6 up), FlailBall/BallCracks
  (ring 1.15 over the middle), WarlordHorns (head centre). The flail's chain is the base kit's ChainLink.
- Client code: `Fx/AegisSanctum|WarlordsFlail.luau`, clips `LegendClips.Aegis|Flail` (the Flail clip leaves the legs to
  the walk animation: `clip.free` in LegendAnim).
