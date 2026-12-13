-- Rock Barrage look (Epic batch 7, Earth + Rapid Fire; Source "RightHand"). "Fire a quick stream of small rocks,
-- ending with one big boulder." Server: Forms/Bolt Burst + Finisher (data.big on the last). Look: Stone Bullet's
-- tumbling rocks; the finisher is a Stone Bullet nearly twice the size with a rock burst where it lands.

local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local StoneBullet = require(script.Parent.StoneBullet)

local EarthRapidFire = {}
EarthRapidFire.OwnSteps = true -- Fx/init, Fx/Bolt and Fx/Charge route this spell here

EarthRapidFire.charge = StoneBullet.charge
EarthRapidFire.muzzle = StoneBullet.muzzle

local BIG = 1.8

function EarthRapidFire.make(origin: Vector3, dir: Vector3, el, data)
	local core = StoneBullet.make(origin, dir, el, data)
	if data and data.big then
		core:SetAttribute("Big", true)
		core.Size *= BIG
		for _, c in ipairs(core:GetChildren()) do
			if c:IsA("BasePart") then
				c.Size *= BIG
			end
		end
	end
	return core
end

EarthRapidFire.step = StoneBullet.step
EarthRapidFire.stop = StoneBullet.stop
EarthRapidFire.late = StoneBullet.late

function EarthRapidFire.impact(data, el, entry)
	StoneBullet.impact(data, el, entry)
	if entry and entry.core and entry.core:GetAttribute("Big") and data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		EarthEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

return EarthRapidFire
