-- Thunder Leap look (Epic batch 11, Lightning + LeapSlam). Renamed from the approved WindLeapSlam (same steps, same
-- server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground,
-- jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)
local LightningEpic = require(script.Parent.LightningEpic)

local LightningLeapSlam = {}
LightningLeapSlam.OwnSteps = true

LightningLeapSlam.charge = LeapSlam.charge

function LightningLeapSlam.leap(data)
	LeapSlam.leap(data)
	local el = Common.element(data.spell)
	LightningEpic.onBody(data.caster, data.time or 0.8, el, 1.2)
end

function LightningLeapSlam.slam(data)
	LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	LightningEpic.burst(point, data.normal or Vector3.yAxis, el, 1.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	LightningEpic.flash(data.victims, el)
end

LightningLeapSlam.spikes = LightningEpic.row
LightningLeapSlam.hit = LightningEpic.hit

return LightningLeapSlam
