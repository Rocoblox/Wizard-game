-- Air Barrage look (Epic batch 9, Wind + Rapid Fire; Source "RightHand"). "Fire a quick stream of air blasts, ending
-- with one big gust that blows players away." Server: Forms/Bolt Burst + Finisher (data.big). Look: Air Blast's
-- shots; the finisher is nearly twice the size and lands in a big gust.

local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local AirBlast = require(script.Parent.AirBlast)

local WindRapidFire = {}
WindRapidFire.OwnSteps = true -- Fx/init, Fx/Bolt and Fx/Charge route this spell here

WindRapidFire.charge = AirBlast.charge
WindRapidFire.muzzle = AirBlast.muzzle

local BIG = 1.8

function WindRapidFire.make(origin: Vector3, dir: Vector3, el, data)
	local core = AirBlast.make(origin, dir, el, data)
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

WindRapidFire.step = AirBlast.step
WindRapidFire.stop = AirBlast.stop
WindRapidFire.late = AirBlast.late

function WindRapidFire.impact(data, el, entry)
	AirBlast.impact(data, el, entry)
	if entry and entry.core and entry.core:GetAttribute("Big") and data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		WindEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

return WindRapidFire
