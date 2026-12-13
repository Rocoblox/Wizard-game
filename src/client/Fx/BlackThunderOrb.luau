-- Black Thunder Orb look (Epic batch 12, Black Thunder + Orb). "Throw a slow, big ball of black lightning that
-- explodes where it hits." Server: Forms/Bolt with Explode (copied from Ball Lightning). Look: Ball Lightning in
-- Black Thunder colours; when it explodes the Rare's full black strike cracks down on the spot.

local BK = require(script.Parent.BlackThunderKit)
local Common = require(script.Parent.Common)
local BallLightning = require(script.Parent.BallLightning)

local BlackThunderOrb = {}
BlackThunderOrb.OwnSteps = true -- Fx/Bolt draws its flight (make), Fx/Charge its charge, BodyHit its hits

BlackThunderOrb.charge = BallLightning.charge
BlackThunderOrb.muzzle = BallLightning.muzzle
BlackThunderOrb.make = BallLightning.make
BlackThunderOrb.step = BallLightning.step
BlackThunderOrb.stop = BallLightning.stop
BlackThunderOrb.late = BallLightning.late

function BlackThunderOrb.impact(data, el, entry)
	BallLightning.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	BK.strike(data, point, (spell.Explode and spell.Explode.Radius or 8) * 0.8)
end

BlackThunderOrb.hit = BK.hit

return BlackThunderOrb
