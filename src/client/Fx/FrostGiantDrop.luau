-- Falling Iceberg look (Epic batch 6, Frost + Giant Drop = Frost + Orb + Rain; Source "BothHands", pose
-- "GiantDrop"). "Drop a huge iceberg from the sky. It smashes where it lands and leaves a patch of ice that slows."
-- Server: Forms/GiantDrop + option Crater. Look: the Giant Drop's warning and fall in frost colours; the landing is
-- the Giant Drop blast plus a big ice burst, a ring of huge ice crystals jutting out of the ground where the
-- iceberg smashed (they shatter after a moment) and a frozen patch for the Crater's life.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local GiantDrop = require(script.Parent.GiantDrop)
local Kit = require(script.Parent.Kit)

local FrostGiantDrop = {}
FrostGiantDrop.OwnSteps = true

FrostGiantDrop.charge = GiantDrop.charge
FrostGiantDrop.warn = GiantDrop.warn

function FrostGiantDrop.impact(data)
	GiantDrop.impact(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 14
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	FrostEpic.burst(point, up, el, radius / 7, budget)
	-- the smashed iceberg: big crystals leaning out from the middle
	local shards = {}
	local n = if budget.lod > 0.5 then 7 else 4
	local side = if math.abs(up.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local right = up:Cross(side).Unit
	local fwd = right:Cross(up).Unit
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local out = right * math.cos(a) + fwd * math.sin(a)
		local base = point + out * (radius * 0.18) - up * 0.5
		local tilt = (up + out * 0.55).Unit
		local c = Frost.crystal(
			if i % 2 == 0 then "CrystalSpireB" else "CrystalShardC",
			CFrame.lookAt(base, base + out:Cross(up), tilt),
			6 + math.random() * 4,
			1.6
		)
		if c then
			Frost.grow(c)
			table.insert(shards, c)
		end
	end
	local mid = Frost.crystal("CrystalSpireB", CFrame.lookAt(point, point + right, up), 10, 2.4)
	if mid then
		Frost.grow(mid)
		table.insert(shards, mid)
	end
	task.delay(1.4, function()
		Frost.popInOrder(shards, 0.04, el, budget)
	end)
	if spell.Crater then
		FrostEpic.patch(point, el, spell.Crater)
	end
	FrostEpic.flash(data.victims, el)
end

FrostGiantDrop.hit = FrostEpic.hit

return FrostGiantDrop
