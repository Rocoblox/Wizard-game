-- Splash Leap look (Epic batch 8, Water + Leap Slam; Source "Feet", pose "LeapSlam"). "Jump high and crash down in a
-- huge splash that sends a row of water spouts racing ahead." Server: Forms/LeapSlam + option Spikes. Look: the Leap
-- Slam in Water colours with water streaming off the body in the air; the landing adds a big splash; the spikes
-- are water spouts (WaterEpic.row).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterLeapSlam = {}
WaterLeapSlam.OwnSteps = true

WaterLeapSlam.charge = LeapSlam.charge

function WaterLeapSlam.leap(data)
	LeapSlam.leap(data)
	local el = Common.element(data.spell)
	WaterEpic.onBody(data.caster, data.time or 0.8, el, 1.2)
end

function WaterLeapSlam.slam(data)
	LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	WaterEpic.burst(point, data.normal or Vector3.yAxis, el, 1.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	WaterEpic.flash(data.victims, el)
end

WaterLeapSlam.spikes = WaterEpic.row
WaterLeapSlam.hit = WaterEpic.hit

return WaterLeapSlam
