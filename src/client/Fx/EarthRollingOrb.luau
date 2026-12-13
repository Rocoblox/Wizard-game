-- Boulder Rush look (Epic batch 6, Earth + Rolling Orb = Dash + Earth + Orb; Source "Chest", pose "RollingOrb").
-- "Roll forward inside a huge boulder, knocking players aside, then crash and throw everyone near into the air."
-- Server: Forms/Dash + EndSlam (Effect Launch). Look: the Rolling Orb in Earth colours inside a rolling granite
-- boulder (the Boulder Roll rock, dust and grit kicked up behind); the crash is the approved Earthquake impact
-- sized to the slam.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Earthquake = require(script.Parent.Earthquake)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local RollingOrb = require(script.Parent.RollingOrb)

local EarthRollingOrb = {}
EarthRollingOrb.OwnSteps = true -- Fx/Dash routes cast here; the crash comes by SpellStep "slam"

local SIZE = 6.4
local GRANITE = Color3.fromRGB(120, 108, 96)

EarthRollingOrb.charge = RollingOrb.charge

function EarthRollingOrb.cast(data)
	RollingOrb.cast(data)
	local _, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local time = (spell.DashTime or 0.55) + 0.05
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local rock = Mesh.clone("Boulder", {
		Size = Vector3.one * SIZE,
		Color = GRANITE,
		Material = Enum.Material.Granite,
		CFrame = root.CFrame,
	}) or Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE,
		CFrame = root.CFrame,
		Color = GRANITE,
		Material = Enum.Material.Slate,
	})
	rock.CastShadow = true
	local foot = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = root.CFrame })
	local fx = {
		Common.emitter(
			foot,
			Earth.dustProps({
				Color = ColorSequence.new(Earth.DUST),
				Size = Common.nseq({ { 0, 1.6 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
				Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(50, 50),
				Drag = 2,
				Acceleration = Vector3.new(0, 1.5, 0),
				Lifetime = NumberRange.new(1, 1.5),
				Rate = 30 * math.max(lod, 0.5),
			})
		),
		Common.emitter(foot, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(Earth.SOIL, GRANITE),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.35 }, { 1, 0.25 } }),
			Speed = NumberRange.new(8, 16),
			SpreadAngle = Vector2.new(30, 30),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, -70, 0),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 40 * lod,
		}),
	}
	local spin = 0
	local last = root.Position
	Kit.every(function(dt, t)
		if t > time or not root.Parent then
			for _, e in ipairs(fx) do
				e.Enabled = false
			end
			Common.tween(rock, 0.2, { Transparency = 1 })
			Earth.debris(root.Position - Vector3.new(0, 2, 0), Vector3.yAxis, 8, {})
			Common.cleanup(rock, 0.4)
			Common.cleanup(foot, 1.6)
			return false
		end
		local move = root.Position - last
		last = root.Position
		spin += math.max(move.Magnitude, dt * 10) / (SIZE / 2)
		local fwd = Vector3.new(move.X, 0, move.Z)
		local axis = if fwd.Magnitude > 0.01 then fwd.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		rock.CFrame = CFrame.new(root.Position + Vector3.new(0, 0.2, 0)) * CFrame.fromAxisAngle(axis, -spin)
		foot.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.6, 0))
		return true
	end)
end

EarthRollingOrb.slam = Earthquake.impact

function EarthRollingOrb.hit(point: Vector3, el, _data)
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return EarthRollingOrb
