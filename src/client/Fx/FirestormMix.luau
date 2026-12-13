-- Firestorm flourishes for the batch-15 template (K.big / K.small / K.hit), built from the approved Firestorm family
-- pieces (FirestormKit: fire wind blowing out, a scorch).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local FK = require(script.Parent.FirestormKit)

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
	FK.blowOut(feet, n, r, el, budget)
	FK.scorch(feet, n, r * 0.8, el)
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	FK.hit(point, el, nil, 0.6)
	local _ = budget
end

K.hit = FK.hit

return K
