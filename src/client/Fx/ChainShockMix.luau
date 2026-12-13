-- Chain Shock flourishes for the batch-15 template (K.big / K.small / K.hit), built from the approved Chain Shock
-- family pieces (ChainShockKit: chained lightning links round a crown of water).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local CK = require(script.Parent.ChainShockKit)
local Water = require(script.Parent.Water)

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
	Water.crown(feet, n, r * 0.6, el)
	for i = 1, 5 do
		local a = (i / 5) * math.pi * 2
		local b = ((i + 1) / 5) * math.pi * 2
		CK.link(
			feet + n + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.7,
			feet + n + Vector3.new(math.cos(b), 0, math.sin(b)) * r * 0.7,
			el
		)
	end
	local _ = budget
end

function K.small(point: Vector3, _el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster))
	CK.spark(point, point + Vector3.new(math.random() - 0.5, 1, math.random() - 0.5) * 2.5)
	local _ = budget
end

K.hit = CK.hit

return K
