-- Firestorm Orb look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied from
-- BlazeOrb (same Form). Look: BlazeOrb drawn in the mix colours (Common.element), plus the family flourishes from
-- Fx/FirestormMix.

local K = require(script.Parent.FirestormMix)
local Common = require(script.Parent.Common)
local BlazeOrb = require(script.Parent.BlazeOrb)

local FirestormOrb = {}
FirestormOrb.OwnSteps = true

FirestormOrb.charge = BlazeOrb.charge
FirestormOrb.muzzle = BlazeOrb.muzzle
FirestormOrb.make = BlazeOrb.make
FirestormOrb.step = BlazeOrb.step
FirestormOrb.stop = BlazeOrb.stop
FirestormOrb.late = BlazeOrb.late

function FirestormOrb.impact(data, el, entry)
	BlazeOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

FirestormOrb.hit = K.hit

return FirestormOrb
