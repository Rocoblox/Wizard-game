-- Healing Spring Orb look (Epic batch 14, HealingSpring + Orb). Server: copied from StarOrb (same Form). Look:
-- StarOrb drawn in HealingSpring colours (Common.element), plus spring water with rising gold sparkles from
-- Fx/HealingSpringKit.

local K = require(script.Parent.HealingSpringKit)
local Common = require(script.Parent.Common)
local StarOrb = require(script.Parent.StarOrb)

local HealingSpringOrb = {}
HealingSpringOrb.OwnSteps = true

HealingSpringOrb.charge = StarOrb.charge
HealingSpringOrb.muzzle = StarOrb.muzzle
HealingSpringOrb.make = StarOrb.make
HealingSpringOrb.step = StarOrb.step
HealingSpringOrb.stop = StarOrb.stop
HealingSpringOrb.late = StarOrb.late

function HealingSpringOrb.impact(data, el, entry)
	StarOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

HealingSpringOrb.hit = K.hit

return HealingSpringOrb
