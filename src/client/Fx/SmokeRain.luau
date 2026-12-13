-- Smoke Rain look (Epic batch 13, Smoke + Rain). Server: copied from Downdraft (same Form). Look: Downdraft drawn in
-- Smoke colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local Common = require(script.Parent.Common)
local Downdraft = require(script.Parent.Downdraft)

local SmokeRain = {}
SmokeRain.OwnSteps = true

SmokeRain.charge = Downdraft.charge

function SmokeRain.cast(data)
	Downdraft.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

SmokeRain.hit = K.hit

return SmokeRain
