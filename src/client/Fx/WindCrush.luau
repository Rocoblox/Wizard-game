-- Wind Crush look (Epic batch 10, Wind + Crush). "Pull everyone nearby in with a whirlwind, then blast them away."
-- Server: Forms/Crush. Look: the Crush in Wind colours; wind whirls round the pulled bodies; the slam is a big gust
-- and a whirlwind.

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)

local WindCrush = {}
WindCrush.OwnSteps = true

WindCrush.charge = Crush.charge

function WindCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			WindEpic.onBody(v, (data.time or 0.45) + 0.3, el, 0.8)
		end
	end
end

function WindCrush.slam(data)
	Crush.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	WindEpic.burst(point, n, el, 1.5, budget)
	WindEpic.spikes(point, n, Vector3.zAxis, 6, 1.2, el, budget, 1.1)
	WindEpic.flash(data.victims, el)
end

WindCrush.hit = WindEpic.hit

return WindCrush
