-- Sandstorm Hook look (Epic batch 13, Sandstorm + Hook). Server: copied from GaleLasso (same Form). Look: GaleLasso
-- drawn in Sandstorm colours (Common.element), plus the Rare Sandstorm gust and clouds of sand from Fx/SandstormKit.

local K = require(script.Parent.SandstormKit)
local GaleLasso = require(script.Parent.GaleLasso)

local SandstormHook = {}
SandstormHook.OwnSteps = true

SandstormHook.charge = GaleLasso.charge
SandstormHook.muzzle = GaleLasso.muzzle
SandstormHook.make = GaleLasso.make
SandstormHook.step = GaleLasso.step
SandstormHook.stop = GaleLasso.stop
SandstormHook.late = GaleLasso.late

function SandstormHook.impact(data, el, entry)
	GaleLasso.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

SandstormHook.hit = K.hit

return SandstormHook
