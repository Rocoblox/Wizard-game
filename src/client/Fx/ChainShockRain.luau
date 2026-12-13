-- Chain Shock Rain look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied
-- from LightningStrikes (same Form). Look: LightningStrikes drawn in the mix colours (Common.element), plus the
-- family flourishes from Fx/ChainShockMix.

local K = require(script.Parent.ChainShockMix)
local Common = require(script.Parent.Common)
local LightningStrikes = require(script.Parent.LightningStrikes)

local ChainShockRain = {}
ChainShockRain.OwnSteps = true

ChainShockRain.charge = LightningStrikes.charge

function ChainShockRain.cast(data)
	LightningStrikes.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

ChainShockRain.hit = K.hit

return ChainShockRain
