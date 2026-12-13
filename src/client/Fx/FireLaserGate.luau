-- Gate of Fire look (Epic batch 3, Fire + Laser Gate = Beam + Fire + Wall; Source "Ground", pose "LaserGate").
-- "Raise a curtain of fire. Anyone who walks through it is burned and pushed back." Server: Forms/Wall with
-- Solid = false and Gate (Forms/LaserGate). Effect: Burn. Shape word: CURTAIN.
-- The curtain is the approved Fire Wall (Fx/FireWall.luau: fuse on the ground, a curtain of flame blades and
-- rolling fire, sliding forward, crashing down at the end); it isn't solid, so people walk into it. Each bite
-- (SpellStep "zap"): a burst of flame on the body and the fire hit flash.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local FireWall = require(script.Parent.FireWall)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)

local FireLaserGate = {}
FireLaserGate.OwnSteps = true -- Fx/Wall routes up / crash here, Fx/init the zap

FireLaserGate.charge = FireWall.charge
FireLaserGate.up = FireWall.up
FireLaserGate.crash = FireWall.crash

function FireLaserGate.zap(data)
	local el = Common.element(data.spell)
	local v = data.victim
	local root = typeof(v) == "Instance" and v:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	Kit.flipBurst(
		root.Position,
		"FireBurstHD",
		2,
		FR.burst({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 2.5 }, { 1, 1 } }),
			Speed = NumberRange.new(4, 8),
			Lifetime = NumberRange.new(0.25, 0.35),
		})
	)
	FR.overlay(v, el.Primary:Lerp(el.Secondary, 0.25))
	Common.sound("FlameCast", root.Position)
end

FireLaserGate.hit = FireEpic.hit

return FireLaserGate
