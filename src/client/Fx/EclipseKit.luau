-- Eclipse family kit (Epic batch 14: Eclipse = Light + Shadow + a Form; Config Elements.Eclipse; effect Blind, big
-- damage). Each Eclipse spell is the Shadow Element spell of its move drawn in Eclipse colours (Common.element),
-- plus the approved Rare's eclipse (Fx/Eclipse.rise: a dark disc with a blazing rim) at the big moments and a gold
-- star in a puff of darkness at small ones.
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Kit = require(script.Parent.Kit)
local Eclipse = require(script.Parent.Eclipse)
local Void = require(script.Parent.Void)

local K = {}

function K.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

-- the approved Rare's eruption, drawn at its own size and colours (data.spell = "Eclipse": the Rare's Config entry)
function K.big(data, point: Vector3, _radius: number?)
	local feet, n = K.ground(point)
	Eclipse.rise({ caster = data.caster, spell = "Eclipse", point = feet, normal = n, hits = {} })
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	Kit.starFlash(point, el.Primary, 4.5, 2, { core = el.Core })
	Void.burst(point, { size = 0.45, budget = budget })
end

function K.hit(point: Vector3, el, data)
	K.small(point, el, data)
end

return K
