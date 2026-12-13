-- Bouncing Sun look (Epic batch 11, Light + BounceBomb). Renamed from the approved EarthBounceBomb (same steps, same
-- server Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of
-- light, white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had
-- stone spikes, gold sparkles rising off bodies (Fx/LightEpic).

local BounceBomb = require(script.Parent.BounceBomb)
local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)

local LightBounceBomb = {}
LightBounceBomb.OwnSteps = true

LightBounceBomb.charge = BounceBomb.charge
LightBounceBomb.throw = BounceBomb.throw

function LightBounceBomb.bounce(data)
	BounceBomb.bounce(data)
	local el, spell = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	LightEpic.burst(at, normal, el, r / 6, budget)
	if (data.index or 1) >= (spell.Bounces or 3) then
		LightEpic.spikes(at, normal, Vector3.zAxis, 4, 1.1, el, budget, 1)
	end
	LightEpic.flash(data.victims, el)
end

LightBounceBomb.hit = LightEpic.hit

return LightBounceBomb
