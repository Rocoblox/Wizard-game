-- Black Thunder Slam look (Epic batch 12, Black Thunder + Slam). "Slam the ground and call down black lightning all
-- around you." Server: Forms/Slam (copied from Thunder Slam). Look: Thunder Slam in Black Thunder colours, then the
-- Rare's black strike in the middle and short black bolts cracking down round the ring.

local BK = require(script.Parent.BlackThunderKit)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local ThunderSlam = require(script.Parent.ThunderSlam)

local BlackThunderSlam = {}
BlackThunderSlam.OwnSteps = true -- Fx/Slam's Own table routes charge / impact here; BodyHit its hits

BlackThunderSlam.charge = ThunderSlam.charge

function BlackThunderSlam.impact(data)
	ThunderSlam.impact(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = data.radius or 12
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	BK.strike(data, point, r * 0.6)
	for i = 1, 5 do
		local a = (i / 5) * math.pi * 2 + math.random() * 0.4
		task.delay(0.05 + i * 0.06, function()
			BK.zap(point + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.8, el, 0.7, budget)
		end)
	end
end

BlackThunderSlam.hit = BK.hit

return BlackThunderSlam
