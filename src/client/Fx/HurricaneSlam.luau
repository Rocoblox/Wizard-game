-- Hurricane Slam look (Epic batch 13, Hurricane + Slam). Server: copied from WaveSlam (same Form). Look: WaveSlam
-- drawn in Hurricane colours (Common.element), plus the Rare Hurricane burst and sprays of foam from Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local WaveSlam = require(script.Parent.WaveSlam)

local HurricaneSlam = {}
HurricaneSlam.OwnSteps = true

HurricaneSlam.charge = WaveSlam.charge

function HurricaneSlam.impact(data)
	WaveSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

HurricaneSlam.hit = K.hit

return HurricaneSlam
