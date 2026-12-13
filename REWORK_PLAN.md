# Rework plan: Elements, crafting and money (owner request 2026-12-12)

## Status (2026-12-12, end of session)

Built and playtested in Wizard Test (place saved): data (16 Elements, Bolt→Strike, Slam→Push, 432 Epics shelved),
Coins (1/hit on players, 25/kill, `PlayerSpells.award`, HUD counter + pops), saving (DataStore `WizardProgress_v1`;
Studio has no API access in this place, so Studio tests run unsaved), Strike = **Punch on left click** (W-054,
`Forms/Punch`, `Fx/Punch`, CastPose `Punch`), **every ability hit knocks down + shields** (W-055,
`Config.Combat.HitKnockdown`; Freeze/Root/traps excepted), new window `ShopWindow` (Elements / Craft / Abilities /
Tree, HUD buttons), wand code deleted. Element icons: detailed 2D art (owner: no Blender, too blocky) from
`Tools/Emblems/make_icons.py`, approved and uploaded; ids in `Config.Shop.ElementEmblems`. Ability pictures for all 120 two-Element crafts (R15 character using it) from `Tools/AbilityIcons/build.py`, approved, uploaded; ids in `Config.AbilityIcons`, shown by `client/AbilityIcon.luau` in Abilities, slots, Craft result and hotbar (emoji fallback). Not done: phone-size check,
a 2-player test of Coins and saving (needs a published server or Studio API access), cleaning wand assets from the place.


Decisions: vault `Wizard DECISIONS.md` **W-049 – W-052**. All amounts below are PLACEHOLDER.

## What changes, in plain words

| Before | After |
|---|---|
| 8 Elements + 8 Forms ("pieces") | **16 Elements**, one list. Bolt is renamed **Strike**, Slam is renamed **Push** |
| Starters: Wind, Bolt, Slam | Starters: **Strike, Push, Wind** |
| Up to 3 pieces per spell, 587 spells | **2 Elements per craft: 136 abilities** (all already built). 3 Elements only for the 19 hand-made special spells |
| 432 Epic variants planned (136 built) | **Shelved**: kept in the code, not craftable, no more built |
| Coins (placeholder), levels gate spells | **Money from hits and kills**; Elements and crafts cost money; **no levels** |
| Emoji icons | **Emblem image per Element**, the same picture everywhere (shop, crafting, tree, hotbar) |
| Wand code, wand gallery, Wand Shop | Removed; the Wand Shop building becomes the cosmetics shop later (W-043) |

## The 16 Elements and their order (price ladder, PLACEHOLDER)

Order kept from `Wizard Spell Progression` §3 (easy to read first, special last).

| # | Element | Alone it casts | Price |
|---|---|---|---|
| 1 | Strike | Arcane Bolt | free (starter) |
| 2 | Push | Force Slam | free (starter) |
| 3 | Wind | Wind Gust | free (starter) |
| 4 | Fire | Flame Burst | 100 |
| 5 | Frost | Ice Shards | 200 |
| 6 | Earth | Rock Pillar | 350 |
| 7 | Water | Splash | 500 |
| 8 | Orb | Arcane Orb | 750 |
| 9 | Wall | Arcane Wall | 1 000 |
| 10 | Hook | Arcane Hook | 1 500 |
| 11 | Lightning | Zap | 2 000 |
| 12 | Beam | Arcane Beam | 3 000 |
| 13 | Dash | Arcane Dash | 4 000 |
| 14 | Rain | Arcane Rain | 5 500 |
| 15 | Shadow | Shadow Cloud | 7 500 |
| 16 | Light | Flash | 10 000 |

Money: **1 per hit, 25 per kill** (so the last Element ≈ 10 000 hits, like the reference). Craft fee: **50 to 150**,
higher for the stronger (old Rare) crafts. Special 3-Element spells: price set when each is made.

## Build steps

1. **Data.** Rename Bolt → Strike and Slam → Push in `Tools/SpellData/make_spellbook.py` (pieces only; spell ids
   stay, so no built spell breaks). Regenerate `Data/SpellBook.luau` and `shared/Pieces.luau`. Mark tier 4 as
   shelved (not craftable, hidden from the tree). Update `Config/Shop.luau`: starters, price ladder, craft fees.
2. **Money.** Server gives money per hit and per kill (`HitService`), shows "+1" / "+25" pops, wallet on the HUD.
   Remove level checks; the 3rd craft slot only for special spells.
3. **Saving.** Money, owned Elements and crafted abilities saved between sessions (DataStore). *Needs owner OK (Q-W11).*
4. **Emblems.** 16 emblems built in Blender (one shared badge style: bold silhouette, thick outline, soft shading,
   colour per Element), rendered to PNG and uploaded. **Owner reviews a sheet of all 16 before they go in.**
5. **Shop window.** New "Elements" page: 4×4 grid of emblems with names, Owned / price / locked states, click for
   details + Buy (like the owner's reference, in our own style). **Crafting** page: two Element slots, the result
   shows as soon as both are in, Craft button with the fee. **Tree** page: pick an Element, see all 15 crafts it
   makes with each other Element (owned ones ticked, missing ones say what to buy).
6. **Hands, not wands.** Delete `WandService`, `WandGallery`, `WandFx`, `WandGalleryUI`, `Config/Wand*`; check
   every spell's `Source` is a hand, fist, chest, ground or feet point.
7. **Playtest** buy → craft → equip → hit for money, on PC and phone size.

## Still open (owner)

- Currency name (Coins? Mana? Gold?).
- Save progress between sessions? (recommended yes)
- W-021 sells in-game money for Robux. Per KB `Economy Design` (medium confidence, one experienced dev), cash
  packs helped wreck a money-based progression game; a 2× money pass or cosmetics is safer. Keep, change or decide later?
- Strike alone is a projectile (Arcane Bolt). Keep, or rework it into a punch-style strike later?
