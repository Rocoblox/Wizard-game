-- Aurora Orb look (Epic batch 13, Aurora + Orb). Server: copied from WindOrb (same Form). Look: WindOrb drawn in
-- Aurora colours (Common.element), plus green-cyan stars and rising lit motes (every hit speeds up the caster) from
-- Fx/AuroraKit.

local K = require(script.Parent.AuroraKit)
local Common = require(script.Parent.Common)
local WindOrb = require(script.Parent.WindOrb)

local AuroraOrb = {}
AuroraOrb.OwnSteps = true

AuroraOrb.charge = WindOrb.charge
AuroraOrb.muzzle = WindOrb.muzzle
AuroraOrb.make = WindOrb.make
AuroraOrb.step = WindOrb.step
AuroraOrb.stop = WindOrb.stop
AuroraOrb.late = WindOrb.late

function AuroraOrb.impact(data, el, entry)
	WindOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

AuroraOrb.hit = K.hit

return AuroraOrb
