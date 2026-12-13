-- Eclipse Orb look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied from
-- DarkOrb (same Form). Look: DarkOrb drawn in the mix colours (Common.element), plus the family flourishes from
-- Fx/EclipseKit.

local K = require(script.Parent.EclipseKit)
local Common = require(script.Parent.Common)
local DarkOrb = require(script.Parent.DarkOrb)

local EclipseOrb = {}
EclipseOrb.OwnSteps = true

EclipseOrb.charge = DarkOrb.charge
EclipseOrb.muzzle = DarkOrb.muzzle
EclipseOrb.make = DarkOrb.make
EclipseOrb.step = DarkOrb.step
EclipseOrb.stop = DarkOrb.stop
EclipseOrb.late = DarkOrb.late

function EclipseOrb.impact(data, el, entry)
	DarkOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

EclipseOrb.hit = K.hit

return EclipseOrb
