-- Light Harpoon look (Epic batch 11, Light + Harpoon). Renamed from the approved EarthHarpoon (same steps, same
-- server Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of
-- light, white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had
-- stone spikes, gold sparkles rising off bodies (Fx/LightEpic).

local LightEpic = require(script.Parent.LightEpic)
local Harpoon = require(script.Parent.Harpoon)
local Kit = require(script.Parent.Kit)

local LightHarpoon = {}
LightHarpoon.OwnSteps = true

LightHarpoon.charge = Harpoon.charge
LightHarpoon.muzzle = Harpoon.muzzle
LightHarpoon.make = Harpoon.make
LightHarpoon.step = Harpoon.step
LightHarpoon.stop = Harpoon.stop
LightHarpoon.late = Harpoon.late

function LightHarpoon.impact(data, el, entry)
	Harpoon.impact(data, el, entry)
	if data.outcome == "fizzle" then
		return
	end
	local point: Vector3 = data.point
	LightEpic.burst(point, data.normal or Vector3.yAxis, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.victim then
		LightEpic.onBody(data.victim, 0.9, el, 1)
	end
end

LightHarpoon.hit = LightEpic.hit

return LightHarpoon
