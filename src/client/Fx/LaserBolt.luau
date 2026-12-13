-- Laser Bolt look (Epic batch 13, Laser + Bolt). Server: copied from LightArrow (same Form). Look: LightArrow drawn
-- in Laser colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local LightArrow = require(script.Parent.LightArrow)

local LaserBolt = {}
LaserBolt.OwnSteps = true

LaserBolt.charge = LightArrow.charge
LaserBolt.muzzle = LightArrow.muzzle
LaserBolt.make = LightArrow.make
LaserBolt.step = LightArrow.step
LaserBolt.stop = LightArrow.stop
LaserBolt.late = LightArrow.late

function LaserBolt.impact(data, el, entry)
	LightArrow.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

LaserBolt.hit = K.hit

return LaserBolt
