-- Client entry point: starts each system on the player's own computer.

require(script.CastPose).start() -- casting poses for every wizard
require(script.LegendAnim).start() -- full-body Legendary animations (LegendClips)
require(script.Fx).start() -- spell effects from the server
require(script.HitReaction).start() -- your own body being pushed / ragdolled
require(script.IceTrail).start() -- you slide on Ice Slide's trail
require(script.ShadowVision).start() -- your screen goes dark inside a Shadow Cloud
require(script.HitPose).start() -- every body's reaction to a hit (flinch, shock, frozen...) and hard landings
require(script.SpellInput).start() -- keys 1-4, F (Block) and left click (Punch, W-054)
require(script.Hotbar).start() -- spell buttons and cooldowns
require(script.SpellData).start() -- your spells, coins and loadout from the server
require(script.ArenaBreakClient).start() -- arena pieces fall apart into chunks and grow back
require(script.HubLighting).start() -- dusk look in the hub, bright day in the arena
require(script.PortalClient).start() -- the hub portal spins, sparks, glows and hums
require(script.ShopWindow).start() -- Elements shop, crafting, Spellbook (B) and Tree
require(script.MainHud).start() -- Coins counter, "+N" pops, Elements / Craft / Abilities buttons
require(script.ShowcaseUI).start() -- test places only: Spell Showcase panel and teleport buttons
