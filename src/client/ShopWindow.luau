-- The game's main window (vault W-050 – W-052): four pages, opened from the HUD buttons, key B, or a hub vendor.
--   Elements   the 16 Elements as a grid of emblems: owned, price in Coins, or how many Coins you still need.
--              Pick one for its details and the Buy button. Owning an Element gives the ability it casts alone.
--   Craft      put 2 of your Elements in the slots: the ability they make shows straight away, with the fee.
--              Only Elements craft together (never an Element with an ability).
--   Abilities  everything you know; pick one, then a slot 1-4 (Block on F, the Punch on left click).
--   Tree       pick an Element: what it casts alone and the 15 abilities it makes with each other Element.
-- The Wand Shop vendor (the future cosmetics shop, W-043) shows a "coming soon" page.
-- Closes with the X button, Escape, or when you walk away from the vendor that opened it.
-- Every change goes through the server (SpellData.request); the window redraws from SpellData.Changed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Pieces = require(Shared.Pieces)
local SpellData = require(script.Parent.SpellData)
local Emblem = require(script.Parent.Emblem)
local AbilityIcon = require(script.Parent.AbilityIcon)

local ShopWindow = {}

local shopCfg = Config.Shop

local ACCENT = {
	Elements = Color3.fromRGB(87, 199, 255),
	Craft = Color3.fromRGB(255, 150, 60),
	Book = Color3.fromRGB(200, 170, 255),
	Tree = Color3.fromRGB(150, 220, 160),
	Cosmetics = Color3.fromRGB(143, 227, 176),
}
local C = {
	Panel = Color3.fromRGB(20, 22, 31),
	Card = Color3.fromRGB(32, 35, 48),
	CardHover = Color3.fromRGB(42, 46, 62),
	Side = Color3.fromRGB(26, 28, 39),
	Line = Color3.fromRGB(58, 62, 82),
	Text = Color3.fromRGB(240, 234, 220),
	Dim = Color3.fromRGB(150, 150, 170),
	Faint = Color3.fromRGB(95, 97, 120),
	Good = Color3.fromRGB(110, 220, 140),
	Bad = Color3.fromRGB(255, 120, 100),
	Gold = Color3.fromRGB(255, 214, 120),
}
local W, H = 880, 560
local TABS = { { "Elements", "Elements" }, { "Craft", "Craft" }, { "Book", "Abilities  (B)" }, { "Tree", "Tree" } }
local HEAD = {
	Elements = { "Elements", "Earn Coins by hitting players, then unlock new Elements." },
	Craft = { "Crafting", "Put two (or three) Elements together to craft a new ability." },
	Book = { "Abilities", "Choose which abilities sit on keys 1-4." },
	Tree = { "Element Tree", "Pick an Element to see everything it crafts into." },
	Cosmetics = { "Cosmetics", "Spell colours, hand auras and more. Coming soon." },
}

local gui: ScreenGui
local panel: Frame
local title: TextLabel
local subtitle: TextLabel
local coinsLabel: TextLabel
local stroke: UIStroke
local tabsRow: Frame
local content: Frame
local toast: TextLabel
local openAt: Vector3? = nil
local current: string? = nil
local tabButtons: { [string]: TextButton } = {}

-- state kept while the window is open
local pickedElement: string? = nil -- Elements / Tree: the Element shown on the right
local pickedSpell: string? = nil -- Abilities: waiting for a slot
local bench: { string } = {} -- Craft: the Elements in the slots
local lastCraft: any = nil -- Craft: the last result, shown in the middle

-- every craftable ability (server: PlayerSpells), fetched once: recipe key -> info
local recipes: { [string]: any } = {}
local byId: { [string]: any } = {}
local function key(list: { string }): string
	local l = table.clone(list)
	table.sort(l)
	return table.concat(l, "+")
end
local function loadRecipes()
	local ok, list = pcall(function()
		return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GetSpellTree"):InvokeServer()
	end)
	if ok and type(list) == "table" then
		for _, s in ipairs(list) do
			recipes[key(s.Pieces)] = s
			byId[s.Id] = s
		end
	end
end

-- ===== tiny UI helpers =====

local function new(className: string, props, children: { Instance }?): any
	local o = Instance.new(className)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = o
	end
	o.Parent = props.Parent
	return o
end

local function corner(r: number): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function outline(color: Color3, thickness: number?, transparency: number?): UIStroke
	return new("UIStroke", {
		Color = color,
		Thickness = thickness or 1.5,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function label(props): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextColor3 = C.Text,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end

local function button(props, onClick: () -> ()): TextButton
	local base = {
		AutoButtonColor = true,
		BackgroundColor3 = C.Card,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.Text,
		TextSize = 14,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = new("TextButton", base, { corner(8) })
	b.Activated:Connect(onClick)
	return b
end

local function clear(frame: Instance)
	for _, c in ipairs(frame:GetChildren()) do
		c:Destroy()
	end
end

local function tierColor(tier: number): Color3
	return Pieces.TierColors[tier] or C.Dim
end

local function sidePanel(width: number): Frame
	return new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, width, 1, 0),
		BackgroundColor3 = C.Side,
		Parent = content,
	}, { corner(10), outline(C.Line, 1) })
end

local function heading(parent: Instance, text: string, y: number)
	return label({
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.new(1, -28, 0, 18),
		Text = text,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.Dim,
		TextSize = 12,
		Parent = parent,
	})
end

local function showToast(text: string, good: boolean?)
	toast.Text = text
	toast.TextColor3 = if good == false then C.Bad else C.Good
	toast.TextTransparency = 0
	local shown = os.clock()
	toast:SetAttribute("Shown", shown)
	task.delay(2.2, function()
		if toast:GetAttribute("Shown") == shown then
			TweenService:Create(toast, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		end
	end)
end

local function owns(id: string): boolean
	return SpellData.ownsElement(id)
end

local function priceOf(id: string): number
	return shopCfg.ElementPrices[id] or 0
end

local function coinsText(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			return s
		end
	end
end

-- An Element card for the grids: emblem, name and a state line (owned / price / locked).
local function elementCard(
	parent: Instance,
	id: string,
	order: number,
	selected: boolean,
	onClick: () -> ()
): TextButton
	local element = Pieces.List[id]
	local have = owns(id)
	local snap = SpellData.Current
	local card = button({
		Name = id,
		LayoutOrder = order,
		Text = "",
		BackgroundColor3 = if selected then C.CardHover else C.Card,
		Parent = parent,
	}, onClick)
	outline(if selected then C.Text else element.Color, if selected then 2.5 else 1.5, if have then 0.15 else 0.6).Parent =
		card
	local e = Emblem.make(card, id, { Size = UDim2.new(0.7, 0, 0.62, 0), Position = UDim2.fromScale(0.15, 0.05) })
	if not have then
		e.ImageTransparency = 0.45
		for _, d in ipairs(e:GetDescendants()) do
			if d:IsA("TextLabel") then
				d.TextTransparency = 0.45
			end
		end
	end
	label({
		Position = UDim2.fromScale(0, 0.66),
		Size = UDim2.fromScale(1, 0.16),
		Text = id,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = if have then C.Text else C.Dim,
		Parent = card,
	})
	local price = priceOf(id)
	local affordable = snap and snap.coins >= price
	label({
		Position = UDim2.fromScale(0, 0.83),
		Size = UDim2.fromScale(1, 0.13),
		Text = if have then "Owned" elseif price == 0 then "Free" else (coinsText(price) .. " Coins"),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = if have then C.Good elseif affordable then C.Gold else C.Faint,
		Parent = card,
	})
	return card
end

local function grid4(parent: Instance, cell: number, gap: number)
	return new("UIGridLayout", {
		CellSize = UDim2.fromOffset(cell, cell + 18),
		CellPadding = UDim2.fromOffset(gap, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

-- ===== Elements =====

local function drawElements()
	local snap = SpellData.Current
	local left = new("Frame", { Size = UDim2.new(1, -310, 1, 0), BackgroundTransparency = 1, Parent = content })
	new("UIGridLayout", { -- 4 x 4, filling the space so all 16 always fit
		CellSize = UDim2.new(0.25, -8, 0.25, -8),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = left,
	})
	for i, id in ipairs(Pieces.Order) do
		elementCard(left, id, i, pickedElement == id, function()
			pickedElement = id
			ShopWindow.redraw()
		end)
	end

	local right = sidePanel(298)
	local id = pickedElement or Pieces.Order[1]
	local element = Pieces.List[id]
	local alone = byId[element.Alone]
	Emblem.make(right, id, { Size = UDim2.fromOffset(120, 120), Position = UDim2.new(0.5, -60, 0, 14) })
	label({
		Position = UDim2.fromOffset(14, 140),
		Size = UDim2.new(1, -28, 0, 30),
		Text = id,
		Font = Enum.Font.GothamBlack,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = element.Color:Lerp(C.Text, 0.35),
		Parent = right,
	})
	label({
		Position = UDim2.fromOffset(14, 176),
		Size = UDim2.new(1, -28, 0, 60),
		Text = string.format(
			"On its own: %s\n%s",
			if alone then alone.Name else element.Alone,
			if alone and alone.Desc ~= "" then alone.Desc else element.Effect
		),
		TextSize = 13,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.Dim,
		Parent = right,
	})
	label({
		Position = UDim2.fromOffset(14, 240),
		Size = UDim2.new(1, -28, 0, 40),
		Text = string.format(
			"In crafts it adds: %s\nCrafts into %d abilities (see Tree).",
			element.Effect,
			#Pieces.Order - 1
		),
		TextSize = 12,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.Faint,
		Parent = right,
	})
	local have = owns(id)
	local price = priceOf(id)
	local short = math.max(price - (snap and snap.coins or 0), 0)
	button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(1, -28, 0, 48),
		Text = if have
			then "Owned"
			elseif short > 0 then ("Need " .. coinsText(short) .. " more Coins")
			else ("Unlock  ·  " .. coinsText(price) .. " Coins"),
		TextSize = 17,
		BackgroundColor3 = if have or short > 0 then C.Line else ACCENT.Elements:Lerp(C.Card, 0.2),
		TextColor3 = if have or short > 0 then C.Dim else C.Panel,
		Parent = right,
	}, function()
		if have or short > 0 then
			return
		end
		local ok, msg = SpellData.request("BuyElement", id)
		showToast(msg or "", ok)
	end)
	if snap and snap.cheats then
		button({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -70),
			Size = UDim2.new(1, -28, 0, 28),
			Text = "Studio test: +1000 Coins",
			TextSize = 12,
			TextColor3 = C.Dim,
			Parent = right,
		}, function()
			SpellData.request("GiveCoins")
		end)
	end
end

-- ===== Craft =====

-- how many Craft-bench slots this player has (2, or 3 once the 3rd is bought, W-056)
local function slotCount(): number
	local snap = SpellData.Current
	return snap and snap.craftSlots or shopCfg.CraftSlots
end

local function craftResult(): any?
	if #bench < 2 then
		return nil
	end
	return recipes[key(bench)]
end

local function knows(id: string): boolean
	return SpellData.known(id) ~= nil
end

local function drawCraft()
	local snap = SpellData.Current
	-- left: your Elements
	local tray = new("Frame", { Size = UDim2.new(0, 330, 1, 0), BackgroundColor3 = C.Side, Parent = content }, {
		corner(10),
		outline(C.Line, 1),
	})
	local slots = slotCount()
	heading(tray, if slots >= 3 then "YOUR ELEMENTS  ·  pick two or three" else "YOUR ELEMENTS  ·  pick two", 10)
	local g = new("Frame", {
		Position = UDim2.fromOffset(12, 34),
		Size = UDim2.new(1, -24, 1, -44),
		BackgroundTransparency = 1,
		Parent = tray,
	})
	grid4(g, 70, 8)
	for i, id in ipairs(Pieces.Order) do
		if not owns(id) then
			continue
		end
		local inBench = table.find(bench, id) ~= nil
		elementCard(g, id, i, inBench, function()
			local at = table.find(bench, id)
			lastCraft = nil
			if at then
				table.remove(bench, at)
			elseif #bench < slots then
				table.insert(bench, id)
			else
				bench[#bench] = id -- every slot full: swap the last one
			end
			ShopWindow.redraw()
		end)
	end

	-- middle/right: the slots (the 3rd locked until bought) and the result
	local area = new("Frame", {
		Position = UDim2.fromOffset(346, 0),
		Size = UDim2.new(1, -346, 1, 0),
		BackgroundTransparency = 1,
		Parent = content,
	})
	local maxSlots = (snap and snap.maxCraftSlots) or shopCfg.MaxCraftSlots or 2
	local slotSize = if maxSlots >= 3 then 112 else 120
	local xs = if maxSlots >= 3 then { 0.17, 0.5, 0.83 } else { 0.27, 0.73 }
	for i = 1, maxSlots do
		local id = bench[i]
		local x = xs[i]
		if i > slots then
			-- locked 3rd slot: click to buy it once (W-056)
			local price = (snap and snap.slotPrice) or shopCfg.ThirdSlotPrice or 0
			local short = math.max(price - (snap and snap.coins or 0), 0)
			local lock = button({
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(x, 0, 0, 10),
				Size = UDim2.fromOffset(slotSize, slotSize),
				Text = "",
				BackgroundColor3 = C.Side,
				Parent = area,
			}, function()
				if short > 0 then
					showToast("You need " .. coinsText(short) .. " more Coins for the 3rd slot.", false)
					return
				end
				local ok, msg = SpellData.request("BuySlot")
				showToast(msg or "", ok)
			end)
			outline(if short > 0 then C.Line else C.Gold, 2, 0.2).Parent = lock
			label({
				Position = UDim2.fromOffset(0, 12),
				Size = UDim2.new(1, 0, 0, 34),
				Text = "🔒",
				TextSize = 30,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = lock,
			})
			label({
				Position = UDim2.fromOffset(4, 50),
				Size = UDim2.new(1, -8, 0, 18),
				Text = "3rd slot",
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = lock,
			})
			label({
				Position = UDim2.fromOffset(4, 72),
				Size = UDim2.new(1, -8, 0, 32),
				Text = if short > 0
					then (coinsText(price) .. " Coins")
					else ("Unlock  ·  " .. coinsText(price) .. " Coins"),
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextWrapped = true,
				TextColor3 = if short > 0 then C.Faint else C.Gold,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = lock,
			})
			continue
		end
		local slot = button({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(x, 0, 0, 10),
			Size = UDim2.fromOffset(slotSize, slotSize),
			Text = if id then "" else "+",
			TextSize = 40,
			TextColor3 = C.Faint,
			BackgroundColor3 = C.Card,
			Parent = area,
		}, function()
			if bench[i] then
				table.remove(bench, i)
				lastCraft = nil
				ShopWindow.redraw()
			end
		end)
		outline(if id then Pieces.List[id].Color else C.Line, 2, 0.2).Parent = slot
		if id then
			Emblem.make(slot, id, { Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.07, 0.07) })
			label({
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 1, 4),
				Size = UDim2.fromOffset(slotSize, 18),
				Text = id,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = slot,
			})
		end
	end
	for k = 1, maxSlots - 1 do
		label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new((xs[k] + xs[k + 1]) / 2, 0, 0, 48),
			Size = UDim2.fromOffset(40, 40),
			Text = "+",
			Font = Enum.Font.GothamBlack,
			TextSize = 36,
			TextColor3 = if k + 1 > slots then C.Line else C.Dim,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = area,
		})
	end

	local result = lastCraft or craftResult()
	local box = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 168),
		Size = UDim2.new(1, -20, 0, 172),
		BackgroundColor3 = C.Card,
		Parent = area,
	}, { corner(12), outline(if result then tierColor(result.Tier) else C.Line, 2, 0.2) })
	if not result then
		label({
			Size = UDim2.fromScale(1, 1),
			Text = if #bench == 0
				then (if slots >= 3
					then "Add two or three Elements to see what they can become."
					else "Add two Elements to see what they can become.")
				elseif #bench == 1 then "Add one more Element."
				else "These three don't make anything yet.",
			TextColor3 = C.Faint,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = box,
		})
	else
		local known = knows(result.Id)
		local pic = AbilityIcon.make(box, result.Id, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 40),
			Size = UDim2.fromOffset(120, 120),
		})
		local textW = if pic then -170 else -36
		label({
			Position = UDim2.fromOffset(18, 14),
			Size = UDim2.new(1, -36, 0, 20),
			Text = string.upper(Pieces.Tiers[result.Tier] or "")
				.. (if lastCraft and lastCraft.new then "  ·  NEW!" else ""),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = tierColor(result.Tier),
			Parent = box,
		})
		label({
			Position = UDim2.fromOffset(18, 34),
			Size = UDim2.new(1, textW, 0, 34),
			Text = result.Name,
			Font = Enum.Font.GothamBlack,
			TextSize = 26,
			Parent = box,
		})
		label({
			Position = UDim2.fromOffset(18, 72),
			Size = UDim2.new(1, textW, 0, 20),
			Text = table.concat(result.Pieces, " + "),
			TextColor3 = C.Dim,
			TextSize = 13,
			Parent = box,
		})
		label({
			Position = UDim2.fromOffset(18, 96),
			Size = UDim2.new(1, textW, 0, 72),
			Text = result.Desc or "",
			TextColor3 = C.Dim,
			TextSize = 13,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = box,
		})
		if known then
			label({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -18, 0, 14),
				Size = UDim2.fromOffset(120, 20),
				Text = "✓ Known",
				Font = Enum.Font.GothamBold,
				TextColor3 = C.Good,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = box,
			})
		end
	end

	local fee = if result then result.Fee or 0 else 0
	local known = result and knows(result.Id)
	local short = math.max(fee - (snap and snap.coins or 0), 0)
	local can = result ~= nil and not known and short == 0
	button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(260, 52),
		Text = if not result
			then "Craft"
			elseif known then "Already known"
			elseif short > 0 then ("Need " .. coinsText(short) .. " more Coins")
			else ("Craft  ·  " .. coinsText(fee) .. " Coins"),
		TextSize = 18,
		BackgroundColor3 = if can then ACCENT.Craft else C.Line,
		TextColor3 = if can then C.Panel else C.Dim,
		Parent = area,
	}, function()
		if not can then
			return
		end
		local ok, msg, res = SpellData.request("Craft", bench)
		showToast(msg or "", ok)
		if ok and res and res.spell then
			local info = byId[res.spell.Id] or res.spell
			lastCraft = table.clone(info)
			lastCraft.new = res.new
			ShopWindow.redraw()
		end
	end)
end

-- ===== Abilities (equip) =====

local function drawBook()
	local snap = SpellData.Current
	local left = new("ScrollingFrame", {
		Size = UDim2.new(1, -300, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.Line,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = content,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.fromOffset(122, 132),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }),
	})
	local known = {}
	for _, info in ipairs(snap.known) do
		if info.Ready then -- (Block and the Punch have their own keys)
			table.insert(known, info)
		end
	end
	table.sort(known, function(a, b)
		if a.Tier ~= b.Tier then
			return a.Tier < b.Tier
		end
		return a.Name < b.Name
	end)
	local equipped = {}
	for slot, id in pairs(snap.loadout) do
		equipped[id] = tonumber(slot)
	end
	for i, info in ipairs(known) do
		local isSel = pickedSpell == info.Id
		local card = button({
			LayoutOrder = i,
			Text = "",
			BackgroundColor3 = if isSel then C.CardHover else C.Card,
			Parent = left,
		}, function()
			pickedSpell = if pickedSpell == info.Id then nil else info.Id
			ShopWindow.redraw()
		end)
		outline(if isSel then C.Text else tierColor(info.Tier), if isSel then 2.5 else 1.5, 0.1).Parent = card
		if
			not AbilityIcon.make(card, info.Id, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.fromOffset(74, 74),
			})
		then
			label({
				Position = UDim2.fromOffset(0, 16),
				Size = UDim2.new(1, 0, 0, 52),
				Text = info.Icon or "?",
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = card,
			})
		end
		label({
			Position = UDim2.fromOffset(4, 82),
			Size = UDim2.new(1, -8, 0, 28),
			Text = info.Name,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = card,
		})
		label({
			Position = UDim2.fromOffset(4, 109),
			Size = UDim2.new(1, -8, 0, 18),
			Text = if equipped[info.Id] then ("Slot " .. equipped[info.Id]) else Pieces.Tiers[info.Tier],
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if equipped[info.Id] then C.Good else tierColor(info.Tier),
			Parent = card,
		})
	end

	local right = sidePanel(284)
	heading(right, "YOUR SLOTS", 10)
	label({
		Position = UDim2.fromOffset(14, 30),
		Size = UDim2.new(1, -28, 0, 34),
		Text = if pickedSpell
			then "Now pick a slot for " .. ((SpellData.known(pickedSpell) or {}).Name or pickedSpell) .. "."
			else "Pick an ability on the left, then a slot here.",
		TextColor3 = if pickedSpell then ACCENT.Book else C.Faint,
		TextSize = 12,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = right,
	})
	for slot = 1, snap.attackSlots do
		local id = snap.loadout[tostring(slot)]
		local info = id and SpellData.known(id)
		local row = button({
			Position = UDim2.fromOffset(14, 66 + (slot - 1) * 52),
			Size = UDim2.new(1, -28, 0, 44),
			Text = "",
			BackgroundColor3 = if pickedSpell then ACCENT.Book:Lerp(C.Card, 0.75) else C.Card,
			Parent = right,
		}, function()
			if pickedSpell then
				local ok, msg = SpellData.request("Equip", slot, pickedSpell)
				pickedSpell = nil
				if not ok then
					showToast(msg, false)
				end
			end
		end)
		outline(if info then tierColor(info.Tier) else C.Line, 1.5, 0.2).Parent = row
		label({
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(0, 24, 1, 0),
			Text = tostring(slot),
			Font = Enum.Font.GothamBlack,
			TextSize = 18,
			TextColor3 = C.Dim,
			Parent = row,
		})
		local pic = info
			and AbilityIcon.make(row, info.Id, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 34, 0.5, 0),
				Size = UDim2.fromOffset(36, 36),
			})
		label({
			Position = UDim2.fromOffset(if pic then 78 else 36, 0),
			Size = UDim2.new(1, if pic then -120 else -80, 1, 0),
			Text = if not info then "empty" elseif pic then info.Name else ((info.Icon or "") .. "  " .. info.Name),
			TextColor3 = if info then C.Text else C.Faint,
			Font = Enum.Font.GothamBold,
			Parent = row,
		})
		if info then
			button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.fromOffset(28, 28),
				Text = "X",
				TextColor3 = C.Dim,
				BackgroundColor3 = C.Panel,
				Parent = row,
			}, function()
				SpellData.request("Equip", slot, nil)
			end)
		end
	end
	local y = 66 + snap.attackSlots * 52
	for i, text in ipairs({ "F   🛡️  Block  (always on F)", "LMB   👊  Punch  (always on left click)" }) do
		new("Frame", {
			Position = UDim2.fromOffset(14, y + (i - 1) * 40),
			Size = UDim2.new(1, -28, 0, 34),
			BackgroundColor3 = C.Panel,
			Parent = right,
		}, {
			corner(8),
			outline(C.Line, 1, 0.3),
			label({
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -20, 1, 0),
				Text = text,
				TextColor3 = C.Dim,
				TextSize = 13,
			}),
		})
	end
end

-- ===== Tree =====

local function drawTree()
	local id = pickedElement or Pieces.Order[1]
	-- left: the 16 Elements to pick from
	local left = new("Frame", { Size = UDim2.new(0, 250, 1, 0), BackgroundColor3 = C.Side, Parent = content }, {
		corner(10),
		outline(C.Line, 1),
	})
	heading(left, "PICK AN ELEMENT", 10)
	local g = new("Frame", {
		Position = UDim2.fromOffset(10, 32),
		Size = UDim2.new(1, -20, 1, -40),
		BackgroundTransparency = 1,
		Parent = left,
	})
	grid4(g, 50, 6)
	for i, eid in ipairs(Pieces.Order) do
		local b = button({ LayoutOrder = i, Text = "", BackgroundColor3 = C.Card, Parent = g }, function()
			pickedElement = eid
			ShopWindow.redraw()
		end)
		outline(if eid == id then C.Text else Pieces.List[eid].Color, if eid == id then 2.5 else 1, 0.2).Parent = b
		Emblem.make(b, eid, { Size = UDim2.fromScale(0.9, 0.7), Position = UDim2.fromScale(0.05, 0.02) })
		label({
			Position = UDim2.fromScale(0, 0.72),
			Size = UDim2.fromScale(1, 0.26),
			Text = eid,
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if owns(eid) then C.Text else C.Faint,
			Parent = b,
		})
	end

	-- right: the picked Element, alone and with each other Element
	local area = new("ScrollingFrame", {
		Position = UDim2.fromOffset(262, 0),
		Size = UDim2.new(1, -262, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.Line,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = content,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.new(0.5, -6, 0, 58),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		new("UIPadding", { PaddingRight = UDim.new(0, 8) }),
	})
	local function row(order: number, partner: string?, info)
		local known = info and knows(info.Id)
		local need = {}
		for _, p in ipairs(info and info.Pieces or {}) do
			if not owns(p) then
				table.insert(need, p)
			end
		end
		local f = button({
			LayoutOrder = order,
			Text = "",
			BackgroundColor3 = C.Card,
			Parent = area,
		}, function()
			if partner and info and not known and #need == 0 then
				bench = { id, partner }
				lastCraft = nil
				current = "Craft"
				ShopWindow.redraw()
			end
		end)
		outline(if info then tierColor(info.Tier) else C.Line, 1.5, if known then 0.1 else 0.5).Parent = f
		Emblem.make(f, partner or id, { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(7, 7) })
		label({
			Position = UDim2.fromOffset(58, 6),
			Size = UDim2.new(1, -64, 0, 22),
			Text = (if partner then "+ " .. partner .. "  =  " else "Alone  =  ") .. (if info then info.Name else "?"),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = f,
		})
		label({
			Position = UDim2.fromOffset(58, 30),
			Size = UDim2.new(1, -64, 0, 20),
			Text = if not info
				then ""
				elseif known then "✓ Known"
				elseif #need > 0 then ("Unlock " .. table.concat(need, " and ") .. " first")
				else ("Click to craft  ·  " .. coinsText(info.Fee or 0) .. " Coins"),
			TextSize = 12,
			TextColor3 = if known then C.Good elseif #need > 0 then C.Faint else C.Gold,
			Parent = f,
		})
	end
	row(0, nil, byId[Pieces.List[id].Alone])
	for i, partner in ipairs(Pieces.Order) do
		if partner ~= id then
			row(i, partner, recipes[key({ id, partner })])
		end
	end

	-- 3-Element crafts with this Element (W-056): need the 3rd Craft-bench slot
	local triples = {}
	for _, info in pairs(byId) do
		if #info.Pieces == 3 and table.find(info.Pieces, id) then
			table.insert(triples, info)
		end
	end
	if #triples == 0 then
		return
	end
	table.sort(triples, function(a, b)
		if a.Tier ~= b.Tier then
			return a.Tier < b.Tier
		end
		return a.Name < b.Name
	end)
	local hasSlot = slotCount() >= 3
	for k = 0, 1 do -- a heading across the full width (two grid cells)
		local h = new("Frame", { LayoutOrder = 100 + k, BackgroundTransparency = 1, Parent = area })
		if k == 0 then
			label({
				Position = UDim2.fromOffset(2, 26),
				Size = UDim2.new(2, 0, 0, 26),
				Text = "3-ELEMENT CRAFTS" .. (if hasSlot then "" else "  ·  unlock the 3rd slot in Crafting"),
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextColor3 = C.Dim,
				Parent = h,
			})
		end
	end
	for i, info in ipairs(triples) do
		local partners = {}
		for _, p in ipairs(info.Pieces) do
			if p ~= id then
				table.insert(partners, p)
			end
		end
		local known = knows(info.Id)
		local need = {}
		for _, p in ipairs(info.Pieces) do
			if not owns(p) then
				table.insert(need, p)
			end
		end
		local f = button({ LayoutOrder = 200 + i, Text = "", BackgroundColor3 = C.Card, Parent = area }, function()
			if hasSlot and not known and #need == 0 then
				bench = { id, partners[1], partners[2] }
				lastCraft = nil
				current = "Craft"
				ShopWindow.redraw()
			end
		end)
		outline(tierColor(info.Tier), 1.5, if known then 0.1 else 0.5).Parent = f
		Emblem.make(f, partners[1], { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(5, 4) })
		Emblem.make(f, partners[2], { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(21, 24) })
		label({
			Position = UDim2.fromOffset(58, 6),
			Size = UDim2.new(1, -64, 0, 22),
			Text = "+ " .. partners[1] .. " + " .. partners[2] .. "  =  " .. info.Name,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = f,
		})
		label({
			Position = UDim2.fromOffset(58, 30),
			Size = UDim2.new(1, -64, 0, 20),
			Text = if known
				then "✓ Known"
				elseif #need > 0 then ("Unlock " .. table.concat(need, " and ") .. " first")
				elseif not hasSlot then "Needs the 3rd craft slot"
				else ("Click to craft  ·  " .. coinsText(info.Fee or 0) .. " Coins"),
			TextSize = 12,
			TextColor3 = if known then C.Good elseif #need > 0 or not hasSlot then C.Faint else C.Gold,
			Parent = f,
		})
	end
end

-- ===== Cosmetics (the old Wand Shop vendor, W-043) =====

local function drawCosmetics()
	label({
		Size = UDim2.fromScale(1, 1),
		Text = "Coming soon: spell colours, hand auras and more.",
		TextColor3 = C.Faint,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = content,
	})
end

-- ===== Window =====

function ShopWindow.redraw()
	if not current or not gui.Enabled then
		return
	end
	clear(content)
	local snap = SpellData.Current
	title.Text = HEAD[current][1]
	subtitle.Text = HEAD[current][2]
	coinsLabel.Text = if snap then (coinsText(snap.coins) .. " " .. snap.currency) else ""
	stroke.Color = ACCENT[current]
	local showTabs = current ~= "Cosmetics"
	tabsRow.Visible = showTabs
	content.Position = UDim2.fromOffset(24, if showTabs then 126 else 92)
	content.Size = UDim2.new(1, -48, 1, if showTabs then -146 else -112)
	for id, b in pairs(tabButtons) do
		local on = id == current
		b.BackgroundColor3 = if on then ACCENT[id]:Lerp(C.Card, 0.55) else C.Card
		b.TextColor3 = if on then C.Text else C.Dim
	end
	if not snap then
		label({
			Size = UDim2.fromScale(1, 1),
			Text = "Loading...",
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = content,
		})
	elseif current == "Elements" then
		drawElements()
	elseif current == "Craft" then
		drawCraft()
	elseif current == "Book" then
		drawBook()
	elseif current == "Tree" then
		drawTree()
	else
		drawCosmetics()
	end
end

local function build()
	gui = new("ScreenGui", {
		Name = "ShopWindow",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		Enabled = false,
		DisplayOrder = 5,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	panel = new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = C.Panel,
		Active = true,
		Parent = gui,
	}, { corner(16) })
	stroke = outline(ACCENT.Elements, 2)
	stroke.Parent = panel
	-- shrink to fit small screens (phones)
	local scale = new("UIScale", { Parent = panel })
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, (vp.X - 20) / W, (vp.Y - 150) / H)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	title = label({
		Position = UDim2.fromOffset(24, 16),
		Size = UDim2.new(1, -320, 0, 34),
		Font = Enum.Font.GothamBlack,
		TextSize = 28,
		Parent = panel,
	})
	subtitle = label({
		Position = UDim2.fromOffset(24, 50),
		Size = UDim2.new(1, -320, 0, 20),
		TextColor3 = C.Dim,
		TextSize = 14,
		Parent = panel,
	})
	coinsLabel = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -76, 0, 24),
		Size = UDim2.fromOffset(240, 28),
		Font = Enum.Font.GothamBlack,
		TextSize = 18,
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = panel,
	})
	button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = C.Card,
		Text = "X",
		TextSize = 20,
		Parent = panel,
	}, function()
		ShopWindow.close()
	end)
	tabsRow = new("Frame", {
		Name = "Tabs",
		Position = UDim2.fromOffset(24, 82),
		Size = UDim2.new(1, -48, 0, 34),
		BackgroundTransparency = 1,
		Parent = panel,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, tab in ipairs(TABS) do
		tabButtons[tab[1]] = button({
			Name = "Tab" .. tab[1],
			LayoutOrder = i,
			Size = UDim2.fromOffset(150, 34),
			Text = tab[2],
			Parent = tabsRow,
		}, function()
			current = tab[1]
			pickedSpell = nil
			ShopWindow.redraw()
		end)
	end
	content = new("Frame", { Name = "Content", BackgroundTransparency = 1, Parent = panel })
	toast = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 8),
		Size = UDim2.new(1, 0, 0, 26),
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextTransparency = 1,
		TextStrokeTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = panel,
	})
end

-- Vendor ids from the hub (HubService): Spell -> Elements, Forge -> Craft, Wand -> Cosmetics.
local FROM_VENDOR = { Spell = "Elements", Forge = "Craft", Wand = "Cosmetics" }

-- page: "Elements" | "Craft" | "Book" | "Tree" | "Cosmetics" (or a vendor id); vendorPos: close when walking
-- away from it (nil = never)
function ShopWindow.open(page: string, vendorPos: Vector3?)
	page = FROM_VENDOR[page] or page
	if not HEAD[page] then
		return
	end
	if current ~= page then
		lastCraft = nil
		pickedSpell = nil
	end
	current = page
	openAt = vendorPos
	gui.Enabled = true
	ShopWindow.redraw()
	panel.Size = UDim2.fromOffset(W * 0.94, H * 0.94)
	TweenService:Create(panel, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(W, H) }):Play()
end

function ShopWindow.close()
	gui.Enabled = false
	openAt = nil
	current = nil
end

function ShopWindow.isOpen(): boolean
	return gui ~= nil and gui.Enabled
end

function ShopWindow.page(): string?
	return current
end

function ShopWindow.start()
	build()
	task.spawn(loadRecipes)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("OpenShop").OnClientEvent:Connect(ShopWindow.open)
	SpellData.Changed.Event:Connect(ShopWindow.redraw)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.Escape and gui.Enabled then
			ShopWindow.close()
		elseif input.KeyCode == shopCfg.SpellbookKey and not processed then
			if gui.Enabled and current == "Book" then
				ShopWindow.close()
			else
				ShopWindow.open("Book", nil)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if openAt then
				local char = Players.LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if not root or ((root :: BasePart).Position - openAt).Magnitude > Config.Hub.CloseDistance then
					ShopWindow.close()
				end
			end
		end
	end)
end

return ShopWindow
