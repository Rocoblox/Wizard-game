-- The picture of a crafted ability (Config.AbilityIcons), with rounded corners.
-- AbilityIcon.make(parent, spellId, props) puts it in `parent` with the given Size/Position/etc. and returns it,
-- or returns nil when the ability has no picture (the caller then keeps its emoji).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local AbilityIcon = {}

function AbilityIcon.get(spellId: string?): string?
	return spellId and Config.AbilityIcons[spellId] or nil
end

function AbilityIcon.make(parent: Instance, spellId: string?, props: { [string]: any }?): ImageLabel?
	local image = AbilityIcon.get(spellId)
	if not image then
		return nil
	end
	local img = Instance.new("ImageLabel")
	img.Name = "AbilityIcon"
	img.BackgroundTransparency = 1
	img.Image = image
	img.ScaleType = Enum.ScaleType.Fit
	for k, v in pairs(props or {}) do
		(img :: any)[k] = v
	end
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.12, 0)
	c.Parent = img
	img.Parent = parent
	return img
end

return AbilityIcon
