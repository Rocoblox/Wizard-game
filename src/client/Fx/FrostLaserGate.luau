-- Frozen Gate look (Epic batch 5, Frost + Laser Gate = Beam + Frost + Wall; Source "Ground", pose "LaserGate").
-- "Raise a curtain of freezing frost. Anyone who walks through it is slowed and pushed back." Server: Forms/Wall
-- (Solid = false, Gate; touching it gives Slow). Look: the Laser Gate's pylons and rows in frost colours; each bite
-- is a puff of frost mist, ice chips and an ice-blue flash on the body.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local LaserGate = require(script.Parent.LaserGate)

local FrostLaserGate = {}
FrostLaserGate.OwnSteps = true

FrostLaserGate.charge = LaserGate.charge
FrostLaserGate.up = LaserGate.up
FrostLaserGate.crash = LaserGate.crash

function FrostLaserGate.zap(data)
	LaserGate.zap(data)
	local el = Common.element(data.spell)
	local v = data.victim
	local root = typeof(v) == "Instance" and v:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(data.caster, v))
	Frost.puff(root.Position, 2, 2, budget)
	local _, att = Common.anchor(CFrame.new(root.Position), 1.2)
	Frost.chips(att, 6, { SpreadAngle = Vector2.new(180, 180) })
	Kit.hitOverlay(v, el.Primary)
end

FrostLaserGate.hit = FrostEpic.hit

return FrostLaserGate
