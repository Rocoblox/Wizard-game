-- Thunder Crush look (Epic batch 11, Lightning + Crush). Renamed from the approved EarthCrush (same steps, same
-- server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground,
-- jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)

local LightningCrush = {}
LightningCrush.OwnSteps = true

LightningCrush.charge = Crush.charge

function LightningCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			LightningEpic.onBody(v, (data.time or 0.45) + 0.3, el, 0.8)
		end
	end
end

function LightningCrush.slam(data)
	Crush.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightningEpic.burst(point, n, el, 1.5, budget)
	LightningEpic.spikes(point, n, Vector3.zAxis, 6, 1.2, el, budget, 1.1)
	LightningEpic.flash(data.victims, el)
end

LightningCrush.hit = LightningEpic.hit

return LightningCrush
