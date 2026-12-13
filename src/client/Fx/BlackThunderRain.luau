-- Black Thunder Rain look (Epic batch 12, Black Thunder + Rain). "Black lightning strikes the spot you aim at after a
-- warning." Server: Forms/Rain (copied from Lightning Strikes). Look: Lightning Strikes in Black Thunder colours (a
-- black thundercloud, black strikes); when the warning ends the Rare's full black strike cracks down in the middle.

local BK = require(script.Parent.BlackThunderKit)
local Common = require(script.Parent.Common)
local LightningStrikes = require(script.Parent.LightningStrikes)

local BlackThunderRain = {}
BlackThunderRain.OwnSteps = true -- Fx/Rain's Own table routes cast here; BodyHit its hits

BlackThunderRain.charge = LightningStrikes.charge

function BlackThunderRain.cast(data)
	LightningStrikes.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		BK.strike(data, point, (spell.Radius or 9) * 0.7)
	end)
end

BlackThunderRain.hit = BK.hit

return BlackThunderRain
