-- Smoke Bolt look (Epic batch 13, Smoke + Bolt). Server: copied from AirBlast (same Form). Look: AirBlast drawn in
-- Smoke colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local AirBlast = require(script.Parent.AirBlast)

local SmokeBolt = {}
SmokeBolt.OwnSteps = true

SmokeBolt.charge = AirBlast.charge
SmokeBolt.muzzle = AirBlast.muzzle
SmokeBolt.make = AirBlast.make
SmokeBolt.step = AirBlast.step
SmokeBolt.stop = AirBlast.stop
SmokeBolt.late = AirBlast.late

function SmokeBolt.impact(data, el, entry)
	AirBlast.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

SmokeBolt.hit = K.hit

return SmokeBolt
