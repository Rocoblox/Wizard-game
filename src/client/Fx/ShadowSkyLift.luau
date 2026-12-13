-- Shadow Lift look (Epic batch 12, Shadow + Sky Lift; shared template). "Darkness erupts under your target and throws
-- them high into the air, leaving a pool of shadow." Server: Forms/SkyLift + Crater (Blind). Look: the Sky Lift in
-- Shadow colours; a burst of darkness, a column of darkness erupting from a torn rift while they are held, a pool of
-- shadow.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local SkyLift = require(script.Parent.SkyLift)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowSkyLift = {}
ShadowSkyLift.OwnSteps = true

ShadowSkyLift.charge = SkyLift.charge
ShadowSkyLift.cast = SkyLift.cast

function ShadowSkyLift.grab(data)
	SkyLift.grab(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local feet, n = ShadowEpic.ground(point + Vector3.new(0, 2, 0))
	ShadowEpic.burst(feet, n, el, 1.1, budget)
	ShadowEpic.spikes(feet, n, Vector3.zAxis, 4, 1.3, el, budget, liftT + hold)
	if spell.Crater and ShadowEpic.patch then
		ShadowEpic.patch(feet, el, spell.Crater)
	end
	for _, v in ipairs(data.victims or {}) do
		ShadowEpic.onBody(v, liftT + hold + 0.3, el, 1)
	end
end

ShadowSkyLift.hit = ShadowEpic.hit

return ShadowSkyLift
