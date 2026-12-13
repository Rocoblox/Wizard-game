-- Water Harpoon look (Epic batch 8, Water + Harpoon = Water + Hook + Strike; Source "RightHand"). "Throw a long
-- harpoon of water that drags your target to you." Server: Forms/Bolt Pull. Look: the Harpoon in Water colours; a
-- splash where it strikes and the caught body drips water while dragged.

local Harpoon = require(script.Parent.Harpoon)
local Kit = require(script.Parent.Kit)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterHarpoon = {}
WaterHarpoon.OwnSteps = true

WaterHarpoon.charge = Harpoon.charge
WaterHarpoon.muzzle = Harpoon.muzzle
WaterHarpoon.make = Harpoon.make
WaterHarpoon.step = Harpoon.step
WaterHarpoon.stop = Harpoon.stop
WaterHarpoon.late = Harpoon.late

function WaterHarpoon.impact(data, el, entry)
	Harpoon.impact(data, el, entry)
	if data.outcome == "fizzle" then
		return
	end
	local point: Vector3 = data.point
	WaterEpic.burst(point, data.normal or Vector3.yAxis, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.victim then
		WaterEpic.onBody(data.victim, 1, el, 1)
	end
end

WaterHarpoon.hit = WaterEpic.hit

return WaterHarpoon
