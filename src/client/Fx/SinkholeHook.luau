-- Sinkhole Hook look (Epic batch 14, Sinkhole + Hook). Server: copied from StoneFist (same Form). Look: StoneFist
-- drawn in Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from
-- Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local StoneFist = require(script.Parent.StoneFist)

local SinkholeHook = {}
SinkholeHook.OwnSteps = true

SinkholeHook.charge = StoneFist.charge
SinkholeHook.muzzle = StoneFist.muzzle
SinkholeHook.make = StoneFist.make
SinkholeHook.step = StoneFist.step
SinkholeHook.stop = StoneFist.stop
SinkholeHook.late = StoneFist.late

function SinkholeHook.impact(data, el, entry)
	StoneFist.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

SinkholeHook.hit = K.hit

return SinkholeHook
