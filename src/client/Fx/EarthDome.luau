-- Stone Dome look (Epic batch 7, Earth + Dome; Source "Chest", pose "Dome"). "Raise a dome of stone around you that
-- stops spells for a moment." Server: Forms/Dome (no Launch: a shield deals no hits). Look: the Dome in Earth
-- colours ringed by stone spikes bursting out of the ground round its foot, grit trickling over the shell, dust at
-- its foot; the spikes sink when it drops.

local Common = require(script.Parent.Common)
local Dome = require(script.Parent.Dome)
local Earth = require(script.Parent.Earth)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)

local EarthDome = {}
EarthDome.OwnSteps = true

local domes: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

EarthDome.charge = Dome.charge
EarthDome.stop = Dome.stop

function EarthDome.up(data)
	Dome.up(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local radius: number = data.radius or 7
	local time: number = data.time or 2.5
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local g = Earth.ground(root.Position, 8)
	local base: Vector3 = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	EarthEpic.burst(base, Vector3.yAxis, el, 1, budget)
	local ring = if budget.lod >= 0.5 then 8 else 5
	for i = 1, ring do
		local a = i / ring * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		EarthEpic.spikes(base + out * radius * 0.95, Vector3.yAxis, out, 1, 1.3, el, budget, time)
	end
	local shell = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2, Transparency = 1 })
	local foot = Common.part({ Size = Vector3.new(radius * 2.2, 0.2, radius * 2.2), Transparency = 1 })
	local fx = {
		Common.emitter(shell, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(Earth.SOIL, Earth.ROCK),
			LightEmission = 0,
			LightInfluence = 1,
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.2 } }),
			Speed = NumberRange.new(0, 0.5),
			Acceleration = Vector3.new(0, -30, 0),
			Lifetime = NumberRange.new(0.5, 0.8),
			Rate = 30 * budget.lod + 8,
		}),
		Common.emitter(
			foot,
			Earth.dustProps({
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 16 * budget.lod + 5,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(0.3, 1.2),
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
			})
		),
	}
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		Common.cleanup(shell, 1.2)
		Common.cleanup(foot, 1.2)
	end
	domes[key(data)] = stop
	Kit.every(function(_dt, t)
		if done or t > time + 1 or not root.Parent then
			stop()
			return false
		end
		shell.CFrame = CFrame.new(root.Position)
		foot.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.7, 0))
		return true
	end)
end

function EarthDome.down(data)
	Dome.down(data)
	local stop = domes[key(data)]
	domes[key(data)] = nil
	if stop then
		stop()
	end
end

EarthDome.hit = EarthEpic.hit

return EarthDome
