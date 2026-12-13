-- Spinning Void Orb look (Epic batch 12, Shadow + LaserOrb). Renamed from the approved LightningLaserOrb (shared
-- template, same steps, same server Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of
-- darkness with torn void rifts and shards, columns of darkness erupting, pools of shadow that keep blinding
-- (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LaserOrb = require(script.Parent.LaserOrb)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowLaserOrb = {}
ShadowLaserOrb.OwnSteps = true

ShadowLaserOrb.charge = LaserOrb.charge

function ShadowLaserOrb.launch(data)
	LaserOrb.launch(data)
	local el = Common.element(data.spell)
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel or 0.1, 0.05)
	local duration: number = data.duration or 4
	task.delay(travel, function()
		local budget = Kit.budget.new(park, Kit.isMine(data.caster))
		ShadowEpic.burst(park, Vector3.yAxis, el, 0.6, budget)
		ShadowEpic.spikes(park - Vector3.new(0, 4, 0), Vector3.yAxis, Vector3.zAxis, 2, 1, el, budget, duration)
	end)
end

function ShadowLaserOrb.pulse(data)
	LaserOrb.pulse(data)
	ShadowEpic.flash(data.victims, Common.element(data.spell))
end

function ShadowLaserOrb.fade(data)
	LaserOrb.fade(data)
	if data.blast then
		local el = Common.element(data.spell)
		local feet, n = ShadowEpic.ground(data.park)
		ShadowEpic.burst(feet, n, el, data.blast / 6, Kit.budget.new(feet, Kit.isMine(data.caster)))
		ShadowEpic.flash(data.victims, el)
	end
end

ShadowLaserOrb.hit = ShadowEpic.hit

return ShadowLaserOrb
