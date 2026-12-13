-- The messages between players' computers and the server, made once at start.
--   CastSpell     player -> server   "I want to cast this spell at this point"
--   SpellFx       server -> everyone "draw this effect" (the server decided what happened)
--   HitReaction   server -> one player "your body was ragdolled / pushed / gets up"
--   DamageNumber  server -> attacker  "show the damage you just did"
--   OpenShop      server -> one player "open this shop's window" (a hub vendor was used)
--   SpellData     server -> one player "here is what you own and have equipped now"
--   Coins         server -> one player "you earned N Coins (hit / kill)"
--   GetSpellData  player asks server    "what do I own?" (first load)
--   ShopRequest   player asks server    "buy an Element / craft / equip this" (PlayerSpells), answers ok + message
--   GetSpellTree  player asks server    "every spell and its recipe" for the Spell Tree tab (W-044: recipes are shown)
--   Showcase      player -> server      test places only: "make the showcase wizard cast this" / "take me there"
--   ArenaBreak    server -> everyone    "these arena pieces broke (draw chunks) / grew back"

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

-- A "Remotes" folder left saved in the place (e.g. from a test run in Edit) would be found by players
-- first and nobody would answer it (the hotbar stayed empty, 2026-12-10). Remove any before making ours.
for _, old in ipairs(ReplicatedStorage:GetChildren()) do
	if old.Name == "Remotes" then
		old:Destroy()
	end
end

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function event(name: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
	return e
end

Remotes.CastSpell = event("CastSpell")
Remotes.SpellFx = event("SpellFx")
Remotes.HitReaction = event("HitReaction")
Remotes.DamageNumber = event("DamageNumber")
Remotes.OpenShop = event("OpenShop")
Remotes.SpellData = event("SpellData")
Remotes.Coins = event("Coins") -- server -> one player "+N Coins" (amount, reason, new total), W-052
Remotes.Showcase = event("Showcase")
Remotes.ArenaBreak = event("ArenaBreak") -- server -> everyone "these arena pieces broke / grew back" (ArenaBreak)
Remotes.SteerAim = event("SteerAim") -- player -> server "where I aim now", while steering a spell (Sky Beam)

local function fn(name: string): RemoteFunction
	local f = Instance.new("RemoteFunction")
	f.Name = name
	f.Parent = folder
	return f
end

Remotes.GetSpellData = fn("GetSpellData")
Remotes.ShopRequest = fn("ShopRequest")
Remotes.GetSpellTree = fn("GetSpellTree")

folder.Parent = ReplicatedStorage

return Remotes
