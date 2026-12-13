-- Light Barrage look (Epic batch 11, Light + RapidFire). Renamed from the approved WindRapidFire (Fx/LightArrow
-- shots, same steps, same server Form). Look: the base Technique in Light colours with bursts of holy light
-- (white-hot star, a column of light, white and gold rings, a flat flare of rays, gold sparkles), pillars of light
-- from the sky where Earth had stone spikes, gold sparkles rising off bodies (Fx/LightEpic).

local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)
local LightArrow = require(script.Parent.LightArrow)

local LightRapidFire = {}
LightRapidFire.OwnSteps = true -- Fx/init, Fx/Bolt and Fx/Charge route this spell here

LightRapidFire.charge = LightArrow.charge
LightRapidFire.muzzle = LightArrow.muzzle

local BIG = 1.8

function LightRapidFire.make(origin: Vector3, dir: Vector3, el, data)
	local core = LightArrow.make(origin, dir, el, data)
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

LightRapidFire.step = LightArrow.step
LightRapidFire.stop = LightArrow.stop
LightRapidFire.late = LightArrow.late

function LightRapidFire.impact(data, el, entry)
	LightArrow.impact(data, el, entry)
	if entry and entry.core and entry.core:GetAttribute("Big") and data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		LightEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

return LightRapidFire
