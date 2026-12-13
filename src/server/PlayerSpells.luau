-- What each player owns and has equipped: Coins, Elements, known abilities and the 4 attack slots.
-- The server is the only one that changes this; players ask through Remotes.ShopRequest and get a fresh copy
-- through Remotes.SpellData. Saved between sessions in a DataStore (W-053).
--
-- The rules (vault W-050 – W-054):
--   - 16 Elements, bought with Coins (Config.Shop.ElementPrices); Strike, Push and Wind are free starters.
--     Owning an Element gives the ability it casts alone (Strike: the Punch on left click).
--   - A craft = 2 owned Elements -> their ability (SpellBook.Recipes), for a Coin fee (Config.Shop.CraftFee).
--   - 3-Element crafts (W-056) need the 3rd Craft-bench slot, bought once (Config.Shop.ThirdSlotPrice). Only the
--     3-Element spells that are built (in Config.Spells) can be crafted; the rest come in later stages.
--   - Coins come from hits (Config.Shop.CoinsPerHit) and kills (CoinsPerKill): PlayerSpells.award.
--
-- Actions a player can ask for:
--   BuyElement (elementId)            Elements shop: buy an Element
--   Craft      ({ elementId, ... })   Crafting: 2 (or 3, with the 3rd slot) owned Elements -> their ability
--   BuySlot    ()                     Crafting: buy the 3rd Craft-bench slot
--   Equip      (slot, spellId | nil)  Spellbook: put a known ability in attack slot 1-4 (or clear it)
--   GiveAll / GiveCoins ()            Studio test runs only (or Config.Shop.TestMode). GiveAll =
--                                     every Element + craftable ability + 3rd slot (MainHud test button)
--   TestUltimate (id?)                Studio test runs only: a test Legendary (that one, or the next) in the G
--                                     slot + a full meter
--                                     (W-067; real players get Legendaries from Trials later, W-060)
--
-- The Ultimate slot (G, W-059): one Legendary / Mythic at most (d.ultimate). Its meter is the player attribute
-- "UltimateMeter" (0..Config.Ultimate.MeterMax), filled by HitService through PlayerSpells.addMeter and kept on
-- death (it lives on the Player, not the character). Not saved between sessions.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Pieces = require(Shared.Pieces)
local SpellBook = require(script.Parent.Data.SpellBook)
local Remotes = require(script.Parent.Remotes)

local PlayerSpells = {}

local shop = Config.Shop
local spellCfg = Config.Spells
local ultCfg = Config.Ultimate

type Data = {
	coins: number,
	elements: { [string]: boolean },
	known: { [string]: boolean },
	loadout: { [number]: string },
	slot3: boolean, -- bought the 3rd Craft-bench slot (W-056)
	ultimate: string?, -- the Legendary / Mythic in the G slot (W-059)
}
local data: { [Player]: Data } = {}
local loaded: { [Player]: boolean } = {} -- true once the saved data was read (only then is it saved back)

local cheats = shop.TestMode or RunService:IsStudio()

-- Can this ability be crafted now? 1-2 Element ones: unless shelved. 3-Element ones (W-056): once built.
local function craftable(id: string): boolean
	local s = SpellBook.Spells[id]
	if not s then
		return false
	end
	if #s.Pieces >= 3 then
		return spellCfg.List[id] ~= nil
	end
	return not s.Shelved
end

local totalSpells = 0
for id in pairs(SpellBook.Spells) do
	if craftable(id) then
		totalSpells += 1
	end
end

local function craftSlots(d: Data): number
	return if d.slot3 then shop.MaxCraftSlots else shop.CraftSlots
end

-- Which attack slot holds this spell (the loadout can have empty slots, so no table.find).
local function slotOf(d: Data, spellId: string): number?
	for slot = 1, shop.AttackSlots do
		if d.loadout[slot] == spellId then
			return slot
		end
	end
	return nil
end

-- Can go in an attack slot (keys 1-4). The Punch (left click) and Block (F) have their own keys.
local function isPlayable(spellId: string): boolean
	local s = spellCfg.List[spellId]
	return s ~= nil and s.Category == "Attack"
end

-- Goes in the Ultimate slot on G (a Legendary or Mythic, W-059).
local function isUltimate(spellId: string): boolean
	local s = spellCfg.List[spellId]
	return s ~= nil and s.Category == "Ultimate"
end

-- The name players see: the Config DisplayName once a spell is built (so Epics can get a plain name, owner
-- 2026-12-12), else the SpellBook name.
local function nameOf(id: string): string
	local cfg = spellCfg.List[id]
	local book = SpellBook.Spells[id]
	return if cfg and cfg.DisplayName then cfg.DisplayName elseif book then book.Name else id
end

local function spellInfo(id: string)
	local book = SpellBook.Spells[id]
	local cfg = spellCfg.List[id]
	return {
		Id = id,
		Name = nameOf(id),
		Tier = if book then book.Tier else 1,
		Pieces = if book then book.Pieces else {},
		Desc = if cfg and cfg.ShopDesc then cfg.ShopDesc elseif book then book.Desc else "",
		Icon = cfg and cfg.Icon,
		Element = cfg and cfg.Element,
		Ready = isPlayable(id),
	}
end

local function snapshot(player: Player)
	local d = data[player]
	local known = {}
	for id in pairs(d.known) do
		table.insert(known, spellInfo(id))
	end
	-- string keys: a table with empty slots does not survive the trip to the client
	local loadout = {}
	for slot = 1, shop.AttackSlots do
		loadout[tostring(slot)] = d.loadout[slot]
	end
	loadout.Ultimate = d.ultimate -- the G slot (W-059)
	local elements = {}
	for id in pairs(d.elements) do
		table.insert(elements, id)
	end
	return {
		coins = d.coins,
		currency = shop.Currency,
		cheats = cheats,
		elements = elements,
		known = known,
		loadout = loadout,
		craftSlots = craftSlots(d),
		maxCraftSlots = shop.MaxCraftSlots,
		slotPrice = shop.ThirdSlotPrice,
		attackSlots = shop.AttackSlots,
		totalSpells = totalSpells,
	}
end

local function push(player: Player)
	if data[player] then
		Remotes.SpellData:FireClient(player, snapshot(player))
	end
end

local function learn(d: Data, spellId: string)
	d.known[spellId] = true
	-- put a newly learned attack ability in the first empty slot
	if isPlayable(spellId) and not slotOf(d, spellId) then
		for slot = 1, shop.AttackSlots do
			if d.loadout[slot] == nil then
				d.loadout[slot] = spellId
				break
			end
		end
	end
end

local function giveElement(d: Data, elementId: string)
	d.elements[elementId] = true
	local element = Pieces.List[elementId]
	if element and element.Alone then
		learn(d, element.Alone) -- an Element gives the ability it casts on its own
	end
end

local function newData(): Data
	local d: Data = { coins = shop.StartCoins, elements = {}, known = { Block = true }, loadout = {}, slot3 = false }
	for _, id in ipairs(shop.StarterElements) do
		giveElement(d, id)
	end
	return d
end

-- ===== Saving (W-053) =====

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(shop.DataStore)
	end)
	if ok then
		store = result
	else
		warn("[PlayerSpells] DataStore unavailable, progress won't be saved:", result)
	end
end

local function key(player: Player): string
	return "p_" .. player.UserId
end

-- Saved form: plain lists, so it survives changes to the spell list (unknown ids are dropped on load).
local function toSave(d: Data)
	local elements, known, loadout = {}, {}, {}
	for id in pairs(d.elements) do
		table.insert(elements, id)
	end
	for id in pairs(d.known) do
		table.insert(known, id)
	end
	for slot = 1, shop.AttackSlots do
		loadout[slot] = d.loadout[slot] or ""
	end
	return {
		v = 1,
		coins = d.coins,
		elements = elements,
		known = known,
		loadout = loadout,
		slot3 = d.slot3,
		ultimate = d.ultimate,
	}
end

local function fromSave(saved): Data
	local d = newData() -- starters always present, even if the save is older than them
	d.coins = math.max(0, math.floor(tonumber(saved.coins) or 0))
	d.slot3 = saved.slot3 == true
	for _, id in ipairs(saved.elements or {}) do
		if Pieces.List[id] then
			giveElement(d, id)
		end
	end
	for _, id in ipairs(saved.known or {}) do
		local book = SpellBook.Spells[id]
		if (book and craftable(id)) or spellCfg.List[id] then
			d.known[id] = true
		end
	end
	local loadout = {}
	for slot = 1, shop.AttackSlots do
		local id = saved.loadout and saved.loadout[slot]
		if typeof(id) == "string" and d.known[id] and isPlayable(id) and not table.find(loadout, id) then
			loadout[slot] = id
		end
	end
	d.loadout = loadout
	local ult = saved.ultimate
	if typeof(ult) == "string" and d.known[ult] and isUltimate(ult) then
		d.ultimate = ult
	end
	return d
end

local function load(player: Player): Data?
	if not store then
		return nil
	end
	for attempt = 1, 3 do
		local ok, saved = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			loaded[player] = true
			return if type(saved) == "table" then fromSave(saved) else nil
		end
		warn("[PlayerSpells] load failed (try " .. attempt .. "):", saved)
		if tostring(saved):find("Studio access to APIs is not allowed") then
			break -- Studio test without API access: play unsaved straight away
		end
		task.wait(attempt)
	end
	return nil -- never read: play on with fresh data but don't overwrite the real save (loaded stays false)
end

local function save(player: Player)
	local d = data[player]
	if not store or not d or not loaded[player] then
		return
	end
	local value = toSave(d)
	local ok, err = pcall(function()
		store:SetAsync(key(player), value, { player.UserId })
	end)
	if not ok then
		warn("[PlayerSpells] save failed for " .. player.Name .. ":", err)
	end
end

-- ===== Coins =====

local lastPaid: { [string]: number } = {} -- attacker|victim|spell -> os.clock(), so ticks count once

-- Give Coins to a player and pop "+N" on their screen. reason: "Hit", "Kill" or "Test".
function PlayerSpells.award(player: Player, amount: number, reason: string)
	local d = data[player]
	if not d or amount <= 0 then
		return
	end
	d.coins += amount
	Remotes.Coins:FireClient(player, amount, reason, d.coins)
	push(player)
end

-- An ability or punch landed (HitService). Only hits on other players pay (W-052).
function PlayerSpells.onHit(attacker: Player, victimChar: Model, spellId: string)
	local victim = Players:GetPlayerFromCharacter(victimChar)
	if not victim or victim == attacker then
		return
	end
	local k = attacker.UserId .. "|" .. victim.UserId .. "|" .. spellId
	local t = os.clock()
	if t - (lastPaid[k] or -math.huge) < shop.HitCooldown then
		return
	end
	lastPaid[k] = t
	PlayerSpells.award(attacker, shop.CoinsPerHit, "Hit")
end

-- A player died: whoever hit them last (within the combat timer) gets the kill (falling off counts too).
local function onDied(victim: Player, char: Model)
	local byId = char:GetAttribute("LastHitBy")
	local at = char:GetAttribute("LastHitAt") or 0
	if not byId or byId == 0 or byId == victim.UserId then
		return
	end
	if workspace:GetServerTimeNow() - at > Config.Combat.CombatTimer then
		return
	end
	local killer = Players:GetPlayerByUserId(byId)
	if killer then
		PlayerSpells.award(killer, shop.CoinsPerKill, "Kill")
	end
end

-- ===== Actions =====

local actions = {}

function actions.BuyElement(_player: Player, d: Data, elementId: any)
	local element = typeof(elementId) == "string" and Pieces.List[elementId]
	if not element then
		return false, "Unknown Element."
	end
	if d.elements[elementId] then
		return false, "You already own " .. elementId .. "."
	end
	local price = if shop.TestMode then 0 else shop.ElementPrices[elementId] or 0
	if d.coins < price then
		return false, "You need " .. (price - d.coins) .. " more " .. shop.Currency .. "."
	end
	d.coins -= price
	giveElement(d, elementId)
	return true, "You unlocked " .. elementId .. "!", { spell = spellInfo(element.Alone) }
end

function actions.Craft(_player: Player, d: Data, list: any)
	if typeof(list) ~= "table" then
		return false, "Pick two Elements first."
	end
	local chosen, seen = {}, {}
	for _, id in ipairs(list) do
		if typeof(id) ~= "string" or not d.elements[id] or seen[id] then
			return false, "You can only craft Elements you own, each once."
		end
		seen[id] = true
		table.insert(chosen, id)
	end
	if #chosen < 2 then
		return false, "A craft needs at least 2 Elements."
	end
	if #chosen > craftSlots(d) then
		return false, if #chosen <= shop.MaxCraftSlots then "Unlock the 3rd craft slot first." else "Too many Elements."
	end
	local spellId = SpellBook.Recipes[SpellBook.key(chosen)]
	if not spellId or not craftable(spellId) then
		return false,
			if #chosen >= 3 then "These three don't make anything yet." else "These Elements don't make anything."
	end
	local book = SpellBook.Spells[spellId]
	if d.known[spellId] then
		return true, "You already know " .. nameOf(spellId) .. ".", { spell = spellInfo(spellId), new = false }
	end
	local fee = if shop.TestMode then 0 else shop.CraftFee[book.Tier] or 0
	if d.coins < fee then
		return false, "Crafting costs " .. fee .. " " .. shop.Currency .. "."
	end
	d.coins -= fee
	learn(d, spellId)
	return true, "You crafted " .. nameOf(spellId) .. "!", { spell = spellInfo(spellId), new = true }
end

function actions.BuySlot(_player: Player, d: Data)
	if d.slot3 then
		return false, "You already have the 3rd craft slot."
	end
	local price = if shop.TestMode then 0 else shop.ThirdSlotPrice
	if d.coins < price then
		return false, "You need " .. (price - d.coins) .. " more " .. shop.Currency .. "."
	end
	d.coins -= price
	d.slot3 = true
	return true, "3rd craft slot unlocked! Now mix three Elements."
end

function actions.Equip(_player: Player, d: Data, slot: any, spellId: any)
	if typeof(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > shop.AttackSlots then
		return false, "Unknown slot."
	end
	if spellId == nil then
		d.loadout[slot] = nil
		return true, "Slot " .. slot .. " cleared."
	end
	if typeof(spellId) ~= "string" or not d.known[spellId] then
		return false, "You don't know that ability."
	end
	if not isPlayable(spellId) then
		return false, "This ability can't go in a slot."
	end
	-- an ability sits in one slot only: swap with whatever was there
	local old = slotOf(d, spellId)
	if old then
		d.loadout[old] = d.loadout[slot]
	end
	d.loadout[slot] = spellId
	return true, "Equipped."
end

function actions.GiveAll(_player: Player, d: Data)
	if not cheats then
		return false, "Test only."
	end
	for _, id in ipairs(Pieces.Order) do
		giveElement(d, id)
	end
	-- every ability that can be crafted right now, plus the 3rd craft slot
	local count = 0
	for id in pairs(SpellBook.Spells) do
		if craftable(id) and not d.known[id] then
			learn(d, id)
			count += 1
		end
	end
	d.slot3 = true
	return true, "Every Element and ability unlocked (test, +" .. count .. " abilities)."
end

-- W-067: the Studio-only test grant. The test Legendary goes in the G slot with a full meter.
-- `wanted` (the Legendary picker, client/LegendPicker.luau): that one, if it is in TestSpells.
function actions.TestUltimate(player: Player, d: Data, wanted: any)
	if not cheats then
		return false, "Test only."
	end
	local list = ultCfg.TestSpells or {}
	local id
	if typeof(wanted) == "string" then
		if not table.find(list, wanted) then
			return false, "Not a test Legendary."
		end
		id = wanted
	else
		-- each press gives the next test Legendary (the one after the one now on G)
		local at = table.find(list, d.ultimate) or 0
		id = list[at % math.max(#list, 1) + 1]
	end
	if not id or not isUltimate(id) then
		return false, "No test Legendary set."
	end
	d.known[id] = true
	d.ultimate = id
	PlayerSpells.setMeter(player, ultCfg.MeterMax)
	return true, nameOf(id) .. " on G, meter full (test)."
end

function actions.GiveCoins(player: Player, _d: Data)
	if not cheats then
		return false, "Test only."
	end
	PlayerSpells.award(player, 1000, "Test")
	return true, "+1000 " .. shop.Currency .. " (test)."
end

-- ===== Public =====

-- Can this player cast this ability right now? (known, and equipped, or Block / the Punch)
function PlayerSpells.canCast(player: Player, spellId: string): boolean
	local d = data[player]
	if not d or not d.known[spellId] then
		return false
	end
	local spell = spellCfg.List[spellId]
	if not spell then
		return false
	end
	if spell.Category == "Defence" or spell.Category == "Basic" then
		return true
	end
	if spell.Category == "Ultimate" then
		return d.ultimate == spellId and PlayerSpells.meterFull(player) -- W-059: only when the meter is full
	end
	return slotOf(d, spellId) ~= nil
end

-- ===== The Ultimate meter (W-059, W-067) =====

function PlayerSpells.getMeter(player: Player): number
	return player:GetAttribute("UltimateMeter") or 0
end

function PlayerSpells.setMeter(player: Player, value: number)
	player:SetAttribute("UltimateMeter", math.clamp(value, 0, ultCfg.MeterMax))
end

-- Add meter points (HitService: damage dealt / taken). Nothing fills while a Legendary is being cast.
function PlayerSpells.addMeter(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	local char = player.Character
	if char and char:GetAttribute("UltimateCasting") then
		return
	end
	PlayerSpells.setMeter(player, PlayerSpells.getMeter(player) + amount)
end

function PlayerSpells.meterFull(player: Player): boolean
	return PlayerSpells.getMeter(player) >= ultCfg.MeterMax - 1e-3
end

function PlayerSpells.start()
	local function add(player: Player)
		local d = load(player) or newData()
		if not player.Parent then
			return -- left while loading
		end
		data[player] = d
		PlayerSpells.setMeter(player, 0)
		push(player)
		local function onChar(char: Model)
			local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
			if hum then
				hum.Died:Once(function()
					onDied(player, char)
					if not ultCfg.KeepOnDeath then
						PlayerSpells.setMeter(player, 0)
					end
				end)
			end
		end
		player.CharacterAdded:Connect(onChar)
		if player.Character then
			task.spawn(onChar, player.Character)
		end
	end
	Players.PlayerAdded:Connect(add)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(add, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		data[player] = nil
		loaded[player] = nil
	end)
	game:BindToClose(function()
		local left = 0
		for _, player in ipairs(Players:GetPlayers()) do
			left += 1
			task.spawn(function()
				save(player)
				left -= 1
			end)
		end
		local t0 = os.clock()
		while left > 0 and os.clock() - t0 < 25 do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(shop.AutoSaveEvery)
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(save, player)
			end
		end
	end)

	Remotes.GetSpellData.OnServerInvoke = function(player)
		return data[player] and snapshot(player)
	end
	-- Every craftable ability and its Elements, for the Tree page (W-044, W-051, W-056); unbuilt ones left out.
	local tree = {}
	for id, s in pairs(SpellBook.Spells) do
		if craftable(id) then
			local cfg = spellCfg.List[id]
			table.insert(tree, {
				Id = id,
				Name = nameOf(id),
				Tier = s.Tier,
				Pieces = s.Pieces,
				Desc = if cfg and cfg.ShopDesc then cfg.ShopDesc else s.Desc,
				Icon = cfg and cfg.Icon,
				Fee = shop.CraftFee[s.Tier] or 0,
				Ready = cfg ~= nil,
			})
		end
	end
	Remotes.GetSpellTree.OnServerInvoke = function()
		return tree
	end
	Remotes.ShopRequest.OnServerInvoke = function(player, action, ...)
		local d = data[player]
		local fn = typeof(action) == "string" and actions[action]
		if not d or not fn then
			return false, "Unknown request."
		end
		local ok, message, result = fn(player, d, ...)
		push(player)
		return ok, message, result
	end
end

return PlayerSpells
