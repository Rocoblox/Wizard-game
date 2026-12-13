-- Lava flourishes for the batch-15 template (K.big / K.small / K.hit), built from the approved Lava family pieces
-- (MoltenKit: a splash of lava, a cooling lava pool).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local MoltenKit = require(script.Parent.MoltenKit)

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
	MoltenKit.splash(feet, n, r / 5, el, budget)
	MoltenKit.pool(feet, n, r * 0.7, 3, el, budget)
end

function K.small(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	MoltenKit.splash(point, Vector3.yAxis, 0.5, el, budget)
end

K.hit = MoltenKit.hit

return K
