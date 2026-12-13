-- Bubble Dome look (Epic batch 9, Water + Dome; Source "Chest", pose "Dome"). "A big bubble of water forms around
-- you and stops spells for a moment. The ground inside stays soaked." Server: Forms/Dome + Crater (Soaked). Look:
-- the Dome in Water colours inside a wobbling shell of clear water with drops running down it, a puddle under
-- it; it bursts in a splash when it ends.

local Common = require(script.Parent.Common)
local Dome = require(script.Parent.Dome)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterDome = {}
WaterDome.OwnSteps = true

local domes: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

WaterDome.charge = Dome.charge

function WaterDome.up(data)
	Dome.up(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local c = Water.colors(el)
	local radius: number = data.radius or 7
	local time: number = data.time or 2.5
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local shell = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.5,
		CFrame = root.CFrame,
		Color = c.water,
		Material = Enum.Material.Glass,
		Transparency = 0.55,
	})
	local drip = Common.emitter(shell, {
		Texture = Common.Tex.Specs,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.3,
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.2 } }),
		Speed = NumberRange.new(0, 0.5),
		Acceleration = Vector3.new(0, -30, 0),
		Lifetime = NumberRange.new(0.6, 0.9),
		Rate = 40 * lod + 10,
	})
	local feet, n = WaterEpic.ground(root.Position)
	if spell.Crater then
		WaterEpic.patch(feet, el, spell.Crater)
	else
		Water.wetGround(feet, n, radius * 2.4, time + 1, el)
	end
	Water.foamRing(feet, n, 1, radius * 1.1, 0.6, el)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		drip.Enabled = false
		local at = shell.Position
		Common.tween(shell, 0.18, { Transparency = 1, Size = shell.Size * 1.15 })
		Common.cleanup(shell, 0.4)
		local budget = Kit.budget.new(at, Kit.isMine(char))
		Water.splash(at, 4, el, { Size = Common.nseq({ { 0, radius * 0.7 }, { 1, radius } }) }, budget)
		Water.drops(at, 16, el, { Speed = NumberRange.new(12, 24) }, budget)
	end
	domes[key(data)] = stop
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if t > time + 0.2 or not root.Parent then
			stop()
			return false
		end
		local grow = math.clamp(t / 0.18, 0, 1)
		local w = 1 + 0.035 * math.sin(t * 7)
		local d = radius * 2 * grow
		shell.Size = Vector3.new(d * w, d / w, d * w)
		shell.CFrame = CFrame.new(root.Position)
		return true
	end)
end

local function finish(data)
	local stop = domes[key(data)]
	domes[key(data)] = nil
	if stop then
		stop()
	end
end

function WaterDome.stop(data)
	Dome.stop(data)
	finish(data)
end

function WaterDome.down(data)
	Dome.down(data)
	finish(data)
end

WaterDome.hit = WaterEpic.hit

return WaterDome
