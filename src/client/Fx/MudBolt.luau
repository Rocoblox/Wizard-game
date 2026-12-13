-- Mud Bolt look (Epic batch 14, Mud + Bolt). Server: copied from WaterBullet (same Form). Look: WaterBullet drawn in
-- Mud colours (Common.element), plus mud from Fx/Water's palette-driven pieces from Fx/MudKit.

local K = require(script.Parent.MudKit)
local WaterBullet = require(script.Parent.WaterBullet)

local MudBolt = {}
MudBolt.OwnSteps = true

MudBolt.charge = WaterBullet.charge
MudBolt.muzzle = WaterBullet.muzzle
MudBolt.make = WaterBullet.make
MudBolt.step = WaterBullet.step
MudBolt.stop = WaterBullet.stop
MudBolt.late = WaterBullet.late

function MudBolt.impact(data, el, entry)
	WaterBullet.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

MudBolt.hit = K.hit

return MudBolt
