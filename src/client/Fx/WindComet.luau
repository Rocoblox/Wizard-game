-- Storm Dash look (Epic batch 9, Wind + Comet). "Fly forward as a rushing gust and burst at the end, blowing everyone
-- away." Server: Forms/Dash Comet. Look: the Comet in Wind colours with wind whirling round the body; the burst adds
-- a big gust and a whirlwind.

local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)

local WindComet = {}
WindComet.OwnSteps = true

WindComet.charge = Comet.charge

function WindComet.cast(data)
	Comet.cast(data)
	local el, spell = Common.element(data.spell)
	WindEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1.3)
end

function WindComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	WindEpic.burst(at, n, el, 1.5, budget)
	WindEpic.spikes(at, n, Vector3.zAxis, 5, 1.2, el, budget, 1.1)
	WindEpic.flash(data.victims, el)
end

WindComet.hit = WindEpic.hit

return WindComet
