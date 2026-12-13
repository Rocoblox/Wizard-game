-- Crystal Orb look (Epic batch 14, Crystal + Orb). Server: copied from BoulderRoll (same Form). Look: BoulderRoll
-- drawn in Crystal colours (Common.element), plus the Rare Crystal's crystal cluster and glinting sparkles from
-- Fx/CrystalKit.

local K = require(script.Parent.CrystalKit)
local Common = require(script.Parent.Common)
local BoulderRoll = require(script.Parent.BoulderRoll)

local CrystalOrb = {}
CrystalOrb.OwnSteps = true

CrystalOrb.charge = BoulderRoll.charge
CrystalOrb.muzzle = BoulderRoll.muzzle
CrystalOrb.make = BoulderRoll.make
CrystalOrb.step = BoulderRoll.step
CrystalOrb.stop = BoulderRoll.stop

function CrystalOrb.impact(data, el, entry)
	BoulderRoll.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

CrystalOrb.hit = K.hit

return CrystalOrb
