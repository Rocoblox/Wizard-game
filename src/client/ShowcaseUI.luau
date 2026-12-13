-- Test places only (Config.Lab.PlaceIds):
--   * three small buttons at the top left: go to the Hub, the Spell Lab or the Spell Showcase
--   * near the Showcase stage, a panel on the right: pick a spell, then Cast / Loop / Reset, and camera
--     angles (Free, Side, Front, Behind, Top, Close) to watch the animation and VFX from outside
-- The server does the casting (SpellShowcase), so every player sees the same thing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local ShowcaseUI = {}

local player = Players.LocalPlayer
local sc = Config.Lab.Showcase
local O = sc.Origin
local C = O + sc.CasterAt -- caster's feet
local MID = (C + O + sc.Targets[1]) / 2 + Vector3.new(0, 3, 0)

local COLORS = {
	Panel = Color3.fromRGB(20, 22, 31),
	Card = Color3.fromRGB(32, 35, 48),
	On = Color3.fromRGB(70, 110, 200),
	Text = Color3.fromRGB(240, 234, 220),
	Dim = Color3.fromRGB(150, 150, 170),
	Line = Color3.fromRGB(58, 62, 82),
}

-- camera angles: { from, lookAt }
local CAMERAS = {
	{ "Free", nil },
	{ "Side", { MID + Vector3.new(22, 4, 0), MID } },
	{ "Front", { C + Vector3.new(15, 5, -8), C + Vector3.new(0, 3.2, -2) } }, -- three-quarter view, beside the spell
	{ "Behind", { C + Vector3.new(4, 6, 13), O + Vector3.new(0, 3, 0) } },
	{ "Top", { MID + Vector3.new(0, 46, 0.01), MID } },
	{ "Close", { C + Vector3.new(-6, 4.5, -5), C + Vector3.new(0, 3.5, -3) } },
}

local remote: RemoteEvent
local selected: string? = nil
local looping = false
local camMode = "Free"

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

local function btn(parent: Instance, text: string, props, onClick: () -> ()): TextButton
	local b = new("TextButton", {
		BackgroundColor3 = COLORS.Card,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = text,
		AutoButtonColor = true,
		Parent = parent,
	}, { new("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	for k, v in pairs(props) do
		(b :: any)[k] = v
	end
	b.Activated:Connect(onClick)
	return b
end

local function nearStage(): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local d = root.Position - O
	return math.abs(d.X) < sc.Size.X / 2 + 30 and math.abs(d.Z) < sc.Size.Y / 2 + 30 and math.abs(d.Y) < 40
end

function ShowcaseUI.start()
	if not table.find(Config.Lab.PlaceIds, game.PlaceId) then
		return
	end
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Showcase")
	local gui = new("ScreenGui", {
		Name = "TestTools",
		ResetOnSpawn = false,
		DisplayOrder = 3,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- teleport buttons (test only)
	local bar = new("Frame", {
		Name = "Teleport",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(430, 30),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	new("TextLabel", {
		LayoutOrder = 0,
		Size = UDim2.fromOffset(44, 30),
		BackgroundTransparency = 1,
		Text = "TEST",
		Font = Enum.Font.GothamBlack,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(240, 205, 130),
		Parent = bar,
	})
	for i, where in ipairs({
		{ "Hub", "Hub" },
		{ "Lab", "Spell Lab" },
		{ "Showcase", "Showcase" },
		{ "Arena", "Arena" },
	}) do
		btn(
			bar,
			where[2],
			{ LayoutOrder = i, Size = UDim2.fromOffset(88, 30), BackgroundTransparency = 0.15 },
			function()
				remote:FireServer("Go", where[1])
			end
		)
	end

	-- showcase panel
	local panel = new("Frame", {
		Name = "Showcase",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.45, 0),
		Size = UDim2.fromOffset(230, 440),
		BackgroundColor3 = COLORS.Panel,
		BackgroundTransparency = 0.08,
		Visible = false,
		Parent = gui,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 12) }),
		new("UIStroke", { Color = COLORS.On, Thickness = 1.5, Transparency = 0.3 }),
	})
	new("TextLabel", {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 22),
		BackgroundTransparency = 1,
		Text = "SPELL SHOWCASE",
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = COLORS.Text,
		Parent = panel,
	})
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 38),
		Size = UDim2.new(1, -20, 0, 176),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local spellButtons: { [string]: TextButton } = {}
	local loopButton: TextButton
	local camButtons: { [string]: TextButton } = {}
	local function refresh()
		for id, b in pairs(spellButtons) do
			b.BackgroundColor3 = if id == selected then COLORS.On else COLORS.Card
		end
		loopButton.BackgroundColor3 = if looping then COLORS.On else COLORS.Card
		loopButton.Text = if looping then "Looping..." else "Loop"
		for name, b in pairs(camButtons) do
			b.BackgroundColor3 = if name == camMode then COLORS.On else COLORS.Card
		end
	end

	local ids = {}
	for id in pairs(Config.Spells.List) do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return Config.Spells.List[a].DisplayName < Config.Spells.List[b].DisplayName
	end)
	for i, id in ipairs(ids) do
		local s = Config.Spells.List[id]
		spellButtons[id] = btn(list, (s.Icon or "") .. "  " .. s.DisplayName, {
			LayoutOrder = i,
			Size = UDim2.new(1, -6, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, function()
			selected = id
			if looping then
				remote:FireServer("Loop", id)
			end
			refresh()
		end)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = spellButtons[id] })
	end
	selected = ids[1]

	local y = 222
	btn(panel, "Cast", { Position = UDim2.fromOffset(10, y), Size = UDim2.new(0.5, -14, 0, 34) }, function()
		if selected then
			looping = false
			remote:FireServer("Cast", selected)
			refresh()
		end
	end)
	loopButton = btn(panel, "Loop", {
		Position = UDim2.new(0.5, 4, 0, y),
		Size = UDim2.new(0.5, -14, 0, 34),
	}, function()
		looping = not looping
		remote:FireServer("Loop", if looping then selected else nil)
		refresh()
	end)
	btn(panel, "Reset dummies", { Position = UDim2.fromOffset(10, y + 40), Size = UDim2.new(1, -20, 0, 28) }, function()
		looping = false
		remote:FireServer("Reset")
		refresh()
	end)
	new("TextLabel", {
		Position = UDim2.fromOffset(14, y + 76),
		Size = UDim2.new(1, -28, 0, 18),
		BackgroundTransparency = 1,
		Text = "CAMERA",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = COLORS.Dim,
		Parent = panel,
	})
	local camGrid = new("Frame", {
		Name = "Cameras",
		Position = UDim2.fromOffset(10, y + 96),
		Size = UDim2.new(1, -20, 0, 70),
		BackgroundTransparency = 1,
		Parent = panel,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.new(1 / 3, -4, 0, 32),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, cam in ipairs(CAMERAS) do
		camButtons[cam[1]] = btn(camGrid, cam[1], { LayoutOrder = i }, function()
			camMode = cam[1]
			refresh()
		end)
	end
	refresh()

	-- fixed camera angles
	local camera = workspace.CurrentCamera
	RunService:BindToRenderStep("ShowcaseCamera", Enum.RenderPriority.Camera.Value + 2, function()
		local show = nearStage()
		panel.Visible = show
		if not show and camMode ~= "Free" then
			camMode = "Free"
			refresh()
		end
		camera = workspace.CurrentCamera
		if camMode == "Free" then
			if camera.CameraType == Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Custom
			end
			return
		end
		for _, cam in ipairs(CAMERAS) do
			if cam[1] == camMode and cam[2] then
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(cam[2][1], cam[2][2])
			end
		end
	end)
end

return ShowcaseUI
