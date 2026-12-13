-- Bouncing Gust Ball look (Epic batch 9, Wind + Bounce Bomb). "Bowl a ball of wind that bounces along, bursting on
-- every bounce and growing bigger." Server: Forms/BounceBomb. Look: the Bounce Bomb in Wind colours; every bounce
-- adds a gust that grows with it, a whirlwind on the last.

local BounceBomb = require(script.Parent.BounceBomb)
local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)

local WindBounceBomb = {}
WindBounceBomb.OwnSteps = true

WindBounceBomb.charge = BounceBomb.charge
WindBounceBomb.throw = BounceBomb.throw

function WindBounceBomb.bounce(data)
	BounceBomb.bounce(data)
	local el, spell = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 6
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	WindEpic.burst(at, normal, el, r / 6, budget)
	if (data.index or 1) >= (spell.Bounces or 3) then
		WindEpic.spikes(at, normal, Vector3.zAxis, 4, 1.1, el, budget, 1)
	end
	WindEpic.flash(data.victims, el)
end

WindBounceBomb.hit = WindEpic.hit

return WindBounceBomb
