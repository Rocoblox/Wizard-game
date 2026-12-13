-- Smoke Hook look (Epic batch 13, Smoke + Hook). Server: copied from GaleLasso (same Form). Look: GaleLasso drawn in
-- Smoke colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local GaleLasso = require(script.Parent.GaleLasso)

local SmokeHook = {}
SmokeHook.OwnSteps = true

SmokeHook.charge = GaleLasso.charge
SmokeHook.muzzle = GaleLasso.muzzle
SmokeHook.make = GaleLasso.make
SmokeHook.step = GaleLasso.step
SmokeHook.stop = GaleLasso.stop
SmokeHook.late = GaleLasso.late

function SmokeHook.impact(data, el, entry)
	GaleLasso.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

SmokeHook.hit = K.hit

return SmokeHook
