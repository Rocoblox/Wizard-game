-- Giant Water Drop look (Epic batch 9, Water + Giant Drop = Water + Orb + Rain; Source "Sky"). "One huge ball of
-- water falls from the sky and bursts in a giant splash, leaving a puddle." Server: Forms/GiantDrop + Crater
-- (Soaked). Look: the Giant Drop in Water colours; the impact is a giant splash, a ring of water spouts thrown up
-- round it and a soaking puddle for the Crater's life.

local Common = require(script.Parent.Common)
local GiantDrop = require(script.Parent.GiantDrop)
local Kit = require(script.Parent.Kit)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterGiantDrop = {}
WaterGiantDrop.OwnSteps = true

WaterGiantDrop.charge = GiantDrop.charge
WaterGiantDrop.warn = GiantDrop.warn

function WaterGiantDrop.impact(data)
	GiantDrop.impact(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 14
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	WaterEpic.burst(point, up, el, radius / 6, budget)
	local n = if budget.lod > 0.5 then 6 else 3
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local at = point + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.55
		task.delay(0.08 + i * 0.03, function()
			WaterEpic.spikes(at, up, Vector3.zAxis, 3, 1.2, el, budget, 0.6)
		end)
	end
	if spell.Crater then
		WaterEpic.patch(point, el, spell.Crater)
	end
	Common.shake(0.5, 0.35, point, 80)
	WaterEpic.flash(data.victims, el)
end

WaterGiantDrop.hit = WaterEpic.hit

return WaterGiantDrop
