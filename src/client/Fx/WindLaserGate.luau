-- Wind Gate look (Epic batch 10, Wind + Laser Gate; Source "Ground", pose "LaserGate"). "Raise a gate of roaring wind.
-- Anyone walking through is blown back." Server: Forms/Wall (Solid=false, Gate; no touch effect). Look: the Laser
-- Gate in Wind colours with dust and leaves blowing up along its foot and the ground combed by wind; each bite
-- wraps the body in wind crescents.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserGate = require(script.Parent.LaserGate)
local Wind = require(script.Parent.Wind)
local WindEpic = require(script.Parent.WindEpic)

local WindLaserGate = {}
WindLaserGate.OwnSteps = true

WindLaserGate.charge = LaserGate.charge
WindLaserGate.crash = LaserGate.crash

function WindLaserGate.up(data)
	LaserGate.up(data)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local life: number = data.duration or 1
	local lod = Kit.budget.lod(cf.Position, Kit.isMine(data.caster))
	local foot = Common.part({
		Size = Vector3.new(size.X, 0.4, size.Z + 0.5),
		CFrame = cf * CFrame.new(0, -size.Y / 2 + 0.3, 0),
		Transparency = 1,
	})
	local gust = Common.emitter(foot, {
		Texture = Common.Tex.Smoke,
		Shape = Enum.ParticleEmitterShape.Box,
		Color = ColorSequence.new(Wind.dustColor(foot.Position)),
		LightInfluence = 0,
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		EmissionDirection = Enum.NormalId.Top,
		Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
		Speed = NumberRange.new(size.Y * 1.2, size.Y * 1.8),
		SpreadAngle = Vector2.new(6, 6),
		Drag = 2,
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 30 * lod + 8,
	})
	Wind.streaks(foot.Position, cf.LookVector, math.floor(6 * lod + 2), 4, { spread = size.X / 2, life = life })
	Wind.leaves(foot.Position, Vector3.new(0, 20, 0), 3, { spread = 0.9 })
	task.delay(life + 0.3, function()
		gust.Enabled = false
		Common.cleanup(foot, 1)
	end)
end

function WindLaserGate.zap(data)
	LaserGate.zap(data)
	local v = data.victim
	if typeof(v) == "Instance" and v:IsA("Model") then
		local root = v:FindFirstChild("HumanoidRootPart")
		Wind.hitBody(v, nil, root and Kit.budget.new(root.Position, Kit.isMine(data.caster, v)))
	end
end

WindLaserGate.hit = WindEpic.hit

return WindLaserGate
