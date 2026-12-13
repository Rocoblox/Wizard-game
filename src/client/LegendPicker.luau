-- TEST ONLY (W-067): the Legendary picker. A panel listing every test Legendary (Config.Ultimate.TestSpells, oldest
-- first) with its icon, Angel / Demon tag and one-line Summary (Config.Spells). Clicking one puts it on G with a full
-- meter (PlayerSpells TestUltimate with its id) and closes the panel; press G to cast it. Clicking the one already on
-- G refills the meter. Shown only where the server allows cheats (the MainHud test button opens it).
-- Real players get Legendaries from Trials later (W-060).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local SpellData = require(script.Parent.SpellData)

local LegendPicker = {}

local DARK = Color3.fromRGB(20, 22, 31)
local ROW = Color3.fromRGB(32, 35, 48)
local ROW_ON = Color3.fromRGB(58, 50, 28)
local GOLD = Color3.fromRGB(255, 214, 120)
local GREY = Color3.fromRGB(180, 184, 200)

local ROW_H = 70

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

local function onG(): string?
	local snap = SpellData.Current
	return snap and snap.loadout and snap.loadout.Ultimate or nil
end

-- Build the panel in `gui`. Returns { toggle(), close(), setStatus(text) }.
function LegendPicker.build(gui: ScreenGui, onPicked: ((string, string) -> ())?)
	local list = {}
	local test = Config.Ultimate.TestSpells or {}
	for i = #test, 1, -1 do -- (TestSpells is newest first; the panel shows them in the order they were made)
		table.insert(list, test[i])
	end

	local panel = new("Frame", {
		Name = "LegendPicker",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -160),
		Size = UDim2.fromOffset(420, math.min(#list * (ROW_H + 6) + 100, 560)),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.05,
		Visible = false,
		Parent = gui,
	}, {
		corner(14),
		new("UIStroke", { Color = Color3.fromRGB(120, 96, 40), Thickness = 2 }),
	})
	new("TextLabel", {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -60, 0, 26),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 19,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Legendaries (test)",
		Parent = panel,
	})
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = ROW,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "X",
		Parent = panel,
	}, { corner(8) })
	local status = new("TextLabel", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -8),
		Size = UDim2.new(1, -32, 0, 34),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = GREY,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Pick one: it goes on G with a full meter. Then press G to cast (it aims at your mouse).",
		Parent = panel,
	})
	local scroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 44),
		Size = UDim2.new(1, -20, 1, -100),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local rows: { [string]: any } = {}
	local busy = false
	local handle = {}

	local function refresh()
		local current = onG()
		for id, r in pairs(rows) do
			local on = id == current
			r.button.BackgroundColor3 = if on then ROW_ON else ROW
			r.badge.Visible = on
		end
	end

	for i, id in ipairs(list) do
		local spell = Config.Spells.List[id]
		if not spell then
			continue
		end
		local angel = spell.Legendary == "Angel"
		local button = new("TextButton", {
			LayoutOrder = i,
			Size = UDim2.new(1, -8, 0, ROW_H),
			BackgroundColor3 = ROW,
			AutoButtonColor = true,
			Text = "",
			Parent = scroll,
		}, { corner(10) })
		new("TextLabel", {
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.fromOffset(44, ROW_H),
			BackgroundTransparency = 1,
			TextScaled = true,
			Text = spell.Icon or "?",
			Parent = button,
		}, { new("UITextSizeConstraint", { MaxTextSize = 32 }) })
		new("TextLabel", {
			Position = UDim2.fromOffset(60, 8),
			Size = UDim2.new(1, -150, 0, 22),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = spell.DisplayName or id,
			Parent = button,
		})
		new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 9),
			Size = UDim2.fromOffset(62, 20),
			BackgroundColor3 = if angel then Color3.fromRGB(120, 96, 40) else Color3.fromRGB(110, 24, 28),
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = if angel then GOLD else Color3.fromRGB(255, 190, 180),
			Text = string.upper(spell.Legendary or "?"),
			Parent = button,
		}, { corner(6) })
		new("TextLabel", {
			Position = UDim2.fromOffset(60, 31),
			Size = UDim2.new(1, -70, 0, 34),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextWrapped = true,
			TextColor3 = GREY,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = spell.Summary or "",
			Parent = button,
		})
		local badge = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -78, 0, 9),
			Size = UDim2.fromOffset(44, 20),
			BackgroundColor3 = GOLD,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = DARK,
			Text = "ON G",
			Visible = false,
			Parent = button,
		}, { corner(6) })
		rows[id] = { button = button, badge = badge }
		button.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			status.Text = "Equipping..."
			local ok, msg = SpellData.request("TestUltimate", id)
			if ok then
				local name = spell.DisplayName or id
				status.Text = name .. " is on G, meter full. Press G to cast."
				refresh()
				handle.close()
				if onPicked then
					onPicked(id, name)
				end
			else
				status.Text = msg or "Failed."
			end
			busy = false
		end)
	end

	function handle.toggle()
		panel.Visible = not panel.Visible
		if panel.Visible then
			refresh()
		end
	end
	function handle.close()
		panel.Visible = false
	end
	close.Activated:Connect(handle.close)
	SpellData.Changed.Event:Connect(refresh)
	return handle
end

return LegendPicker
