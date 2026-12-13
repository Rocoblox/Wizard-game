-- Laser Hook look (Epic batch 13, Laser + Hook). Server: copied from LightTether (same Form). Look: LightTether drawn
-- in Laser colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local LightTether = require(script.Parent.LightTether)

local LaserHook = {}
LaserHook.OwnSteps = true

LaserHook.charge = LightTether.charge
LaserHook.muzzle = LightTether.muzzle
LaserHook.make = LightTether.make
LaserHook.step = LightTether.step
LaserHook.stop = LightTether.stop
LaserHook.late = LightTether.late

function LaserHook.impact(data, el, entry)
	LightTether.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

LaserHook.hit = K.hit

return LaserHook
