-- Sandstorm Orb look (Epic batch 13, Sandstorm + Orb). Server: copied from WindOrb (same Form). Look: WindOrb drawn
-- in Sandstorm colours (Common.element), plus the Rare Sandstorm gust and clouds of sand from Fx/SandstormKit.

local K = require(script.Parent.SandstormKit)
local Common = require(script.Parent.Common)
local WindOrb = require(script.Parent.WindOrb)

local SandstormOrb = {}
SandstormOrb.OwnSteps = true

SandstormOrb.charge = WindOrb.charge
SandstormOrb.muzzle = WindOrb.muzzle
SandstormOrb.make = WindOrb.make
SandstormOrb.step = WindOrb.step
SandstormOrb.stop = WindOrb.stop
SandstormOrb.late = WindOrb.late

function SandstormOrb.impact(data, el, entry)
	WindOrb.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

SandstormOrb.hit = K.hit

return SandstormOrb
