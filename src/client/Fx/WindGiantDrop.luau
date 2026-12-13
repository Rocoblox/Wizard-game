-- Falling Cyclone look (Epic batch 10, Wind + Giant Drop = Wind + Orb + Rain; Source "Sky"). "One huge ball of wind
-- falls from the sky and bursts, blowing everyone away." Server: Forms/GiantDrop. Look: the Giant Drop in Wind
-- colours; the impact is a huge gust, a ring of whirlwinds spinning up round it and a big shake.

local Common = require(script.Parent.Common)
local GiantDrop = require(script.Parent.GiantDrop)
local Kit = require(script.Parent.Kit)
local WindEpic = require(script.Parent.WindEpic)

local WindGiantDrop = {}
WindGiantDrop.OwnSteps = true

WindGiantDrop.charge = GiantDrop.charge
WindGiantDrop.warn = GiantDrop.warn

function WindGiantDrop.impact(data)
	GiantDrop.impact(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 14
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	WindEpic.burst(point, up, el, radius / 6, budget)
	WindEpic.whirl(point, radius * 0.4, radius * 0.9, 1.2, el, budget)
	local n = if budget.lod > 0.5 then 5 else 3
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local at = point + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.6
		task.delay(0.06 + i * 0.03, function()
			WindEpic.spikes(at, up, Vector3.zAxis, 3, 1, el, budget, 0.8)
		end)
	end
	Common.shake(0.5, 0.35, point, 80)
	WindEpic.flash(data.victims)
end

WindGiantDrop.hit = WindEpic.hit

return WindGiantDrop
