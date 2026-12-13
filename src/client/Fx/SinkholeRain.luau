-- Sinkhole Rain look (Epic batch 14, Sinkhole + Rain). Server: copied from Rockfall (same Form). Look: Rockfall drawn
-- in Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local Common = require(script.Parent.Common)
local Rockfall = require(script.Parent.Rockfall)

local SinkholeRain = {}
SinkholeRain.OwnSteps = true

SinkholeRain.charge = Rockfall.charge

function SinkholeRain.cast(data)
	Rockfall.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

SinkholeRain.hit = K.hit

return SinkholeRain
