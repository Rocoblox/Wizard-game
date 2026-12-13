-- Ink Orb look (Epic batch 14, Ink + Orb). Server: copied from DarkOrb (same Form). Look: DarkOrb drawn in Ink
-- colours (Common.element), plus ink from Fx/Water's pieces and puffs of darkness from Fx/InkKit.

local K = require(script.Parent.InkKit)
local Common = require(script.Parent.Common)
local DarkOrb = require(script.Parent.DarkOrb)

local InkOrb = {}
InkOrb.OwnSteps = true

InkOrb.charge = DarkOrb.charge
InkOrb.muzzle = DarkOrb.muzzle
InkOrb.make = DarkOrb.make
InkOrb.step = DarkOrb.step
InkOrb.stop = DarkOrb.stop
InkOrb.late = DarkOrb.late

function InkOrb.impact(data, el, entry)
	DarkOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

InkOrb.hit = K.hit

return InkOrb
