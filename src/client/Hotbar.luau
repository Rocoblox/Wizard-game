-- The spell bar at the bottom of the screen: one button per spell slot (1-4) plus the Block button.
-- Last comes the Ultimate slot (G, W-059): the Legendary / Mythic, with a dark cover that shrinks as its meter
-- fills (W-067) and a gold glow when it is ready.
-- Shows the key, the spell, and a dark cover that shrinks while the spell cools down.
-- Tapping/clicking a button casts it too (phones). Rebuilt whenever the loadout changes (Spellbook).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local SpellInput = require(script.Parent.SpellInput)
local AbilityIcon = require(script.Parent.AbilityIcon)

local Hotbar = {}

local KEYS = { [1] = "1", [2] = "2", [3] = "3", [4] = "4", Defence = "F", Basic = "LMB", Ultimate = "G" }
local GOLD = Color3.fromRGB(255, 205, 90)

-- the Ultimate slot's meter (filled in RenderStepped)
local ult: { cover: Frame, label: TextLabel, stroke: UIStroke }? = nil

local slots: { [string]: { cover: Frame, label: TextLabel, total: number } } = {}

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function makeSlot(parent: Instance, order: number, slot, spellId: string, size: number)
	local spell = Config.Spells.List[spellId]
	local el = Config.Spells.Elements[spell.Element]
	local button = Instance.new("TextButton")
	button.Name = spellId
	button.LayoutOrder = order
	button.Size = UDim2.fromOffset(size, size)
	button.BackgroundColor3 = el.Primary
	button.AutoButtonColor = true
	button.Text = ""
	button.Parent = parent
	corner(button, 14)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(el.Secondary, el.Primary)
	grad.Rotation = 90
	grad.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(40, 20, 70)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local icon = Instance.new("TextLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(0.62, 0.62)
	icon.Position = UDim2.fromScale(0.5, 0.42)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Text = spell.Icon or "?"
	icon.TextScaled = true
	icon.Parent = button
	if
		AbilityIcon.make(button, spellId, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -6, 1, -6),
		})
	then
		icon.Visible = false -- the picture replaces the emoji; the name stays on top of it
		button.Text = ""
	end

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, -6, 0.24, 0)
	name.Position = UDim2.new(0, 3, 0.74, 0)
	name.Text = spell.DisplayName
	name.TextScaled = true
	name.Font = Enum.Font.FredokaOne
	name.TextColor3 = Color3.new(1, 1, 1)
	name.Parent = button
	local nameStroke = Instance.new("UIStroke")
	nameStroke.Thickness = 1.5
	nameStroke.Color = Color3.fromRGB(40, 20, 70)
	nameStroke.Parent = name

	local key = Instance.new("TextLabel")
	key.Size = UDim2.fromOffset(22, 22)
	key.Position = UDim2.fromOffset(-6, -6)
	key.BackgroundColor3 = Color3.fromRGB(40, 20, 70)
	key.Text = KEYS[slot]
	key.TextScaled = true
	key.Font = Enum.Font.FredokaOne
	key.TextColor3 = Color3.new(1, 1, 1)
	key.ZIndex = 3
	key.Visible = UserInputService.KeyboardEnabled
	key.Parent = button
	corner(key, 11)

	local cover = Instance.new("Frame")
	cover.Name = "Cooldown"
	cover.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
	cover.BackgroundTransparency = 0.35
	cover.AnchorPoint = Vector2.new(0, 1)
	cover.Position = UDim2.fromScale(0, 1)
	cover.Size = UDim2.fromScale(1, 0)
	cover.ZIndex = 2
	cover.Parent = button
	corner(cover, 14)
	local left = Instance.new("TextLabel")
	left.BackgroundTransparency = 1
	left.Size = UDim2.fromScale(1, 1)
	left.ZIndex = 4
	left.Text = ""
	left.TextScaled = true
	left.Font = Enum.Font.FredokaOne
	left.TextColor3 = Color3.new(1, 1, 1)
	left.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.25, 0)
	pad.PaddingBottom = UDim.new(0.25, 0)
	pad.Parent = left

	button.Activated:Connect(function()
		SpellInput.castSlot(slot, UserInputService.TouchEnabled)
	end)
	slots[spellId] = { cover = cover, label = left, total = 1 }
end

-- The Ultimate slot's meter on top of its button: a cover over the part not yet charged.
local function addMeter(button: Instance)
	local cover = Instance.new("Frame")
	cover.Name = "Meter"
	cover.BackgroundColor3 = Color3.fromRGB(10, 8, 20)
	cover.BackgroundTransparency = 0.25
	cover.Size = UDim2.fromScale(1, 1)
	cover.ZIndex = 2
	cover.Parent = button
	corner(cover, 14)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.4)
	label.Position = UDim2.fromScale(0, 0.3)
	label.ZIndex = 4
	label.Text = ""
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = GOLD
	label.Parent = button
	-- the button's own border turns gold and pulses when ready (one UIStroke per object)
	local stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	ult = { cover = cover, label = label, stroke = stroke }
end

local function makeEmpty(parent: Instance, slot: number | string, size: number, order: number?)
	local f = Instance.new("Frame")
	f.Name = "Empty" .. slot
	f.LayoutOrder = order or slot :: number
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
	f.BackgroundTransparency = 0.35
	f.Parent = parent
	corner(f, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(70, 72, 95)
	stroke.Transparency = 0.3
	stroke.Parent = f
	local key = Instance.new("TextLabel")
	key.BackgroundTransparency = 1
	key.Size = UDim2.fromScale(1, 1)
	key.Text = KEYS[slot]
	key.TextColor3 = Color3.fromRGB(90, 92, 120)
	key.Font = Enum.Font.FredokaOne
	key.TextSize = 22
	key.Parent = f
end

function Hotbar.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "SpellHotbar"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local size = if touch then 78 else 70
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -18)
	bar.Size = UDim2.fromOffset(size * 7 + 116, size)
	bar.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	local function rebuild()
		for _, c in ipairs(bar:GetChildren()) do
			if not c:IsA("UIListLayout") then
				c:Destroy()
			end
		end
		local keepTotals = {}
		for id, s in pairs(slots) do
			keepTotals[id] = s.total
		end
		slots = {}
		for slot = 1, Config.Shop.AttackSlots do
			local id = SpellInput.Loadout[slot]
			if id then
				makeSlot(bar, slot, slot, id, size)
			else
				makeEmpty(bar, slot, size)
			end
		end
		local gap = Instance.new("Frame")
		gap.BackgroundTransparency = 1
		gap.Size = UDim2.fromOffset(16, size)
		gap.LayoutOrder = 10
		gap.Parent = bar
		makeSlot(bar, 11, "Defence", SpellInput.Loadout.Defence, size)
		makeSlot(bar, 12, "Basic", SpellInput.Loadout.Basic, size) -- the Punch (W-054); tappable on phones
		-- the Ultimate slot on G (W-059): empty until a Legendary is owned
		local gap2 = gap:Clone()
		gap2.LayoutOrder = 13
		gap2.Parent = bar
		ult = nil
		local ultId = SpellInput.Loadout.Ultimate
		if ultId then
			makeSlot(bar, 14, "Ultimate", ultId, size)
			addMeter(bar:FindFirstChild(ultId) :: Instance)
		else
			makeEmpty(bar, "Ultimate", size, 14)
		end
		for id, s in pairs(slots) do
			s.total = keepTotals[id] or s.total
		end
	end
	rebuild()
	SpellInput.LoadoutChanged.Event:Connect(rebuild)

	SpellInput.OnCast.Event:Connect(function(spellId, total)
		local s = slots[spellId]
		if s then
			s.total = total
		end
	end)
	RunService.RenderStepped:Connect(function()
		for id, s in pairs(slots) do
			local leftTime = SpellInput.cooldownLeft(id)
			s.cover.Size = UDim2.fromScale(1, math.clamp(leftTime / s.total, 0, 1))
			s.label.Text = if leftTime > 0.05
				then string.format(if leftTime < 1 then "%.1f" else "%d", leftTime)
				else ""
		end
		if ult then
			local m = SpellInput.ultimateMeter()
			local full = m >= 0.999
			ult.cover.Size = UDim2.fromScale(1, 1 - m)
			ult.label.Text = if full then "" else string.format("%d%%", math.floor(m * 100))
			ult.stroke.Color = if full then GOLD else Color3.fromRGB(40, 20, 70)
			ult.stroke.Thickness = if full then 4 else 3
			-- a slow gold pulse while it is ready
			ult.stroke.Transparency = if full then 0.35 * (0.5 + 0.5 * math.sin(os.clock() * 5)) else 0
		end
	end)
end

return Hotbar
