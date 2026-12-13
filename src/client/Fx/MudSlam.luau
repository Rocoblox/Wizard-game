-- Mud Slam look (Epic batch 14, Mud + Slam). Server: copied from WaveSlam (same Form). Look: WaveSlam drawn in Mud
-- colours (Common.element), plus mud from Fx/Water's palette-driven pieces from Fx/MudKit.

local K = require(script.Parent.MudKit)
local WaveSlam = require(script.Parent.WaveSlam)

local MudSlam = {}
MudSlam.OwnSteps = true

MudSlam.charge = WaveSlam.charge

function MudSlam.impact(data)
	WaveSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

MudSlam.hit = K.hit

return MudSlam
