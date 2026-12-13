-- Water Barrage look (Epic batch 8, Water + Rapid Fire; Source "RightHand"). "Fire a quick stream of water shots,
-- ending with one big blast of water." Server: Forms/Bolt Burst + Finisher (data.big on the last). Look: Water
-- Bullet's shots; the finisher is a Water Bullet nearly twice the size that lands in a big splash.

local WaterBullet = require(script.Parent.WaterBullet)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)

local WaterRapidFire = {}
WaterRapidFire.OwnSteps = true -- Fx/init, Fx/Bolt and Fx/Charge route this spell here

WaterRapidFire.charge = WaterBullet.charge
WaterRapidFire.muzzle = WaterBullet.muzzle

local BIG = 1.8

function WaterRapidFire.make(origin: Vector3, dir: Vector3, el, data)
	local core = WaterBullet.make(origin, dir, el, data)
	if data and data.big then
		core:SetAttribute("Big", true)
		core.Size *= BIG
		for _, c in ipairs(core:GetDescendants()) do
			if c:IsA("BasePart") then
				c.Size *= BIG
			end
		end
	end
	return core
end

WaterRapidFire.step = WaterBullet.step
WaterRapidFire.stop = WaterBullet.stop
WaterRapidFire.late = WaterBullet.late

function WaterRapidFire.impact(data, el, entry)
	WaterBullet.impact(data, el, entry)
	if entry and entry.core and entry.core:GetAttribute("Big") and data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		WaterEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

return WaterRapidFire
