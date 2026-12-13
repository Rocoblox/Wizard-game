-- Geyser Crack look (Epic batch 8, Water + Fissure = Beam + Water + Push; Source "RightHand", pose "Fissure"). "A
-- crack races along the ground, then water geysers burst up all along it and leave puddles." Server: Forms/Fissure +
-- option Crater (a puddle every Crater.Radius*1.8 studs). Look: the Fissure crack in Water colours; its own burst:
-- tall water spouts one after another along the line, splashes and puddles.

local Common = require(script.Parent.Common)
local Fissure = require(script.Parent.Fissure)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterFissure = {}
WaterFissure.OwnSteps = true

WaterFissure.charge = Fissure.charge
WaterFissure.crack = Fissure.crack

function WaterFissure.burst(data)
	local el, spell = Common.element(data.spell)
	local points: { Vector3 } = data.points or {}
	local normals: { Vector3 } = data.normals or {}
	if #points == 0 then
		return
	end
	local mid = points[math.ceil(#points / 2)]
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	local step = if budget.lod >= 0.5 then 3.5 else 6
	local last: Vector3? = nil
	for i, p in ipairs(points) do
		local n = normals[i] or Vector3.yAxis
		if not last or (p - last).Magnitude >= step then
			last = p
			task.delay((i - 1) * 0.01, function()
				Water.crown(p, n, 3.2, el, { tall = 2.4, rise = 1.7 })
				Water.splash(p + n * 3, 1, el, { Size = Common.nseq({ { 0, 4 }, { 1, 5 } }) }, budget)
				Water.drops(p + n * 4, 6, el, { Speed = NumberRange.new(14, 24) }, budget)
			end)
		end
	end
	local c = spell.Crater
	local gap = if c then c.Radius * 1.8 else 6
	local lastP: Vector3? = nil
	for i, p in ipairs(points) do
		if not lastP or (p - lastP).Magnitude >= gap then
			lastP = p
			task.delay((i - 1) * 0.01, function()
				WaterEpic.burst(p, normals[i] or Vector3.yAxis, el, 0.6, budget)
				if c then
					WaterEpic.patch(p, el, c)
				end
			end)
		end
	end
	Common.shake(0.3, 0.3, mid, 45)
	WaterEpic.flash(data.victims, el)
end

WaterFissure.hit = WaterEpic.hit

return WaterFissure
