-- Magnet Orb look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Server: copied from
-- BallLightning (same Form). Look: BallLightning drawn in the mix colours (Common.element), plus the family
-- flourishes from Fx/MagnetMix.

local K = require(script.Parent.MagnetMix)
local Common = require(script.Parent.Common)
local BallLightning = require(script.Parent.BallLightning)

local MagnetOrb = {}
MagnetOrb.OwnSteps = true

MagnetOrb.charge = BallLightning.charge
MagnetOrb.muzzle = BallLightning.muzzle
MagnetOrb.make = BallLightning.make
MagnetOrb.step = BallLightning.step
MagnetOrb.stop = BallLightning.stop
MagnetOrb.late = BallLightning.late
MagnetOrb.zap = BallLightning.zap

function MagnetOrb.impact(data, el, entry)
	BallLightning.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

MagnetOrb.hit = K.hit

return MagnetOrb
