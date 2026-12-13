-- Always-on HUD (W-052, W-053): your Coins (bottom right), a "+1" / "+25 KO!" pop each time you earn some, and
-- three buttons (bottom left) that open the main window: Elements, Craft, Abilities.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SpellData = require(script.Parent.SpellData)
local ShopWindow = require(script.Parent.ShopWindow)
local LegendPicker = require(script.Parent.LegendPicker)

local MainHud = {}

local GOLD = Color3.fromRGB(255, 214, 120)
local DARK = Color3.fromRGB(20, 22, 31)

local function commas(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			return s
		end
	end
end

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

local function corner(r: number)
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

function MainHud.start()
	local gui = new("ScreenGui", {
		Name = "MainHud",
		ResetOnSpawn = false,
		DisplayOrder = 2,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})

	-- Coins
	local box = new("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(190, 50),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.15,
		Parent = gui,
	}, { corner(12), new("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.3 }) })
	local amount = new("TextLabel", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 24,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "0 Coins",
		Parent = box,
	})
	local scale = new("UIScale", { Parent = box })
	local function show(snap)
		if snap then
			amount.Text = commas(snap.coins) .. " Coins"
		end
	end
	SpellData.Changed.Event:Connect(show)
	show(SpellData.Current)

	-- "+N" pops rising from the counter
	ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Coins").OnClientEvent:Connect(function(n, reason, total)
		amount.Text = commas(total) .. " Coins"
		scale.Scale = 1.12
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local pop = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -8, 0, -4),
			Size = UDim2.fromOffset(170, 30),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack,
			TextSize = if reason == "Kill" then 28 else 20,
			TextColor3 = if reason == "Kill" then Color3.fromRGB(255, 120, 80) else GOLD,
			TextStrokeTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = "+" .. commas(n) .. (if reason == "Kill" then "  KO!" else ""),
			Parent = box,
		})
		TweenService:Create(pop, TweenInfo.new(0.9, Enum.EasingStyle.Quad), {
			Position = UDim2.new(1, -8, 0, -46),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		task.delay(0.95, function()
			pop:Destroy()
		end)
	end)

	-- TEST ONLY: unlock every Element and ability with one click. Shown only when the server allows cheats
	-- (Studio test runs, or Config.Shop.TestMode); the server refuses it otherwise (PlayerSpells GiveAll).
	local unlockAll = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -76),
		Size = UDim2.fromOffset(190, 34),
		BackgroundColor3 = Color3.fromRGB(150, 40, 40),
		BackgroundTransparency = 0.1,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "TEST: Unlock everything",
		AutoButtonColor = true,
		Visible = false,
		Parent = gui,
	}, { corner(10) })
	local busy = false
	unlockAll.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		unlockAll.Text = "Unlocking..."
		local ok, msg = SpellData.request("GiveAll")
		unlockAll.Text = if ok then "Unlocked!" else (msg or "Failed")
		task.wait(1.5)
		unlockAll.Text = "TEST: Unlock everything"
		busy = false
	end)
	-- TEST ONLY (W-067): the Legendary picker (client/LegendPicker.luau): choose any test Legendary, it goes in the G
	-- slot with a full meter. Real players get Legendaries from Trials later (W-060).
	local testUlt = unlockAll:Clone()
	testUlt.Position = UDim2.new(1, -16, 1, -116)
	testUlt.BackgroundColor3 = Color3.fromRGB(170, 125, 30)
	testUlt.Text = "TEST: Legendaries (G)"
	testUlt.Parent = gui
	local picker = LegendPicker.build(gui, function(_id, name)
		testUlt.Text = name .. ": press G"
		task.delay(2.5, function()
			testUlt.Text = "TEST: Legendaries (G)"
		end)
	end)
	testUlt.Activated:Connect(function()
		picker.toggle()
	end)
	local function showTest(snap)
		unlockAll.Visible = snap ~= nil and snap.cheats == true
		testUlt.Visible = unlockAll.Visible
	end
	SpellData.Changed.Event:Connect(showTest)
	showTest(SpellData.Current)

	-- buttons that open the main window
	local row = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.fromOffset(3 * 78, 72),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, b in ipairs({
		{ "Elements", "🧪", "Elements" },
		{ "Craft", "⚒️", "Craft" },
		{ "Book", "📖", "Abilities" },
	}) do
		local btn = new("TextButton", {
			LayoutOrder = i,
			Size = UDim2.fromOffset(70, 72),
			BackgroundColor3 = DARK,
			BackgroundTransparency = 0.15,
			Text = "",
			AutoButtonColor = true,
			Parent = row,
		}, {
			corner(12),
			new("UIStroke", { Color = Color3.fromRGB(58, 62, 82), Thickness = 2 }),
			new("TextLabel", {
				Position = UDim2.fromOffset(0, 6),
				Size = UDim2.new(1, 0, 0, 36),
				BackgroundTransparency = 1,
				Text = b[2],
				TextScaled = true,
			}),
			new("TextLabel", {
				Position = UDim2.new(0, 2, 1, -24),
				Size = UDim2.new(1, -4, 0, 18),
				BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold,
				TextScaled = true,
				TextColor3 = Color3.new(1, 1, 1),
				Text = b[3],
			}),
		})
		btn.Activated:Connect(function()
			if ShopWindow.isOpen() and ShopWindow.page() == b[1] then
				ShopWindow.close()
			else
				ShopWindow.open(b[1], nil)
			end
		end)
	end
end

return MainHud
