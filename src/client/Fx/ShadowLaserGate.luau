-- Shadow Gate look (Epic batch 12, Shadow + LaserGate). Renamed from the approved LightningLaserGate (shared
-- template, same steps, same server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of
-- darkness with torn void rifts and shards, columns of darkness erupting, pools of shadow that keep blinding
-- (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserGate = require(script.Parent.LaserGate)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowLaserGate = {}
ShadowLaserGate.OwnSteps = true

ShadowLaserGate.charge = LaserGate.charge
ShadowLaserGate.crash = LaserGate.crash

function ShadowLaserGate.up(data)
	LaserGate.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local life: number = data.duration or 1
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	for _, x in ipairs({ -size.X / 2, size.X / 2 }) do
		local foot = (cf * CFrame.new(x, -size.Y / 2, 0)).Position
		ShadowEpic.spikes(foot, cf.UpVector, cf.LookVector, 2, 0.9, el, budget, life)
	end
	ShadowEpic.burst((cf * CFrame.new(0, -size.Y / 2, 0)).Position, cf.UpVector, el, 0.6, budget)
end

function ShadowLaserGate.zap(data)
	LaserGate.zap(data)
	ShadowEpic.flash({ data.victim }, Common.element(data.spell))
end

ShadowLaserGate.hit = ShadowEpic.hit

return ShadowLaserGate
