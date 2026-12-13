-- Thunder Lift look (Epic batch 11, Lightning + Sky Lift = Lightning + Hook + Rain; Source "RightHand", pose
-- "SkyLift"). "A bolt of lightning grabs your target and throws them high into the air." Server: Forms/SkyLift.
-- Look: the Sky Lift in Lightning colours; on the grab a strike, then a crackling channel of lightning joining the
-- ground to the victim the whole way up, current crawling over them.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LightningEpic = require(script.Parent.LightningEpic)
local Shock = require(script.Parent.Shock)
local SkyLift = require(script.Parent.SkyLift)

local LightningSkyLift = {}
LightningSkyLift.OwnSteps = true

LightningSkyLift.charge = SkyLift.charge
LightningSkyLift.cast = SkyLift.cast

function LightningSkyLift.grab(data)
	SkyLift.grab(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local feet, n = LightningEpic.ground(point + Vector3.new(0, 2, 0))
	LightningEpic.burst(feet, n, el, 1.1, budget)
	local victims = data.victims or {}
	local nextArc = 0
	Kit.every(function(_dt, t)
		if t > liftT + hold then
			return false
		end
		if t >= nextArc then
			nextArc = t + 0.07
			for _, v in ipairs(victims) do
				local root = typeof(v) == "Instance" and v:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					Shock.chain(feet + Shock.randomUnit() * 1.5, root.Position, 0.35, 0.09)
				end
			end
		end
		return true
	end)
	for _, v in ipairs(victims) do
		LightningEpic.onBody(v, liftT + hold + 0.3, el, 1)
	end
end

LightningSkyLift.hit = LightningEpic.hit

return LightningSkyLift
