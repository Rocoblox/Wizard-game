-- Falling Thunderball look (Epic batch 11, Lightning + Giant Drop; shared template). "One huge ball of lightning
-- falls from the sky and explodes in a storm of strikes." Server: Forms/GiantDrop. Look: the Giant Drop in Lightning
-- colours; a huge strike and a ring of bolts from the sky round it.

local Common = require(script.Parent.Common)
local GiantDrop = require(script.Parent.GiantDrop)
local Kit = require(script.Parent.Kit)
local LightningEpic = require(script.Parent.LightningEpic)

local LightningGiantDrop = {}
LightningGiantDrop.OwnSteps = true

LightningGiantDrop.charge = GiantDrop.charge
LightningGiantDrop.warn = GiantDrop.warn

function LightningGiantDrop.impact(data)
	GiantDrop.impact(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 14
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightningEpic.burst(point, up, el, radius / 6, budget)
	local n = if budget.lod > 0.5 then 6 else 3
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local at = point + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.6
		task.delay(0.06 + i * 0.04, function()
			LightningEpic.spikes(at, up, Vector3.zAxis, 3, 1, el, budget, 0.7)
		end)
	end
	Common.shake(0.5, 0.35, point, 80)
	LightningEpic.flash(data.victims, el)
end

LightningGiantDrop.hit = LightningEpic.hit

return LightningGiantDrop
