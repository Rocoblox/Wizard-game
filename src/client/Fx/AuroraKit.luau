-- Aurora family kit (Epic batch 13: Aurora = Light + Wind + a Form; Config Elements.Aurora: northern-lights green,
-- cyan upper edge, white-green core, night-teal dark; no pink). Each Aurora spell is the Wind Element spell of its move
-- drawn in aurora colours (Common.element); every hit speeds up the CASTER (server StatusService: Speed goes to the
-- attacker), drawn by the Rare's Speed status look. Flourishes: a green-cyan star, lit motes rising, a green glow.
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

function K.big(data, point: Vector3, radius: number?)
	local el = Common.element(data.spell)
	local r = radius or 7
	local feet, n = K.ground(point)
	local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
	Kit.starFlash(feet + n * 1.2, el.Primary, r * 1.2, 3, { core = el.Core })
	Kit.sparks(feet + n * 0.5, 26, {
		color = el.Secondary,
		dir = n,
		spread = 60,
		speed = { 12, 30 },
		life = { 0.6, 1.1 },
		gravity = -6,
		budget = budget,
	})
	Kit.floorLight(feet, el.Light, r * 2, 1.6, 0.6, { budget = budget })
	Common.sound("GustCast", feet)
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	Kit.starFlash(point, el.Primary, 3.5, 2, { core = el.Core })
	Kit.sparks(
		point,
		10,
		{ color = el.Secondary, spread = 180, speed = { 8, 18 }, life = { 0.4, 0.8 }, gravity = -4, budget = budget }
	)
end

function K.hit(point: Vector3, el, data)
	K.small(point, el, data)
end

return K
