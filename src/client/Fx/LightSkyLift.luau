-- Heaven Lift look (Epic batch 12, Light + Sky Lift; shared template). "A pillar of light grabs your target and
-- throws them high into the air." Server: Forms/SkyLift. Look: the Sky Lift in Light colours; a burst of holy light
-- and a pillar of light standing on the spot while they are held; gold sparkles off them.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local SkyLift = require(script.Parent.SkyLift)
local LightEpic = require(script.Parent.LightEpic)

local LightSkyLift = {}
LightSkyLift.OwnSteps = true

LightSkyLift.charge = SkyLift.charge
LightSkyLift.cast = SkyLift.cast

function LightSkyLift.grab(data)
	SkyLift.grab(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local feet, n = LightEpic.ground(point + Vector3.new(0, 2, 0))
	LightEpic.burst(feet, n, el, 1.1, budget)
	LightEpic.spikes(feet, n, Vector3.zAxis, 4, 1.3, el, budget, liftT + hold)
	if spell.Crater and LightEpic.patch then
		LightEpic.patch(feet, el, spell.Crater)
	end
	for _, v in ipairs(data.victims or {}) do
		LightEpic.onBody(v, liftT + hold + 0.3, el, 1)
	end
end

LightSkyLift.hit = LightEpic.hit

return LightSkyLift
