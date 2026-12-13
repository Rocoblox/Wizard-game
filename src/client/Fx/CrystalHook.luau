-- Crystal Hook look (Epic batch 14, Crystal + Hook). Server: copied from StoneFist (same Form). Look: StoneFist drawn
-- in Crystal colours (Common.element), plus the Rare Crystal's crystal cluster and glinting sparkles from
-- Fx/CrystalKit.

local K = require(script.Parent.CrystalKit)
local StoneFist = require(script.Parent.StoneFist)

local CrystalHook = {}
CrystalHook.OwnSteps = true

CrystalHook.charge = StoneFist.charge
CrystalHook.muzzle = StoneFist.muzzle
CrystalHook.make = StoneFist.make
CrystalHook.step = StoneFist.step
CrystalHook.stop = StoneFist.stop
CrystalHook.late = StoneFist.late

function CrystalHook.impact(data, el, entry)
	StoneFist.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

CrystalHook.hit = K.hit

return CrystalHook
