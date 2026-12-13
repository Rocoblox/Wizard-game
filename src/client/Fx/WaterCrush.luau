-- Water Crush look (Epic batch 8, Water + Crush). "Pull everyone nearby in, then slam the ground in a big splash that
-- leaves a puddle." Server: Forms/Crush + Crater (Soaked). Look: the Crush in Water colours; pulled bodies drip
-- water; the slam adds a big splash and a puddle.

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)

local WaterCrush = {}
WaterCrush.OwnSteps = true

WaterCrush.charge = Crush.charge

function WaterCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			WaterEpic.onBody(v, (data.time or 0.45) + 0.3, el, 0.8)
		end
	end
end

function WaterCrush.slam(data)
	Crush.slam(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	WaterEpic.burst(point, data.normal or Vector3.yAxis, el, 1.5, Kit.budget.new(point, Kit.isMine(data.caster)))
	if spell.Crater then
		WaterEpic.patch(point, el, spell.Crater)
	end
	WaterEpic.flash(data.victims, el)
end

WaterCrush.hit = WaterEpic.hit

return WaterCrush
