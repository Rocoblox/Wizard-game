-- Geyser Lift look (Epic batch 9, Water + Sky Lift = Water + Hook + Rain; Source "RightHand", pose "SkyLift"). "A
-- geyser bursts up under your target and throws them high into the air." Server: Forms/SkyLift + Crater (Soaked).
-- Look: the Sky Lift in Water colours; on the grab a splash, then a column of clear water shoots up under the
-- victim to where they are held, spraying from its top, and falls back as rain and a soaking puddle.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local SkyLift = require(script.Parent.SkyLift)
local Water = require(script.Parent.Water)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterSkyLift = {}
WaterSkyLift.OwnSteps = true

WaterSkyLift.charge = SkyLift.charge
WaterSkyLift.cast = SkyLift.cast

function WaterSkyLift.grab(data)
	SkyLift.grab(data)
	local el, spell = Common.element(data.spell)
	local c = Water.colors(el)
	local point: Vector3 = data.point
	local top: Vector3 = data.top or (point + Vector3.new(0, 14, 0))
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local feet, n = WaterEpic.ground(point + Vector3.new(0, 2, 0))
	WaterEpic.burst(feet, n, el, 1.1, budget)
	local height = math.max(top.Y - 3 - feet.Y, 4)
	local col = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 3.2, 3.2),
		CFrame = CFrame.new(feet) * CFrame.Angles(0, 0, math.pi / 2),
		Color = c.water,
		Material = Enum.Material.Glass,
		Transparency = 0.35,
	})
	local core = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 1.4, 1.4),
		CFrame = col.CFrame,
		Color = c.foam,
		Material = Enum.Material.Neon,
		Transparency = 0.6,
	})
	local spray = Common.emitter(core, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.3,
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0.25 } }),
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 60 * budget.lod + 15,
	})
	local function place(h: number)
		local cf = CFrame.new(feet + n * (h / 2)) * CFrame.Angles(0, 0, math.pi / 2)
		col.Size = Vector3.new(h, col.Size.Y, col.Size.Z)
		col.CFrame = cf
		core.Size = Vector3.new(h, core.Size.Y, core.Size.Z)
		core.CFrame = cf
	end
	Kit.every(function(_dt, t)
		if t < liftT then
			place(math.max(height * (1 - (1 - t / liftT) ^ 3), 0.5))
			return true
		end
		if t < liftT + hold then
			place(height)
			return true
		end
		spray.Enabled = false
		Common.tween(col, 0.3, { Transparency = 1 })
		Common.tween(core, 0.3, { Transparency = 1 })
		Common.cleanup(col, 0.4)
		Common.cleanup(core, 1)
		Water.drops(
			feet + n * height,
			20,
			el,
			{ Speed = NumberRange.new(4, 10), SpreadAngle = Vector2.new(180, 180) },
			budget
		)
		return false
	end)
	if spell.Crater then
		WaterEpic.patch(feet, el, spell.Crater)
	end
	for _, v in ipairs(data.victims or {}) do
		WaterEpic.onBody(v, liftT + hold + 0.3, el, 1)
	end
end

WaterSkyLift.hit = WaterEpic.hit

return WaterSkyLift
