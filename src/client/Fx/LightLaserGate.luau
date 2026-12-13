-- Light Gate look (Epic batch 11, Light + Laser Gate; shared template). "Raise a gate of holy light. Anyone walking
-- through is blasted back." Server: Forms/Wall (Solid=false, Gate). Look: the Laser Gate in Light colours with a
-- pillar of light on each post and a burst at its foot.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserGate = require(script.Parent.LaserGate)
local LightEpic = require(script.Parent.LightEpic)

local LightLaserGate = {}
LightLaserGate.OwnSteps = true

LightLaserGate.charge = LaserGate.charge
LightLaserGate.crash = LaserGate.crash

function LightLaserGate.up(data)
	LaserGate.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local life: number = data.duration or 1
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	for _, x in ipairs({ -size.X / 2, size.X / 2 }) do
		local foot = (cf * CFrame.new(x, -size.Y / 2, 0)).Position
		LightEpic.spikes(foot, cf.UpVector, cf.LookVector, 2, 0.9, el, budget, life)
	end
	LightEpic.burst((cf * CFrame.new(0, -size.Y / 2, 0)).Position, cf.UpVector, el, 0.6, budget)
end

function LightLaserGate.zap(data)
	LaserGate.zap(data)
	LightEpic.flash({ data.victim }, Common.element(data.spell))
end

LightLaserGate.hit = LightEpic.hit

return LightLaserGate
