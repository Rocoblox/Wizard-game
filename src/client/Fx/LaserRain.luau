-- Laser Rain look (Epic batch 13, Laser + Rain). Server: copied from Starfall (same Form). Look: Starfall drawn in
-- Laser colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local Common = require(script.Parent.Common)
local Starfall = require(script.Parent.Starfall)

local LaserRain = {}
LaserRain.OwnSteps = true

LaserRain.charge = Starfall.charge

function LaserRain.cast(data)
	Starfall.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

LaserRain.hit = K.hit

return LaserRain
