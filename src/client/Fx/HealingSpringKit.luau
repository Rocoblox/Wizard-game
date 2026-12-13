-- Healing Spring family kit (Epic batch 14: Healing Spring = Light + Water + a Form; Config Elements.HealingSpring).
-- Each Healing Spring spell is the Water Element spell of its move (Orb: Light's Star Orb) drawn in spring colours
-- (Common.element); every hit heals the caster a little (Heal). Flourishes from Fx/Water's palette-driven pieces
-- (crown, ring, a glowing pool, drops) with gold sparkles rising and a soft glow.
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)

local K = {}

function K.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

function K.big(data, point: Vector3, radius: number?)
	local el = Common.element(data.spell)
	local r = radius or 7
	local feet, n = K.ground(point)
	local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
	Water.crown(feet, n, r * 0.7, el)
	Water.foamRing(feet, n, 1, r * 1.3, 0.45, el)
	Water.puddle(feet, n, r * 1.2, el, 3)
	Water.dropMeshes(feet + n, if budget.lod >= 0.5 then 8 else 4, el, n, 22, 0.5)
	Kit.sparks(feet + n, 18, {
		color = el.Secondary,
		dir = n,
		spread = 50,
		speed = { 8, 20 },
		life = { 0.6, 1.1 },
		gravity = -5,
		budget = budget,
	})
	Kit.floorLight(feet, el.Light, r * 2, 1.4, 0.6, { budget = budget })
	Common.sound("SplashCast", feet)
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	Water.splash(point, 10, el, nil, budget)
end

function K.hit(point: Vector3, el, data)
	if data and data.victim then
		Water.overlay(data.victim, el)
	end
	K.small(point, el, data)
end

return K
