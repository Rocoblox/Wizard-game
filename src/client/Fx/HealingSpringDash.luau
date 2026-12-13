-- Healing Spring Dash look (Epic batch 14, HealingSpring + Dash). Server: copied from WaveRide (same Form). Look:
-- WaveRide drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local Common = require(script.Parent.Common)
local WaveRide = require(script.Parent.WaveRide)

local HealingSpringDash = {}
HealingSpringDash.OwnSteps = true

HealingSpringDash.charge = WaveRide.charge

function HealingSpringDash.cast(data)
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

HealingSpringDash.hit = K.hit

return HealingSpringDash
