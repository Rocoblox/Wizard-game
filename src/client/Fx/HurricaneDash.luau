-- Hurricane Dash look (Epic batch 13, Hurricane + Dash). Server: copied from WaveRide (same Form). Look: WaveRide
-- drawn in Hurricane colours (Common.element), plus the Rare Hurricane burst and sprays of foam from Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local Common = require(script.Parent.Common)
local WaveRide = require(script.Parent.WaveRide)

local HurricaneDash = {}
HurricaneDash.OwnSteps = true

HurricaneDash.charge = WaveRide.charge

function HurricaneDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	WaveRide.cast(data)
	if not (root and start) then
		return
	end
	K.small(start, el, data)
	task.delay((spell.DashTime or 0.2) + 0.05, function()
		if root.Parent then
			K.big(data, root.Position, 5)
		end
	end)
end

HurricaneDash.hit = K.hit

return HurricaneDash
