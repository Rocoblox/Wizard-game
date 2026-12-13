-- Laser Slam look (Epic batch 13, Laser + Slam). Server: copied from RadiantSlam (same Form). Look: RadiantSlam drawn
-- in Laser colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local RadiantSlam = require(script.Parent.RadiantSlam)

local LaserSlam = {}
LaserSlam.OwnSteps = true

LaserSlam.charge = RadiantSlam.charge

function LaserSlam.impact(data)
	RadiantSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

LaserSlam.hit = K.hit

return LaserSlam
