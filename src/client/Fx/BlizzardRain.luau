-- Blizzard Rain look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied from
-- Hailstorm (same Form). Look: Hailstorm drawn in the mix colours (Common.element), plus the family flourishes from
-- Fx/BlizzardMix.

local K = require(script.Parent.BlizzardMix)
local Common = require(script.Parent.Common)
local Hailstorm = require(script.Parent.Hailstorm)

local BlizzardRain = {}
BlizzardRain.OwnSteps = true

BlizzardRain.charge = Hailstorm.charge

function BlizzardRain.cast(data)
	Hailstorm.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

BlizzardRain.hit = K.hit

return BlizzardRain
