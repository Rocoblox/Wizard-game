-- Sandstorm Bolt look (Epic batch 13, Sandstorm + Bolt). Server: copied from AirBlast (same Form). Look: AirBlast
-- drawn in Sandstorm colours (Common.element), plus the Rare Sandstorm gust and clouds of sand from Fx/SandstormKit.

local K = require(script.Parent.SandstormKit)
local AirBlast = require(script.Parent.AirBlast)

local SandstormBolt = {}
SandstormBolt.OwnSteps = true

SandstormBolt.charge = AirBlast.charge
SandstormBolt.muzzle = AirBlast.muzzle
SandstormBolt.make = AirBlast.make
SandstormBolt.step = AirBlast.step
SandstormBolt.stop = AirBlast.stop
SandstormBolt.late = AirBlast.late

function SandstormBolt.impact(data, el, entry)
	AirBlast.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

SandstormBolt.hit = K.hit

return SandstormBolt
