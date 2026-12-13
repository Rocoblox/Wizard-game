-- Hurricane family kit (Epic batch 13: Hurricane = Water + Wind + a Form; Config Elements.Hurricane: sea blue-grey,
-- white foam, storm-sea dark). Each Hurricane spell is the Water Element spell of its move drawn in storm-sea colours
-- (Common.element), plus the approved Rare's throw-out burst (Fx/Hurricane.burst) and sprays of foam.
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Kit = require(script.Parent.Kit)
local Hurricane = require(script.Parent.Hurricane)

local K = {}

function K.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

function K.big(data, point: Vector3, radius: number?)
	local feet, n = K.ground(point)
	Hurricane.burst({
		caster = data.caster,
		spell = data.spell,
		point = feet,
		normal = n,
		radius = radius or 8,
		hits = {},
	})
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	Kit.sparks(point, 14, {
		color = el.Secondary,
		spread = 180,
		speed = { 14, 30 },
		life = { 0.25, 0.5 },
		gravity = 60,
		budget = budget,
	})
end

function K.hit(point: Vector3, el, data)
	K.small(point, el, data)
end

return K
