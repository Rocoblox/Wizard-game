# Wands – Blender build → Roblox

20 original wands, from a plain twig to top-of-the-line. Built by script in Blender (`wandkit.py` + one script per
wand in `wands/`), exported as one FBX kit, uploaded, assembled in Studio with lights and particles from data.

**Not decided by the owner yet:** wand stats (W-010, tuned later per W-015), how wands are earned (Q-W10), and the
tier labels below. The tiers reuse the spell tier colours (Grey, Green, Blue, Purple, Gold, Red) as a proposal.
These are **looks only**.

## Blender windows (ports)

Normandy uses 9876 (thumbnail Blender) and 9877 (tank Blender). The SpawnAlley windows use 9880–9883.
**Wands use 9884–9887.** Start a window (no PowerShell policy needed):

```bash
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" --python "C:/Users/kenji/Desktop/WIZARD GAME FOLDER/Tools/Blender/start_bridge.py" -- 9885 &
```

Run a wand script in it: `python Tools/Blender/bl.py 9885 Tools/Wands/wands/W06_Copperleaf.py`.
The script prints a report (size checks, triangle count, problems) and writes 4 renders to
`Assets/Blender/Wands/Renders/<id>_{hero,top,tip,hand}.png`, the .blend to `Assets/Blender/Wands/<id>.blend`
and `Tools/Wands/out/<id>.json` (info + FX + report).

## Size rules (checked by `finish()`)

R15 hand ≈ 0.98 × 0.32 × 1.03 studs. The wand sits under the palm along the hand's forward axis
(`Config.Wand.Grip`).

| Rule | Value (studs) |
|---|---|
| Wand axis | wand space +Z = toward the tip; z = 0 is the middle of the fist; +Y = top side of the wand |
| Grip zone | z −0.42 … 0.42: round, plain handle, radius 0.062 – 0.125 (diameter ~0.13–0.25) |
| Butt / pommel end | z −0.75 … −0.45 (the pommel may be wider than the grip: up to ~0.15 radius) |
| Tip marker | z 1.25 … 2.05 (see the tier table) |
| Anything | within radius 0.48 of the axis |
| Triangles | Common 3000, Uncommon 4500, Rare 6500, Epic 8500, Legendary 10000, Mythic 12000 |
| MeshParts | max 14 (one per material per spin group) |

Keep the **wand look**: a slim shaft that tapers to a clear tip, a handle with a pommel, detail concentrated at the
head and the handle. Not a staff, not a sword. The silhouette must read from 30 studs away: give every wand from
Uncommon up a **distinct head shape**.

## Style rules

- Owner rules: cool and readable, **not childish or cartoonish**, **no pink** (W-027). Bright glow is fine.
- **Original designs only.** No wand from films, books or other games (no knobbly elder-style wands, no bone-white
  hooked wands, no vine wands with a leaf at the tip copied from films, no famous staff heads).
- Real wand-making details make it believable: metal ferrules and end caps, wire wrapping, cabochons and cut gems
  set in prongs, carved spiral flutes with a metal inlay, leather or cord grips, crystal points caged in wire.
- Glow is Neon in Roblox: keep glowing pieces **small** (cores, inlay lines, beads) and wrap them in
  Glass / ForceField shells or metal cages. Big Neon blobs look cheap.
- Higher tiers: more parts, floating or spinning pieces, more particles. Lower tiers: almost no glow.
- Gems: a Glass shell + a smaller Neon core inside reads best in Roblox.

## Kit (`wandkit.py`) quick reference

`begin(id)` → build → `finish(id, INFO, FX)`. Builders: `lathe`, `shaft` (bend, noise, flutes, twist),
`tube` (sweep along points), `bezier_pts`, `helix_pts`, `helix` (wire around the shaft), `torus`, `sphere`,
`ico`, `crystal`, `gem`, `blade` (flat outline: leaf, fin, feather, crescent, flame), `box`, `around`
(n copies around the axis), `rotate_about_axis`, `mirror_x`, `marker` (Attachments: one `tip`, any `fx`),
`spin` (moving groups). Materials must be `PALETTE` keys; a script may add its own with
`K.PALETTE["Name"] = ("#hex", "RobloxMaterial", rough, emit, metal, transparency)` before using it (no pink).

## FX (the `FX` dict in each script, drawn in Roblox by `WandFx`)

```python
FX = {
    "light": {"color": "#8FD0FF", "brightness": 0.6, "range": 4, "at": "Tip", "flicker": 0.0},  # one PointLight
    "emitters": [ {"preset": "Sparkle", "at": "Tip", "color": "#BFE6FF", "rate": 3}, ... ],
    "beams": [ {"preset": "Arc", "a": "FX_A", "b": "FX_B", "color": "#9FD4FF"} ],
    "trail": {"color": "#6FC8FF", "from": "Tip", "to": "FX_TrailBase"},   # streak when the wand moves
    "pulse": [ {"material": "GlowArcane", "speed": 1.2, "min": 0.0, "max": 0.35} ],  # Neon breathing
}
```

`at`, `a`, `b`, `from`, `to` are marker names. Markers can belong to a spin group (`group=...` prop) so their
particles orbit with it. Every emitter accepts `color`, optional `color2` (end colour), `rate`, `size` (scale ×1).

| Preset | Look |
|---|---|
| `Sparkle` | tiny twinkling star glints around the point |
| `Motes` | soft glowing dots drifting slowly up and out |
| `Embers` | flickering sparks rising, cooling from color to color2 |
| `Smoke` | dark thin wisps curling up |
| `Frost` | small ice flakes falling + faint cold haze |
| `Mist` | soft low glow haze hugging the head |
| `Flare` | a soft glow halo locked on the point, gently pulsing |
| `Rays` | slowly rotating star-flare (Legendary/Mythic only) |
| `Drip` | droplets that fall from the point |
| `Void` | dark specks pulled into the point |
| `Orbit` | 2–4 glowing dots circling the wand axis at the point (`radius`, `count`) |
| `Arc` (beams) | small lightning crackles flickering between markers a and b |

Budget per wand (10 players, phones): Common 1 emitter, Uncommon 2, Rare 3, Epic 4, Legendary 5, Mythic 6;
one PointLight each (Legendary/Mythic may use 2). Rates are particles per second, keep them low (1–12).

## Tiers

| Tier | Colour | Tip z | What makes it better |
|---|---|---|---|
| Common | Grey | 1.30–1.45 | wood and a little metal, a faint spark |
| Uncommon | Green | 1.40–1.55 | one element theme, a gem or inlay, soft glow + 1 effect |
| Rare | Blue | 1.50–1.70 | crafted metal + gem head, distinct silhouette, 2–3 effects |
| Epic | Purple | 1.60–1.80 | complex head, a floating/spinning part, 3–4 effects |
| Legendary | Gold | 1.70–1.95 | ornate, several moving parts, light rays, 4–5 effects |
| Mythic | Red | 1.80–2.05 | showpiece: floating segments, strongest light and particles |

## The 20 wands

| ID | Name | Tier | Element | Design |
|---|---|---|---|---|
| W01 | Birch Twig | Common | Arcane | Pale birch branch, bark marks on the grip, gentle bend, tiny blue bead at the tip. **Starter.** |
| W02 | Oak Rod | Common | Arcane | Straight lathe-turned oak, two cut grooves on the grip, a domed iron butt cap, iron ferrule at the tip with a small clear quartz nub. |
| W03 | Ash Apprentice | Common | Arcane | Light ash with a turned bead-and-cove profile, brass ferrule where handle meets shaft, a brass ring pommel, tapered fluted tip. |
| W04 | Willow Switch | Common | Wind | Slightly crooked willow, a twine-wrapped grip with knotted ends, a shallow spiral groove down the shaft, a split-wood tip pinching a tiny pale stone. |
| W05 | Ironbound | Common | Earth | Dark walnut shaft held by three hammered iron bands with rivets, square-ish iron pommel, iron-shod point. Heavier "practice" wand. |
| W06 | Copperleaf | Uncommon | Earth | Walnut shaft with copper wire wound in a spiral from grip to tip, three small copper leaves cupping a green glass bead with a lime core. |
| W07 | Frostpine | Uncommon | Frost | Frosted blue-grey wood, a cluster of 4–5 small ice crystals growing from the tip, a white cloth-wrapped grip, frost crystals on the pommel. |
| W08 | Emberwood | Uncommon | Fire | Charred black wood with thin glowing ember cracks running up the shaft (inlay lines), a smouldering amber glass point. Embers rise. |
| W09 | Tidecaller | Uncommon | Water | Bleached driftwood, a spiral sea-shell pommel, an aqua glass droplet at the tip held by a silver wave-shaped clasp. Drip effect. |
| W10 | Stormspire | Rare | Lightning | Dark iron shaft with silver rune bands; at the head three twisted iron prongs cage a pale-blue crystal; tiny arcs jump between the prongs. |
| W11 | Galeheart | Rare | Wind | Pale wood with a silver grip; four curved fin-vanes (like a swift's wings) sweep back from a white-glowing wind orb; a ring floats around the vanes. |
| W12 | Geode Scepter | Rare | Earth | Slate stone and bronze; the head is a split geode with an amber crystal cluster inside; rough stone pommel. Dust motes. |
| W13 | Moonsilver | Rare | Light | Silver and white wood; a crescent-moon head (open upward) cradles a floating pearl orb; star-cut gem pommel. Soft halo. |
| W14 | Voidthorn | Epic | Shadow | Black obsidian shaft with a spiral of thorns, a violet core in a dark-glass head, a ring of 5 obsidian shards floating and turning around it. Void specks. |
| W15 | Prism Lance | Epic | Light | Faceted crystal shaft segments joined by gold bands; the head is a long prism point with a spinning gold ring and glints in many colours (no pink). |
| W16 | Riftcoil | Epic | Arcane | Two metals (steel + copper) twisting in a double helix around a visible glowing energy core; the tip is a small floating rune cube that turns. |
| W17 | Solar Crown | Legendary | Light / Fire | Gold filigree wand; the head is a ring of 8 sun-blade rays around a radiant gold core in a glass shell; two counter-rotating rings; light rays. |
| W18 | Wyrmscale | Legendary | Fire | Shaft covered in overlapping dark-red scales, a gold claw grips an ember orb; two curved horn spikes; embers and heat smoke. |
| W19 | Tempest Sovereign | Legendary | Lightning / Wind | The head splits into 3 floating segments with lightning arcs between them; silver and deep-blue; storm crackles, wind swirl ring. |
| W20 | Eclipse Heart | Mythic | Shadow / Fire | Black-gold shaft with red veins; at the tip a dark eclipse disc with a red corona ring floating in front of a crimson core; orbiting runes, rays, void specks. |
| W21 | Astral Singularity | Mythic | Arcane / Cosmic | Dark metal shaft with starfield glass windows; tip = a tiny black sphere with a spinning gold-red accretion ring and two orbiting stars; strongest FX in the set. |

(21 entries: W01–W21, "around 20".)

## Builders (parallel)

| Window | Wands |
|---|---|
| 9884 | W01 (template, done), W02–W05 |
| 9885 | W06–W10 |
| 9886 | W11–W15 |
| 9887 | W16–W21 |

## Into Roblox

1. Background export (never touches the open windows):
   `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python Tools/Wands/export.py`
   → `Assets/Export/Wands/Wands.fbx` + `Wands.json` (parts, markers, spin data in Roblox axes, origin = grip).
2. Upload `Wands.fbx` with Open Cloud (Model asset, creator user 25776148). `Assets/Export/Wands` is an approved
   upload folder in Studio (Assistant Settings → MCP Permissions). Id in `out/asset_ids.json`
   (v1 = **95636401395859**, 9 Dec 2026). Only re-upload when the meshes change.
3. `python Tools/Wands/make_studio.py` → `src/shared/Config/Wands.luau` (names, tiers, FX) and
   `out/studio_wands.luau` (the Studio build).
4. Studio (Edit, Wizard Test): copy `out/studio_wands.luau` to `src/shared/_WandBuild/Build.luau`, let Rojo sync,
   run `require(game.ReplicatedStorage.Shared._WandBuild.Build)(<assetId>)` from the command bar, delete the folder,
   save. It rebuilds `ReplicatedStorage.Assets.Wands.<id>` from scratch.
5. `lineup.py` (background) renders `Renders/_lineup_*.png`, all wands side by side.

## In the game

- `server/WandService.luau`: puts the player's wand (`WandId` attribute, else `Config.Wands.Default`) in the right
  hand at `Config.Wands.Grip`. `CharacterService.giveWand` calls it and only falls back to the old part wand when the
  templates are missing.
- `client/WandFx.luau`: every model tagged `WandModel` in the world gets its lights, particles, arcs, trail, pulsing
  Neon and spinning parts from `Config.Wands.List[id].Fx`, on each screen only. Off beyond 140 studs.
- `server/WandGallery.luau` + `client/WandGalleryUI.luau` (test places, `Config.WandGallery`): the "Wands" TEST button,
  a room with every wand on a stand by tier; E = hold that wand.
- Each template: invisible `Handle` (PrimaryPart, the grip), MeshParts welded to it (spin parts use a `SpinWeld`
  whose C0 the client turns), Attachments from the markers, and an invisible `Tip` part with `TipAttachment` (the
  spell code finds `Wand.Tip`).
- Wand stats are not wired: looks only until W-010/W-015 are settled.
