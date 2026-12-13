-- Ink Bolt look (Epic batch 14, Ink + Bolt). Server: copied from WaterBullet (same Form). Look: WaterBullet drawn in
-- Ink colours (Common.element), plus ink from Fx/Water's pieces and puffs of darkness from Fx/InkKit.

local K = require(script.Parent.InkKit)
local WaterBullet = require(script.Parent.WaterBullet)

local InkBolt = {}
InkBolt.OwnSteps = true

InkBolt.charge = WaterBullet.charge
InkBolt.muzzle = WaterBullet.muzzle
InkBolt.make = WaterBullet.make
InkBolt.step = WaterBullet.step
InkBolt.stop = WaterBullet.stop
InkBolt.late = WaterBullet.late

function InkBolt.impact(data, el, entry)
	WaterBullet.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

InkBolt.hit = K.hit

return InkBolt
