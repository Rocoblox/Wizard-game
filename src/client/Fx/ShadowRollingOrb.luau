-- Rolling Void look (Epic batch 12, Shadow + Rolling Orb; shared template). "Roll forward inside a ball of darkness,
-- knocking players aside and leaving a trail of shadow." Server: Forms/Dash RollingOrb + Trail (Kind Shadow, Blind).
-- Look: the Rolling Orb in Shadow colours with dark wisps streaming off you and dark pools behind.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local RollingOrb = require(script.Parent.RollingOrb)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowRollingOrb = {}
ShadowRollingOrb.OwnSteps = true -- Fx/Dash routes cast / trail here; an end slam comes by SpellStep "slam"

ShadowRollingOrb.charge = RollingOrb.charge
ShadowRollingOrb.trail = ShadowEpic.trail -- (nil when the kit has none: then no trail look)

function ShadowRollingOrb.cast(data)
	RollingOrb.cast(data)
	local el, spell = Common.element(data.spell)
	ShadowEpic.onBody(data.caster, (spell.DashTime or 0.55) + 0.1, el, 1.6)
end

function ShadowRollingOrb.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	ShadowEpic.burst(point, normal, el, (data.radius or 10) / 7, budget)
	ShadowEpic.spikes(point, normal, Vector3.zAxis, 3, 1, el, budget, 0.8)
	ShadowEpic.flash(data.victims, el)
end

ShadowRollingOrb.hit = ShadowEpic.hit

return ShadowRollingOrb
