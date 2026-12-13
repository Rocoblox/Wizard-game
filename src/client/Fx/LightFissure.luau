-- Holy Crack look (Epic batch 11, Light + Fissure). Renamed from the approved EarthFissure (same steps, same server
-- Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light,
-- white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone
-- spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Fissure = require(script.Parent.Fissure)
local Kit = require(script.Parent.Kit)

local LightFissure = {}
LightFissure.OwnSteps = true

LightFissure.charge = Fissure.charge
LightFissure.crack = Fissure.crack

function LightFissure.burst(data)
	local el = Common.element(data.spell)
	local points: { Vector3 } = data.points or {}
	local normals: { Vector3 } = data.normals or {}
	if #points == 0 then
		return
	end
	local mid = points[math.ceil(#points / 2)]
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	local fwd = (points[#points] - points[1])
	fwd = if fwd.Magnitude > 0.1 then fwd.Unit else Vector3.zAxis
	local step = if budget.lod >= 0.5 then 2.6 else 4.5
	local last: Vector3? = nil
	local lastBurst: Vector3? = nil
	for i, p in ipairs(points) do
		local n = normals[i] or Vector3.yAxis
		if not last or (p - last).Magnitude >= step then
			last = p
			task.delay((i - 1) * 0.01, function()
				LightEpic.spikes(p, n, fwd, 2, 1, el, budget, 1.1)
			end)
		end
		if not lastBurst or (p - lastBurst).Magnitude >= 6 then
			lastBurst = p
			task.delay((i - 1) * 0.01, function()
				LightEpic.burst(p, n, el, 0.6, budget)
			end)
		end
	end
	Common.shake(0.4, 0.3, mid, 45)
	LightEpic.flash(data.victims, el)
end

LightFissure.hit = LightEpic.hit

return LightFissure
