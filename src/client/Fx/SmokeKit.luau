-- Smoke family kit (Epic batch 13: Smoke = Shadow + Wind + a Form; Config Elements.Smoke: charcoal, pale smoke
-- edge, a faint violet-grey sheen). Each Smoke spell is the Wind Element spell of its move drawn in smoke colours
-- (Common.element), plus heavy rolling smoke (the Rare's rule, Fx/Smoke.luau: real smoke, wind-driven, not Shadow's
-- void, nothing glowing).
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)

local K = {}

function K.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

local function puff(point: Vector3, el, size: number, budget)
	Kit.flipBurst(point, "SmokeRoll", math.floor(12 * size + 0.5), {
		Color = Common.seq(el.Secondary, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 2.5 * size }, { 1, 8 * size } }),
		Speed = NumberRange.new(5 * size, 14 * size),
		SpreadAngle = Vector2.new(180, 50),
		Lifetime = NumberRange.new(1, 1.8),
		Drag = 2.5,
		RotSpeed = NumberRange.new(-20, 20),
		Transparency = Common.nseq({ { 0, 0.2 }, { 0.7, 0.5 }, { 1, 1 } }),
	}, { budget = budget })
end

function K.big(data, point: Vector3, radius: number?)
	local el = Common.element(data.spell)
	local feet, n = K.ground(point)
	local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
	local s = (radius or 8) / 6
	Kit.starFlash(feet + n, el.Secondary, 3.5 * s, 2, { pop = false })
	puff(feet + n * 1.5, el, s, budget)
	Common.sound("CloudCast", feet)
end

function K.small(point: Vector3, el, data)
	puff(point, el, 0.45, Kit.budget.new(point, Kit.isMine(data and data.caster)))
end

function K.hit(point: Vector3, el, data)
	K.small(point, el, data)
end

return K
