-- Void Dash look (Epic batch 12, Shadow + Comet). Renamed from the approved WaterComet (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowComet = {}
ShadowComet.OwnSteps = true

ShadowComet.charge = Comet.charge
ShadowComet.trail = ShadowEpic.trail -- (Fx/Dash only draws a module's own trail)

function ShadowComet.cast(data)
	Comet.cast(data)
	local el, spell = Common.element(data.spell)
	ShadowEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1.4)
end

function ShadowComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	ShadowEpic.burst(at, data.normal or Vector3.yAxis, el, 1.5, Kit.budget.new(at, Kit.isMine(data.caster)))
	ShadowEpic.flash(data.victims, el)
end

ShadowComet.hit = ShadowEpic.hit

return ShadowComet
