-- Sinkhole Bolt look (Epic batch 14, Sinkhole + Bolt). Server: copied from StoneBullet (same Form). Look: StoneBullet
-- drawn in Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from
-- Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local StoneBullet = require(script.Parent.StoneBullet)

local SinkholeBolt = {}
SinkholeBolt.OwnSteps = true

SinkholeBolt.charge = StoneBullet.charge
SinkholeBolt.muzzle = StoneBullet.muzzle
SinkholeBolt.make = StoneBullet.make
SinkholeBolt.step = StoneBullet.step
SinkholeBolt.stop = StoneBullet.stop
SinkholeBolt.late = StoneBullet.late

function SinkholeBolt.impact(data, el, entry)
	StoneBullet.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

SinkholeBolt.hit = K.hit

return SinkholeBolt
