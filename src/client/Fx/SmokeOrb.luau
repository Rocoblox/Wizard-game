-- Smoke Orb look (Epic batch 13, Smoke + Orb). Server: copied from WindOrb (same Form). Look: WindOrb drawn in Smoke
-- colours (Common.element), plus heavy rolling smoke from Fx/SmokeKit.

local K = require(script.Parent.SmokeKit)
local Common = require(script.Parent.Common)
local WindOrb = require(script.Parent.WindOrb)

local SmokeOrb = {}
SmokeOrb.OwnSteps = true

SmokeOrb.charge = WindOrb.charge
SmokeOrb.muzzle = WindOrb.muzzle
SmokeOrb.make = WindOrb.make
SmokeOrb.step = WindOrb.step
SmokeOrb.stop = WindOrb.stop
SmokeOrb.late = WindOrb.late

function SmokeOrb.impact(data, el, entry)
	WindOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

SmokeOrb.hit = K.hit

return SmokeOrb
