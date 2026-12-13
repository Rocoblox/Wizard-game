-- Holy Vortex look (Epic batch 12, Light + Vortex; shared template). "Throw a swirling sun that pulls everyone in,
-- then bursts in holy light." Server: Forms/Vortex. Look: the Vortex in Light colours, a pillar of light standing in
-- it while it holds; a big burst of holy light at the end.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Vortex = require(script.Parent.Vortex)
local LightEpic = require(script.Parent.LightEpic)

local LightVortex = {}
LightVortex.OwnSteps = true

LightVortex.charge = Vortex.charge
LightVortex.fire = Vortex.fire

function LightVortex.hold(data)
	Vortex.hold(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local time: number = data.time or 2.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightEpic.burst(point, Vector3.yAxis, el, 0.7, budget)
	LightEpic.spikes(point, Vector3.yAxis, Vector3.zAxis, 3, 1.2, el, budget, time)
end

LightVortex["end"] = function(data)
	Vortex["end"](data)
	if data.blocked then
		return
	end
	local el, spell = Common.element(data.spell)
	local feet, n = LightEpic.ground(data.point)
	LightEpic.burst(feet, n, el, 1.3, Kit.budget.new(feet, Kit.isMine(data.caster)))
	if spell.Crater and LightEpic.patch then
		LightEpic.patch(feet, el, spell.Crater)
	end
end

LightVortex.hit = LightEpic.hit

return LightVortex
