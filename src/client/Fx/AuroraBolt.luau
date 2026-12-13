-- Aurora Bolt look (Epic batch 13, Aurora + Bolt). Server: copied from AirBlast (same Form). Look: AirBlast drawn in
-- Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the caster) from
-- Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local AirBlast = require(script.Parent.AirBlast)

local AuroraBolt = {}
AuroraBolt.OwnSteps = true

AuroraBolt.charge = AirBlast.charge
AuroraBolt.muzzle = AirBlast.muzzle
AuroraBolt.make = AirBlast.make
AuroraBolt.step = AirBlast.step
AuroraBolt.stop = AirBlast.stop
AuroraBolt.late = AirBlast.late

function AuroraBolt.impact(data, el, entry)
	AirBlast.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

AuroraBolt.hit = K.hit

return AuroraBolt
