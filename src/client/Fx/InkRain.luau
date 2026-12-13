-- Ink Rain look (Epic batch 14, Ink + Rain). Server: copied from Downpour (same Form). Look: Downpour drawn in Ink
-- colours (Common.element), plus ink from Fx/Water's pieces and puffs of darkness from Fx/InkKit.

local K = require(script.Parent.InkKit)
local Common = require(script.Parent.Common)
local Downpour = require(script.Parent.Downpour)

local InkRain = {}
InkRain.OwnSteps = true

InkRain.charge = Downpour.charge

function InkRain.cast(data)
	Downpour.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

InkRain.hit = K.hit

return InkRain
