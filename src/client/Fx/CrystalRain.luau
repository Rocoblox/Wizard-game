-- Crystal Rain look (Epic batch 14, Crystal + Rain). Server: copied from Rockfall (same Form). Look: Rockfall drawn
-- in Crystal colours (Common.element), plus the Rare Crystal's crystal cluster and glinting sparkles from
-- Fx/CrystalKit.

local K = require(script.Parent.CrystalKit)
local Common = require(script.Parent.Common)
local Rockfall = require(script.Parent.Rockfall)

local CrystalRain = {}
CrystalRain.OwnSteps = true

CrystalRain.charge = Rockfall.charge

function CrystalRain.cast(data)
	Rockfall.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

CrystalRain.hit = K.hit

return CrystalRain
