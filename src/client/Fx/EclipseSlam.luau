-- Eclipse Slam look (Epic batch 14, Eclipse + Slam). Server: copied from ShadowBurst (same Form). Look: ShadowBurst
-- drawn in Eclipse colours (Common.element), plus the Rare Eclipse (a dark disc with a blazing rim) and gold stars in
-- darkness from Fx/EclipseKit.

local K = require(script.Parent.EclipseKit)
local ShadowBurst = require(script.Parent.ShadowBurst)

local EclipseSlam = {}
EclipseSlam.OwnSteps = true

EclipseSlam.charge = ShadowBurst.charge

function EclipseSlam.impact(data)
	ShadowBurst.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

EclipseSlam.hit = K.hit

return EclipseSlam
