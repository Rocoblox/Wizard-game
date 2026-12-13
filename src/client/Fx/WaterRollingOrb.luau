-- Rolling Bubble look (Epic batch 9, Water + Rolling Orb = Dash + Water + Orb; Source "Feet", pose "RollingOrb").
-- "Roll forward inside a big bubble of water, knocking players aside." Server: Forms/Dash RollingOrb + Trail (Kind
-- Water). Look: the Rolling Orb in Water colours inside a rolling, wobbling ball of clear water throwing drops off,
-- a line of puddles behind (WaterEpic.trail), a splash when it pops.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local RollingOrb = require(script.Parent.RollingOrb)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterRollingOrb = {}
WaterRollingOrb.OwnSteps = true -- Fx/Dash routes cast / trail here

WaterRollingOrb.charge = RollingOrb.charge
WaterRollingOrb.trail = WaterEpic.trail

function WaterRollingOrb.cast(data)
	RollingOrb.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local c = Water.colors(el)
	local time = (spell.DashTime or 0.55) + 0.1
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 6.4,
		CFrame = root.CFrame,
		Color = c.water,
		Material = Enum.Material.Glass,
		Transparency = 0.45,
	})
	local spray = Common.emitter(ball, {
		Texture = Common.Tex.Specs,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.3,
		Size = Common.nseq({ { 0, 0.4 }, { 1, 0.25 } }),
		Speed = NumberRange.new(3, 7),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
		Rate = 50 * lod + 12,
	})
	local spin = 0
	local last = root.Position
	Kit.every(function(dt, t)
		if t > time or not root.Parent then
			spray.Enabled = false
			Common.tween(ball, 0.15, { Transparency = 1, Size = ball.Size * 1.2 })
			Common.cleanup(ball, 0.5)
			local at = root.Position
			local budget = Kit.budget.new(at, Kit.isMine(char))
			Water.splash(at, 3, el, { Size = Common.nseq({ { 0, 4 }, { 1, 6 } }) }, budget)
			Water.drops(at, 14, el, { Speed = NumberRange.new(12, 22) }, budget)
			return false
		end
		local move = root.Position - last
		last = root.Position
		spin += math.max(move.Magnitude, dt * 10) / 3.2
		local fwd = Vector3.new(move.X, 0, move.Z)
		local axis = if fwd.Magnitude > 0.01 then fwd.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		local w = 1 + 0.05 * math.sin(t * 14)
		ball.Size = Vector3.new(6.4 * w, 6.4 / w, 6.4 * w)
		ball.CFrame = CFrame.new(root.Position) * CFrame.fromAxisAngle(axis, -spin)
		return true
	end)
end

WaterRollingOrb.hit = WaterEpic.hit

return WaterRollingOrb
