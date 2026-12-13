-- Thunder Harpoon look (Epic batch 11, Lightning + Harpoon). Renamed from the approved EarthHarpoon (same steps, same
-- server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground,
-- jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local LightningEpic = require(script.Parent.LightningEpic)
local Harpoon = require(script.Parent.Harpoon)
local Kit = require(script.Parent.Kit)

local LightningHarpoon = {}
LightningHarpoon.OwnSteps = true

LightningHarpoon.charge = Harpoon.charge
LightningHarpoon.muzzle = Harpoon.muzzle
LightningHarpoon.make = Harpoon.make
LightningHarpoon.step = Harpoon.step
LightningHarpoon.stop = Harpoon.stop
LightningHarpoon.late = Harpoon.late

function LightningHarpoon.impact(data, el, entry)
	Harpoon.impact(data, el, entry)
	if data.outcome == "fizzle" then
		return
	end
	local point: Vector3 = data.point
	LightningEpic.burst(point, data.normal or Vector3.yAxis, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.victim then
		LightningEpic.onBody(data.victim, 0.9, el, 1)
	end
end

LightningHarpoon.hit = LightningEpic.hit

return LightningHarpoon
