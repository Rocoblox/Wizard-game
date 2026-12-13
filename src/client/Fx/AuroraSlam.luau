-- Aurora Slam look (Epic batch 13, Aurora + Slam). Server: copied from CycloneSlam (same Form). Look: CycloneSlam
-- drawn in Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the
-- caster) from Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local CycloneSlam = require(script.Parent.CycloneSlam)

local AuroraSlam = {}
AuroraSlam.OwnSteps = true

AuroraSlam.charge = CycloneSlam.charge

function AuroraSlam.impact(data)
	CycloneSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

AuroraSlam.hit = K.hit

return AuroraSlam
