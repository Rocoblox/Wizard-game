-- Rolling Whirlwind look (Epic batch 10, Wind + Rolling Orb = Dash + Wind + Orb; Source "Feet", pose "RollingOrb").
-- "Roll forward inside a spinning whirlwind, knocking players aside." Server: Forms/Dash RollingOrb. Look: the
-- Rolling Orb in Wind colours inside a big whirl of wind ribbons with dust, leaves and the ground combed behind;
-- a gust and a whirlwind at the end slam (EndSlam).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local RollingOrb = require(script.Parent.RollingOrb)
local Wind = require(script.Parent.Wind)
local WindEpic = require(script.Parent.WindEpic)

local WindRollingOrb = {}
WindRollingOrb.OwnSteps = true -- Fx/Dash routes cast here

WindRollingOrb.charge = RollingOrb.charge

function WindRollingOrb.cast(data)
	RollingOrb.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local time = (spell.DashTime or 0.55) + 0.1
	WindEpic.onBody(char, time, el, 1.4)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local nextStreak = 0
	Kit.every(function(_dt, t)
		if t > time or not root.Parent then
			return false
		end
		if t >= nextStreak and lod >= 0.5 then
			nextStreak = t + 0.08
			local feet = WindEpic.ground(root.Position)
			local d = Wind.flat(root.AssemblyLinearVelocity)
			if d.Magnitude > 0.1 then
				Wind.streaks(feet, d, 2, 3, { spread = 2.5 })
				Wind.leaves(feet, -d.Unit * 6 + Vector3.new(0, 8, 0), 1)
			end
		end
		return true
	end)
end

-- the crash at the end (option EndSlam, TechniqueKit.endSlam): a gust sized to the slam and a whirlwind
function WindRollingOrb.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	WindEpic.burst(point, normal, el, (data.radius or 10) / 7, budget)
	WindEpic.spikes(point, normal, Vector3.zAxis, 3, 1, el, budget, 0.8)
	WindEpic.flash(data.victims, el)
end

WindRollingOrb.hit = WindEpic.hit

return WindRollingOrb
