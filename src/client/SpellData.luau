-- This player's spells, coins and loadout as the server last sent them (PlayerSpells on the server).
-- The shop, Forge, Spellbook and hotbar read from here and ask the server for changes with request().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpellInput = require(script.Parent.SpellInput)

local SpellData = {}

SpellData.Current = nil :: any -- latest snapshot (nil until the first one arrives)
SpellData.Changed = Instance.new("BindableEvent")

local remotes: Folder

local function apply(snap)
	if type(snap) ~= "table" then
		return
	end
	SpellData.Current = snap
	SpellInput.setLoadout(snap.loadout or {})
	SpellData.Changed:Fire(snap)
end

-- Ask the server to do something: "BuyElement", "Craft", "Equip" (Studio: "GiveAll", "GiveCoins").
-- Returns ok, message, result.
function SpellData.request(action: string, ...): (boolean, string, any)
	local ok, a, b, c = pcall(function(...)
		return remotes:WaitForChild("ShopRequest"):InvokeServer(action, ...)
	end, ...)
	if not ok then
		return false, "Couldn't reach the server.", nil
	end
	return a, b, c
end

function SpellData.ownsElement(id: string): boolean
	local snap = SpellData.Current
	return snap ~= nil and table.find(snap.elements, id) ~= nil
end

function SpellData.known(id: string)
	local snap = SpellData.Current
	if not snap then
		return nil
	end
	for _, info in ipairs(snap.known) do
		if info.Id == id then
			return info
		end
	end
	return nil
end

function SpellData.start()
	remotes = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	remotes:WaitForChild("SpellData").OnClientEvent:Connect(apply)
	task.spawn(function()
		local ok, snap = pcall(function()
			return remotes:WaitForChild("GetSpellData"):InvokeServer()
		end)
		if ok and snap and not SpellData.Current then
			apply(snap)
		end
	end)
end

return SpellData
