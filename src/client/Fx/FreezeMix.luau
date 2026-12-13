-- Freeze flourishes for the batch-15 template (K.big / K.small / K.hit), built from the approved Freeze family pieces
-- (FreezeKit: a freezing splash, a frozen pool).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local FK = require(script.Parent.FreezeKit)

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
	FK.freezeSplash(feet, n, el, r / 5, budget)
	FK.frozenPool(feet, n, r * 0.7, 3, el, budget)
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	FK.freezeSplash(point, Vector3.yAxis, el, 0.5, budget)
end

K.hit = FK.hit

return K
