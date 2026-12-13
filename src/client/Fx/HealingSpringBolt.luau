-- Healing Spring Bolt look (Epic batch 14, HealingSpring + Bolt). Server: copied from WaterBullet (same Form). Look:
-- WaterBullet drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local WaterBullet = require(script.Parent.WaterBullet)

local HealingSpringBolt = {}
HealingSpringBolt.OwnSteps = true

HealingSpringBolt.charge = WaterBullet.charge
HealingSpringBolt.muzzle = WaterBullet.muzzle
HealingSpringBolt.make = WaterBullet.make
HealingSpringBolt.step = WaterBullet.step
HealingSpringBolt.stop = WaterBullet.stop
HealingSpringBolt.late = WaterBullet.late

function HealingSpringBolt.impact(data, el, entry)
	WaterBullet.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

HealingSpringBolt.hit = K.hit

return HealingSpringBolt
