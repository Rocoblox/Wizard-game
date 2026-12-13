-- Hurricane Rain look (Epic batch 13, Hurricane + Rain). Server: copied from Downpour (same Form). Look: Downpour
-- drawn in Hurricane colours (Common.element), plus the Rare Hurricane burst and sprays of foam from Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local Common = require(script.Parent.Common)
local Downpour = require(script.Parent.Downpour)

local HurricaneRain = {}
HurricaneRain.OwnSteps = true

HurricaneRain.charge = Downpour.charge

function HurricaneRain.cast(data)
	Downpour.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

HurricaneRain.hit = K.hit

return HurricaneRain
