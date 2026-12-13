-- Water Gate look (Epic batch 8, Water + Laser Gate; Source "Ground", pose "LaserGate"). "Raise a gate of water jets.
-- Anyone walking through is soaked and pushed back." Server: Forms/Wall (Solid=false, Gate; touching soaks). Look:
-- the Laser Gate in Water colours with water spraying up along its foot; each bite is a splash on the body.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserGate = require(script.Parent.LaserGate)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterLaserGate = {}
WaterLaserGate.OwnSteps = true

WaterLaserGate.charge = LaserGate.charge
WaterLaserGate.crash = LaserGate.crash

function WaterLaserGate.up(data)
	LaserGate.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local life: number = data.duration or 1
	local lod = Kit.budget.lod(cf.Position, Kit.isMine(data.caster))
	local foot = Common.part({
		Size = Vector3.new(size.X, 0.4, size.Z + 0.5),
		CFrame = cf * CFrame.new(0, -size.Y / 2 + 0.3, 0),
		Transparency = 1,
	})
	local spray = Common.emitter(foot, {
		Texture = Common.Tex.Specs,
		Shape = Enum.ParticleEmitterShape.Box,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.3,
		EmissionDirection = Enum.NormalId.Top,
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.2 } }),
		Speed = NumberRange.new(size.Y * 1.2, size.Y * 1.6),
		SpreadAngle = Vector2.new(6, 6),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.5, 0.7),
		Rate = 60 * lod + 15,
	})
	Water.wetGround(foot.Position, cf.UpVector, size.X, life + 2, el)
	task.delay(life + 0.3, function()
		spray.Enabled = false
		Common.cleanup(foot, 1)
	end)
end

function WaterLaserGate.zap(data)
	LaserGate.zap(data)
	local el = Common.element(data.spell)
	local v = data.victim
	local root = typeof(v) == "Instance" and v:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(data.caster, v))
	Water.splash(root.Position, 1, el, { Size = Common.nseq({ { 0, 2.2 }, { 1, 3 } }) }, budget)
	Water.drops(root.Position, 6, el, nil, budget)
	Water.overlay(v, el)
end

WaterLaserGate.hit = WaterEpic.hit

return WaterLaserGate
