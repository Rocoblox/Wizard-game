-- Lava Rain look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied from
-- MeteorShower (same Form). Look: MeteorShower drawn in the mix colours (Common.element), plus the family flourishes
-- from Fx/LavaMix.

local K = require(script.Parent.LavaMix)
local Common = require(script.Parent.Common)
local MeteorShower = require(script.Parent.MeteorShower)

local LavaRain = {}
LavaRain.OwnSteps = true

LavaRain.charge = MeteorShower.charge

function LavaRain.cast(data)
	MeteorShower.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

LavaRain.hit = K.hit

return LavaRain
