-- Aurora Hook look (Epic batch 13, Aurora + Hook). Server: copied from GaleLasso (same Form). Look: GaleLasso drawn
-- in Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the caster)
-- from Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local GaleLasso = require(script.Parent.GaleLasso)

local AuroraHook = {}
AuroraHook.OwnSteps = true

AuroraHook.charge = GaleLasso.charge
AuroraHook.muzzle = GaleLasso.muzzle
AuroraHook.make = GaleLasso.make
AuroraHook.step = GaleLasso.step
AuroraHook.stop = GaleLasso.stop
AuroraHook.late = GaleLasso.late

function AuroraHook.impact(data, el, entry)
	GaleLasso.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

AuroraHook.hit = K.hit

return AuroraHook
