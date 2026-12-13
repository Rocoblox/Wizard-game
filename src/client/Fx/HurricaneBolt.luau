-- Hurricane Bolt look (Epic batch 13, Hurricane + Bolt). Server: copied from WaterBullet (same Form). Look:
-- WaterBullet drawn in Hurricane colours (Common.element), plus the Rare Hurricane burst and sprays of foam from
-- Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local WaterBullet = require(script.Parent.WaterBullet)

local HurricaneBolt = {}
HurricaneBolt.OwnSteps = true

HurricaneBolt.charge = WaterBullet.charge
HurricaneBolt.muzzle = WaterBullet.muzzle
HurricaneBolt.make = WaterBullet.make
HurricaneBolt.step = WaterBullet.step
HurricaneBolt.stop = WaterBullet.stop
HurricaneBolt.late = WaterBullet.late

function HurricaneBolt.impact(data, el, entry)
	WaterBullet.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

HurricaneBolt.hit = K.hit

return HurricaneBolt
