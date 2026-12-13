-- Aurora Rain look (Epic batch 13, Aurora + Rain). Server: copied from Downdraft (same Form). Look: Downdraft drawn
-- in Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the caster)
-- from Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local Common = require(script.Parent.Common)
local Downdraft = require(script.Parent.Downdraft)

local AuroraRain = {}
AuroraRain.OwnSteps = true

AuroraRain.charge = Downdraft.charge

function AuroraRain.cast(data)
	Downdraft.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

AuroraRain.hit = K.hit

return AuroraRain
