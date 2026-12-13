-- Laser family kit (Epic batch 13: Laser = Lightning + Light + a Form; Config Elements.Laser: deep red body,
-- hot red-orange, white-hot core, near-black edge). Each Laser spell is the Light Element spell of its move drawn in
-- Laser's red (Common.element), plus these red plasma flourishes (the Rare's look rules, Fx/Laser.luau: white-hot core,
-- red body, black edge, scorch).
--   K.big(data, point, radius)   a white-hot star in a red flare, red sparks spraying, a red floor glow, a scorch
--   K.small(point, el, data)     a small red star and a puff of red sparks
--   K.hit(point, el, data)       BodyHit: a red star on the body

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)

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
	Kit.starFlash(feet + n * 1.2, el.Primary, r * 1.4, 3, { core = el.Core })
	Kit.sparks(feet + n * 0.5, 28, {
		color = el.Secondary,
		dir = n,
		spread = 85,
		speed = { 30, 65 },
		life = { 0.2, 0.45 },
		gravity = 45,
		budget = budget,
	})
	Kit.floorLight(feet, el.Light, r * 2, 1.8, 0.45, { budget = budget })
	Shock.burn(feet, n, r * 0.7, el, { cracks = false })
	Common.sound("SlamImpact", feet)
	Common.shake(if Kit.isMine(data.caster) then 0.35 else 0.15, 0.25, feet, 50)
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	Kit.starFlash(point, el.Primary, 4, 2, { core = el.Core })
	Kit.sparks(
		point,
		12,
		{ color = el.Secondary, spread = 180, speed = { 18, 36 }, life = { 0.15, 0.3 }, budget = budget }
	)
end

function K.hit(point: Vector3, el, _data)
	Kit.starFlash(point, el.Primary, 3, 2, { core = el.Core, pop = false })
end

return K
