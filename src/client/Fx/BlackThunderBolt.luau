-- Black Thunder Bolt look (Epic batch 12, Black Thunder + Bolt). "Fire a fast bolt of black lightning." Server:
-- Forms/Bolt (copied from Thunderbolt; Shock + Blind). Look: Thunderbolt in Black Thunder colours (violet rim, black
-- channel); where it lands, a short black bolt cracks down from above with a burst of darkness.

local BK = require(script.Parent.BlackThunderKit)
local Kit = require(script.Parent.Kit)
local Thunderbolt = require(script.Parent.Thunderbolt)

local BlackThunderBolt = {}
BlackThunderBolt.OwnSteps = true -- Fx/Bolt draws its flight (make), Fx/Charge its charge, BodyHit its hits

BlackThunderBolt.charge = Thunderbolt.charge
BlackThunderBolt.muzzle = Thunderbolt.muzzle
BlackThunderBolt.make = Thunderbolt.make
BlackThunderBolt.step = Thunderbolt.step
BlackThunderBolt.stop = Thunderbolt.stop
BlackThunderBolt.late = Thunderbolt.late

function BlackThunderBolt.impact(data, el, entry)
	Thunderbolt.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	BK.zap(point, el, 0.8, Kit.budget.new(point, Kit.isMine(data.caster)))
end

BlackThunderBolt.hit = BK.hit

return BlackThunderBolt
