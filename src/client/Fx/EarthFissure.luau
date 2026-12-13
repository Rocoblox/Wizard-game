-- Earth Crack look (Epic batch 7, Earth + Fissure = Beam + Earth + Push; Source "RightHand", pose "Fissure"). "A
-- crack races along the ground, then stone spikes burst up all along it." Server: Forms/Fissure. Look: the
-- Fissure crack in Earth colours; its own burst: stone spikes punching up along the line one after another (Spike
-- Line's spikes), rock bursts every few studs, a shake.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Fissure = require(script.Parent.Fissure)
local Kit = require(script.Parent.Kit)

local EarthFissure = {}
EarthFissure.OwnSteps = true

EarthFissure.charge = Fissure.charge
EarthFissure.crack = Fissure.crack

function EarthFissure.burst(data)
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
				EarthEpic.spikes(p, n, fwd, 2, 1, el, budget, 1.1)
			end)
		end
		if not lastBurst or (p - lastBurst).Magnitude >= 6 then
			lastBurst = p
			task.delay((i - 1) * 0.01, function()
				EarthEpic.burst(p, n, el, 0.6, budget)
			end)
		end
	end
	Common.shake(0.4, 0.3, mid, 45)
	EarthEpic.flash(data.victims, el)
end

EarthFissure.hit = EarthEpic.hit

return EarthFissure
