-- Sandstorm Slam look (Epic batch 13, Sandstorm + Slam). Server: copied from CycloneSlam (same Form). Look:
-- CycloneSlam drawn in Sandstorm colours (Common.element), plus the Rare Sandstorm gust and clouds of sand from
-- Fx/SandstormKit.

local K = require(script.Parent.SandstormKit)
local CycloneSlam = require(script.Parent.CycloneSlam)

local SandstormSlam = {}
SandstormSlam.OwnSteps = true

SandstormSlam.charge = CycloneSlam.charge

function SandstormSlam.impact(data)
	CycloneSlam.impact(data)
	K.big(data, data.point, (data.radius or 12) * 0.7)
end

SandstormSlam.hit = K.hit

return SandstormSlam
