-- Hurricane Orb look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied from
-- WindOrb (same Form). Look: WindOrb drawn in the mix colours (Common.element), plus the family flourishes from
-- Fx/HurricaneKit.

local K = require(script.Parent.HurricaneKit)
local Common = require(script.Parent.Common)
local WindOrb = require(script.Parent.WindOrb)

local HurricaneOrb = {}
HurricaneOrb.OwnSteps = true

HurricaneOrb.charge = WindOrb.charge
HurricaneOrb.muzzle = WindOrb.muzzle
HurricaneOrb.make = WindOrb.make
HurricaneOrb.step = WindOrb.step
HurricaneOrb.stop = WindOrb.stop
HurricaneOrb.late = WindOrb.late

function HurricaneOrb.impact(data, el, entry)
	WindOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

HurricaneOrb.hit = K.hit

return HurricaneOrb
