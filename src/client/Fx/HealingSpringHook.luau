-- Healing Spring Hook look (Epic batch 14, HealingSpring + Hook). Server: copied from WaterWhip (same Form). Look:
-- WaterWhip drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local WaterWhip = require(script.Parent.WaterWhip)

local HealingSpringHook = {}
HealingSpringHook.OwnSteps = true

HealingSpringHook.charge = WaterWhip.charge
HealingSpringHook.muzzle = WaterWhip.muzzle
HealingSpringHook.make = WaterWhip.make
HealingSpringHook.step = WaterWhip.step
HealingSpringHook.stop = WaterWhip.stop
HealingSpringHook.late = WaterWhip.late

function HealingSpringHook.impact(data, el, entry)
	WaterWhip.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

HealingSpringHook.hit = K.hit

return HealingSpringHook
