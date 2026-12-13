-- Stone Harpoon look (Epic batch 7, Earth + Harpoon = Earth + Hook + Strike; Source "RightHand"). "Throw a long
-- stone harpoon that drags your target to you." Server: Forms/Bolt Pull. Look: the Harpoon in Earth colours; the
-- body it catches is dragged trailing dust and grit, and a small rock burst where it strikes.

local EarthEpic = require(script.Parent.EarthEpic)
local Harpoon = require(script.Parent.Harpoon)
local Kit = require(script.Parent.Kit)

local EarthHarpoon = {}
EarthHarpoon.OwnSteps = true

EarthHarpoon.charge = Harpoon.charge
EarthHarpoon.muzzle = Harpoon.muzzle
EarthHarpoon.make = Harpoon.make
EarthHarpoon.step = Harpoon.step
EarthHarpoon.stop = Harpoon.stop
EarthHarpoon.late = Harpoon.late

function EarthHarpoon.impact(data, el, entry)
	Harpoon.impact(data, el, entry)
	if data.outcome == "fizzle" then
		return
	end
	local point: Vector3 = data.point
	EarthEpic.burst(point, data.normal or Vector3.yAxis, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.victim then
		EarthEpic.onBody(data.victim, 0.9, el, 1)
	end
end

EarthHarpoon.hit = EarthEpic.hit

return EarthHarpoon
