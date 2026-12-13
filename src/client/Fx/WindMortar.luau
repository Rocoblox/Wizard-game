-- Wind Bomb look (Epic batch 9, Wind + Mortar). "Lob a ball of wind that bursts where it lands, blowing everyone away
-- and leaving a whirlwind." Server: Forms/Lob. Look: the Mortar in Wind colours; the landing adds a gust (ring racing
-- out, crescents, dust, leaves) and a whirlwind standing for a second.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local Mortar = require(script.Parent.Mortar)

local WindMortar = {}
WindMortar.OwnSteps = true

WindMortar.charge = Mortar.charge
WindMortar.lob = Mortar.lob

function WindMortar.land(data)
	Mortar.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	WindEpic.burst(point, normal, el, 1.3, budget)
	WindEpic.spikes(point, normal, Vector3.zAxis, 4, 1, el, budget, 1)
	WindEpic.flash(data.victims, el)
end

WindMortar.hit = WindEpic.hit

return WindMortar
