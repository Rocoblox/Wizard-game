-- Server entry point: starts each server system in order.

require(script.Remotes) -- makes ReplicatedStorage.Remotes first
require(script.CharacterService).start() -- health, ragdoll joints, falling off the edge
require(script.PlayerSpells).start() -- Elements, crafts, loadouts, Coins; saved (W-053)
require(script.SpellService).start() -- casting (W-005)
require(script.SpellLab).start() -- test arena + dummies, Wizard Test only (Config.Lab)
require(script.SpellShowcase).start() -- test stage to watch each spell, Wizard Test only
require(script.HubService).start() -- hub vendors and spawn pad (Config.Hub); after SpellLab (spawn switch)
