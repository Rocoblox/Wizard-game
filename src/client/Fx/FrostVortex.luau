-- Freezing Whirlwind look (Epic batch 6, Frost + Vortex = Frost + Hook + Orb; Source "RightHand", pose "Vortex").
-- "Throw a whirling ball of snow that pulls everyone in, then leaves a patch of ice that slows." Server:
-- Forms/Vortex + option Crater (where it ends). Look: the Vortex in frost colours with a blizzard of snow and
-- glints whirling round it while it pulls; the end adds an ice burst and the frozen patch.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local Vortex = require(script.Parent.Vortex)

local FrostVortex = {}
FrostVortex.OwnSteps = true

local storms: { [string]: { holder: BasePart, fx: { ParticleEmitter } } } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostVortex.charge = Vortex.charge
FrostVortex.fire = Vortex.fire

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

function FrostVortex.hold(data)
	Vortex.hold(data)
	local point: Vector3 = data.point
	local radius: number = data.radius or 16
	local time: number = data.time or 2.5
	local lod = Kit.budget.lod(point, Kit.isMine(data.caster))
	local holder = Common.part({ Size = Vector3.one * radius, Transparency = 1, CFrame = CFrame.new(point) })
	local snow = Common.emitter(
		holder,
		Frost.mist({
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			Rate = 45 * lod + 10,
			Speed = NumberRange.new(radius * 0.6, radius * 0.9),
			Size = Common.nseq({ { 0, 3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local glint = Common.emitter(
		holder,
		Frost.glitterProps({
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			Rate = 40 * lod + 8,
			Speed = NumberRange.new(radius * 0.6, radius),
		})
	)
	storms[key(data)] = { holder = holder, fx = { snow, glint } }
	task.delay(time + 0.2, function()
		calm(data)
	end)
end

FrostVortex["end"] = function(data)
	Vortex["end"](data)
	calm(data)
	if data.blocked then
		return
	end
	local el, spell = Common.element(data.spell)
	local feet, n = Frost.groundUnder(data.point, nil, 20)
	FrostEpic.burst(feet, n, el, 1.2, Kit.budget.new(feet, Kit.isMine(data.caster)))
	if spell.Crater then
		FrostEpic.patch(feet, el, spell.Crater)
	end
end

FrostVortex.hit = FrostEpic.hit

return FrostVortex
