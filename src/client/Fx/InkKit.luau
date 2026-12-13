-- Ink family kit (Epic batch 14: Ink = Shadow + Water + a Form; Config Elements.Ink). Each Ink spell is the Water
-- Element spell of its move (Orb: Shadow's Dark Orb) drawn in ink colours (Common.element), plus ink built from
-- Fx/Water's palette-driven pieces (crown, ring, an ink pool, flying drops, ink over bodies) and a puff of darkness.
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)
local Void = require(script.Parent.Void)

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
	Void.burst(feet + n, { size = r / 8, normal = n, budget = budget })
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
