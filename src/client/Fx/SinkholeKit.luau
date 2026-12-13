-- Sinkhole family kit (Epic batch 14: Sinkhole = Earth + Shadow + a Form; Config Elements.Sinkhole; effect Root). Each
-- Sinkhole spell is the Earth Element spell of its move drawn in Sinkhole colours (Common.element), plus the approved
-- Rare's pit opening (Fx/Sinkhole.rise) at the big moments and Earth debris with a puff of darkness at small ones.
--   K.big(data, point, radius) / K.small(point, el, data) / K.hit(point, el, data)

local Kit = require(script.Parent.Kit)
local Sinkhole = require(script.Parent.Sinkhole)
local EarthEpic = require(script.Parent.EarthEpic)
local Void = require(script.Parent.Void)

local K = {}

function K.ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 2, 0), Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

-- the approved Rare's eruption, drawn at its own size and colours (data.spell = "Sinkhole": the Rare's Config entry)
function K.big(data, point: Vector3, _radius: number?)
	local feet, n = K.ground(point)
	Sinkhole.rise({ caster = data.caster, spell = "Sinkhole", point = feet, normal = n, hits = {} })
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	local feet, n = K.ground(point)
	EarthEpic.burst(feet, n, el, 0.6, budget)
	Void.burst(feet + n, { size = 0.4, normal = n, budget = budget })
end

function K.hit(point: Vector3, el, data)
	K.small(point, el, data)
end

return K
