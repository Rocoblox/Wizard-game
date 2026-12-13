-- Boulder Leap look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Renamed from the
-- approved WindLeapSlam (same steps, same server Form), drawn with this Element's Epic kit.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)
local EarthEpic = require(script.Parent.EarthEpic)

local EarthLeapSlam = {}
EarthLeapSlam.OwnSteps = true

EarthLeapSlam.charge = LeapSlam.charge

function EarthLeapSlam.leap(data)
	LeapSlam.leap(data)
	local el = Common.element(data.spell)
	EarthEpic.onBody(data.caster, data.time or 0.8, el, 1.2)
end

function EarthLeapSlam.slam(data)
	LeapSlam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	EarthEpic.burst(point, data.normal or Vector3.yAxis, el, 1.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	EarthEpic.flash(data.victims, el)
end

EarthLeapSlam.spikes = EarthEpic.row
EarthLeapSlam.hit = EarthEpic.hit

return EarthLeapSlam
