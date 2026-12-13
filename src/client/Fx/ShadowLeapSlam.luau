-- Void Leap look (Epic batch 12, Shadow + LeapSlam). Renamed from the approved WaterLeapSlam (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowLeapSlam = {}
ShadowLeapSlam.OwnSteps = true

ShadowLeapSlam.charge = LeapSlam.charge

function ShadowLeapSlam.leap(data)
	LeapSlam.leap(data)
	local el = Common.element(data.spell)
	ShadowEpic.onBody(data.caster, data.time or 0.8, el, 1.2)
end

function ShadowLeapSlam.slam(data)
	LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	ShadowEpic.burst(point, data.normal or Vector3.yAxis, el, 1.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	ShadowEpic.flash(data.victims, el)
end

ShadowLeapSlam.spikes = ShadowEpic.row
ShadowLeapSlam.hit = ShadowEpic.hit

return ShadowLeapSlam
