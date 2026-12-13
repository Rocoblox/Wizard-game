-- Ice Crack look (Epic batch 5, Frost + Fissure = Beam + Frost + Push; Source "Ground", pose "Fissure"). "A crack of
-- frost races along the ground, then bursts into ice and leaves a line of ice that slows." Server: Forms/Fissure +
-- option Crater (a patch every Crater.Radius * 1.8 studs along the line). Look: the Fissure's crack in frost colours,
-- then ice shards jutting up and ice bursts along the line and frozen patches where the Crater ticks.

local Common = require(script.Parent.Common)
local Fissure = require(script.Parent.Fissure)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)

local FrostFissure = {}
FrostFissure.OwnSteps = true

FrostFissure.charge = Fissure.charge
FrostFissure.crack = Fissure.crack

function FrostFissure.burst(data)
	local el, spell = Common.element(data.spell)
	local points: { Vector3 } = data.points or {}
	local normals: { Vector3 } = data.normals or {}
	if #points == 0 then
		return
	end
	local mid = points[math.ceil(#points / 2)]
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	-- (not the base burst: its light slabs read as a white wall in frost colours) ice shards jut up along the line
	local shards = {}
	local step = if budget.lod >= 0.5 then 2.4 else 4
	local lastS: Vector3? = nil
	for i, p in ipairs(points) do
		if not lastS or (p - lastS).Magnitude >= step then
			lastS = p
			local n = normals[i] or Vector3.yAxis
			local tilt =
				CFrame.Angles((math.random() - 0.5) * 0.7, math.random() * math.pi * 2, (math.random() - 0.5) * 0.7)
			local cr = Frost.crystal(
				"CrystalShardC",
				CFrame.lookAt(p, p + Vector3.new(1, 0, 0), n) * tilt,
				2.5 + math.random() * 2,
				1
			)
			if cr then
				table.insert(shards, cr)
				task.delay((i - 1) * 0.008, function()
					Frost.grow(cr)
				end)
			end
		end
	end
	task.delay(1.1, function()
		Frost.popInOrder(shards, 0.02, el, budget)
	end)
	Common.shake(0.4, 0.3, mid, 45)
	local c = spell.Crater
	local gap = if c then c.Radius * 1.8 else 5
	local last: Vector3? = nil
	for i, p in ipairs(points) do
		if not last or (p - last).Magnitude >= gap then
			last = p
			task.delay((i - 1) * 0.01, function()
				FrostEpic.burst(p, normals[i] or Vector3.yAxis, el, 0.6, budget)
				if c then
					FrostEpic.patch(p, el, c)
				end
			end)
		end
	end
	FrostEpic.flash(data.victims, el)
end

FrostFissure.hit = FrostEpic.hit

return FrostFissure
