-- Black Thunder family kit (Epic batch 12: Black Thunder = Lightning + Shadow + a Form). Each Black Thunder spell
-- is the Lightning Element spell of its move drawn in Black Thunder's colours (Config Elements.BlackThunder: violet
-- rim, near-black channel), plus black lightning from the approved Rare (Fx/BlackThunder.luau).
--   BK.strike(data, point, radius)   the Rare's full strike: a black channel cracking down from the sky, the void
--                                    burst, the violet ring, the Lichtenberg burn (big moments)
--   BK.zap(point, el, size, budget)  a short black bolt down from above with a small burst of darkness (small moments)
--   BK.hit(point, el, data)          BodyHit: current crawling over the body in violet, the cold shadow flash

local BlackThunder = require(script.Parent.BlackThunder)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local Void = require(script.Parent.Void)

local BK = {}

function BK.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

function BK.strike(data, point: Vector3, radius: number?)
	local feet, n = BK.ground(point)
	BlackThunder.strike({
		caster = data.caster,
		spell = data.spell,
		point = feet,
		normal = n,
		radius = radius or 6.5,
		hits = {},
	})
end

function BK.zap(point: Vector3, el, size: number?, budget)
	local s = size or 1
	local feet, n = BK.ground(point)
	local top = feet + Vector3.new(math.random() * 4 - 2, 14 + 6 * s, math.random() * 4 - 2)
	local pts = Shock.kinks(top, feet, 5, 0.18)
	for i = 2, #pts do
		Shock.fork(pts[i - 1], pts[i], 0.6 * s, el.Dark, 0, 0.2)
		Shock.fork(pts[i - 1], pts[i], 1.2 * s, el.Primary, 0.5, 0.17)
	end
	Kit.starFlash(feet + n, el.Primary, 5 * s, 2, { core = el.Core })
	Void.burst(feet + n * 0.6, { size = 0.6 * s, normal = n, budget = budget or Kit.budget.new(feet, true) })
	Common.sound("ZapStrike", feet)
end

function BK.hit(point: Vector3, el, data)
	if data and data.victim then
		Shock.hit(data.victim, el, { color = el.Primary })
		Void.overlay(data.victim)
	end
	Kit.starFlash(point, el.Primary, 3, 2, { pop = false })
end

return BK
