-- Sinkhole Dash look (Epic batch 14, Sinkhole + Dash). Server: copied from Burrow (same Form). Look: Burrow drawn in
-- Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local Burrow = require(script.Parent.Burrow)

local SinkholeDash = {}
SinkholeDash.OwnSteps = true

SinkholeDash.charge = Burrow.charge
SinkholeDash.burrowDown = Burrow.burrowDown

function SinkholeDash.burrowUp(data)
	Burrow.burrowUp(data)
	local point: Vector3? = data.point
	if typeof(point) == "Vector3" then
		K.big(data, point, data.radius or 6)
	end
end

function SinkholeDash.cast(data)
	Burrow.cast(data)
end

SinkholeDash.hit = K.hit

return SinkholeDash
