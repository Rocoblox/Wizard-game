-- Rolling Sun look (Epic batch 12, Light + Rolling Orb; shared template). "Roll forward inside a ball of light,
-- knocking players aside." Server: Forms/Dash RollingOrb + EndSlam. Look: the Rolling Orb in Light colours with gold
-- sparkles streaming off you; the end slam is a burst of holy light and a pillar of light.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local RollingOrb = require(script.Parent.RollingOrb)
local LightEpic = require(script.Parent.LightEpic)

local LightRollingOrb = {}
LightRollingOrb.OwnSteps = true -- Fx/Dash routes cast / trail here; an end slam comes by SpellStep "slam"

LightRollingOrb.charge = RollingOrb.charge
LightRollingOrb.trail = LightEpic.trail -- (nil when the kit has none: then no trail look)

function LightRollingOrb.cast(data)
	RollingOrb.cast(data)
	local el, spell = Common.element(data.spell)
	LightEpic.onBody(data.caster, (spell.DashTime or 0.55) + 0.1, el, 1.6)
end

function LightRollingOrb.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightEpic.burst(point, normal, el, (data.radius or 10) / 7, budget)
	LightEpic.spikes(point, normal, Vector3.zAxis, 3, 1, el, budget, 0.8)
	LightEpic.flash(data.victims, el)
end

LightRollingOrb.hit = LightEpic.hit

return LightRollingOrb
