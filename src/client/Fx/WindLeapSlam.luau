-- Tornado Leap look (Epic batch 10, Wind + Leap Slam). "Jump high and crash down in a blast of wind that sends a row
-- of gusts racing ahead." Server: Forms/LeapSlam + Spikes. Look: the Leap Slam in Wind colours with wind whirling
-- round the body in the air; the landing is a big gust; the spikes are a row of gusts.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)
local WindEpic = require(script.Parent.WindEpic)

local WindLeapSlam = {}
WindLeapSlam.OwnSteps = true

WindLeapSlam.charge = LeapSlam.charge

function WindLeapSlam.leap(data)
	LeapSlam.leap(data)
	local el = Common.element(data.spell)
	WindEpic.onBody(data.caster, data.time or 0.8, el, 1.2)
end

function WindLeapSlam.slam(data)
	LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	WindEpic.burst(point, data.normal or Vector3.yAxis, el, 1.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	WindEpic.flash(data.victims, el)
end

WindLeapSlam.spikes = WindEpic.row
WindLeapSlam.hit = WindEpic.hit

return WindLeapSlam
