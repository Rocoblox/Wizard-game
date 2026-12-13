-- Smoke Slam look (Epic batch 13, Smoke + Slam). Server: copied from CycloneSlam (same Form). Look: CycloneSlam drawn
-- in Smoke colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local CycloneSlam = require(script.Parent.CycloneSlam)

local SmokeSlam = {}
SmokeSlam.OwnSteps = true

SmokeSlam.charge = CycloneSlam.charge

function SmokeSlam.impact(data)
	CycloneSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

SmokeSlam.hit = K.hit

return SmokeSlam
