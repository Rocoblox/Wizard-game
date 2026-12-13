-- Ink Slam look (Epic batch 14, Ink + Slam). Server: copied from WaveSlam (same Form). Look: WaveSlam drawn in Ink
-- colours (Common.element), plus ink from Fx/Water's pieces and puffs of darkness from Fx/InkKit.

local K = require(script.Parent.InkKit)
local WaveSlam = require(script.Parent.WaveSlam)

local InkSlam = {}
InkSlam.OwnSteps = true

InkSlam.charge = WaveSlam.charge

function InkSlam.impact(data)
	WaveSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

InkSlam.hit = K.hit

return InkSlam
