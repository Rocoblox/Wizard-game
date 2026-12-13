-- Rolling Thunderball look (Epic batch 11, Lightning + Rolling Orb = Dash + Lightning + Orb; Source "Feet", pose
-- "RollingOrb"). "Roll forward inside a ball of lightning, zapping players aside." Server: Forms/Dash RollingOrb +
-- EndSlam. Look: the Rolling Orb in Lightning colours with current crawling all over the body, arcs snapping to the
-- ground as it rolls, a strike at the end slam.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LightningEpic = require(script.Parent.LightningEpic)
local RollingOrb = require(script.Parent.RollingOrb)
local Shock = require(script.Parent.Shock)

local LightningRollingOrb = {}
LightningRollingOrb.OwnSteps = true -- Fx/Dash routes cast here; the crash comes by SpellStep "slam"

LightningRollingOrb.charge = RollingOrb.charge

function LightningRollingOrb.cast(data)
	RollingOrb.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local time = (spell.DashTime or 0.55) + 0.1
	LightningEpic.onBody(char, time, el, 1.5)
	local nextArc = 0
	Kit.every(function(_dt, t)
		if t > time or not root.Parent then
			return false
		end
		if t >= nextArc then
			nextArc = t + 0.06
			local feet = LightningEpic.ground(root.Position)
			Shock.bolt(root.Position + Shock.randomUnit() * 1.5, feet + Shock.randomUnit() * 2, 0.2, 0.08)
		end
		return true
	end)
end

function LightningRollingOrb.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	LightningEpic.burst(point, normal, el, (data.radius or 10) / 7, budget)
	LightningEpic.spikes(point, normal, Vector3.zAxis, 3, 1, el, budget, 0.8)
	LightningEpic.flash(data.victims, el)
end

LightningRollingOrb.hit = LightningEpic.hit

return LightningRollingOrb
