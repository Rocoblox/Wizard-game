-- Eclipse Hook look (Epic batch 14, Eclipse + Hook). Server: copied from ShadowGrab (same Form). Look: ShadowGrab
-- drawn in Eclipse colours (Common.element), plus the Rare Eclipse (a dark disc with a blazing rim) and gold stars in
-- darkness from Fx/EclipseKit.

local K = require(script.Parent.EclipseKit)
local ShadowGrab = require(script.Parent.ShadowGrab)

local EclipseHook = {}
EclipseHook.OwnSteps = true

EclipseHook.charge = ShadowGrab.charge
EclipseHook.muzzle = ShadowGrab.muzzle
EclipseHook.make = ShadowGrab.make
EclipseHook.step = ShadowGrab.step
EclipseHook.stop = ShadowGrab.stop
EclipseHook.late = ShadowGrab.late

function EclipseHook.impact(data, el, entry)
	ShadowGrab.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

EclipseHook.hit = K.hit

return EclipseHook
