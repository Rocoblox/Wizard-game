-- Bouncing Thunder Ball look (Epic batch 11, Lightning + BounceBomb). Renamed from the approved EarthBounceBomb (same
-- steps, same server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over
-- the ground, jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit
-- bodies (Fx/LightningEpic).

local BounceBomb = require(script.Parent.BounceBomb)
local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)

local LightningBounceBomb = {}
LightningBounceBomb.OwnSteps = true

LightningBounceBomb.charge = BounceBomb.charge
LightningBounceBomb.throw = BounceBomb.throw

function LightningBounceBomb.bounce(data)
	BounceBomb.bounce(data)
	local el, spell = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	LightningEpic.burst(at, normal, el, r / 6, budget)
	if (data.index or 1) >= (spell.Bounces or 3) then
		LightningEpic.spikes(at, normal, Vector3.zAxis, 4, 1.1, el, budget, 1)
	end
	LightningEpic.flash(data.victims, el)
end

LightningBounceBomb.hit = LightningEpic.hit

return LightningBounceBomb
