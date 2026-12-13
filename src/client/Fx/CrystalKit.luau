-- Crystal family kit (Epic batch 14: Crystal = Earth + Light + a Form; Config Elements.Crystal; effect Heal: the caster
-- heals a little on every hit). Each Crystal spell is the Earth Element spell of its move drawn in crystal colours
-- (Common.element), plus the approved Rare's crystal cluster bursting up (Fx/Crystal.rise) at the big moments and a
-- glinting star with sparkles at small ones.
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Kit = require(script.Parent.Kit)
local Crystal = require(script.Parent.Crystal)

local K = {}

function K.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

-- the approved Rare's eruption, drawn at its own size and colours (data.spell = "Crystal": the Rare's Config entry)
function K.big(data, point: Vector3, _radius: number?)
	local feet, n = K.ground(point)
	Crystal.rise({ caster = data.caster, spell = "Crystal", point = feet, normal = n, hits = {} })
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	Kit.starFlash(point, el.Primary, 4, 2, { core = el.Core })
	Kit.sparks(
		point,
		10,
		{ color = el.Secondary, spread = 180, speed = { 10, 24 }, life = { 0.3, 0.6 }, budget = budget }
	)
end

function K.hit(point: Vector3, el, data)
	K.small(point, el, data)
end

return K
