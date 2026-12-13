-- Angel Leap look (Epic batch 11, Light + LeapSlam). Renamed from the approved WindLeapSlam (same steps, same server
-- Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light,
-- white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone
-- spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)
local LightEpic = require(script.Parent.LightEpic)

local LightLeapSlam = {}
LightLeapSlam.OwnSteps = true

LightLeapSlam.charge = LeapSlam.charge

function LightLeapSlam.leap(data)
	LeapSlam.leap(data)
	local el = Common.element(data.spell)
	LightEpic.onBody(data.caster, data.time or 0.8, el, 1.2)
end

function LightLeapSlam.slam(data)
	LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	LightEpic.burst(point, data.normal or Vector3.yAxis, el, 1.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	LightEpic.flash(data.victims, el)
end

LightLeapSlam.spikes = LightEpic.row
LightLeapSlam.hit = LightEpic.hit

return LightLeapSlam
