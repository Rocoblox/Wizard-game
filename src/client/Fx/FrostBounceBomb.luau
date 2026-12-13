-- Bouncing Ice Bomb look (Epic batch 6, Frost + Bounce Bomb = Frost + Orb + Push; Source "RightHand", pose
-- "BounceBomb"). "Bowl a ball of ice that bounces along the ground, bursting on every bounce and growing bigger each
-- time." Server: Forms/BounceBomb. Look: the Bounce Bomb in frost colours; every bounce adds an ice burst that grows
-- with the bounce, and the bodies it hits frost over.

local Common = require(script.Parent.Common)
local BounceBomb = require(script.Parent.BounceBomb)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)

local FrostBounceBomb = {}
FrostBounceBomb.OwnSteps = true

FrostBounceBomb.charge = BounceBomb.charge
FrostBounceBomb.throw = BounceBomb.throw

function FrostBounceBomb.bounce(data)
	BounceBomb.bounce(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	FrostEpic.burst(at, normal, el, r / 6, Kit.budget.new(at, Kit.isMine(data.caster)))
	FrostEpic.flash(data.victims, el)
end

FrostBounceBomb.hit = FrostEpic.hit

return FrostBounceBomb
