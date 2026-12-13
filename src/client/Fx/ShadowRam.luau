-- Shadow Charge look (Epic batch 12, Shadow + Ram). Renamed from the approved WaterRam (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)
local Ram = require(script.Parent.Ram)

local ShadowRam = {}
ShadowRam.OwnSteps = true -- Fx/Dash routes cast here; the slam and the spikes come by SpellStep

ShadowRam.charge = Ram.charge

function ShadowRam.cast(data)
	Ram.cast(data)
	local el, spell = Common.element(data.spell)
	ShadowEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1)
end

function ShadowRam.slam(data)
	Ram.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	ShadowEpic.burst(point, normal, el, (data.radius or 10) / 7, Kit.budget.new(point, Kit.isMine(data.caster)))
	ShadowEpic.flash(data.victims, el)
end

ShadowRam.spikes = ShadowEpic.row
ShadowRam.hit = ShadowEpic.hit

return ShadowRam
