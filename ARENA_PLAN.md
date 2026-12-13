# Battleground Arena – plan (W-016, W-018, W-020, W-057)

> **Status (12 Dec 2026):** **Art pass v2 built** (owner feedback on v1). `Workspace.Arena` in Wizard Test,
> place version 214, ~12 860 parts. Generator: `src/server/ArenaBuild/` (see `Tools/Arena/README.md`).
> v2 changes (owner): pagoda and both shrines removed (a big sacred rock with a shimenawa rope now sits behind the
> great torii), **all lamps removed** (stone and paper lanterns), floating islets removed, green zen-garden fence
> removed. The **fight floor** is now a carved stone seal, no tiles: rings cut into the granite with glowing cyan
> grooves, a mitsudomoe medallion in the middle, a six-point star with hemp-leaf (asanoha) lines, a band of 12 carved
> glyphs, an outer band of ticks, cracks. **Eight pillars** round it, rebuilt smooth (owner: "too blocky"): round
> stone-lantern shape, all cylinders and spheres: stepped marble plinth, iron collar with gold rings and studs,
> tapered marble shaft with glowing inlaid lines and a front seal, straw shimenawa rope, flared capital, open light
> chamber with a glowing orb (point light) and orbiting beads, round dark roof with gold tips and a jewel finial.
> **No paths and no dirt patches** (owner removed both). The old path lines remain only as invisible
> "keep clear" strips, so no tree or rock blocks a stair, ramp or the bridge. **Layout v3 (owner):** the fight floor moved north
> (centre n -27) so its two north pillars flank the Grand Stairs foot (the stairs' own pedestals are gone), and
> the West/East Stairs now climb straight off the floor's west and east faces between the side pillars (Garden and
> Bamboo cliff edges moved out to x = -54/+54). The four small torii on the temple walkway are removed. Both grass
> ramps are now 1-stud stone stairs (WestSouthStairs, EastSouthStairs). A boulder was moved off the East
> Stairs to Bamboo temple route. The arrival torii is removed. A **rim hedge** of rocks and bushes (216 props,
> breakable) runs round the whole island edge so hits near the edge don't throw you straight off.
>
> **Phase 2 breaking started** (`src/server/ArenaBreak.luau`, `src/client/ArenaBreakClient.luau`,
> `Config.Arena.Break`). Spells: the service listens to every `SpellFx` effect message the server already sends and
> breaks pieces inside that effect's own area (radius, wall box, or line), so a punch breaks one step block and a slam
> clears its radius. Bodies: a character flung sideways fast (knockback, push, ragdoll) breaks what it crashes into
> (owner request). Power 1-3 from area size or body speed vs Toughness; pieces turn invisible and non-solid, then grow
> back after 10-20 s (waiting while someone stands there). The client throws chunks in the piece's colour with dust
> and a break sound. Stair steps are split into ~4-stud blocks (`PieceMode = "parts"`). Tested in play: a punch breaks
> a bush and 2 step blocks; a body flung at 65 studs/s breaks boulders; pieces grow back. Not yet: tuning per spell, a 20-player performance check (part count is now above the ~12k target).
>
> **Smash v2 (2026-12-12):** a broken piece now cracks into fragments that exactly fill its own shape (same colour and
> material, thin cracks, uneven cut lines), then bursts away from the hit: near fragments fly and spin, the far side
> crumbles and drops; coloured dust, grit, sound, small shake for big pieces; fragments settle then sink away
> (`Config.Arena.Break.FragmentsPerBreak` 40, `MaxDebris` 260, `DebrisLife` 3). **Edge chips:** each cliff's grass
> lip, grass drips and top row of stone blocks break one by one (1 308 chips); the rock behind and the floor never
> break. **Stairs:** each step is a solid concrete step with a thin breakable brick layer on top, so a broken brick
> leaves a shallow dip; tested walking up the Grand Stairs with 80 bricks broken.
>
> **Break sounds by material (2026-12-12):** stone keeps the rock shatter (`Sounds.PropBreak`); wood plays wood
> break / branch snap / splinter (`PropBreakWood`); leaves play a hedge-burst crunch (`PropBreakLeaf`), all
> ProSoundEffects library sounds. The client picks the main kind by size (leaf crowns count 15 %, bamboo stalks count
> as wood) and adds a second kind when it is a real part of the piece, so a tree = wood snap + leaf crunch. At most
> 2 sounds of each kind play per 0.3 s, so a slam is one crash and not 30. Tested: bamboo punch = wood, bush punch =
> leaves, pine slam = 2 stone + wood + leaf. Volumes and pitches are PLACEHOLDER until the owner listens.
>
> **Smash v3 (2026-12-12, owner: "a wall just disappears"):** causes were a 40-fragment budget per piece (a 24-block
> wall only cracked its first blocks, the rest vanished) and the 260 cap clearing a big slam's own rubble at once.
> Now every part of a broken piece gets at least one fragment (budget shared by size), fragments younger than 0.6 s
> are never cleared, and in a big blast each break makes fewer, bigger chunks (`MaxDebris` 300, `FragmentMinAge`,
> `MinBurstShare`, `MaxFragmentsPerPart`). Round parts (pillars) and wedges fracture inside their real shape. The
> ruin wall breaks block by block. Stone now has real rock sounds (Rock Drop On Concrete Breaks 10/6, Big Boulder
> Hits 4) plus a falling-rubble rumble for big stone pieces (`Sounds.PropBreakRubble`); torii parts sound like wood
> (`BreakSound` attribute). Checked in play: wall, pillar, torii, sacred rock, trees by the pond. A slam that hits a
> pillar or several trees makes ~450-500 fragments for ~4 s: check on a phone before launch.Play-tested: every path walks
> without jumping; falling off kills. Portal: later, in Blender (owner).

## Owner brief (2026-12-12)

- A proper battleground island, **our own layout**: the owner's Ability Craft screenshots are a reference for
  **size and general feel only**. Do not copy their map, the checkered grass, the rune circles or their layout.
- **No Terrain.** Everything is built from blocks (Parts), stylized and blocky.
- Open concept with **several heights** joined by stairs and slopes; **properly built edges**; players **can fall off**.
- **Everything breaks**: trees, rocks, decorations and the stairs (1-stud-thick steps) break when abilities hit them,
  and **respawn after 10–20 s**. What breaks matches the **size of the ability** that hit it.
- Block edges/corners **chip off** slightly when hit.
- **Japanese look** (it continues from the Japanese Spawn Alley hub).
- Built in **Roblox Studio** for most things.

Owner answers (2026-12-12):

| Topic | Choice |
|---|---|
| Size | **~300 × 300 studs** |
| Mood | **Bright daytime** (clear sky, saturated colours; a contrast with the dusk hub) |
| Trees | **Green pines + red/orange maples**, bamboo; **no pink** (no sakura) |
| Ground | **Chips only**: cliff edges and block corners chip off; the walking floor never gets holes |

Defaults Claude proposed (owner did not object; change any time):

- Stairs are **hollow underneath**: broken steps leave a gap you jump. Every height has **at least 2 routes** up.
- Broken things rebuild after **~15 s** (10–20 s range, a little random) with a short grow-back. **Never rebuild
  inside a player** (wait until the space is clear).
- **Server decides** what is broken; **clients draw** the flying debris (same rule as spells: server decides hits).
- Knocked off the island: the **last player who hit you within 8 s** gets the kill (Q-W13 recommendation).
- Portal arrivals come out at a small **arrival shrine** on the island.
- The map is made by a **generator script** in `Tools/Arena/` that runs in Studio, so it can be rebuilt and tweaked.

Knowledge base: there is little on arena layout, destructible maps or general performance
(KB `Performance Optimization` says part counts/streaming are "still unresearched"). The layout and destruction
rules below are **Claude's own analysis**. Suggested research for the KB: battlegrounds map layout (sight lines,
ring-out edges) and Roblox destruction/debris performance.

## 1. Scale and heights

1 stud grid. R15 avatar ≈ 5 studs. Floor top of the lowest level = **y 0** (arena placed well away from the hub,
e.g. origin (0, 0, -1200) – exact spot when building).

| Level | Height (floor top) | Area |
|---|---|---|
| L0 Meadow | 0 | South/centre open fighting ground |
| L1 Pond Garden (west) | +10 | Koi pond, red arched bridge, zen gravel garden |
| L1 Bamboo Rocks (east) | +10 | Bamboo grove, mossy boulders, broken stone wall |
| L2 Temple Plateau | +22 | Pagoda landmark, big torii, stone lanterns |
| Outcrops | +4 to +6 | A few low rock shelves on the Meadow (cover + small height play) |

Stairs: **1-stud rise, 2-stud tread, 1-stud-thick slab per step**, hollow underneath between two stone stringers.
(Check in a test that R15 walks up 1-stud steps smoothly; if not, 0.75 rise.)

## 2. Layout (top view, north up; one character = 5 studs)

```
                         ~300 studs
   ┌───────────────────────────────────────────────────────┐
   │  ░ cliff ░░░ floating islets ░░░░░░░░░░░░░░ cliff ░    │
   │      ┌──────────── L2 TEMPLE PLATEAU (+22) ─────────┐  │
   │      │   [5-tier PAGODA]   lanterns   [shrine]     │  │
   │      │          ⛩ big torii at the stair head        │  │
   │      └──┬──────────────╥ GRAND STAIRS ╥──────────┬──┘  │
   │  side   │ stairs       ║ 24 wide, 22  ║  side     │     │
   │  ┌──────┴──────────┐   ║ steps        ║  ┌────────┴───┐ │
   │  │ L1 POND GARDEN  │   ╨──────────────╨  │ L1 BAMBOO  │ │
   │  │ (+10) koi pond, │                     │ ROCKS (+10)│ │
   │  │ red bridge, zen │      L0 MEADOW (0)  │ grove,     │ │
   │  │ gravel garden   │  open ground, rock  │ boulders,  │ │
   │  └──┬──────────────┘  outcrops (+4..+6), └──────┬─────┘ │
   │  stairs + slope       lone maple, lanterns  stairs+slope│
   │          ┌──────────────────────────────┐               │
   │          │ arrival shrine (portal exit) │               │
   │  ░░ jagged cliff edge, chips, open drop on every side ░░│
   └───────────────────────────────────────────────────────┘
```

- **Meadow (L0)**: the biggest open space (~140 × 110). Most fights happen here. A few low rock shelves and a
  lone red maple break the sight lines without boxing players in.
- **Pond Garden (L1 west)**: koi pond (blue glass/neon water, never Terrain water), red arched bridge, raked-gravel
  zen garden with standing stones, stepping stones, a small tea-house front.
- **Bamboo Rocks (L1 east)**: dense-ish bamboo stalks (each stalk breaks), mossy boulder piles, a ruined stone wall.
- **Temple Plateau (L2 north)**: the landmark. A 5-tier pagoda (~60–70 studs tall, seen from everywhere, helps
  players orient), a big torii at the top of the Grand Stairs, rows of stone lanterns, a small shrine.
- **Routes**: Meadow→Temple Grand Stairs (centre), Meadow→each L1 (stairs + an earth/block slope),
  each L1→Temple (side stairs). Every level has ≥ 2 ways up, so broken stairs never trap anyone.
- **Edges**: jagged stacked stone blocks with grass caps, overhangs, a tapering rock underside (floating island),
  small floating islets around (decoration; maybe 1–2 reachable by a jump). **No invisible walls** at the edges.
  Low decorative fences only in a few spots and they break too. Below: open sky, kill plane.

## 3. Japanese decoration (all breakable)

Torii (big + small), stone lanterns (tōrō), paper lanterns on posts, shrine + offering box, pagoda, tea-house front,
red arched bridge, wooden fences, bamboo, black pines (matsu, cloud-shaped), red/orange maples (momiji), boxwood
bushes, moss boulders, standing stones, raked gravel, stepping stones, shimenawa rope with paper zigzags, taiko drum
on a stand, wooden signboards, stone basin (tsukubai), koi pond.

## 4. Breaking system

**Pieces.** Each breakable thing is a Model tagged `Breakable`, split into **pieces** (a step, a lantern part, a
tree trunk/crown chunk, a boulder block). Attributes: `Toughness` 1–3, `RespawnTime` (10–20).

**Sized to the ability.** When an ability lands, the server uses **that ability's own hit shape** (sphere radius,
cone, beam line, wall box from `Config/Spells.luau`) as the break area. Pieces inside it break; pieces outside
don't. So a punch (≈2 studs) knocks out one step or one lantern; Force Slam (radius 10) clears everything within
10 studs; a beam cuts a line through bamboo.

| Toughness | Breaks from | Examples |
|---|---|---|
| 1 | any ability hit | lanterns, fences, bamboo, bushes, signs, steps, chip blocks |
| 2 | medium+ hits (area/projectile impact, not the smallest) | tree crowns, small rocks, torii (small) |
| 3 | big hits only (radius ≥ ~8 or strong spells) | trunks of big trees, boulders, big torii, pagoda tiers (outer shell only) |

Exact thresholds = **PLACEHOLDER** in a new `Config/Arena.luau`.

**Chips (ground).** Cliff-edge and block-corner "lip" blocks are breakable chips; the **walking floor is never
breakable**.

**Rebuild.** After `RespawnTime` (± random) the piece grows back (scale/fade in). If a character is inside its
space, it waits and tries again.

**Network & performance.**
- Server keeps only *broken / not broken* per piece and tells clients; it never simulates debris.
- Clients spawn the flying chunks (copied colour/material, a few small parts per piece, dust puff, break sound by
  material, short ranges per the sound-distance rule), fade them after 2–3 s, and cap debris (e.g. ≤ 150 live).
- Map parts anchored, `CanTouch` off, `CastShadow` off on small pieces; target ≤ ~10–12k parts total, checked
  with 20 players.
- Broken pieces become non-collidable and invisible, so players and spells pass through the gap.

## 5. Build phases (owner reviews each)

1. **Greybox**: levels, stairs, routes, edges, in plain colours. Walk it, test heights, sight lines, fall-offs.
2. **Breaking system**: server + client on greybox props and stairs; tune per-ability break sizes.
3. **Art pass**: colours/materials, all Japanese props, trees, chips on the edges, sky and daytime lighting.
4. **Hook-up**: portal from the hub torii plaza (reserved spots), arrival shrine, fall-kill credit, return-to-hub
   rule (W-019).
5. **Polish**: break sounds, debris look, 20-player performance check, phone check.

## 6. Open points

- Exact Toughness thresholds and respawn time per prop (placeholders).
- Should broken big props (pagoda, big torii) give anything (Coins) when broken? Default: no.
- Arrival shrine: spawn shield length after the portal (Q-W14 recommends ~3 s).
