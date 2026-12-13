-- Rock Tornado look (Epic batch 7, Earth + Vortex = Earth + Hook + Orb; Source "RightHand", pose "Vortex"). "Throw a
-- whirling ball of rocks that pulls everyone in, then bursts and throws them up." Server: Forms/Vortex. Look: the
-- Vortex in Earth colours with dust and grit whirling inward while it pulls; the end adds a rock burst and stone
-- spikes.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local Vortex = require(script.Parent.Vortex)

local EarthVortex = {}
EarthVortex.OwnSteps = true

local storms: { [string]: { holder: BasePart, fx: { ParticleEmitter } } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

EarthVortex.charge = Vortex.charge
EarthVortex.fire = Vortex.fire

local function calm(data)
	local s = storms[key(data)]
	storms[key(data)] = nil
	if s then
		for _, e in ipairs(s.fx) do
			e.Enabled = false
		end
		Common.cleanup(s.holder, 1.2)
	end
end

function EarthVortex.hold(data)
	Vortex.hold(data)
	local point: Vector3 = data.point
	local radius: number = data.radius or 16
	local time: number = data.time or 2.5
	local lod = Kit.budget.lod(point, Kit.isMine(data.caster))
	local holder = Common.part({ Size = Vector3.one * radius, Transparency = 1, CFrame = CFrame.new(point) })
	local dust = Common.emitter(
		holder,
		Earth.dustProps({
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			Rate = 40 * lod + 10,
			Speed = NumberRange.new(radius * 0.6, radius * 0.9),
			Size = Common.nseq({ { 0, 3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local grit = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(Earth.SOIL, Earth.ROCK),
		LightEmission = 0,
		LightInfluence = 1,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0.3 } }),
		Speed = NumberRange.new(radius * 0.6, radius),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 40 * lod + 8,
	})
	storms[key(data)] = { holder = holder, fx = { dust, grit } }
	task.delay(time + 0.2, function()
		calm(data)
	end)
end

EarthVortex["end"] = function(data)
	Vortex["end"](data)
	calm(data)
	if data.blocked then
		return
	end
	local el = Common.element(data.spell)
	local g = Earth.ground(data.point, 20)
	local feet: Vector3 = if g then g.position else data.point - Vector3.new(0, 3, 0)
	local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
	EarthEpic.burst(feet, Vector3.yAxis, el, 1.3, budget)
	EarthEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 5, 1.2, el, budget, 1.1)
end

EarthVortex.hit = EarthEpic.hit

return EarthVortex
