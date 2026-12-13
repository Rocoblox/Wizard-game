-- Bouncing Water Ball look (Epic batch 8, Water + BounceBomb). "Bowl a ball of water that bounces along, splashing on
-- every bounce and growing bigger." Server: Forms/BounceBomb. Look: the Bounce Bomb in Water colours; every bounce
-- adds a splash that grows with it.

local Common = require(script.Parent.Common)
local BounceBomb = require(script.Parent.BounceBomb)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)

local WaterBounceBomb = {}
WaterBounceBomb.OwnSteps = true

WaterBounceBomb.charge = BounceBomb.charge
WaterBounceBomb.throw = BounceBomb.throw

function WaterBounceBomb.bounce(data)
	BounceBomb.bounce(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	WaterEpic.burst(at, normal, el, r / 6, Kit.budget.new(at, Kit.isMine(data.caster)))
	WaterEpic.flash(data.victims, el)
end

WaterBounceBomb.hit = WaterEpic.hit

return WaterBounceBomb
