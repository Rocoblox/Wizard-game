-- Healing Spring Rain look (Epic batch 14, HealingSpring + Rain). Server: copied from Downpour (same Form). Look:
-- Downpour drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local Common = require(script.Parent.Common)
local Downpour = require(script.Parent.Downpour)

local HealingSpringRain = {}
HealingSpringRain.OwnSteps = true

HealingSpringRain.charge = Downpour.charge

function HealingSpringRain.cast(data)
	Downpour.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

HealingSpringRain.hit = K.hit

return HealingSpringRain
