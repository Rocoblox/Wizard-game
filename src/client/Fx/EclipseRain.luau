-- Eclipse Rain look (Epic batch 14, Eclipse + Rain). Server: copied from Nightfall (same Form). Look: Nightfall drawn
-- in Eclipse colours (Common.element), plus the Rare Eclipse (a dark disc with a blazing rim) and gold stars in
-- darkness from Fx/EclipseKit.

local K = require(script.Parent.EclipseKit)
local Common = require(script.Parent.Common)
local Nightfall = require(script.Parent.Nightfall)

local EclipseRain = {}
EclipseRain.OwnSteps = true

EclipseRain.charge = Nightfall.charge

function EclipseRain.cast(data)
	Nightfall.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

EclipseRain.hit = K.hit

return EclipseRain
