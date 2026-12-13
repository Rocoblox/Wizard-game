-- Thunder Barrage look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062). Renamed from the
-- approved EarthRapidFire (same steps, same server Form), drawn with this Element's Epic kit.

local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)
local Thunderbolt = require(script.Parent.Thunderbolt)

local LightningRapidFire = {}
LightningRapidFire.OwnSteps = true -- Fx/init, Fx/Bolt and Fx/Charge route this spell here

LightningRapidFire.charge = Thunderbolt.charge
LightningRapidFire.muzzle = Thunderbolt.muzzle

local BIG = 1.8

function LightningRapidFire.make(origin: Vector3, dir: Vector3, el, data)
	local core = Thunderbolt.make(origin, dir, el, data)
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

LightningRapidFire.step = Thunderbolt.step
LightningRapidFire.stop = Thunderbolt.stop
LightningRapidFire.late = Thunderbolt.late

function LightningRapidFire.impact(data, el, entry)
	Thunderbolt.impact(data, el, entry)
	if entry and entry.core and entry.core:GetAttribute("Big") and data.outcome ~= "fizzle" then
		local point: Vector3 = data.point
		LightningEpic.burst(point, data.normal or Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	end
end

return LightningRapidFire
