-- Ice Pillar look (Epic batch 6, Frost + Sky Lift = Frost + Hook + Rain; Source "RightHand", pose "SkyLift"). "A
-- pillar of ice bursts up under your target and lifts them into the air. The spot stays frozen and slows." Server:
-- Forms/SkyLift + option Crater. Look: the Sky Lift's warning and haul in frost colours; on the grab a tall ice
-- crystal bursts up under the victim with an ice burst at its foot, the victim frosts over, and the crystal shatters
-- when they drop; the spot keeps a frozen patch for the Crater's life.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local SkyLift = require(script.Parent.SkyLift)

local FrostSkyLift = {}
FrostSkyLift.OwnSteps = true

FrostSkyLift.charge = SkyLift.charge
FrostSkyLift.cast = SkyLift.cast

function FrostSkyLift.grab(data)
	SkyLift.grab(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local top: Vector3 = data.top or (point + Vector3.new(0, 14, 0))
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local feet, n = Frost.groundUnder(point + Vector3.new(0, 2, 0))
	FrostEpic.burst(feet, n, el, 1, budget)
	local height = math.max((top - feet).Magnitude - 2.5, 4)
	local list = {}
	local main = Frost.crystal("CrystalSpireB", CFrame.lookAt(feet, feet + Vector3.xAxis, n), height, 2.2)
	if main then
		Frost.grow(main)
		table.insert(list, main)
	end
	for i = 1, 4 do -- shorter shards round its foot
		local a = i * math.pi / 2 + 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = feet + out * 1.6
		local c = Frost.crystal(
			"CrystalShardC",
			CFrame.lookAt(base, base + out:Cross(n), (n + out * 0.5).Unit),
			3 + i % 2 * 1.5
		)
		if c then
			Frost.grow(c)
			table.insert(list, c)
		end
	end
	for _, v in ipairs(data.victims or {}) do
		FrostEpic.onBody(v, liftT + hold + 0.4, el, 1)
	end
	task.delay(liftT + hold, function()
		Frost.popInOrder(list, 0.03, el, budget)
	end)
	if spell.Crater then
		FrostEpic.patch(feet, el, spell.Crater)
	end
end

FrostSkyLift.hit = FrostEpic.hit

return FrostSkyLift
