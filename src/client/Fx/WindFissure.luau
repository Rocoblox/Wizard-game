-- Gust Crack look (Epic batch 9, Wind + Fissure). "A crack races along the ground, then gusts of wind burst up all
-- along it." Server: Forms/Fissure. Look: the Fissure in Wind colours; gusts and small whirlwinds along the line.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Fissure = require(script.Parent.Fissure)
local Kit = require(script.Parent.Kit)

local WindFissure = {}
WindFissure.OwnSteps = true

WindFissure.charge = Fissure.charge
WindFissure.crack = Fissure.crack

function WindFissure.burst(data)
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
				WindEpic.spikes(p, n, fwd, 2, 1, el, budget, 1.1)
			end)
		end
		if not lastBurst or (p - lastBurst).Magnitude >= 6 then
			lastBurst = p
			task.delay((i - 1) * 0.01, function()
				WindEpic.burst(p, n, el, 0.6, budget)
			end)
		end
	end
	Common.shake(0.4, 0.3, mid, 45)
	WindEpic.flash(data.victims, el)
end

WindFissure.hit = WindEpic.hit

return WindFissure
