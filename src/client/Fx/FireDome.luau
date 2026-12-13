-- Fire Dome look (Epic batch 3, Fire + Dome = Fire + Orb + Wall; Source "Chest", pose "Dome"). "Surround yourself
-- with a dome of fire that stops spells and burns anyone who touches it." Server: Forms/Dome + DeflectService, with
-- the option Crater following the caster (anyone inside or touching it keeps getting Burn). Effect: Burn. Shape
-- word: DOME.
-- The frame is the Dome look in fire colours (thin ribs surging up out of the floor, see-through, moving with the
-- caster; spells stopped on it flash); on top: flames licking up all over its surface, a ring of fire round its
-- foot, embers, and the floor inside glowing orange. Down: the flames die away with the frame.

local Common = require(script.Parent.Common)
local Dome = require(script.Parent.Dome)
local FireEpic = require(script.Parent.FireEpic)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)

local FireDome = {}
FireDome.OwnSteps = true

local domes: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireDome.charge = Dome.charge
FireDome.stop = Dome.stop

function FireDome.up(data)
	Dome.up(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local radius: number = data.radius or 7
	local time: number = data.time or 2.5
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local shell = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2, Transparency = 1 })
	local flames = Common.emitter(
		shell,
		Flame.fire({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = 60 * lod + 15,
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 1.8 }, { 0.5, 2.4 }, { 1, 0.4 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.7, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.55),
			LightEmission = 0.5,
		})
	)
	local foot = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		Transparency = 1,
	})
	local ring = Common.emitter(
		foot,
		Flame.fire({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = 40 * lod + 10,
			Speed = NumberRange.new(4, 7),
			EmissionDirection = Enum.NormalId.Right,
			Size = Common.nseq({ { 0, 2.2 }, { 1, 0.4 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
			LightEmission = 0.5,
		})
	)
	local embers = Common.emitter(shell, FR.embers(el, { Rate = 12 * lod, Speed = NumberRange.new(2, 5) }))
	local light = Kit.floorLight(root.Position - Vector3.new(0, 3, 0), el.Light, radius * 1.5, 1.8, time + 0.3)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		flames.Enabled = false
		ring.Enabled = false
		embers.Enabled = false
		Common.cleanup(shell, 1)
		Common.cleanup(foot, 1)
	end
	domes[key(data)] = stop
	Common.sound("FlameCast", root.Position)
	Kit.every(function(_dt, t)
		if done or t > time + 1 or not root.Parent then
			stop()
			return false
		end
		local at = root.Position
		shell.CFrame = CFrame.new(at)
		local feet = FR.ground(at, 8)
		foot.CFrame = CFrame.new(feet + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		local holder = light and light.Parent
		if holder and holder:IsA("BasePart") then
			holder.CFrame = CFrame.new(feet + Vector3.new(0, 1, 0))
		end
		return true
	end)
end

function FireDome.down(data)
	Dome.down(data)
	local stop = domes[key(data)]
	domes[key(data)] = nil
	if stop then
		stop()
	end
end

FireDome.hit = FireEpic.hit

return FireDome
