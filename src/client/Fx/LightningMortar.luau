-- Thunder Bomb look (Epic batch 10, Lightning + Mortar). "Lob a ball of lightning that strikes where it lands."
-- Server: Forms/Lob. Look: the Mortar in Lightning colours; the landing is a lightning strike (spark, forks over the
-- ground, shock ring, scorch) and a bolt from the sky that leaves the ground crackling for a second.

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)
local Mortar = require(script.Parent.Mortar)

local LightningMortar = {}
LightningMortar.OwnSteps = true

LightningMortar.charge = Mortar.charge
LightningMortar.lob = Mortar.lob

function LightningMortar.land(data)
	Mortar.land(data)
	if data.outcome == "blocked" then
		return
	end
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightningEpic.burst(point, normal, el, 1.3, budget)
	LightningEpic.spikes(point, normal, Vector3.zAxis, 4, 1, el, budget, 1)
	LightningEpic.flash(data.victims, el)
end

LightningMortar.hit = LightningEpic.hit

return LightningMortar
