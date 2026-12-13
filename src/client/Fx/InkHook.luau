-- Ink Hook look (Epic batch 14, Ink + Hook). Server: copied from WaterWhip (same Form). Look: WaterWhip drawn in Ink
-- colours (Common.element), plus ink from Fx/Water's pieces and puffs of darkness from Fx/InkKit.

local K = require(script.Parent.InkKit)
local WaterWhip = require(script.Parent.WaterWhip)

local InkHook = {}
InkHook.OwnSteps = true

InkHook.charge = WaterWhip.charge
InkHook.muzzle = WaterWhip.muzzle
InkHook.make = WaterWhip.make
InkHook.step = WaterWhip.step
InkHook.stop = WaterWhip.stop
InkHook.late = WaterWhip.late

function InkHook.impact(data, el, entry)
	WaterWhip.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

InkHook.hit = K.hit

return InkHook
