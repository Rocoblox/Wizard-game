-- Tornado Lift look (Epic batch 10, Wind + Sky Lift = Wind + Hook + Rain; Source "RightHand", pose "SkyLift"). "A
-- tornado grabs your target and throws them high into the air." Server: Forms/SkyLift. Look: the Sky Lift in Wind
-- colours; on the grab a gust, then a tornado of wind ribbons stretching from the ground up to where the victim
-- is held, dust swept round its foot; it unwinds when they drop.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local SkyLift = require(script.Parent.SkyLift)
local Wind = require(script.Parent.Wind)
local WindEpic = require(script.Parent.WindEpic)

local WindSkyLift = {}
WindSkyLift.OwnSteps = true

WindSkyLift.charge = SkyLift.charge
WindSkyLift.cast = SkyLift.cast

function WindSkyLift.grab(data)
	SkyLift.grab(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local top: Vector3 = data.top or (point + Vector3.new(0, 14, 0))
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local feet, n = WindEpic.ground(point + Vector3.new(0, 2, 0))
	WindEpic.burst(feet, n, el, 1, budget)
	WindEpic.whirl(feet, 3, 4, liftT + hold, el, budget)
	local height = math.max(top.Y - feet.Y, 6)
	local tornado = Wind.vortex({ n = if budget.lod >= 0.5 then 7 else 4, life = liftT + hold + 1 })
	local t0 = os.clock()
	Wind.animate(function()
		local t = os.clock() - t0
		if t > liftT + hold + 0.25 then
			tornado.stop()
			return false
		end
		local h = height * math.clamp(t / liftT, 0.15, 1)
		local fade = math.clamp((t - liftT - hold) / 0.25, 0, 1)
		tornado.update(feet + Vector3.new(0, h / 2, 0), 2.2 + h * 0.08, 11, h, fade)
		return true
	end)
	for _, v in ipairs(data.victims or {}) do
		WindEpic.onBody(v, liftT + hold + 0.3, el, 1)
	end
end

WindSkyLift.hit = WindEpic.hit

return WindSkyLift
