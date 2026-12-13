-- Mud Rain look (Epic batch 14, Mud + Rain). Server: copied from Downpour (same Form). Look: Downpour drawn in Mud
-- colours (Common.element), plus mud from Fx/Water's palette-driven pieces from Fx/MudKit.

local K = require(script.Parent.MudKit)
local Common = require(script.Parent.Common)
local Downpour = require(script.Parent.Downpour)

local MudRain = {}
MudRain.OwnSteps = true

MudRain.charge = Downpour.charge

function MudRain.cast(data)
	Downpour.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(spell.Warning or 0.8, function()
		K.big(data, point, (spell.Radius or 9) * 0.8)
	end)
end

MudRain.hit = K.hit

return MudRain
