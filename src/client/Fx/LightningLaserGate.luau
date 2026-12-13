-- Thunder Gate look (Epic batch 11, Lightning + Laser Gate; shared template). "Raise a gate of crackling lightning.
-- Anyone walking through gets zapped." Server: Forms/Wall (Solid=false, Gate; touching shocks). Look: the Laser Gate
-- in Lightning colours, a bolt onto each post and the ground crackling round them; bites flash the body.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserGate = require(script.Parent.LaserGate)
local LightningEpic = require(script.Parent.LightningEpic)

local LightningLaserGate = {}
LightningLaserGate.OwnSteps = true

LightningLaserGate.charge = LaserGate.charge
LightningLaserGate.crash = LaserGate.crash

function LightningLaserGate.up(data)
	LaserGate.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local life: number = data.duration or 1
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	for _, x in ipairs({ -size.X / 2, size.X / 2 }) do
		local foot = (cf * CFrame.new(x, -size.Y / 2, 0)).Position
		LightningEpic.spikes(foot, cf.UpVector, cf.LookVector, 2, 0.9, el, budget, life)
	end
	LightningEpic.burst((cf * CFrame.new(0, -size.Y / 2, 0)).Position, cf.UpVector, el, 0.6, budget)
end

function LightningLaserGate.zap(data)
	LaserGate.zap(data)
	LightningEpic.flash({ data.victim }, Common.element(data.spell))
end

LightningLaserGate.hit = LightningEpic.hit

return LightningLaserGate
