-- Giant Snowball look (Epic batch 5, Frost + Rolling Orb = Dash + Frost + Orb; Source "Chest", pose "RollingOrb").
-- "Roll forward inside a giant snowball, knocking players aside and leaving a snowy path that slows." Server:
-- Forms/Dash + Trail (Kind Snow, Effect Slow). Look: the Rolling Orb in frost colours inside a packed-snow ball
-- (white Snow-material ball, snow puffing off it); the path is Blizzard Dash's snow lane.

local BlizzardDash = require(script.Parent.BlizzardDash)
local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local RollingOrb = require(script.Parent.RollingOrb)

local FrostRollingOrb = {}
FrostRollingOrb.OwnSteps = true -- Fx/Dash routes cast / trail here

FrostRollingOrb.charge = RollingOrb.charge
FrostRollingOrb.trail = BlizzardDash.trail

function FrostRollingOrb.cast(data)
	RollingOrb.cast(data)
	local _, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local time = (spell.DashTime or 0.55) + 0.1
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 6.2,
		CFrame = root.CFrame,
		Color = Color3.fromRGB(235, 245, 255),
		Material = Enum.Material.Snow,
		Transparency = 0.35,
	})
	local fx = {
		Common.emitter(
			ball,
			Frost.mist({
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Rate = 40 * lod + 12,
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Lifetime = NumberRange.new(0.4, 0.7),
			})
		),
		Common.emitter(ball, Frost.glitterProps({ Rate = 25 * lod + 6, Speed = NumberRange.new(2, 5) })),
	}
	local spin = 0
	local last = root.Position
	Kit.every(function(dt, t)
		if t > time or not root.Parent then
			for _, e in ipairs(fx) do
				e.Enabled = false
			end
			Common.tween(ball, 0.25, { Transparency = 1, Size = ball.Size * 1.15 })
			Frost.puff(root.Position, 3, 3, nil)
			Common.cleanup(ball, 0.6)
			return false
		end
		local move = root.Position - last
		last = root.Position
		spin += math.max(move.Magnitude, dt * 10) / 3.1
		local fwd = Vector3.new(move.X, 0, move.Z)
		local axis = if fwd.Magnitude > 0.01 then fwd.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		ball.CFrame = CFrame.new(root.Position) * CFrame.fromAxisAngle(axis, -spin)
		return true
	end)
end

FrostRollingOrb.hit = FrostEpic.hit

return FrostRollingOrb
