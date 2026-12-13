-- Laser Ball look (Epic batch 13, Laser + Orb). Server: copied from StarOrb (same Form). Look: StarOrb drawn in Laser
-- colours (Common.element), plus red plasma flares (white-hot star, red sparks, scorch) from Fx/LaserKit.

local K = require(script.Parent.LaserKit)
local Common = require(script.Parent.Common)
local StarOrb = require(script.Parent.StarOrb)

local LaserOrbEpic = {}
LaserOrbEpic.OwnSteps = true

LaserOrbEpic.charge = StarOrb.charge
LaserOrbEpic.muzzle = StarOrb.muzzle
LaserOrbEpic.make = StarOrb.make
LaserOrbEpic.step = StarOrb.step
LaserOrbEpic.stop = StarOrb.stop
LaserOrbEpic.late = StarOrb.late

function LaserOrbEpic.impact(data, el, entry)
	StarOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

LaserOrbEpic.hit = K.hit

return LaserOrbEpic
