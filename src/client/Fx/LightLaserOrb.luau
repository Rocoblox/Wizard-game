-- Spinning Sun Orb look (Epic batch 11, Light + Laser Orb; shared template). "Throw a floating sun that fires beams
-- of light around it, then bursts." Server: Forms/LaserOrb + EndBlast. Look: the Laser Orb in Light colours; a burst
-- when it parks and a pillar of light under it for its life; a big burst of holy light at the end.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)
local LightEpic = require(script.Parent.LightEpic)

local LightLaserOrb = {}
LightLaserOrb.OwnSteps = true

LightLaserOrb.charge = LaserOrb.charge

function LightLaserOrb.launch(data)
	LaserOrb.launch(data)
	local el = Common.element(data.spell)
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local duration: number = data.duration or 4
	task.delay(travel, function()
		local budget = Kit.budget.new(park, Kit.isMine(data.caster))
		LightEpic.burst(park, Vector3.yAxis, el, 0.6, budget)
		LightEpic.spikes(park - Vector3.new(0, 4, 0), Vector3.yAxis, Vector3.zAxis, 2, 1, el, budget, duration)
	end)
end

function LightLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	LightEpic.flash(data.victims, Common.element(data.spell))
end

function LightLaserOrb.fade(data)
	LaserOrb.fade(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet, n = LightEpic.ground(data.park)
		LightEpic.burst(feet, n, el, data.blast / 6, Kit.budget.new(feet, Kit.isMine(data.caster)))
		LightEpic.flash(data.victims, el)
	end
end

LightLaserOrb.hit = LightEpic.hit

return LightLaserOrb
