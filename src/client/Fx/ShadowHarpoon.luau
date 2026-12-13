-- Shadow Harpoon look (Epic batch 12, Shadow + Harpoon). Renamed from the approved WaterHarpoon (same steps, same
-- server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void
-- rifts and shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Harpoon = require(script.Parent.Harpoon)
local Kit = require(script.Parent.Kit)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowHarpoon = {}
ShadowHarpoon.OwnSteps = true

ShadowHarpoon.charge = Harpoon.charge
ShadowHarpoon.muzzle = Harpoon.muzzle
ShadowHarpoon.make = Harpoon.make
ShadowHarpoon.step = Harpoon.step
ShadowHarpoon.stop = Harpoon.stop
ShadowHarpoon.late = Harpoon.late

function ShadowHarpoon.impact(data, el, entry)
	Harpoon.impact(data, el, entry)
	if data.outcome == "fizzle" then
		return
	end
	local point: Vector3 = data.point
	ShadowEpic.burst(point, data.normal or Vector3.yAxis, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.victim then
		ShadowEpic.onBody(data.victim, 1, el, 1)
	end
end

ShadowHarpoon.hit = ShadowEpic.hit

return ShadowHarpoon
