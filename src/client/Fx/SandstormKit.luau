-- Sandstorm family kit (Epic batch 13: Sandstorm = Earth + Wind + a Form; Config Elements.Sandstorm: ochre sand,
-- pale haze, dark dust). Each Sandstorm spell is the Wind Element spell of its move drawn in sand colours
-- (Common.element), plus the approved Rare's gust (Fx/Sandstorm.gust: wind crescents whipping round, a ring of air)
-- and a cloud of sand.
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Sandstorm = require(script.Parent.Sandstorm)

local K = {}

function K.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

local function sand(point: Vector3, el, size: number, budget)
	Kit.flipBurst(point, "SmokeRoll", math.floor(10 * size + 0.5), {
		Color = Common.seq(el.Primary, el.Dark),
		LightEmission = 0.1,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 2 * size }, { 1, 6 * size } }),
		Speed = NumberRange.new(6 * size, 16 * size),
		SpreadAngle = Vector2.new(180, 40),
		Lifetime = NumberRange.new(0.6, 1.1),
		Drag = 3,
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
	}, { budget = budget })
end

function K.big(data, point: Vector3, radius: number?)
	local el = Common.element(data.spell)
	local feet = K.ground(point)
	local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
	Sandstorm.gust({ caster = data.caster, spell = data.spell, point = feet, radius = radius or 9, hits = {} })
	sand(feet + Vector3.new(0, 1, 0), el, (radius or 9) / 7, budget)
end

function K.small(point: Vector3, el, data)
	sand(point, el, 0.5, Kit.budget.new(point, Kit.isMine(data and data.caster)))
end

function K.hit(point: Vector3, el, data)
	K.small(point, el, data)
end

return K
