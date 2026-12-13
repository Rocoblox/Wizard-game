-- Healing Spring Slam look (Epic batch 14, HealingSpring + Slam). Server: copied from WaveSlam (same Form). Look:
-- WaveSlam drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local WaveSlam = require(script.Parent.WaveSlam)

local HealingSpringSlam = {}
HealingSpringSlam.OwnSteps = true

HealingSpringSlam.charge = WaveSlam.charge

function HealingSpringSlam.impact(data)
	WaveSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

HealingSpringSlam.hit = K.hit

return HealingSpringSlam
