-- Thunder Dash look (Epic batch 11, Lightning + Comet). Renamed from the approved EarthComet (same steps, same server
-- Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground, jagged
-- shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)

local LightningComet = {}
LightningComet.OwnSteps = true

LightningComet.charge = Comet.charge

function LightningComet.cast(data)
	Comet.cast(data)
	local el, spell = Common.element(data.spell)
	LightningEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1.3)
end

function LightningComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	LightningEpic.burst(at, n, el, 1.5, budget)
	LightningEpic.spikes(at, n, Vector3.zAxis, 5, 1.2, el, budget, 1.1)
	LightningEpic.flash(data.victims, el)
end

LightningComet.hit = LightningEpic.hit

return LightningComet
