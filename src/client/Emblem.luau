-- An Element's emblem (W-050): the same picture everywhere (Elements grid, crafting slots, tree, hotbar).
-- The real emblems are 2D icons (Tools/Emblems/make_icons.py) uploaded to Roblox (Config.Shop.ElementEmblems). Until an Element has
-- one, a placeholder badge is drawn: a round badge in the Element's colour with a symbol on it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Pieces = require(Shared.Pieces)

local Emblem = {}

local GLYPH = {
	Strike = "👊",
	Push = "💥",
	Wind = "💨",
	Fire = "🔥",
	Frost = "❄️",
	Earth = "⛰️",
	Water = "💧",
	Orb = "🔮",
	Wall = "🧱",
	Hook = "⚓",
	Lightning = "⚡",
	Beam = "🔆",
	Dash = "💫",
	Rain = "🌧️",
	Shadow = "🌑",
	Light = "☀️",
}

-- Returns the ImageLabel (square, centred inside the given Size). props: Size, Position, AnchorPoint...
function Emblem.make(parent: Instance, elementId: string, props): ImageLabel
	local element = Pieces.List[elementId]
	local color = element and element.Color or Color3.new(0.6, 0.6, 0.6)
	-- The given Size/Position go on an invisible holder; the square emblem is centred inside it. (A square-shape
	-- constraint on the emblem itself shrinks it towards its top-left corner, so it sat off-centre.)
	local holder = Instance.new("Frame")
	holder.Name = "EmblemHolder"
	holder.BackgroundTransparency = 1
	for k, v in pairs(props or {}) do
		(holder :: any)[k] = v
	end
	local img = Instance.new("ImageLabel")
	img.Name = "Emblem"
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Fit
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = holder
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.Parent = img
	local image = Config.Shop.ElementEmblems[elementId]
	if image and image ~= "" then
		img.Image = image
	else
		-- placeholder badge
		img.BackgroundTransparency = 0
		img.BackgroundColor3 = color
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = img
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color:Lerp(Color3.new(0, 0, 0), 0.45))
		grad.Rotation = 90
		grad.Parent = img
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = color:Lerp(Color3.new(0, 0, 0), 0.7)
		stroke.Parent = img
		local glyph = Instance.new("TextLabel")
		glyph.BackgroundTransparency = 1
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Size = UDim2.fromScale(0.62, 0.62)
		glyph.Text = GLYPH[elementId] or string.sub(elementId, 1, 1)
		glyph.TextScaled = true
		glyph.Font = Enum.Font.GothamBlack
		glyph.TextColor3 = Color3.new(1, 1, 1)
		glyph.Parent = img
	end
	holder.Parent = parent
	return img
end

return Emblem
