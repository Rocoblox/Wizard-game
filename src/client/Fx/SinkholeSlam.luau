-- Sinkhole Slam look (Epic batch 14, Sinkhole + Slam). Server: copied from Earthquake (same Form). Look: Earthquake
-- drawn in Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from
-- Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local Earthquake = require(script.Parent.Earthquake)

local SinkholeSlam = {}
SinkholeSlam.OwnSteps = true

SinkholeSlam.charge = Earthquake.charge

function SinkholeSlam.impact(data)
	Earthquake.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

SinkholeSlam.hit = K.hit

return SinkholeSlam
