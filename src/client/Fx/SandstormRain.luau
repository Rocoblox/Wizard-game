-- Sandstorm Rain look (Epic batch 13, Sandstorm + Rain). Server: copied from Downdraft (same Form). Look: Downdraft
-- drawn in Sandstorm colours (Common.element), plus the Rare Sandstorm gust and clouds of sand from Fx/SandstormKit.

local K = require(script.Parent.SandstormKit)
local Common = require(script.Parent.Common)
local Downdraft = require(script.Parent.Downdraft)

local SandstormRain = {}
SandstormRain.OwnSteps = true

SandstormRain.charge = Downdraft.charge

function SandstormRain.cast(data)
	Downdraft.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

SandstormRain.hit = K.hit

return SandstormRain
