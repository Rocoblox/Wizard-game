-- Bouncing Void Ball look (Epic batch 12, Shadow + BounceBomb). Renamed from the approved WaterBounceBomb (same
-- steps, same server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with
-- torn void rifts and shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps
-- off bodies.

local Common = require(script.Parent.Common)
local BounceBomb = require(script.Parent.BounceBomb)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)

local ShadowBounceBomb = {}
ShadowBounceBomb.OwnSteps = true

ShadowBounceBomb.charge = BounceBomb.charge
ShadowBounceBomb.throw = BounceBomb.throw

function ShadowBounceBomb.bounce(data)
	BounceBomb.bounce(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	ShadowEpic.burst(at, normal, el, r / 6, Kit.budget.new(at, Kit.isMine(data.caster)))
	ShadowEpic.flash(data.victims, el)
end

ShadowBounceBomb.hit = ShadowEpic.hit

return ShadowBounceBomb
