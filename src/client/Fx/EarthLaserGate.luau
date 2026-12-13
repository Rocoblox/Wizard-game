-- Stone Gate look (Epic batch 7, Earth + Laser Gate; Source "Ground", pose "LaserGate"). "Raise a gate of glowing
-- beams. Anyone walking through is thrown back into the air." Server: Forms/Wall (Solid=false, Gate; Effect
-- Launch on every bite). Look: the Laser Gate in Earth colours rising out of a line of stone spikes with dust;
-- each bite throws grit off the body.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local LaserGate = require(script.Parent.LaserGate)

local EarthLaserGate = {}
EarthLaserGate.OwnSteps = true

EarthLaserGate.charge = LaserGate.charge
EarthLaserGate.crash = LaserGate.crash

function EarthLaserGate.up(data)
	LaserGate.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local foot = cf * CFrame.new(0, -size.Y / 2, 0)
	for _, x in ipairs({ -size.X / 2, size.X / 2 }) do -- a stone post at each end
		local p = (foot * CFrame.new(x, 0, 0)).Position
		EarthEpic.spikes(p, cf.UpVector, cf.LookVector, 3, 1.2, el, budget, data.duration or 1)
	end
	EarthEpic.burst(foot.Position, cf.UpVector, el, 0.8, budget)
end

function EarthLaserGate.zap(data)
	LaserGate.zap(data)
	local el = Common.element(data.spell)
	local v = data.victim
	local root = typeof(v) == "Instance" and v:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(data.caster, v))
	Earth.debris(
		root.Position,
		Vector3.yAxis,
		2,
		{ budget = budget, size = { 0.3, 0.5 }, up = { 8, 12 }, speed = { 3, 6 }, rest = 0.4 }
	)
	EarthEpic.onBody(v, 0.6, el, 0.8)
	Kit.hitOverlay(v, el.Secondary)
end

EarthLaserGate.hit = EarthEpic.hit

return EarthLaserGate
