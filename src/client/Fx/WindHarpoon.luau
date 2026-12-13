-- Wind Harpoon look (Epic batch 9, Wind + Harpoon). "Throw a long harpoon of wind that drags your target to you."
-- Server: Forms/Bolt Pull. Look: the Harpoon in Wind colours; a gust where it strikes and wind whirling round the
-- caught body.

local WindEpic = require(script.Parent.WindEpic)
local Harpoon = require(script.Parent.Harpoon)
local Kit = require(script.Parent.Kit)

local WindHarpoon = {}
WindHarpoon.OwnSteps = true

WindHarpoon.charge = Harpoon.charge
WindHarpoon.muzzle = Harpoon.muzzle
WindHarpoon.make = Harpoon.make
WindHarpoon.step = Harpoon.step
WindHarpoon.stop = Harpoon.stop
WindHarpoon.late = Harpoon.late

function WindHarpoon.impact(data, el, entry)
	Harpoon.impact(data, el, entry)
	if data.outcome == "fizzle" then
		return
	end
	local point: Vector3 = data.point
	WindEpic.burst(point, data.normal or Vector3.yAxis, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.victim then
		WindEpic.onBody(data.victim, 0.9, el, 1)
	end
end

WindHarpoon.hit = WindEpic.hit

return WindHarpoon
