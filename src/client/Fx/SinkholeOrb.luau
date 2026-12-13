-- Sinkhole Orb look (Epic batch 14, Sinkhole + Orb). Server: copied from BoulderRoll (same Form). Look: BoulderRoll
-- drawn in Sinkhole colours (Common.element), plus the Rare Sinkhole's pit opening and Earth debris from
-- Fx/SinkholeKit.

local K = require(script.Parent.SinkholeKit)
local Common = require(script.Parent.Common)
local BoulderRoll = require(script.Parent.BoulderRoll)

local SinkholeOrb = {}
SinkholeOrb.OwnSteps = true

SinkholeOrb.charge = BoulderRoll.charge
SinkholeOrb.muzzle = BoulderRoll.muzzle
SinkholeOrb.make = BoulderRoll.make
SinkholeOrb.step = BoulderRoll.step
SinkholeOrb.stop = BoulderRoll.stop

function SinkholeOrb.impact(data, el, entry)
	BoulderRoll.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

SinkholeOrb.hit = K.hit

return SinkholeOrb
