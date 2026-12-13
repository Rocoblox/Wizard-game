-- Bouncing Boulder look (Epic batch 7, Earth + Bounce Bomb = Earth + Orb + Push; Source "RightHand", pose
-- "BounceBomb"). "Bowl a boulder that bounces along the ground, smashing on every bounce and growing bigger each
-- time." Server: Forms/BounceBomb. Look: the Bounce Bomb in Earth colours; every bounce adds a rock burst that
-- grows with it, and stone spikes on the last.

local BounceBomb = require(script.Parent.BounceBomb)
local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)

local EarthBounceBomb = {}
EarthBounceBomb.OwnSteps = true

EarthBounceBomb.charge = BounceBomb.charge
EarthBounceBomb.throw = BounceBomb.throw

function EarthBounceBomb.bounce(data)
	BounceBomb.bounce(data)
	local el, spell = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	EarthEpic.burst(at, normal, el, r / 6, budget)
	if (data.index or 1) >= (spell.Bounces or 3) then
		EarthEpic.spikes(at, normal, Vector3.zAxis, 4, 1.1, el, budget, 1)
	end
	EarthEpic.flash(data.victims, el)
end

EarthBounceBomb.hit = EarthEpic.hit

return EarthBounceBomb
