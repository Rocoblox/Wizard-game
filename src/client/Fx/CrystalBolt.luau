-- Crystal Bolt look (Epic batch 14, Crystal + Bolt). Server: copied from StoneBullet (same Form). Look: StoneBullet
-- drawn in Crystal colours (Common.element), plus the Rare Crystal's crystal cluster and glinting sparkles from
-- Fx/CrystalKit.

local K = require(script.Parent.CrystalKit)
local StoneBullet = require(script.Parent.StoneBullet)

local CrystalBolt = {}
CrystalBolt.OwnSteps = true

CrystalBolt.charge = StoneBullet.charge
CrystalBolt.muzzle = StoneBullet.muzzle
CrystalBolt.make = StoneBullet.make
CrystalBolt.step = StoneBullet.step
CrystalBolt.stop = StoneBullet.stop
CrystalBolt.late = StoneBullet.late

function CrystalBolt.impact(data, el, entry)
	StoneBullet.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	K.small(point, el, data)
end

CrystalBolt.hit = K.hit

return CrystalBolt
