-- Flame Geyser look (Epic batch 4, Fire + Sky Lift = Fire + Hook + Rain; Source "RightHand", pose "SkyLift"). "A
-- geyser of fire bursts from the ground under your target and throws them into the air. The spot keeps burning."
-- Server: Forms/SkyLift (the spot is marked for Warning s, then everyone within Radius is hauled straight up, held,
-- and dropped) + option Crater (the spot keeps burning). Its own look, not the claw: the fire comes from BELOW.
-- Warning ("cast"): the ground at the spot glows and cracks like magma, smoke and embers seep up, small flames lick
--   up round its edge, faster toward the end.
-- Grab ("grab"): the geyser erupts: a fire burst on the ground, a tall roaring column of flame up to where the
--   bodies are held, embers raining off it; the caught bodies burn while they hang; the column dies down as they
--   drop, and the ground stays burning (Crater).

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local FireRam = require(script.Parent.FireRam)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local SkyLift = require(script.Parent.SkyLift)

local FireSkyLift = {}
FireSkyLift.OwnSteps = true

local function hot(el)
	return Common.seq(el.Core, el.Secondary, el.Primary)
end

FireSkyLift.charge = SkyLift.charge

function FireSkyLift.cast(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local warning: number = data.warning or 0.7
	local radius: number = data.radius or 5
	local lod = Kit.budget.lod(point, Kit.isMine(data.caster))
	local feet, n = FR.ground(point + Vector3.new(0, 1, 0), 8)
	Kit.groundMark("magma", feet, n, radius * 2.2, { el = el, coolTime = warning + 1 })
	local ring = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		CFrame = CFrame.new(feet + n * 0.3) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
	})
	local lick = Common.emitter(
		ring,
		Flame.fire({
			Color = hot(el),
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = 12 * lod + 4,
			EmissionDirection = Enum.NormalId.Right,
			Speed = NumberRange.new(2, 4),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
			LightEmission = 0.5,
		})
	)
	local smoke = Common.emitter(ring, FR.smoke(el.Dark, { Rate = 4 * lod + 2 }))
	local embers = Common.emitter(ring, FR.embers(el, { Rate = 10 * lod, Speed = NumberRange.new(2, 6) }))
	Kit.every(function(_dt, t)
		if t > warning then
			lick.Enabled = false
			smoke.Enabled = false
			embers.Enabled = false
			Common.cleanup(ring, 1)
			return false
		end
		lick.Rate = (12 * lod + 4) * (1 + t / warning * 3)
		return true
	end)
	Common.sound("FlameCast", feet)
end

function FireSkyLift.grab(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local top: Vector3 = data.top or (point + Vector3.new(0, 14, 0))
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local lod = Kit.budget.lod(point, Kit.isMine(data.caster))
	local feet, n = FR.ground(point + Vector3.new(0, 1, 0), 8)
	local h = (top - feet).Magnitude + 4
	FireRam.slam({
		caster = data.caster,
		spell = data.spell,
		seq = data.seq,
		point = feet,
		normal = n,
		radius = 6,
		victims = data.victims,
	})
	local base =
		Common.part({ Size = Vector3.new(2.4, 0.4, 2.4), CFrame = CFrame.new(feet + n * 0.3), Transparency = 1 })
	local column = Common.emitter(
		base,
		Flame.fire({
			Color = hot(el),
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 70 * lod + 20,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(h / 0.5, h / 0.4),
			Drag = 1,
			Size = Common.nseq({ { 0, 2.2 }, { 0.5, 2.8 }, { 1, 1.4 } }),
			Lifetime = NumberRange.new(0.45, 0.55),
			LightEmission = 0.6,
		})
	)
	local embers = Common.emitter(base, FR.embers(el, { Rate = 25 * lod, Speed = NumberRange.new(h, h * 1.6) }))
	Kit.floorLight(feet + Vector3.new(0, 2, 0), el.Light, 20, 3, liftT + hold + 0.5)
	for _, v in ipairs(data.victims or {}) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			FireEpic.onBody(v, liftT + hold + 0.3, el, 1.2)
		end
	end
	task.delay(liftT + hold, function()
		column.Enabled = false
		embers.Enabled = false
		Common.cleanup(base, 1)
	end)
	if spell and spell.Crater then
		FireEpic.patch(feet, el, spell.Crater)
	end
end

FireSkyLift.hit = FireEpic.hit

return FireSkyLift
