-- Spinning Thunder Orb look (Epic batch 11, Lightning + Laser Orb; shared template). "Throw a floating ball of
-- lightning that zaps everyone around it, then explodes." Server: Forms/LaserOrb + EndBlast. Look: the Laser Orb in
-- Lightning colours; a strike when it parks, then the ground under it crackles; a big strike at the end.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)
local LightningEpic = require(script.Parent.LightningEpic)

local LightningLaserOrb = {}
LightningLaserOrb.OwnSteps = true

LightningLaserOrb.charge = LaserOrb.charge

function LightningLaserOrb.launch(data)
	LaserOrb.launch(data)
	local el = Common.element(data.spell)
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local duration: number = data.duration or 4
	task.delay(travel, function()
		local budget = Kit.budget.new(park, Kit.isMine(data.caster))
		LightningEpic.burst(park, Vector3.yAxis, el, 0.6, budget)
		LightningEpic.spikes(park - Vector3.new(0, 4, 0), Vector3.yAxis, Vector3.zAxis, 2, 1, el, budget, duration)
	end)
end

function LightningLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	LightningEpic.flash(data.victims, Common.element(data.spell))
end

function LightningLaserOrb.fade(data)
	LaserOrb.fade(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet, n = LightningEpic.ground(data.park)
		LightningEpic.burst(feet, n, el, data.blast / 6, Kit.budget.new(feet, Kit.isMine(data.caster)))
		LightningEpic.flash(data.victims, el)
	end
end

LightningLaserOrb.hit = LightningEpic.hit

return LightningLaserOrb
