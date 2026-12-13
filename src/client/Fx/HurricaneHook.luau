-- Hurricane Hook look (Epic batch 13, Hurricane + Hook). Server: copied from WaterWhip (same Form). Look: WaterWhip
-- drawn in Hurricane colours (Common.element), plus the Rare Hurricane burst and sprays of foam from Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local WaterWhip = require(script.Parent.WaterWhip)

local HurricaneHook = {}
HurricaneHook.OwnSteps = true

HurricaneHook.charge = WaterWhip.charge
HurricaneHook.muzzle = WaterWhip.muzzle
HurricaneHook.make = WaterWhip.make
HurricaneHook.step = WaterWhip.step
HurricaneHook.stop = WaterWhip.stop
HurricaneHook.late = WaterWhip.late

function HurricaneHook.impact(data, el, entry)
	WaterWhip.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

HurricaneHook.hit = K.hit

return HurricaneHook
