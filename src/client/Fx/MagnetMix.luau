-- Magnet flourishes for the batch-15 template (K.big / K.small / K.hit), built from the approved Magnet family pieces
-- (MagnetKit: the magnetic clash, field crackle, iron filings skidding).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local MK = require(script.Parent.MagnetKit)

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
	MK.clash(feet + n, el, budget, Kit.isMine(data.caster))
	MK.crackle(feet, r, el)
	MK.skid(feet, n, r, 8, budget.lod, 1.2)
end

function K.small(point: Vector3, _el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	MK.grit(point, 8)
	local _ = budget
end

K.hit = MK.hit

return K
